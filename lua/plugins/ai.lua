-- AI under <leader>a, one letter per tool: <leader>ac Claude (claudecode.nvim), <leader>ao Codex
-- (sidekick.nvim)
-- Claude needs no API key, it uses the Claude.ai login. Neovim starts a WebSocket server and the
-- `claude` CLI connects to it.

local is_windows = vim.fn.has("win32") == 1

-- claudecode splits this string itself (no shell), so single quotes keep each piece literal
local function quote_arg(arg)
  return "'" .. arg:gsub("\\", "/") .. "'"
end

-- nvim on Windows often misses the installer's PATH entry, so check the usual homes directly
local function find_windows_claude()
  local on_path = vim.fn.exepath("claude")
  if on_path ~= "" then
    return on_path
  end

  local home = vim.env.USERPROFILE or vim.env.HOME or ""
  local appdata = vim.env.APPDATA or ""
  local candidates = {
    home .. "/.local/bin/claude.exe",
    home .. "/.claude/local/claude.exe",
    appdata .. "/npm/claude.cmd",
  }
  for _, path in ipairs(candidates) do
    if vim.fn.filereadable(path) == 1 then
      return path
    end
  end
  return ""
end

local function claude_launcher()
  if not is_windows then
    return "claude"
  end

  local exe = find_windows_claude()
  if exe == "" then
    vim.notify("claude not found on PATH or in the usual install folders", vim.log.levels.WARN)
    return "claude"
  end

  -- npm installs claude as a .cmd shim, which jobstart can only run through cmd.exe
  if exe:lower():match("%.cmd$") or exe:lower():match("%.bat$") then
    return "cmd.exe /c " .. quote_arg(exe)
  end
  return quote_arg(exe)
end

local function claude_terminal_cmd()
  local settings_file = vim.fn.stdpath("config") .. "/claude-settings.json"
  local args = { "--settings", settings_file }
  vim.list_extend(args, require("yggdrasil.agent_persona").claude_args())
  return claude_launcher() .. " " .. table.concat(vim.tbl_map(quote_arg, args), " ")
end

return {
  {
    "coder/claudecode.nvim",
    dependencies = { "folke/snacks.nvim" },
    opts = {
      -- its hooks say which Claude of the editor they come from, see yggdrasil/summon
      env = vim.tbl_extend("force", require("yggdrasil.editing").environment(), {
        YGGDRASIL_CLAUDE_PLACE = require("yggdrasil.summon.actions.sessions").PANEL,
      }),
      auto_start = true,
      track_selection = true, -- sends your cursor/visual selection as context

      -- default tui keeps nvim scrollback, and a file dodges cmd.exe mangling inline JSON quotes
      terminal_cmd = claude_terminal_cmd(),

      terminal = {
        provider = "snacks",
        auto_insert = true, -- toggling in drops you straight into Insert mode, ready to type
        snacks_win_opts = {
          position = "right",
          width = require("yggdrasil.claude_panel.actions").DEFAULT_SHARE,
          border = require("yggdrasil.skin").border(),
          -- same floor as the tree, focused or not, so Claude always reads as a side panel
          wo = {
            winhighlight = "Normal:YggClaudePanel,NormalNC:YggPanel,EndOfBuffer:YggPanel,WinSeparator:YggSummonAura,WinBar:YggCrown,WinBarNC:YggCrown,StatusLine:StatusLineTerm,StatusLineNC:StatusLineTermNC",
          },
        },
      },

      diff_opts = {
        layout = "vertical",
        open_in_new_tab = false,
        keep_terminal_focus = false,
      },
    },

    keys = {
      -- Toggle / navigation
      -- the franchise's summoning: the menu, the slide and the sprite, see yggdrasil/summon
      {
        "<leader>acc",
        function()
          require("yggdrasil.summon").toggle()
        end,
        desc = "Toggle Claude",
      },
      {
        "<leader>acM",
        function()
          require("yggdrasil.summon.ritual").menu()
        end,
        desc = "Choose how Claude starts",
      },
      { "<leader>acf", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
      { "<leader>acF", "<cmd>ClaudeFullscreen<cr>", desc = "Claude fullscreen" },
      { "<leader>acm", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select model" },
      -- both only shape a new Claude, an open one is shown as it is
      { "<leader>acr", "<cmd>ClaudeCode --resume<cr>", desc = "Resume a conversation" },
      { "<leader>acC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue the last conversation" },
      -- Context
      { "<leader>acb", "<cmd>ClaudeCodeAdd<cr>", desc = "Add buffer to context" },
      {
        "<leader>acs",
        "<cmd>ClaudeCodeSend<cr>",
        desc = "Send selection",
        mode = "v",
      },
      { "<leader>act", "<cmd>ClaudeCodeTreeAdd<cr>", desc = "Add file from tree" },
      {
        "<leader>acl",
        function()
          require("yggdrasil.claude_context").send_function()
        end,
        desc = "Send this function",
      },
      {
        "<leader>ace",
        function()
          require("yggdrasil.claude_context").send_diagnostics()
        end,
        desc = "Ask to fix diagnostics",
      },
      {
        "<leader>aci",
        function()
          require("yggdrasil.summon.forge").open()
        end,
        desc = "Write a long prompt",
      },
      { "<leader>aci", ":Forge<cr>", desc = "Write a prompt about these lines", mode = "v" },
      {
        "<leader>acj",
        function()
          require("yggdrasil.summon.trail").pick()
        end,
        desc = "What Claude changed this turn",
      },
      {
        "<leader>acp",
        function()
          require("yggdrasil.summon.alert").answer()
        end,
        desc = "Answer Claude",
      },
      -- Diffs
      { "<leader>aca", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
      { "<leader>acd", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
      { "<leader>acx", "<cmd>ClaudeCodeCloseAllDiffs<cr>", desc = "Close all diffs" },
    },

    config = function(_, opts)
      require("claudecode").setup(opts)
      require("yggdrasil.agent_persona").watch("claude", function()
        require("claudecode.terminal").defaults.terminal_cmd = claude_terminal_cmd()
      end)

      -- Window navigation out of the Claude terminal (deliberately no <Esc>/jk
      -- remap here: Esc interrupts Claude generation, and "jk" is something
      -- you'll type mid-sentence when chatting with it).
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "snacks_terminal",
        callback = function(args)
          local map = vim.keymap.set
          map("t", "<C-h>", [[<C-\><C-n><C-w>h]], { buffer = args.buf, desc = "Window left" })
          map("t", "<C-j>", [[<C-\><C-n><C-w>j]], { buffer = args.buf, desc = "Window down" })
          map("t", "<C-k>", [[<C-\><C-n><C-w>k]], { buffer = args.buf, desc = "Window up" })
          map("t", "<C-l>", [[<C-\><C-n><C-w>l]], { buffer = args.buf, desc = "Window right" })
          -- Ctrl+click opens the urls and file:line references Claude prints
          require("yggdrasil.links").attach(args.buf)
        end,
      })
    end,
  },

  -- Codex through sidekick.nvim: a terminal beside the code that sidekick feeds the file,
  -- the selection or the diagnostics. Claude stays on claudecode for its in editor diffs
  {
    "folke/sidekick.nvim",
    dependencies = { "folke/snacks.nvim" },
    opts = {
      -- Copilot's next edit suggestions already come from copilot.lua, see plugins/completion
      nes = { enabled = false },
      cli = {
        -- Inline output keeps the conversation in Neovim's terminal scrollback, like Claude.
        tools = {
          codex = {
            cmd = require("yggdrasil.agent_persona").codex_command(),
            env = require("yggdrasil.editing").environment(),
          },
        },
        win = {
          layout = "right",
          wo = {
            winhighlight = "Normal:YggCodexPanel,NormalNC:YggPanel,EndOfBuffer:YggPanel,WinSeparator:YggCodexEdge",
          },
        },
      },
    },
    keys = {
      { "<leader>aoF", "<cmd>CodexFullscreen<cr>", desc = "Codex fullscreen" },
      {
        "<leader>aoo",
        function()
          require("sidekick.cli").toggle({ name = "codex", focus = true })
        end,
        desc = "Toggle Codex",
      },
      {
        "<leader>aob",
        function()
          require("sidekick.cli").send({ name = "codex", msg = "{file}" })
        end,
        desc = "Send this file",
      },
      {
        "<leader>aos",
        function()
          require("sidekick.cli").send({ name = "codex", msg = "{selection}" })
        end,
        desc = "Send selection",
        mode = "x",
      },
      {
        "<leader>aol",
        function()
          require("sidekick.cli").send({ name = "codex", msg = "{function}" })
        end,
        desc = "Send this function",
      },
      {
        "<leader>aoe",
        function()
          require("sidekick.cli").send({ name = "codex", prompt = "diagnostics" })
        end,
        desc = "Ask to fix diagnostics",
      },
      {
        "<leader>aop",
        function()
          -- the default callback sends to any open tool, this one only to Codex
          require("sidekick.cli").prompt(function(_, text)
            if text then
              require("sidekick.cli").send({ name = "codex", text = text })
            end
          end)
        end,
        desc = "Pick a prompt",
        mode = { "n", "x" },
      },
      {
        "<leader>aoq",
        function()
          require("sidekick.cli").close({ name = "codex" })
        end,
        desc = "Close Codex",
      },
    },
    config = function(_, opts)
      require("sidekick").setup(opts)
      require("yggdrasil.agent_persona").watch("codex", function()
        require("sidekick.config").cli.tools.codex.cmd =
          require("yggdrasil.agent_persona").codex_command()
      end)

      -- Ctrl+click opens the urls and file:line references Codex prints
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "sidekick_terminal",
        callback = function(args)
          require("yggdrasil.links").attach(args.buf)
          -- Sidekick sets its tool metadata after setting the buffer filetype.
          vim.schedule(function()
            require("yggdrasil.workbench.results").attach(args.buf)
          end)
        end,
      })
    end,
  },
}
