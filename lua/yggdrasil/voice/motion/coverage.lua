--- Audits the registered artwork on disk without consulting the player's unlocks.
local M = {}
local assets = require("yggdrasil.voice.motion.assets")
local characters = require("yggdrasil.voice.characters")
local profiles = require("yggdrasil.voice.motion.profiles")

local function counts()
  return { total = 0, portraits = 0, animated = 0, frames = 0, expected = 0 }
end

local function outfit(root, spec, name, folder)
  local row = counts()
  row.name, row.folder, row.faces = name, folder, {}
  for _, face in ipairs(spec.faces) do
    local sheet = assets.inspect(vim.fs.joinpath(root, folder, face .. ".png"))
    row.total = row.total + 1
    row.portraits = row.portraits + (sheet.count > 0 and 1 or 0)
    row.animated = row.animated + (sheet.ready and 1 or 0)
    row.frames = row.frames + math.max(0, sheet.count - 1)
    row.expected = row.expected + #profiles.poses - 1
    row.faces[face] = {
      count = sheet.count,
      missing = sheet.missing,
      profile = profiles.has(face),
      ready = sheet.ready == true,
    }
  end
  return row
end

--- Counts each declared outfit once, even if it is locked or missing.
---@param spec table
---@param root? string directory containing the companion folders
---@return table
function M.character(spec, root)
  root = root or vim.fs.joinpath(require("yggdrasil.utils").root(), "images", "companions")
  local rows = { outfit(root, spec, "classic", spec.id) }
  for _, name in ipairs(vim.fn.sort(vim.tbl_keys(spec.outfits or {}))) do
    table.insert(rows, outfit(root, spec, name, spec.outfits[name].folder))
  end
  return { id = spec.id, name = spec.name, outfits = rows }
end

--- Aggregates all registered characters for the report and local package builder.
---@return table
function M.scan()
  local report = { totals = counts(), cast = {} }
  for _, name in ipairs(characters.names()) do
    local role = M.character(assert(characters.get(name)))
    table.insert(report.cast, role)
    for _, row in ipairs(role.outfits) do
      for key in pairs(report.totals) do
        report.totals[key] = report.totals[key] + row[key]
      end
    end
  end
  return report
end

local function details(lines, row)
  for _, face in ipairs(vim.fn.sort(vim.tbl_keys(row.faces))) do
    local item = row.faces[face]
    if item.count == 0 then
      table.insert(lines, "   Check " .. face .. ".png")
    elseif not item.profile then
      table.insert(lines, "   No profile · " .. face)
    elseif item.count > 1 then
      table.insert(lines, ("   %s · %d/%d"):format(face, item.count, #profiles.poses))
    end
  end
end

--- Formats compact totals with separate counts for portraits and complete animations.
---@param report table
---@return string[]
function M.lines(report)
  local total = report.totals
  local lines = {
    (" Portraits %d/%d · Motion %d/%d"):format(
      total.portraits,
      total.total,
      total.animated,
      total.total
    ),
    (" Extra frames %d/%d · %d left"):format(
      total.frames,
      total.expected,
      total.expected - total.frames
    ),
  }
  for _, role in ipairs(report.cast) do
    for _, row in ipairs(role.outfits) do
      table.insert(lines, "")
      table.insert(lines, " " .. role.name .. " · " .. row.name)
      table.insert(
        lines,
        ("   Base %d/%d   Motion %d/%d"):format(row.portraits, row.total, row.animated, row.total)
      )
      details(lines, row)
    end
  end
  return lines
end

--- Opens a text report that works without an image renderer.
---@param stop fun()
---@return table
function M.open(stop)
  local lines = M.lines(M.scan())
  local win = require("yggdrasil.ui.panel").open({
    title = "Companion coverage",
    footer = "j/k scroll · q close",
    width = 54,
    height = #lines,
    lines = lines,
    keys = { q = stop, ["<Esc>"] = stop },
  })
  return { win = win, cleanup = function() end }
end

return M
