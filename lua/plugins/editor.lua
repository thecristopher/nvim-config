-- Editor quality-of-life: navigation, text manipulation, diagnostics

-- a yanky put that glows on landing, for an expr mapping
local function put(plug)
  return function()
    require("yggdrasil.chrome.yank").prime_put()
    return plug
  end
end

return {
  -- ── Flash: lightning-fast navigation ──────────────────────────────
  {
    "folke/flash.nvim",
    opts = {
      labels = "asdfghjklqwertyuiopzxcvbnm",
      search = { mode = "fuzzy", incremental = true },
      jump = { pos = "start", history = true, register = true, nohlsearch = true, autojump = true },
      label = { uppercase = false, rainbow = { enabled = false, shade = 5 } },
      highlight = {
        backdrop = true,
        matches = true,
        priority = 5000,
        groups = {
          match = "FlashMatch",
          current = "FlashCurrent",
          backdrop = "FlashBackdrop",
          label = "FlashLabel",
        },
      },
      modes = {
        char = {
          enabled = true,
          keys = { "f", "F", "t", "T", ";", "," },
          search = { wrap = false },
          highlight = { backdrop = true },
          jump = { register = false, autojump = true },
          label = { exclude = "hjkliardc" },
        },
        search = { enabled = false },
        treesitter = {
          labels = "abcdefghijklmnopqrstuvwxyz",
          jump = { pos = "range", autojump = true },
          search = { incremental = false },
          label = { before = true, after = true, style = "inline" },
          highlight = { backdrop = false, matches = false },
        },
        treesitter_search = {
          jump = { pos = "range" },
          search = { multi_window = true, wrap = true, incremental = false },
          remote_op = { restore = true },
          label = { before = true, after = true, style = "inline" },
        },
        remote = { remote_op = { restore = true, motion = true } },
      },
      remote_op = { restore = false, motion = false },
    },
    keys = {
      {
        "s",
        mode = { "n", "x", "o" },
        function()
          require("flash").jump()
        end,
        desc = "Flash jump",
      },
      {
        "S",
        -- S over a selection is surround's, <C-Space> grows a selection by syntax instead
        mode = { "n", "o" },
        function()
          require("flash").treesitter()
        end,
        desc = "Flash treesitter",
      },
      {
        "r",
        mode = "o",
        function()
          require("flash").remote()
        end,
        desc = "Flash remote",
      },
      {
        "R",
        mode = { "o", "x" },
        function()
          require("flash").treesitter_search()
        end,
        desc = "Flash treesitter search",
      },
      {
        "<C-s>",
        mode = { "c" },
        function()
          require("flash").toggle()
        end,
        desc = "Toggle flash search",
      },
    },
  },

  -- ── Autopairs ──────────────────────────────────────────────────────
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
      ts_config = { lua = { "string" }, javascript = { "template_string" } },
      disable_filetype = { "snacks_picker_input", "spectre_panel" },
      fast_wrap = {
        map = "<M-e>",
        chars = { "{", "[", "(", '"', "'" },
        pattern = [=[[%'%"%)%>%]%)%}%,]]=],
        end_key = "$",
        keys = "qwertyuiopzxcvbnmasdfghjkl",
        check_comma = true,
        highlight = "Search",
        highlight_grey = "Comment",
      },
    },
    config = function(_, opts)
      local autopairs = require("nvim-autopairs")
      autopairs.setup(opts)
      -- blink.cmp integration
      local ok, blink = pcall(require, "blink.cmp.source.autopairs")
      if not ok then
        return
      end
      blink.setup()
    end,
  },

  -- ── Surround ───────────────────────────────────────────────────────
  -- v4+ dropped keymaps from setup(); defaults: ys/ds/cs/S/gS/<C-g>s
  {
    "kylechui/nvim-surround",
    version = "*",
    opts = {},
  },

  -- ── Comment ────────────────────────────────────────────────────────
  -- nvim ships gc, gcc and the gc text object, this only teaches it that JSX needs {/* */}
  -- instead of // by asking treesitter which language sits under the cursor
  {
    "JoosepAlviste/nvim-ts-context-commentstring",
    opts = { enable_autocmd = false },
    config = function(_, opts)
      require("ts_context_commentstring").setup(opts)
      local get_option = vim.filetype.get_option
      ---@diagnostic disable-next-line: duplicate-set-field
      vim.filetype.get_option = function(filetype, option)
        if option ~= "commentstring" then
          return get_option(filetype, option)
        end
        return require("ts_context_commentstring.internal").calculate_commentstring()
          or get_option(filetype, option)
      end
    end,
  },

  -- ── Mini text objects ──────────────────────────────────────────────
  {
    "echasnovski/mini.ai",
    version = false,
    opts = function()
      local ai = require("mini.ai")
      return {
        n_lines = 500,
        -- al and il are the loops of plugins/treesitter, an and in still reach the next one
        mappings = { around_last = "", inside_last = "" },
        custom_textobjects = {
          -- b stays Vim's parentheses, mini.ai would take the nearest bracket of any kind
          b = { "%b()", "^.().*().$" },
          -- Whole buffer
          g = function()
            local from = { line = 1, col = 1 }
            local to = { line = vim.fn.line("$"), col = math.max(vim.fn.getline("$"):len(), 1) }
            return { from = from, to = to }
          end,
          -- Function with treesitter
          f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }, {}),
          c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }, {}),
        },
      }
    end,
  },

  -- ── Mini move ─────────────────────────────────────────────────────
  {
    "echasnovski/mini.move",
    version = false,
    opts = {
      mappings = {
        left = "<M-h>",
        right = "<M-l>",
        down = "<M-j>",
        up = "<M-k>",
        line_left = "<M-h>",
        line_right = "<M-l>",
        line_down = "<M-j>",
        line_up = "<M-k>",
      },
      options = { reindent_linewise = true },
    },
  },

  -- ── Trouble: diagnostics panel ─────────────────────────────────────
  {
    "folke/trouble.nvim",
    cmd = { "Trouble" },
    keys = {
      {
        "<leader>xx",
        "<cmd>Trouble diagnostics toggle<cr>",
        desc = "Diagnostics (trouble)",
      },
      {
        "<leader>xX",
        "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
        desc = "Buffer diagnostics",
      },
      {
        "<leader>xs",
        "<cmd>Trouble symbols toggle focus=false<cr>",
        desc = "Symbols",
      },
      {
        "<leader>xL",
        "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
        desc = "LSP definitions/refs",
      },
      {
        "<leader>xl",
        "<cmd>Trouble loclist toggle<cr>",
        desc = "Location list",
      },
      {
        "<leader>xq",
        "<cmd>Trouble qflist toggle<cr>",
        desc = "Quickfix list",
      },
      {
        "[q",
        function()
          if require("trouble").is_open() then
            require("trouble").prev({ skip_groups = true, jump = true })
          else
            local ok, err = pcall(vim.cmd.cprev)
            if not ok then
              vim.notify(err, vim.log.levels.ERROR)
            end
          end
        end,
        desc = "Prev trouble/qflist item",
      },
      {
        "]q",
        function()
          if require("trouble").is_open() then
            require("trouble").next({ skip_groups = true, jump = true })
          else
            local ok, err = pcall(vim.cmd.cnext)
            if not ok then
              vim.notify(err, vim.log.levels.ERROR)
            end
          end
        end,
        desc = "Next trouble/qflist item",
      },
    },
    opts = {
      modes = {
        lsp = { win = { position = "right" } },
        -- grouped by file with its path from the project root, not under a header holding the
        -- whole absolute directory
        diagnostics = {
          groups = {
            { "filename", format = "{file_icon} {filename} {count}" },
          },
        },
      },
    },
  },

  -- ── Todo comments ─────────────────────────────────────────────────
  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TodoTrouble" },
    keys = {
      {
        "]t",
        function()
          require("todo-comments").jump_next()
        end,
        desc = "Next todo",
      },
      {
        "[t",
        function()
          require("todo-comments").jump_prev()
        end,
        desc = "Prev todo",
      },
      {
        "<leader>xt",
        "<cmd>Trouble todo toggle<cr>",
        desc = "Todo (trouble)",
      },
      {
        "<leader>xT",
        "<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>",
        desc = "Todo/Fix/Fixme",
      },
      {
        "<leader>ft",
        function()
          Snacks.picker.todo_comments()
        end,
        desc = "Find todos",
      },
    },
    opts = function()
      local p = require("yggdrasil.themes").palette()
      return {
        signs = true,
        sign_priority = 8,
        keywords = {
          FIX = { icon = "󰃤 ", color = "error", alt = { "FIXME", "BUG", "FIXIT", "ISSUE" } },
          TODO = { icon = "󰄬 ", color = "info" },
          HACK = { icon = "󰈸 ", color = "warning" },
          WARN = { icon = "󰀪 ", color = "warning", alt = { "WARNING", "XXX" } },
          PERF = { icon = "󰓅 ", alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" } },
          NOTE = { icon = "󰎚 ", color = "hint", alt = { "INFO" } },
          TEST = { icon = "󰙨 ", color = "test", alt = { "TESTING", "PASSED", "FAILED" } },
        },
        gui_style = { fg = "NONE", bg = "BOLD" },
        merge_keywords = true,
        highlight = {
          multiline = true,
          multiline_pattern = "^.",
          multiline_context = 10,
          before = "",
          keyword = "wide",
          after = "fg",
          pattern = [[.*<(KEYWORDS)\s*:]],
          comments_only = true,
          max_line_len = 400,
          exclude = {},
        },
        -- the hex at the end of each list is only a fallback, taken from the region it loaded in
        colors = {
          error = { "DiagnosticError", "ErrorMsg", p.red },
          warning = { "DiagnosticWarn", "WarningMsg", p.peach },
          info = { "DiagnosticInfo", p.yellow },
          hint = { "DiagnosticHint", p.teal },
          default = { "Identifier", p.lavender },
          test = { "Identifier", p.sky },
        },
        search = {
          command = "rg",
          args = { "--color=never", "--no-heading", "--with-filename", "--line-number", "--column" },
          pattern = [[\b(KEYWORDS):]],
        },
      }
    end,
  },

  -- Word reference highlighting handled by snacks.words (see snacks.lua).
  -- ]] / [[ for jumping between refs is bound globally there.

  -- ── grug-far: search and replace across the project with a live preview ──
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    keys = {
      {
        "<leader>fR",
        function()
          require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
        end,
        desc = "Find and replace in project",
      },
      {
        "<leader>fR",
        function()
          require("grug-far").with_visual_selection()
        end,
        mode = "x",
        desc = "Find and replace selection",
      },
      {
        "<leader>fF",
        function()
          require("grug-far").open({ prefills = { paths = vim.fn.expand("%") } })
        end,
        desc = "Find and replace in file",
      },
    },
    opts = { headerMaxWidth = 80, transient = true },
  },

  -- ── multicursor: real cursors, each with its own undo and registers ──
  {
    "jake-stewart/multicursor.nvim",
    branch = "1.0",
    keys = {
      {
        "<C-n>",
        function()
          require("multicursor-nvim").matchAddCursor(1)
        end,
        mode = { "n", "x" },
        desc = "Cursor on next match",
      },
      {
        "<A-Down>",
        function()
          require("multicursor-nvim").lineAddCursor(1)
        end,
        mode = { "n", "x" },
        desc = "Cursor below",
      },
      {
        "<A-Up>",
        function()
          require("multicursor-nvim").lineAddCursor(-1)
        end,
        mode = { "n", "x" },
        desc = "Cursor above",
      },
      {
        "<leader>Ma",
        function()
          require("multicursor-nvim").matchAllAddCursors()
        end,
        mode = { "n", "x" },
        desc = "Cursor on every match",
      },
      {
        "<leader>Mt",
        function()
          require("multicursor-nvim").toggleCursor()
        end,
        mode = { "n", "x" },
        desc = "Pause cursors here",
      },
      {
        "<leader>Mr",
        function()
          require("multicursor-nvim").restoreCursors()
        end,
        desc = "Bring back cleared cursors",
      },
      {
        "<leader>Ml",
        function()
          require("multicursor-nvim").alignCursors()
        end,
        desc = "Align cursors",
      },
      {
        "<leader>Md",
        function()
          require("multicursor-nvim").diagnosticMatchCursors()
        end,
        mode = { "n", "x" },
        desc = "Cursor on each diagnostic",
      },
    },
    config = function()
      local mc = require("multicursor-nvim")
      mc.setup()
      -- these keys only exist while there is more than one cursor, so they never shadow the usual ones
      mc.addKeymapLayer(function(layer)
        layer({ "n", "x" }, "n", function()
          mc.matchAddCursor(1)
        end)
        layer({ "n", "x" }, "N", function()
          mc.matchAddCursor(-1)
        end)
        layer({ "n", "x" }, "q", function()
          mc.matchSkipCursor(1)
        end)
        layer({ "n", "x" }, "Q", function()
          mc.matchSkipCursor(-1)
        end)
        layer({ "n", "x" }, "<Left>", mc.prevCursor)
        layer({ "n", "x" }, "<Right>", mc.nextCursor)
        layer({ "n", "x" }, "<leader>Mx", mc.deleteCursor)
        layer("n", "<Esc>", function()
          if not mc.cursorsEnabled() then
            return mc.enableCursors()
          end
          mc.clearCursors()
        end)
      end)
    end,
  },

  -- ── inc-rename: live rename preview ──────────────────────────────
  {
    "smjonas/inc-rename.nvim",
    -- F2 and <leader>cr are bound per buffer in yggdrasil/dive once an LSP attaches
    cmd = "IncRename",
    opts = {},
  },

  -- ── quicker: edit the quickfix list like a buffer, :w writes the changes back ──
  {
    "stevearc/quicker.nvim",
    ft = "qf",
    opts = {
      keys = {
        {
          ">",
          function()
            require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
          end,
          desc = "Show context around each match",
        },
        {
          "<",
          function()
            require("quicker").collapse()
          end,
          desc = "Hide the context",
        },
      },
    },
    keys = {
      {
        "<leader>xQ",
        function()
          require("quicker").toggle()
        end,
        desc = "Toggle quickfix (editable)",
      },
    },
  },

  -- ── yanky: yank history, cycle through it right after a paste ──────
  {
    "gbprod/yanky.nvim",
    -- each clipboard read costs ~11 ms here and yanky reads it while loading, so it waits for the
    -- first yank or put instead of startup. The ring still starts from the numbered registers
    event = "TextYankPost",
    -- the TextYankPost autocmd in yggdrasil/autocmds flashes yanks, puts glow through yggdrasil/chrome/yank
    opts = function()
      return {
        highlight = {
          on_put = true,
          on_yank = false,
          timer = require("yggdrasil.chrome.yank").DURATION,
        },
      }
    end,
    keys = {
      { "p", put("<Plug>(YankyPutAfter)"), mode = "n", expr = true, desc = "Put after" },
      { "P", put("<Plug>(YankyPutBefore)"), mode = "n", expr = true, desc = "Put before" },
      -- over a selection both put before, which never yanks the replaced text: pasting twice in a
      -- row pastes the same thing twice, not what the first paste replaced
      {
        "p",
        put("<Plug>(YankyPutBefore)"),
        mode = "x",
        expr = true,
        desc = "Put over (keep register)",
      },
      {
        "P",
        put("<Plug>(YankyPutBefore)"),
        mode = "x",
        expr = true,
        desc = "Put over (keep register)",
      },
      { "[y", "<Plug>(YankyCycleForward)", desc = "Paste the older yank instead" },
      { "]y", "<Plug>(YankyCycleBackward)", desc = "Paste the newer yank instead" },
      { "<leader>fy", "<cmd>YankyRingHistory<cr>", mode = { "n", "x" }, desc = "Yank history" },
    },
  },

  -- ── cloak: masks .env values so they never show on a shared screen ──
  {
    "laytan/cloak.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      cloak_character = "*",
      patterns = {
        { file_pattern = { ".env*", "*.env" }, cloak_pattern = "=.+" },
      },
    },
    keys = {
      { "<leader>uc", "<cmd>CloakToggle<cr>", desc = "Toggle .env cloak" },
      { "<leader>uC", "<cmd>CloakPreviewLine<cr>", desc = "Peek this .env line" },
    },
  },
}
