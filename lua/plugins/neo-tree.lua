-- Neo-tree: file system explorer dressed by the franchise

return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    cmd = "Neotree",
    keys = {
      {
        "<leader>fe",
        function()
          require("neo-tree.command").execute({
            source = "filesystem",
            toggle = true,
            dir = require("yggdrasil.git").repo(),
          })
        end,
        desc = "Explorer (root)",
      },
      { "<leader>fE", "<cmd>Neotree toggle dir=%:p:h<cr>", desc = "Explorer (file directory)" },
      {
        "<leader>e",
        function()
          local path = vim.api.nvim_buf_get_name(0)
          vim.cmd("Neotree reveal")
          if path ~= "" and require("yggdrasil.motion").enabled() then
            vim.defer_fn(function()
              if vim.bo.filetype == "neo-tree" then
                require("yggdrasil.tree").glow(path)
              end
            end, 90)
          end
        end,
        desc = "Reveal in explorer",
      },
      { "<leader>ge", "<cmd>Neotree git_status<cr>", desc = "Git status tree" },
    },
    deactivate = function()
      vim.cmd([[Neotree close]])
    end,
    init = function()
      -- Open tree on directory argument
      if vim.fn.argc(-1) == 1 then
        local stat = vim.uv.fs_stat(vim.fn.argv(0) --[[@as string]])
        if stat and stat.type == "directory" then
          require("neo-tree")
        end
      end
    end,
    -- a function, so the skin is read when the tree loads, and yggdrasil/tree reads it again on every
    -- render so a franchise switch only redraws
    opts = function()
      local tree = require("yggdrasil.tree")
      local git = require("yggdrasil.chrome.actions").GIT
      return {
        sources = { "filesystem", "buffers", "git_status", "document_symbols" },
        open_files_do_not_replace_types = { "terminal", "Trouble", "trouble", "qf", "Outline" },
        filesystem = {
          bind_to_cwd = false,
          group_empty_dirs = true,
          window = {
            mappings = {
              ["<cr>"] = function(state)
                local node = state.tree:get_node()
                if not node then
                  return
                end
                if node.type == "file" then
                  local buf = vim.fn.bufnr(node.path)
                  if buf > 0 then
                    require("yggdrasil.workbench.preview").keep(buf)
                  end
                end
                require("neo-tree.sources.filesystem.commands").open(state)
              end,
              ["l"] = function(state)
                local node = state.tree:get_node()
                if not node then
                  return
                end
                if node.type == "file" then
                  require("yggdrasil.workbench.preview").open(node.path, nil, true)
                else
                  require("neo-tree.sources.filesystem.commands").open(state)
                end
              end,
            },
          },
          -- guides and folders from skin.tree, the project's name on the root, the rooms
          -- of :Map on folders and the open threads and messages on files, see yggdrasil/tree
          components = tree.components(),
          renderers = {
            directory = {
              { "indent" },
              { "icon" },
              { "current_filter" },
              {
                "container",
                content = {
                  { "name", zindex = 10 },
                  { "symlink_target", zindex = 10, highlight = "NeoTreeSymbolicLinkTarget" },
                  { "clipboard", zindex = 10 },
                  -- the one mark a folder wears: errors or TODOs still left in its room
                  { "yggdrasil_room", zindex = 20, align = "right" },
                },
              },
            },
            file = {
              { "indent" },
              { "icon" },
              {
                "container",
                content = {
                  { "name", zindex = 10 },
                  { "symlink_target", zindex = 10, highlight = "NeoTreeSymbolicLinkTarget" },
                  { "clipboard", zindex = 10 },
                  { "yggdrasil_marks", zindex = 20, align = "right" },
                  { "modified", zindex = 20, align = "right" },
                  { "diagnostics", zindex = 20, align = "right" },
                  { "git_status", zindex = 10, align = "right" },
                },
              },
            },
          },
          follow_current_file = { enabled = true, leave_dirs_open = false },
          use_libuv_file_watcher = vim.g.yggdrasil_tree_watch == true,
          filtered_items = {
            visible = false,
            hide_dotfiles = false,
            hide_gitignored = true,
            hide_by_name = { "node_modules", ".git", "__pycache__" },
            never_show = { ".DS_Store", "thumbs.db" },
            -- the "(1 hidden item)" row only said the gitignored files were hidden, which they always are
            show_hidden_count = false,
          },
        },
        default_component_configs = {
          -- the markers and folders are filled from skin.tree by yggdrasil/tree on every render, the open
          -- or closed folder says what an expander would
          indent = {
            indent_size = 2,
            padding = 1,
            with_markers = true,
            with_expanders = false,
            highlight = "NeoTreeIndentMarker",
            expander_highlight = "NeoTreeExpander",
          },
          icon = { default = "*", highlight = "NeoTreeFileIcon" },
          modified = { highlight = "NeoTreeModified" },
          name = {
            trailing_slash = false,
            use_git_status_colors = true,
            highlight = "NeoTreeFileName",
          },
          git_status = {
            -- the statusline's glyphs. What changed is enough, only a staged change says where it is
            symbols = {
              added = git.added,
              modified = git.modified,
              deleted = git.removed,
              renamed = git.renamed,
              untracked = git.untracked,
              unstaged = "",
              staged = git.staged,
              unmerged = git.unmerged,
              ignored = git.ignored,
              conflict = git.conflict,
            },
          },
          symlink_target = { enabled = false },
        },
        window = {
          position = "left",
          width = require("yggdrasil.tree.index").width(vim.o.columns, 1),
          mapping_options = { noremap = true, nowait = true },
          mappings = {
            ["<space>"] = { "toggle_node", nowait = false },
            ["<2-LeftMouse>"] = "open",
            ["<cr>"] = "open",
            ["<esc>"] = "cancel",
            ["P"] = { "toggle_preview", config = { use_float = true, use_image_nvim = true } },
            ["L"] = "focus_preview",
            ["h"] = "close_node",
            ["S"] = "open_split",
            ["s"] = "open_vsplit",
            ["t"] = "open_tabnew",
            ["w"] = "open_with_window_picker",
            ["C"] = "close_node",
            ["z"] = "close_all_nodes",
            ["a"] = { "add", config = { show_path = "none" } },
            ["A"] = "add_directory",
            ["d"] = "delete",
            ["r"] = "rename",
            ["y"] = "copy_to_clipboard",
            ["x"] = "cut_to_clipboard",
            ["p"] = "paste_from_clipboard",
            ["c"] = "copy",
            ["m"] = "move",
            ["q"] = "close_window",
            ["R"] = "refresh",
            ["?"] = "show_help",
            ["<"] = "prev_source",
            [">"] = "next_source",
            ["i"] = "show_file_details",
            ["H"] = "toggle_hidden",
            ["/"] = "fuzzy_finder",
            ["D"] = "fuzzy_finder_directory",
            ["#"] = "fuzzy_sorter",
            ["f"] = "filter_on_submit",
            ["<c-x>"] = "clear_filter",
            ["[g"] = "prev_git_modified",
            ["]g"] = "next_git_modified",
            ["o"] = {
              "show_help",
              nowait = false,
              config = { title = "Order by", prefix_key = "o" },
            },
            ["oc"] = { "order_by_created", nowait = false },
            ["od"] = { "order_by_diagnostics", nowait = false },
            ["og"] = { "order_by_git_status", nowait = false },
            ["om"] = { "order_by_modified", nowait = false },
            ["on"] = { "order_by_name", nowait = false },
            ["os"] = { "order_by_size", nowait = false },
            ["ot"] = { "order_by_type", nowait = false },
          },
        },
        popups = {
          position = { col = "50%", row = "30%" },
          size = { width = 60, height = 15 },
          border = { style = require("yggdrasil.skin").border() },
        },
      }
    end,
  },
}
