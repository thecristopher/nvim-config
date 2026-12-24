-- snacks.nvim: folke's quality of life suite

return {
  {
    "folke/snacks.nvim",
    priority = 900,
    lazy = false,
    config = function(_, opts)
      require("snacks").setup(opts)
      -- snacks takes vim.notify in its setup, so repeats can only be gathered from here on
      require("yggdrasil.chrome.notify").setup()
    end,
    opts = {
      -- the start screen is the inventory HUD (yggdrasil/hud), this stays off so the two never fight
      dashboard = { enabled = false },

      -- long messages wrap in the notification, spell off even when opened from a PR draft
      styles = { notification = { wo = { wrap = true, spell = false } } },

      -- ── Notifications ──────────────────────────────────────────────
      notifier = {
        enabled = true,
        timeout = 3000,
        width = { min = 28, max = 0.4 },
        height = { min = 1, max = 0.6 },
        margin = { top = 0, right = 1, bottom = 0 },
        padding = true,
        sort = { "level", "added" },
        -- left blank so yggdrasil/chrome dresses each level in the franchise's glyph, see skin.icons
        icons = {
          error = "",
          warn = "",
          info = "",
          debug = "",
          trace = "",
        },
        -- the game's messages: the franchise's word for the level and the hour, see yggdrasil/chrome
        style = function(buf, notif, ctx)
          require("yggdrasil.chrome.notify").style(buf, notif, ctx)
        end,
        top_down = true,
      },

      -- ── Indent guides ──────────────────────────────────────────────
      -- one quiet tone for every level and only the scope in the accent: the rainbow lives on the
      -- brackets, where it tells nesting apart. Drawn only on the visible lines and cached, where
      -- indent-blankline recomputed the scope on every cursor move (~0.4 ms, 10 ms peaks)
      indent = {
        enabled = true,
        indent = {
          -- the skin's guide, see skin.glyphs, swapped live by yggdrasil/skin/glyphs
          char = require("yggdrasil.skin").glyphs().indent,
          hl = "SnacksIndent",
        },
        scope = {
          enabled = true,
          char = require("yggdrasil.skin").glyphs().scope,
          hl = "YggIndentScope",
          underline = false,
        },
        chunk = { enabled = false },
        -- the scope appears at once: drawing it in replayed on every scope change while moving around
        animate = { enabled = false },
        filter = function(buf)
          return vim.g.snacks_indent ~= false
            and vim.b[buf].snacks_indent ~= false
            and vim.bo[buf].buftype == ""
        end,
      },

      -- ── Smooth scroll ──────────────────────────────────────────────
      scroll = {
        enabled = true,
        -- one step per 60 Hz frame, the same beat as yggdrasil/motion, and a curve that leaves fast
        -- and settles: 12 ms steps meant ~15 full redraws per half page for no visible gain
        animate = { duration = { step = 16, total = 112 }, easing = "outCubic" },
        animate_repeat = { delay = 120, duration = { step = 12, total = 36 }, easing = "linear" },
        filter = function(buf)
          return vim.g.yggdrasil_motion ~= false
            and vim.g.snacks_scroll ~= false
            and vim.b[buf].snacks_scroll ~= false
            and vim.bo[buf].buftype == ""
            and vim.bo[buf].filetype ~= "bigfile"
            and not vim.b[buf].bigfile
        end,
      },

      -- ── Word highlights ────────────────────────────────────────────
      words = {
        enabled = true,
        debounce = 150,
        notify_jump = false,
        -- references light up while you look, not while you type: in insert every pause asked the LSP
        modes = { "n" },
      },

      -- ── Status column ──────────────────────────────────────────────
      statuscolumn = {
        enabled = true,
        left = { "mark", "sign" },
        right = { "fold", "git" },
        folds = { open = false, git_hl = false },
        git = { patterns = { "GitSign", "MiniDiffSign" } },
        refresh = 50,
      },

      -- ── Images: real pixels on kitty, Ghostty and WezTerm, an info page elsewhere ──
      -- the float was only a fallback for terminals without placeholders, and in terminals with no
      -- images at all it opened a 1 cell wide frame through the text. Inline images stay
      image = { enabled = true, doc = { float = false } },

      -- ── Input / Picker / Lazygit ──────────────────────────────────
      input = { enabled = true },
      picker = {
        enabled = true,
        sources = { select = require("yggdrasil.chrome.choice").source() },
        actions = {
          ygg_preview = function(picker)
            local item = picker:current()
            local path = item and require("snacks.picker.util").path(item)
            if not path or vim.fn.filereadable(path) ~= 1 then
              return
            end
            picker:close()
            vim.schedule(function()
              require("yggdrasil.workbench.preview").open(path, item.pos)
            end)
          end,
        },
        win = {
          input = {
            keys = {
              ["<Esc>"] = { "cancel", mode = { "i", "n" } },
              ["<M-v>"] = { "ygg_preview", mode = { "n", "i" } },
            },
          },
          list = { keys = { ["<M-v>"] = "ygg_preview" } },
        },
        prompt = require("yggdrasil.skin").glyphs().prompt,
        -- files you open often and files in this repo rise to the top of every picker
        matcher = { frecency = true, cwd_bonus = true },
        -- each franchise lays the picker out its own way and frames its titles, see yggdrasil/chrome
        layouts = {
          grace = require("yggdrasil.chrome.picker").GRACE,
          inventory = require("yggdrasil.chrome.picker").INVENTORY,
        },
        layout = {
          cycle = true,
          preset = function()
            return require("yggdrasil.chrome.picker").preset()
          end,
          config = function(layout)
            return require("yggdrasil.chrome.picker").frame(layout)
          end,
        },
      },
      lazygit = { enabled = true },

      -- ── Utilities ─────────────────────────────────────────────────
      bufdelete = { enabled = true },
      quickfile = { enabled = true },
      bigfile = {
        enabled = true,
        notify = true,
        size = 1.5 * 1024 * 1024,
        -- also catches minified bundles: average line over 1000 chars
        line_length = 1000,
        setup = function(ctx)
          vim.b[ctx.buf].bigfile = true
          vim.cmd("syntax clear")
          vim.opt_local.spell = false
          vim.opt_local.undofile = false
          vim.opt_local.list = false
          vim.opt_local.foldmethod = "manual"
          vim.b[ctx.buf].minianimate_disable = true
          vim.b[ctx.buf].snacks_scroll = false
          vim.b[ctx.buf].snacks_indent = false
          vim.b[ctx.buf].completion = false
          Snacks.util.wo(ctx.win, { conceallevel = 0, cursorline = false, statuscolumn = "" })
        end,
      },
      git = { enabled = true },
      gitbrowse = { enabled = true },
      rename = { enabled = true },
      scope = { enabled = true },
      animate = { enabled = true },
      dim = { enabled = false },
      debug = { enabled = false },
      profiler = { enabled = false },
    },

    keys = {
      -- ── Pickers: one look everywhere, file:line in the files picker jumps to the line ──
      {
        "<leader>ff",
        function()
          -- open buffers, recent files and the rest of the repo in one list, the ones you use most first
          Snacks.picker.smart({ title = "Files", filter = { cwd = true } })
        end,
        desc = "Find files (smart)",
      },
      {
        "<leader>fa",
        function()
          Snacks.picker.files({ hidden = true, ignored = true })
        end,
        desc = "Find all files, hidden and ignored too",
      },
      {
        "<leader>fr",
        function()
          require("yggdrasil.find").recent()
        end,
        desc = "Recent files (<C-a> flips repo and everywhere)",
      },
      {
        "<leader>fg",
        function()
          Snacks.picker.grep()
        end,
        desc = "Live grep",
      },
      {
        "<leader>fG",
        function()
          Snacks.picker.grep_word()
        end,
        desc = "Grep word under cursor",
      },
      {
        "<leader>fb",
        function()
          Snacks.picker.buffers()
        end,
        desc = "Buffers",
      },
      {
        "<leader>fh",
        function()
          Snacks.picker.help()
        end,
        desc = "Help",
      },
      {
        "<leader>fm",
        function()
          Snacks.picker.marks()
        end,
        desc = "Marks",
      },
      {
        "<leader>fk",
        function()
          Snacks.picker.keymaps()
        end,
        desc = "Keymaps",
      },
      {
        "<leader>fc",
        function()
          Snacks.picker.command_history()
        end,
        desc = "Command history",
      },
      {
        "<leader>f/",
        function()
          Snacks.picker.search_history()
        end,
        desc = "Search history",
      },
      {
        "<leader>f.",
        function()
          Snacks.picker.resume()
        end,
        desc = "Resume the last picker",
      },
      {
        "<leader>fn",
        function()
          Snacks.picker.files({ cwd = vim.fn.stdpath("config") })
        end,
        desc = "Neovim config",
      },
      {
        "<leader>gl",
        function()
          require("yggdrasil.workbench").history()
        end,
        desc = "Git log",
      },
      {
        "<leader>gs",
        function()
          Snacks.picker.git_status()
        end,
        desc = "Git status",
      },
      {
        "<leader>gS",
        function()
          Snacks.picker.git_stash()
        end,
        desc = "Git stash",
      },
      {
        "<leader>gb",
        function()
          require("yggdrasil.find").branches()
        end,
        desc = "Git branches (each with its session)",
      },
      {
        "<leader>gg",
        function()
          Snacks.lazygit()
        end,
        desc = "Lazygit",
      },
      {
        "<leader>gB",
        function()
          Snacks.gitbrowse()
        end,
        desc = "Git browse",
      },
      {
        "<leader>gL",
        function()
          Snacks.lazygit.log()
        end,
        desc = "Lazygit log",
      },
      {
        "]]",
        function()
          Snacks.words.jump(vim.v.count1)
        end,
        desc = "Next word ref",
      },
      {
        "[[",
        function()
          Snacks.words.jump(-vim.v.count1)
        end,
        desc = "Prev word ref",
      },
    },

    init = function()
      vim.api.nvim_create_autocmd("User", {
        pattern = "VeryLazy",
        callback = function()
          -- selene: allow(global_usage)
          if not _G.Snacks then
            _G.Snacks = require("snacks")
          end
        end,
      })
    end,
  },
}
