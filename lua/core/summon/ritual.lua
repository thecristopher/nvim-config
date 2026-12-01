-- How Claude's panel comes and goes (<leader>ac). With no Claude running it offers the summoning
-- menu first (new, continue, resume, plan). The panel slides in from the edge while the summon
-- mechanic's sprite pops (the sign, the radio, the clapperboard), the summon sound plays and the
-- character may say a word. Sending it off slides it back out. Motion stilled, it just appears.
local actions = require("core.summon.actions.ritual")

local M = {}

local function running()
  local ok, terminal = pcall(require, "claudecode.terminal")
  if not ok then
    return false
  end
  local buf = terminal.get_active_terminal_bufnr()
  return buf ~= nil and vim.api.nvim_buf_is_valid(buf)
end

local function animated()
  return require("core.motion").enabled() and not require("core.claude_panel").is_fullscreen()
end

local function slide(win, opening, on_done)
  local target = require("core.claude_panel").default_width()
  require("core.motion").tween({
    duration = opening and actions.OPEN_MS or actions.CLOSE_MS,
    easing = opening and "out_cubic" or "in_cubic",
    on_frame = function(t)
      if vim.api.nvim_win_is_valid(win) then
        pcall(vim.api.nvim_win_set_width, win, actions.width_at(target, t, opening))
      end
    end,
    on_done = on_done,
  })
end

local function flourish()
  local mechanic = require("core.franchise").mechanic("summon")
  require("core.pixel").play(require("core.summon.sprites")[mechanic])
  require("core.sound").play("summon")
end

-- the panel just showed up: slide it in, crown it and let the world greet it
local function arrive(fresh)
  vim.schedule(function()
    local win = require("core.claude_panel").window()
    if not win then
      return
    end
    require("core.summon.crown").attach()
    if animated() then
      slide(win, true)
    end
    flourish()
    if fresh then
      pcall(function()
        require("core.voice").say("claude_summoned")
      end)
    end
  end)
end

local function summon(args)
  vim.cmd(actions.command(args))
  arrive(true)
end

--- Offers the summoning menu, each choice starting Claude its own way.
function M.menu()
  local franchise = require("core.franchise")
  local choices = vim.tbl_map(function(choice)
    return vim.tbl_extend("force", choice, { label = franchise.line(choice.key) })
  end, actions.CHOICES)
  vim.ui.select(choices, {
    prompt = require("core.skin").title(franchise.line("summon.menu")),
    format_item = function(choice)
      return choice.label
    end,
  }, function(choice)
    if choice then
      summon(choice.args)
    end
  end)
end

local function depart(win)
  if not animated() then
    return vim.cmd("ClaudeCode")
  end
  slide(win, false, function()
    vim.cmd("ClaudeCode")
  end)
end

--- Opens Claude's panel, offering the menu when Claude is not running, or sends it off.
function M.toggle()
  if not running() then
    return M.menu()
  end
  local win = require("core.claude_panel").window()
  if win then
    return depart(win)
  end
  vim.cmd("ClaudeCode")
  arrive(false)
end

return M
