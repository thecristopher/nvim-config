-- The box a character speaks in: one float centered at the bottom, right above the statusline,
-- with their name on the frame. Notifications keep the top right, so what a character says and
-- what the editor reports never share a stack. A new line replaces the one on screen, except a
-- written line arriving while a voice is speaking: it waits for the voice to end.
local actions = require("yggdrasil.voice.actions")

local M = {}
local avatar = require("yggdrasil.voice.avatar")

-- the box on screen, how many lines it has shown (so a line's hide never takes a newer one) and
-- whether a voice is saying the one on screen
local shown = { win = nil, buf = nil, said = 0, speaking = false }

-- the written line waiting for the voice on screen to end, only the latest one
local waiting = nil

-- under the banners and the sprite, over the code and the drift
local ZINDEX = 200

---@return integer
local function scratch()
  local existing = shown.buf
  if existing and vim.api.nvim_buf_is_valid(existing) then
    return existing
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  shown.buf = buf
  return buf
end

local function bottom_rows()
  return vim.o.cmdheight + (vim.o.laststatus > 0 and 1 or 0)
end

local function window_config(place, title)
  local skin = require("yggdrasil.skin")
  return {
    relative = "editor",
    row = place.row,
    col = place.col,
    width = place.width,
    height = place.height,
    style = "minimal",
    border = skin.border(),
    title = title and require("yggdrasil.ui.text").fit(" " .. title .. " ", place.width) or nil,
    title_pos = title and "center" or nil,
    focusable = false,
    mouse = false,
    zindex = ZINDEX,
    noautocmd = true,
  }
end

local function close_window()
  avatar.close()
  if shown.win and vim.api.nvim_win_is_valid(shown.win) then
    pcall(vim.api.nvim_win_close, shown.win, true)
  end
  shown.win = nil
end

--- Takes the line on screen away, if any.
function M.hide()
  close_window()
  shown.content = nil
  shown.speaking = false
end

-- puts a line in the box. A travel has the screen to itself: a new line waits for it to open, and
-- the one already there is covered by it
local function draw(character, line, face)
  if require("yggdrasil.signpost").traveling() then
    return
  end
  local mode = actions.dialogue_mode(vim.g.yggdrasil_dialogue_mode)
  local file = mode ~= "compact" and avatar.available(character, face) or nil
  local bottom = bottom_rows()
  local width, height = actions.dialogue_room(vim.o.columns, vim.o.lines, bottom)
  if width < 4 or height < 1 then
    return close_window()
  end
  local title = character and require("yggdrasil.skin").title(character) or nil
  local place = file and avatar.layout(line, vim.o.columns, vim.o.lines, bottom, title, mode)
    or actions.dialogue_place(line, title, vim.o.columns, vim.o.lines, bottom)
  local buf = scratch()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, place.lines)
  local config = window_config(place, title)
  if shown.win and vim.api.nvim_win_is_valid(shown.win) then
    config.noautocmd = nil
    vim.api.nvim_win_set_config(shown.win, config)
  else
    shown.win = vim.api.nvim_open_win(buf, false, config)
  end
  vim.wo[shown.win].wrap = false
  vim.wo[shown.win].winblend = 0
  vim.api.nvim_win_set_cursor(shown.win, { 1, 0 })
  avatar.show(shown.win, place, file, character)
end

local function prime(content)
  if
    shown.content ~= content or actions.dialogue_mode(vim.g.yggdrasil_dialogue_mode) == "compact"
  then
    return
  end
  local file = avatar.file(content.character, "ahem")
  if not file then
    return
  end
  local portrait = require("yggdrasil.hud.portrait")
  portrait.prime(file)
  if not require("yggdrasil.motion").enabled() then
    return
  end
  local frames = require("yggdrasil.voice.motion.assets").inspect(file).frames
  for i, frame in ipairs(vim.tbl_values(frames)) do
    vim.defer_fn(function()
      if shown.content == content then
        portrait.prime(frame)
      end
    end, i * 180)
  end
end

local function open(character, line, speaking, face, lead, path)
  local content = { character = character, line = line, face = lead or face }
  shown.content = content
  draw(character, line, content.face)
  if face == "daydreaming" then
    vim.defer_fn(function()
      prime(content)
    end, 350)
  end
  if lead then
    require("yggdrasil.voice.cue").after(path, function()
      if shown.content == content then
        content.face = face
        draw(character, line, face)
      end
    end)
  end
  shown.said = shown.said + 1
  shown.speaking = speaking
  local said = shown.said
  return function()
    if shown.said == said then
      M.hide()
    end
  end
end

local function write_now(character, line, face, lead)
  vim.defer_fn(
    open(character, line, false, face, lead),
    actions.reading_ms(line, vim.g.yggdrasil_dialogue_reading_factor)
  )
end

--- Show an optional written aside only when the dialogue box is idle.
---@param character string
---@param line string
---@param face string
---@return boolean
function M.aside(character, line, face)
  if shown.content or shown.speaking or require("yggdrasil.signpost").traveling() then
    return false
  end
  write_now(character, line, face)
  return true
end

---Shows a written line in the dialogue box for as long as it takes to read it. While a voice is
---speaking it waits for the voice to end instead of cutting it.
---@param character string|nil who says it, their name goes on the frame
---@param line string what they say
function M.write(character, line, face, lead)
  if shown.speaking then
    waiting = { character = character, line = line, face = face, lead = lead }
    return
  end
  write_now(character, line, face, lead)
end

---Shows a spoken line in the dialogue box, replacing the line on screen, until the returned
---function says the voice is over. A written line that waited for it shows right after.
---@param character string|nil who says it, their name goes on the frame
---@param line string what they say
---@return fun() done takes this line away, and does nothing once a newer one replaced it
function M.speak(character, line, face, lead, path)
  local hide = open(character, line, true, face, lead, path)
  return function()
    local current = shown.speaking
    hide()
    local next_line = waiting
    if current and not shown.speaking and next_line then
      waiting = nil
      write_now(next_line.character, next_line.line, next_line.face, next_line.lead)
    end
  end
end

local group = vim.api.nvim_create_augroup("yggdrasil_dialogue", { clear = true })

local function redraw()
  local content = shown.content
  if content then
    draw(content.character, content.line, content.face)
  end
end

vim.api.nvim_create_autocmd("VimResized", { group = group, callback = redraw })
-- the line that came during a travel, if there is still time to read it
vim.api.nvim_create_autocmd(
  "User",
  { group = group, pattern = "YggdrasilTravelOver", callback = redraw }
)
vim.api.nvim_create_autocmd("TabLeave", {
  group = group,
  callback = function()
    waiting = nil
    M.hide()
  end,
})
--- Sets the session's dialogue presentation and redraws the visible line.
---@param mode string
function M.mode(mode)
  vim.g.yggdrasil_dialogue_mode = actions.dialogue_mode(mode)
  redraw()
end

--- Adds an editor command for choosing the dialogue presentation.
function M.setup()
  local modes = { "compact", "immersive", "cinematic" }
  vim.api.nvim_create_user_command("YggDialogue", function(cmd)
    if cmd.args == "" then
      vim.ui.select(modes, { prompt = "Dialogue presentation" }, function(choice)
        if choice then
          M.mode(choice)
        end
      end)
    elseif vim.tbl_contains(modes, cmd.args) then
      M.mode(cmd.args)
    else
      vim.notify("Choose compact, immersive or cinematic", vim.log.levels.WARN, { title = "Voice" })
    end
  end, {
    nargs = "?",
    complete = function()
      return modes
    end,
    desc = "Choose dialogue presentation",
  })
end

return M
