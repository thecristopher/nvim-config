-- The light meter statusline piece for franchises whose status is lightmeter: the needle reads the
-- buffer's exposure next to the set you shoot on, and when the skin carries a signature every save
-- is signed with its kiss for a moment.
local actions = require("yggdrasil.lightmeter.actions")
local motion = require("yggdrasil.motion")

local M = {}

local shown = {}
local saved_at

local function active()
  return require("yggdrasil.franchise").mechanic("status") == "lightmeter"
end

local function read_condition()
  local severity = vim.diagnostic.severity
  local counts = vim.diagnostic.count(0)
  return actions.condition(counts[severity.ERROR] or 0, counts[severity.WARN] or 0)
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local bg = p.surface0
  vim.api.nvim_set_hl(0, "YggMeterTick", { fg = p.overlay1, bg = bg })
  vim.api.nvim_set_hl(0, "YggMeterZero", { fg = p.subtext1, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "YggMeterLabel", { fg = p.subtext0, bg = bg })
  vim.api.nvim_set_hl(0, "YggMeterFine", { fg = p.green, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "YggMeterCaution", { fg = p.peach, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "YggMeterDanger", { fg = p.red, bg = bg, bold = true })
  local signature = require("yggdrasil.signature").current()
  if signature then
    local color = require("yggdrasil.signature.actions").color(signature, p.base)
    vim.api.nvim_set_hl(0, "YggMeterKiss", { fg = color, bg = bg, bold = true })
  end
end

local function read(elapsed)
  local condition = read_condition()
  return {
    condition = condition,
    needle = actions.needle(elapsed, condition),
    lit = actions.lit(elapsed, condition),
    kissed = actions.kissed(vim.uv.now(), saved_at),
  }
end

-- the statusline only repaints when the needle moved, blinked or the kiss came and went
local function tick(elapsed)
  if not active() then
    return
  end
  local next_reading = read(elapsed)
  if vim.deep_equal(next_reading, shown) then
    return
  end
  shown = next_reading
  require("yggdrasil.utils").refresh_statusline()
end

local GROUPS = {
  ["end"] = "YggMeterTick",
  tick = "YggMeterTick",
  zero = "YggMeterZero",
}

-- the needle takes the color of the exposure it reads
local NEEDLES = { fine = "YggMeterFine", caution = "YggMeterCaution", danger = "YggMeterDanger" }

--- Returns the statusline piece: the kiss of a fresh save, the scale and the set's title.
---@return string
function M.statusline()
  local reading = shown.condition and shown or read(0)
  local parts = {}
  local signature = require("yggdrasil.signature").current()
  if reading.kissed and signature then
    table.insert(parts, "%#YggMeterKiss#" .. signature.kiss .. " ")
  end
  local needle = NEEDLES[reading.condition]
  for _, piece in ipairs(actions.scale(reading.needle, reading.lit)) do
    table.insert(parts, ("%%#%s#%s"):format(GROUPS[piece[2]] or needle, piece[1]))
  end
  local title = require("yggdrasil.themes").current().title
  table.insert(parts, "%#YggMeterLabel# " .. title)
  return table.concat(parts)
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_lightmeter", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_highlights })
  -- the kiss only has a color once a world with a signature is worn
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilFranchise",
    callback = define_highlights,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function(args)
      if vim.bo[args.buf].buftype == "" then
        saved_at = vim.uv.now()
      end
    end,
  })
  M.monitor = motion.loop({ interval = 100, on_tick = tick })
end

return M
