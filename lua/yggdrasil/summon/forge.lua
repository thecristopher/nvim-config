-- The prompt forge (<leader>aci, :Forge): a markdown float to write a long ask for Claude in,
-- opening with an at mention of the file, or of the lines it was called on. <C-s> sends it as one
-- paste and submits it, <CR> in normal mode only types it into Claude's prompt, q closes. Where the
-- franchise keeps a typewriter, the end of each word strikes its keys.
local actions = require("yggdrasil.summon.actions.forge")

local M = {}

local function claude_channel()
  local ok, terminal = pcall(require, "claudecode.terminal")
  local buf = ok and terminal.get_active_terminal_bufnr() or nil
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return nil
  end
  local chan = vim.bo[buf].channel
  return chan and chan > 0 and chan or nil
end

local function send(buf, submit)
  local paste = actions.paste(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
  if not paste then
    return
  end
  local chan = claude_channel()
  if not chan then
    return vim.notify(
      require("yggdrasil.franchise").line("summon.no_claude"),
      vim.log.levels.WARN,
      { title = "Summon" }
    )
  end
  vim.fn.chansend(chan, paste)
  if submit then
    vim.defer_fn(function()
      pcall(vim.fn.chansend, chan, "\r")
    end, actions.SUBMIT_DELAY_MS)
  end
  vim.api.nvim_buf_delete(buf, { force = true })
  require("yggdrasil.summon.alert").answer()
end

local function first_lines(range)
  local name = vim.api.nvim_buf_get_name(0)
  local path = name ~= "" and vim.fn.fnamemodify(name, ":.") or ""
  local mention = actions.mention(path, range and range[1], range and range[2])
  return mention and { mention, "", "" } or { "" }
end

local function strike_keys(buf)
  if require("yggdrasil.franchise").mechanic("context") ~= "typewriter" then
    return
  end
  vim.api.nvim_create_autocmd("InsertCharPre", {
    buffer = buf,
    callback = function()
      if actions.strikes(vim.v.char) then
        require("yggdrasil.sound").play("typing")
      end
    end,
  })
end

local function keys(buf, win)
  local function map(modes, lhs, rhs)
    vim.keymap.set(modes, lhs, rhs, { buffer = buf, nowait = true })
  end
  map({ "n", "i" }, "<C-s>", function()
    vim.cmd.stopinsert()
    send(buf, true)
  end)
  map("n", "<CR>", function()
    send(buf, false)
  end)
  map("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end)
end

--- Opens the forge, mentioning the lines it was called on when a range is given.
---@param range? integer[] first and last line
function M.open(range)
  local franchise = require("yggdrasil.franchise")
  local skin = require("yggdrasil.skin")
  local lines = first_lines(range)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.b[buf].ygg_prompt = true
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local width = math.max(40, math.floor(vim.o.columns * 0.6))
  local height = math.max(8, math.floor(vim.o.lines * 0.35))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = skin.border(),
    title = skin.title(franchise.line("summon.forge")),
    title_pos = "center",
    footer = " " .. franchise.line("summon.forge_hint") .. " ",
    footer_pos = "center",
  })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  keys(buf, win)
  strike_keys(buf)
  vim.api.nvim_win_set_cursor(win, { #lines, 0 })
  vim.cmd.startinsert({ bang = true })
end

return M
