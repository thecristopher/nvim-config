-- The photo each region wears in the HUD: one a day in turn, or the one picked with :Portrait,
-- kept per franchise and region in yggdrasil_portraits.json in state until another one is picked.
local actions = require("yggdrasil.hud.actions")

local M = {}

M.STATE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_portraits.json"

local version = 0
function M.version()
  return version
end

local function key_of(region)
  return actions.look_key(require("yggdrasil.franchise").name(), region.name)
end

--- The look picked for a region, a position in its looks, nil while it turns by day.
---@param region table
---@return integer|nil
function M.pick_of(region)
  local preferences = require("yggdrasil.utils").read_json_state(M.STATE_FILE) or {}
  return tonumber(preferences[key_of(region)])
end

--- Keeps a look for a region, nil lets it turn by day again.
---@param region table
---@param pick integer|nil
function M.choose(region, pick)
  local key = key_of(region)
  require("yggdrasil.state").update(M.STATE_FILE, function(saved)
    saved[key] = pick
    return saved
  end, function(ok)
    if not ok then
      return vim.notify("Could not save portrait", vim.log.levels.WARN, { title = "HUD" })
    end
    version = version + 1
    require("yggdrasil.hud").refresh()
  end)
end

--- The day the looks turn on, the day of the year.
---@return integer
function M.day()
  return tonumber(os.date("%j")) --[[@as integer]]
end

local function file_of(look)
  return require("yggdrasil.utils").root() .. "/images/portraits/" .. (look.portrait or "")
end

--- The region's portrait today, the picked look or the day's, nil when it has none on disk.
---@param region table
---@return string|nil
function M.portrait_file(region)
  local look = actions.look_of(region, M.day(), M.pick_of(region))
  local file = look and look.portrait and file_of(look)
  return file and vim.uv.fs_stat(file) and file or nil
end

--- Picks the region's photo in a picker that previews each one.
function M.pick()
  local region = require("yggdrasil.themes").current()
  local looks = actions.looks(region)
  local picked = M.pick_of(region)
  local items = {
    {
      idx = 1,
      text = "Daily",
      label = "One a day in turn",
      file = file_of(actions.look_of(region, M.day())),
      chosen = picked == nil,
    },
  }
  for index, look in ipairs(looks) do
    table.insert(items, {
      idx = index + 1,
      text = "Photo " .. index,
      label = look.portrait,
      file = file_of(look),
      pick = index,
      chosen = picked == index,
    })
  end

  Snacks.picker({
    title = region.character or region.title,
    items = items,
    preview = "file",
    format = function(item)
      return {
        { item.chosen and "󰄳 " or "  ", "SnacksPickerIcon" },
        { ("%-10s"):format(item.text), "SnacksPickerFile" },
        { item.label, "SnacksPickerComment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        M.choose(region, item.pick)
      end
    end,
  })
end

--- `:Portrait` picks in the picker, `:Portrait 2` wears the second photo, `:Portrait daily` turns.
---@param arg string
function M.command(arg)
  if arg == "" then
    return M.pick()
  end
  local region = require("yggdrasil.themes").current()
  local pick = tonumber(arg)
  if arg ~= "daily" and not (pick and actions.looks(region)[pick]) then
    vim.notify(
      ("%s has no photo %s"):format(region.title, arg),
      vim.log.levels.WARN,
      { title = "HUD" }
    )
    return
  end
  M.choose(region, pick)
end

return M
