-- How Claude's panel comes and goes (<leader>acc). With no Claude running it offers the menu
-- first, how Claude starts (new, continue, resume, plan) and then how it opens, a copilot beside the
-- code or an agent with the whole editor. <leader>acM offers it at any time. A cover in the
-- panel's floor slides off it toward the edge while the summon mechanic's sprite pops (the sign or
-- the radio), the summon sound plays and the character may say a word. Sending it off slides the
-- cover back over it. The panel itself never changes width on the way, so Claude's terminal is laid
-- out once. Motion stilled, it just appears.
local actions = require("yggdrasil.summon.actions.ritual")

local M = {}

local layout_file = vim.fn.stdpath("state") .. "/yggdrasil_claude_layout"

-- the layout the panel opens with, copilot until the menu saves another
local function layout()
  local ok, lines = pcall(vim.fn.readfile, layout_file, "", 1)
  return actions.layout(ok and lines[1] or nil)
end

local function running()
  local ok, terminal = pcall(require, "claudecode.terminal")
  if not ok then
    return false
  end
  local buf = terminal.get_active_terminal_bufnr()
  return buf ~= nil and vim.api.nvim_buf_is_valid(buf)
end

local function animated()
  return require("yggdrasil.motion").enabled()
    and not require("yggdrasil.claude_panel").is_fullscreen()
end

-- the slide playing now, a new one ends it first so two never fight over the panel
local sliding

local function stop_sliding()
  local state = sliding
  sliding = nil
  if not state then
    return
  end
  state.tween:stop()
  if vim.api.nvim_win_is_valid(state.cover) then
    pcall(vim.api.nvim_win_close, state.cover, true)
  end
end

local function open_cover(win, columns)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local cover = vim.api.nvim_open_win(buf, false, {
    relative = "win",
    win = win,
    row = 0,
    col = vim.api.nvim_win_get_width(win) - columns,
    width = columns,
    height = vim.api.nvim_win_get_height(win),
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 15,
    noautocmd = true,
  })
  vim.wo[cover].winhighlight = "Normal:YggPanel,EndOfBuffer:YggPanel"
  return cover
end

-- the cover sits against the editor's edge, its width eased between none and the whole panel
local function cover_to(state, columns)
  if columns < 1 then
    vim.api.nvim_win_set_config(state.cover, { hide = true })
    return
  end
  vim.api.nvim_win_set_config(state.cover, {
    relative = "win",
    win = state.win,
    row = 0,
    col = state.width - columns,
    width = columns,
    hide = false,
  })
end

local function slide(win, opening, on_done)
  stop_sliding()
  local width = vim.api.nvim_win_get_width(win)
  local start = actions.covered_at(width, 0, opening)
  local state = { win = win, width = width, opening = opening }
  state.cover = open_cover(win, math.max(1, start))
  if start < 1 then
    vim.api.nvim_win_set_config(state.cover, { hide = true })
  end
  sliding = state
  state.tween = require("yggdrasil.motion").tween({
    duration = opening and actions.OPEN_MS or actions.CLOSE_MS,
    easing = opening and "out_cubic" or "in_cubic",
    on_frame = function(t)
      if sliding == state and vim.api.nvim_win_is_valid(win) then
        pcall(cover_to, state, actions.covered_at(width, t, opening))
      end
    end,
    on_done = function()
      if sliding ~= state then
        return
      end
      stop_sliding()
      if on_done then
        on_done()
      end
    end,
  })
end

local function flourish()
  local mechanic = require("yggdrasil.franchise").mechanic("summon")
  -- no sound here: the character's claude_summoned line greets the panel and a clip would talk over it
  require("yggdrasil.pixel").play(require("yggdrasil.summon.sprites")[mechanic])
end

-- the panel just showed up: slide it in as a copilot or let it take the editor as an agent, crown
-- it and let the world greet it
local function arrive(fresh)
  vim.schedule(function()
    local panel = require("yggdrasil.claude_panel")
    local win = panel.window()
    if not win then
      return
    end
    require("yggdrasil.summon.crown").attach()
    if layout() == "agent" then
      panel.fullscreen()
    elseif animated() then
      slide(win, true)
    end
    flourish()
    if fresh then
      pcall(function()
        require("yggdrasil.voice").say("claude_summoned")
      end)
    end
  end)
end

local function summon(args)
  require("yggdrasil.agent_persona").ensure()
  vim.cmd(actions.command(args))
  arrive(true)
end

-- a menu of rows worded by the franchise, on_pick getting the row chosen and nothing on escape
local function pick(rows, title_key, on_pick)
  local franchise = require("yggdrasil.franchise")
  vim.ui.select(rows, {
    prompt = require("yggdrasil.skin").title(franchise.line(title_key)),
    format_item = function(row)
      return franchise.line(row.key)
    end,
  }, function(row)
    if row then
      on_pick(row)
    end
  end)
end

--- Offers the summoning menu, each choice starting Claude its own way, then asks whether it opens
--- beside the code or with the whole editor, and remembers that answer for the next time.
function M.menu()
  pick(actions.CHOICES, "summon.menu", function(choice)
    pick(actions.layouts(layout()), "summon.layout", function(row)
      require("yggdrasil.utils").write_state(layout_file, { row.layout })
      summon(choice.args)
    end)
  end)
end

local function depart(win)
  if not animated() then
    return vim.cmd("ClaudeCode")
  end
  slide(win, false, function()
    -- hides only what is still showing, a toggle in between may have hidden it already
    if require("yggdrasil.claude_panel").window() then
      vim.cmd("ClaudeCode")
    end
  end)
end

--- Opens Claude's panel, offering the menu when Claude is not running, or sends it off.
function M.toggle()
  if not running() then
    return M.menu()
  end
  local win = require("yggdrasil.claude_panel").window()
  if win and sliding and not sliding.opening then
    -- pressed again while it leaves: let it go now instead of stacking a second departure
    stop_sliding()
    return vim.cmd("ClaudeCode")
  end
  if win then
    return depart(win)
  end
  vim.cmd("ClaudeCode")
  arrive(false)
end

return M
