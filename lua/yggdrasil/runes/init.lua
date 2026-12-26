-- Keeps the rune tally and persists it between sessions for the HUD's purse.
local actions = require("yggdrasil.runes.actions")
local motion = require("yggdrasil.motion")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_runes.json"
-- the tally of before, "held bloodstain", only read until the first change lands in the new file
local old_file = vim.fn.stdpath("state") .. "/yggdrasil_runes"
local state = { held = 0, bloodstain = 0 }
local shown = 0
local edits = {}
local roll

local function old_text()
  local ok, lines = pcall(vim.fn.readfile, old_file, "", 1)
  return ok and lines[1] or nil
end

local function load()
  local stored = require("yggdrasil.utils").read_json_state(state_file) or {}
  state = actions.tally(stored, old_text)
  shown = state.held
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

local function show(before, after, merchant)
  local from = shown
  visit_merchant(before.held, after.held, merchant)
  state = after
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

-- every editor pays into the same purse, so a change lands on what the file holds now and never on
-- what this one remembers
local function settle(change, merchant)
  local before
  require("yggdrasil.state").update(state_file, function(stored)
    before = actions.tally(stored, old_text)
    local after = change(before)
    return after, after
  end, function(saved, after)
    if saved then
      show(before, after, merchant)
    end
  end)
end

--- Pays runes, the counter rolls up to the new tally.
---@param amount integer
---@param opts? { merchant?: boolean } merchant = false pays without the merchant's visit
function M.award(amount, opts)
  if amount > 0 then
    settle(function(tally)
      return actions.award(tally, amount)
    end, (opts or {}).merchant)
  end
end

--- Pays for something bought, the counter rolls down to the new tally.
---@param amount integer
function M.spend(amount)
  if amount > 0 then
    settle(function(tally)
      return actions.spend(tally, amount)
    end)
  end
end

--- Pays or takes the runes a banner brings.
---@param kind string the banner's name, like felled or died
---@param opts? { merchant?: boolean } merchant = false pays without the merchant's visit
function M.after_banner(kind, opts)
  settle(function(tally)
    return actions.after_banner(tally, kind)
  end, (opts or {}).merchant)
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
