-- Yggdrasil: a Neovim config forged in the Lands Between
-- macOS, Linux and Windows | Neovim >= 0.11 | also runs inside Cursor and VS Code

-- the bytecode cache before the first require: lazy turns it on too, but only after the config loaded
vim.loader.enable()

-- Leader keys must be set before lazy.nvim loads plugins
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Eldentree's files and switches move to Yggdrasil's names before anything reads them
require("yggdrasil.migrate").run()

require("yggdrasil.options")
require("yggdrasil.keymaps")
require("yggdrasil.autocmds")
require("yggdrasil.whitespace").setup()
require("yggdrasil.spell").setup()

if vim.g.vscode then
  require("yggdrasil.vscode").setup()
else
  require("yggdrasil").setup(vim.g.yggdrasil_modules)
end

-- ── Bootstrap lazy.nvim ──────────────────────────────────────────────────────
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
  defaults = {
    lazy = true,
    version = false,
    -- inside Cursor or VS Code the editor draws the UI, so only editing plugins load
    cond = function(plugin)
      return not vim.g.vscode or require("yggdrasil.vscode").allowed(plugin)
    end,
  },
  install = {
    colorscheme = { "catppuccin", "habamax" },
  },
  checker = {
    enabled = true,
    notify = false,
    frequency = 86400,
  },
  change_detection = {
    notify = false,
  },
  ui = {
    border = "rounded",
    -- lazy opens its backdrop without a border, so winborder would frame the whole screen
    backdrop = 100,
  },
  performance = {
    cache = { enabled = true },
    rtp = {
      disabled_plugins = {
        "gzip",
        "matchit",
        "matchparen",
        "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
