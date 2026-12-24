-- Keeps the rune tally and persists it between sessions for the HUD's purse.
local actions = require("yggdrasil.runes.actions")
local motion = require("yggdrasil.motion")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_runes"
local state = { held = 0, bloodstain = 0 }
local shown = 0
local edits = {}
local roll

local function load()
  local ok, lines = pcall(vim.fn.readfile, state_file, "", 1)
  state = actions.decode(ok and lines[1] or nil)
  shown = state.held
end

local function save()
  require("yggdrasil.utils").write_state(state_file, { actions.encode(state) })
end

-- worlds with a merchant greet you each time your purse crosses another milestone
local function visit_merchant(before, after, merchant)
  local lines = require("yggdrasil.franchise").current().merchant
  if not lines or not actions.merchant_due(before, after, merchant) then
    return
  end
  require("yggdrasil.sound").play("merchant")
  vim.notify(lines[math.random(#lines)], vim.log.levels.INFO, { title = "Merchant" })
end

local function settle(next_state, merchant)
  local from = shown
  visit_merchant(state.held, next_state.held, merchant)
  state = next_state
  save()
  if roll then
    roll:stop()
  end
  roll = motion.tween({
    duration = 1200,
    easing = "linear",
    frame_ms = 50,
    on_frame = function(t)
      shown = actions.roll(from, state.held, t)
    end,
  })
end

--- Pays runes, the counter rolls up to the new tally.
---@param amount integer
---@param opts? { merchant?: boolean } merchant = false pays without the merchant's visit
function M.award(amount, opts)
  if amount > 0 then
    settle(actions.award(state, amount), (opts or {}).merchant)
  end
end

--- Pays for something bought, the counter rolls down to the new tally.
---@param amount integer
function M.spend(amount)
  if amount > 0 then
    settle(actions.spend(state, amount))
  end
end

--- Pays or takes the runes a banner brings.
---@param kind string the banner's name, like felled or died
---@param opts? { merchant?: boolean } merchant = false pays without the merchant's visit
function M.after_banner(kind, opts)
  settle(actions.after_banner(state, kind), (opts or {}).merchant)
end

--- The purse as the HUD shows it: the tally rolling to its new value, and the bloodstain if any.
---@return string
function M.held()
  local currency = require("yggdrasil.franchise").current().currency
  local text = currency.glyph .. " " .. actions.format(shown)
  if state.bloodstain > 0 then
    text = text .. "  " .. currency.stain .. " " .. actions.format(state.bloodstain)
  end
  return text
end

function M.setup()
  load()
  local group = vim.api.nvim_create_augroup("yggdrasil_runes", { clear = true })
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    callback = function(ev)
      edits[ev.buf] = (edits[ev.buf] or 0) + 1
    end,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function(ev)
      M.award(actions.gain_for_edits(edits[ev.buf]))
      edits[ev.buf] = 0
    end,
  })
end

return M
