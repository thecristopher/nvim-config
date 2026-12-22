-- The beats of the scene a new PR plays: the world fades in over the editor, grows, says what was
-- opened and fades out again. Pure logic only, times are milliseconds.
local ease = require("yggdrasil.motion.actions")

local M = {}

M.DURATION = 5600
-- every frame colors the whole screen, and a world needs no more than this
M.FRAME_MS = 66

M.TIMES = {
  enter = { from = 0, to = 450 },
  words = { from = 1200, to = 1900 },
  leave = { from = 4900, to = 5600 },
}

-- share of the scene after which nothing of the editor shows
M.COVERED = M.TIMES.enter.to / M.DURATION
-- clear columns at each side of the words
local MARGIN = 4

--- How far a beat has come, eased.
---@param name "enter"|"words"|"leave"
---@param elapsed number
---@return number from 0 to 1
function M.beat(name, elapsed)
  local span = M.TIMES[name]
  local raw = ease.progress(math.max(0, elapsed - span.from), span.to - span.from)
  return ease.ease("in_out_sine", raw)
end

--- How much of the editor shows through the scene.
---@param elapsed number
---@return integer winblend from 0 (covered) to 100 (gone)
function M.blend(elapsed)
  local shown = M.beat("enter", elapsed) * (1 - M.beat("leave", elapsed))
  return math.floor((1 - shown) * 100 + 0.5)
end

--- The words over the water: what was opened, where it goes and the way out.
---@param tree { columns: integer, lines: integer, words_row: integer }
---@param elapsed number
---@param text { title: string, caption: string }
---@param tones { title: string, caption: string }
---@return { row: integer, text: string, fg: string, alpha: number }[]|nil
function M.words(tree, elapsed, text, tones)
  local alpha = M.beat("words", elapsed) * (1 - M.beat("leave", elapsed))
  if alpha == 0 then
    return nil
  end
  local fit = require("yggdrasil.ui.text").fit
  local room = tree.columns - 2 * MARGIN
  return {
    { row = tree.words_row, text = fit(text.title, room), fg = tones.title, alpha = alpha },
    { row = tree.words_row + 1, text = fit(text.caption, room), fg = tones.caption, alpha = alpha },
    { row = tree.lines - 1, text = "press any key", fg = tones.caption, alpha = alpha * 0.6 },
  }
end

--- Whether a scene may take the screen. It never does over work that already moved on: a slow hook
--- or push leaves time to go back to the code, and then the banner is enough.
---@param here { enabled: boolean, banners: boolean, watching: boolean, focused: boolean, busy: boolean }
---@return boolean
function M.may_play(here)
  return here.enabled and here.banners and here.watching and here.focused and not here.busy
end

return M
