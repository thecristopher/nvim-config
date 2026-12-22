-- Edit a draft locally. Pin it to a single live channel, never read or rewrite scrollback.
local M = {}
local api = vim.api
local function provider(buf)
  local tool = vim.b[buf].sidekick_cli
  if tool and (tool.name == "codex" or tool.cmd and tool.cmd[1] == "codex") then
    return "Codex"
  end
  local terminal = package.loaded["claudecode.terminal"]
  if terminal and terminal.get_active_terminal_bufnr() == buf then
    return "Claude"
  end
end

function M.open()
  local target = api.nvim_get_current_buf()
  local parent = api.nvim_get_current_win()
  local name = provider(target)
  local chan = vim.bo[target].channel
  if not name or chan <= 0 then
    return vim.notify(
      "Focus a Claude or Codex terminal first",
      vim.log.levels.INFO,
      { title = "Prompt" }
    )
  end
  vim.cmd.stopinsert()
  local buf = api.nvim_create_buf(false, true)
  vim.b[buf].ygg_prompt = true
  vim.b[buf].ygg_draft_agent = name
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "markdown"
  local width = math.max(1, math.min(90, vim.o.columns - 6))
  local height = math.max(1, math.min(16, math.floor(vim.o.lines * 0.55)))
  local win = api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2) - 1),
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    title = " " .. name .. " · Draft ",
    footer = " Ctrl-S paste only   Esc then q discard ",
    zindex = 150,
  })
  vim.wo[win].winhighlight = "FloatBorder:Ygg" .. name .. "Draft,FloatTitle:Ygg" .. name .. "Draft"
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  local function close()
    vim.cmd.stopinsert()
    api.nvim_win_close(win, true)
    if api.nvim_win_is_valid(parent) and api.nvim_win_get_buf(parent) == target then
      api.nvim_set_current_win(parent)
      vim.cmd.startinsert()
    end
  end
  vim.keymap.set("n", "q", close, { buffer = buf })
  vim.keymap.set({ "n", "i" }, "<C-s>", function()
    if
      not api.nvim_win_is_valid(parent)
      or api.nvim_win_get_buf(parent) ~= target
      or vim.bo[target].channel ~= chan
      or provider(target) ~= name
    then
      return vim.notify(
        "Original terminal is unavailable. Copy the draft before closing.",
        vim.log.levels.WARN,
        { title = "Prompt" }
      )
    end
    local text = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    if text:find("[%z\1-\8\11-\31\127]") or vim.trim(text) == "" then
      return vim.notify(
        "Empty draft or control characters",
        vim.log.levels.INFO,
        { title = "Prompt" }
      )
    end
    local forge = require("yggdrasil.summon.actions.forge")
    local ok, written = pcall(vim.fn.chansend, chan, forge.PASTE_START .. text .. forge.PASTE_END)
    if ok and written > 0 then
      close()
    else
      vim.notify("Paste failed. Draft kept open.", vim.log.levels.INFO, { title = "Prompt" })
    end
  end, { buffer = buf })
  vim.cmd.startinsert()
end

--- Registers the draft command and observes focused agent terminals.
function M.install()
  local group = api.nvim_create_augroup("YggComposer", { clear = true })
  local signals = require("yggdrasil.workbench.signals")
  signals.setup(group)
  api.nvim_create_user_command(
    "PromptEdit",
    M.open,
    { desc = "Draft for focused Claude or Codex terminal" }
  )
  local function bind()
    local buf = api.nvim_get_current_buf()
    if vim.bo[buf].buftype ~= "terminal" then
      return
    end
    local name = provider(buf)
    if name then
      signals.attach(buf, name)
      if vim.fn.exists(":Instinct") == 2 then
        vim.keymap.set("t", "<F4>", "<Cmd>Instinct<CR>", { buffer = buf, desc = "Agent shortcuts" })
      end
      vim.keymap.set(
        "t",
        "<F6>",
        [[<C-\><C-n><Cmd>PromptEdit<CR>]],
        { buffer = buf, desc = "Edit draft for this agent" }
      )
      vim.keymap.set("n", "<F6>", M.open, { buffer = buf, desc = "Edit draft for this agent" })
    end
  end
  api.nvim_create_autocmd({ "TermEnter", "BufWinEnter", "TermOpen" }, {
    group = group,
    callback = function()
      vim.schedule(bind)
    end,
  })
end
return M
