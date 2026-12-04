-- The crown over Claude's panel: its winbar, drawn from yggdrasil/summon's state in the franchise's
-- words and glyphs, cut to the panel's width. A compaction plays its frames on the meter.
local actions = require("yggdrasil.summon.actions.crown")

local M = {}

-- the frame a compaction shows instead of the meter, nil when none plays
local compacting = nil

local WINBAR = "%{%v:lua.require'yggdrasil.summon.crown'.render()%}"

--- Defines the crown's groups from the region's palette.
function M.define_highlights()
  local p = require("yggdrasil.themes").palette()
  vim.api.nvim_set_hl(0, "YggCrown", { fg = p.subtext0, bg = p.mantle })
  vim.api.nvim_set_hl(0, "YggCrownPhase", { fg = p.yellow, bg = p.mantle, bold = true })
  vim.api.nvim_set_hl(0, "YggCrownMeter", { fg = p.yellow, bg = p.mantle })
  vim.api.nvim_set_hl(0, "YggCrownCrew", { fg = p.lavender or p.text, bg = p.mantle })
  vim.api.nvim_set_hl(0, "YggCrownDim", { fg = p.overlay1, bg = p.mantle })
  vim.api.nvim_set_hl(0, "YggCrownTally", { fg = p.red, bg = p.mantle, bold = true })
end

local function words()
  local franchise = require("yggdrasil.franchise")
  local found = {}
  for _, phase in ipairs(require("yggdrasil.summon.actions").PHASES) do
    found[phase] = franchise.line("summon." .. phase)
  end
  return found
end

-- words are picked once per phase change, a list of lines would otherwise flicker on every redraw
local cached = { phase = nil, words = nil }

---@return table<string, string>
local function phase_words(phase)
  if cached.phase ~= phase or not cached.words then
    cached.phase, cached.words = phase, words()
  end
  return cached.words or {}
end

--- The winbar for the panel being drawn. Called by the winbar expression itself.
---@return string
function M.render()
  local ok, result = pcall(function()
    local summon = require("yggdrasil.summon")
    local state = summon.state()
    local lore = require("yggdrasil.franchise").current()
    local aura = require("yggdrasil.summon.actions.aura")
    local pieces = actions.pieces(state, {
      glyphs = lore.claude.glyphs,
      words = phase_words(state.phase),
      meter_text = compacting,
      tally = aura.tally(lore.mechanics.aura, state.phase),
    })
    local width = vim.api.nvim_win_get_width(vim.g.statusline_winid or 0)
    return actions.render(actions.fit(pieces, width - 1))
  end)
  return ok and result or ""
end

--- Puts the crown on Claude's panel, if it shows and does not wear it yet.
function M.attach()
  local win = require("yggdrasil.claude_panel").window()
  if not win or vim.wo[win].winbar == WINBAR then
    return
  end
  M.define_highlights()
  vim.wo[win].winbar = WINBAR
end

--- Redraws the crown after the state changed.
function M.refresh()
  M.attach()
  local win = require("yggdrasil.claude_panel").window()
  if not win then
    return
  end
  local ok = pcall(vim.api.nvim__redraw, { win = win, winbar = true })
  if not ok then
    vim.cmd("redrawstatus!")
  end
end

--- Plays a compaction on the meter: the flask drunk and refilled, the page typed anew or the reel
--- changed, as the franchise's context mechanic says.
function M.compact()
  local lore = require("yggdrasil.franchise").current()
  local frames = actions.compact_frames(lore.mechanics.context, lore.claude.glyphs.meter)
  local count = #frames
  require("yggdrasil.motion").tween({
    duration = count * 120,
    easing = "linear",
    on_frame = function(_, raw)
      compacting = frames[math.max(1, math.min(count, math.ceil(raw * count)))]
      M.refresh()
    end,
    on_done = function()
      compacting = nil
      M.refresh()
    end,
  })
end

return M
