-- The pulse: every new synced line of the lyrics lands with a flash on the statusline's song, which
-- then fades back to the album's tint, so the bar moves with the song's own timing. Skips while
-- motion is stilled, vim.g.yggdrasil_music_pulse = false turns it off.
local M = {}

local PULSE_MS = 700
-- how far the flash leans from the song's color toward the text
local FLASH = 0.55

-- the colors the song wears between lines, read only while no pulse runs so a flash is never kept
local resting
local pulse_until = 0

--- Flashes the statusline's song for a new line of the lyrics.
function M.beat()
  if vim.g.yggdrasil_music_pulse == false or not require("yggdrasil.motion").enabled() then
    return
  end
  local now = vim.uv.now()
  if now >= pulse_until then
    resting = vim.api.nvim_get_hl(0, { name = "YggMusicLine", link = false })
  end
  if not resting or not resting.fg then
    return
  end
  local color = ("#%06X"):format(resting.fg)
  local text = require("yggdrasil.themes").palette().text
  local flash = require("yggdrasil.themes.actions").blend(text, color, FLASH)
  vim.api.nvim_set_hl(
    0,
    "YggMusicLine",
    vim.tbl_extend("force", resting, { fg = flash, bold = true })
  )
  pulse_until = now + PULSE_MS
  require("yggdrasil.motion").fade_hl("YggMusicLine", resting, { duration = PULSE_MS })
end

return M
