-- Formatting (conform) + Linting (nvim-lint)
local style = require("yggdrasil.format.actions")

-- prettier only runs on its own in the projects that configure it, any other keeps its style until
-- <leader>cf asks for it
local function on_save(buf)
  if vim.g.yggdrasil_format == false then
    return false
  end
  local formatters = require("conform").formatters_by_ft[vim.bo[buf].filetype]
  if type(formatters) ~= "table" or not vim.tbl_contains(formatters, "prettier") then
    return true
  end
  local folder = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  return require("conform.formatters.prettierd").cwd(nil, { dirname = folder }) ~= nil
end

return {
  -- ── conform: auto-formatting ─────────────────────────────────────
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = { "n", "v" },
        desc = "Format buffer/selection",
      },
    },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        python = { "ruff_organize_imports", "ruff_format", stop_after_first = false },
        php = { "php_cs_fixer" },
        swift = { "swiftformat" },
        javascript = { "prettierd", "prettier" },
        javascriptreact = { "prettierd", "prettier" },
        typescript = { "prettierd", "prettier" },
        typescriptreact = { "prettierd", "prettier" },
        vue = { "prettierd", "prettier" },
        svelte = { "prettierd", "prettier" },
        css = { "prettierd", "prettier" },
        scss = { "prettierd", "prettier" },
        less = { "prettierd", "prettier" },
        html = { "prettierd", "prettier" },
        json = { "prettierd", "prettier" },
        jsonc = { "prettierd", "prettier" },
        yaml = { "prettierd", "prettier" },
        markdown = { "prettierd", "prettier" },
        ["markdown.mdx"] = { "prettierd", "prettier" },
        graphql = { "prettierd", "prettier" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        zsh = { "shfmt" },
        toml = { "taplo" },
        rust = { "rustfmt" },
        go = { "goimports", "gofumpt", stop_after_first = false },
        fish = { "fish_indent" },
        terraform = { "terraform_fmt" },
      },
      -- without this conform runs prettierd and then prettier again on every save
      default_format_opts = { stop_after_first = true },
      format_on_save = function(bufnr)
        local disable_filetypes = { c = true, cpp = true, bigfile = true }
        if disable_filetypes[vim.bo[bufnr].filetype] or not on_save(bufnr) then
          return
        end
        local start = vim.uv.hrtime()
        return {
          timeout_ms = 3000,
          lsp_format = "fallback",
        }, function(err)
          require("yggdrasil.engine").duration("Format on save", start, err ~= nil)
        end
      end,
      formatters = {
        stylua = {
          prepend_args = function(_, ctx)
            return style.stylua_args(ctx.dirname)
          end,
        },
        shfmt = {
          prepend_args = function(_, ctx)
            return style.shfmt_args(ctx.dirname)
          end,
        },
        prettierd = {
          -- only <leader>cf gets here without a config of the project's own
          env = { PRETTIERD_DEFAULT_CONFIG = vim.fn.stdpath("config") .. "/.prettierrc.json" },
        },
      },
    },
  },

  -- ── nvim-lint: async linting ──────────────────────────────────────
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufWritePost", "BufNewFile" },
    config = function()
      local lint = require("lint")

      lint.linters_by_ft = {
        -- ruff and eslint run as language servers and bashls runs shellcheck itself, linting here
        -- too would double every warning
        swift = { "swiftlint" },
        lua = { "selene" },
        dockerfile = { "hadolint" },
        markdown = { "markdownlint" },
        go = { "golangcilint" },
        yaml = { "yamllint" },
      }

      vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("lint", { clear = true }),
        callback = function()
          -- LuaLS matches require("lint") above to this folder too, they are two different modules
          ---@diagnostic disable-next-line: different-requires
          require("yggdrasil.lint").run()
        end,
      })
    end,
  },
}
