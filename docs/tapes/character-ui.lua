-- An isolated editor for recording character surfaces, using only fictional source text.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
vim.opt.rtp:prepend(root)
local plugins = vim.env.YGG_DEMO_PLUGINS or vim.fn.expand("~/.local/share/nvim/lazy")
for _, name in ipairs({
  "catppuccin",
  "snacks.nvim",
  "lualine.nvim",
  "nvim-web-devicons",
  "nui.nvim",
  "noice.nvim",
}) do
  vim.opt.rtp:append(plugins .. "/" .. name)
end
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.laststatus = 3
vim.opt.showmode = false
vim.opt.swapfile = false
vim.opt.shadafile = "NONE"
vim.g.yggdrasil_franchise = "elizabeth"
vim.g.yggdrasil_opt_in = { "elizabeth" }
vim.g.yggdrasil_region = "raccoon_city"
vim.g.yggdrasil_sound = false
vim.g.yggdrasil_sigils = false
local themes = require("yggdrasil.themes")
local skin = require("yggdrasil.skin")
local chrome = require("yggdrasil.chrome")
local function dress(name)
  vim.g.yggdrasil_region = name
  local region = themes.current()
  skin.follow_region(region)
  package.loaded["catppuccin.lib.compiler"] = nil
  local base = dofile(root .. "/lua/plugins/colorscheme.lua")[1].opts
  require("catppuccin").setup(themes.catppuccin_opts(base, region))
  vim.cmd.colorscheme("catppuccin-mocha")
  vim.o.winborder = skin.border()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled" })
end

dress("raccoon_city")
require("yggdrasil.motion").setup()
chrome.setup()
local options = dofile(root .. "/lua/plugins/snacks.lua")[1].opts
-- selene: allow(global_usage)
_G.Snacks = require("snacks")
Snacks.setup({ notifier = options.notifier, styles = options.styles, picker = options.picker })
vim.notify = Snacks.notifier.notify
vim.cmd("syntax on")
vim.api.nvim_buf_set_name(0, "anniversary.lua")
vim.api.nvim_buf_set_lines(0, 0, -1, false, {
  "-- A quiet evening in Raccoon City.",
  "local playlist = {",
  '  for_claire = "Lovesong",',
  '  from = "Inde",',
  "}",
  "",
  "local function anniversary(note)",
  '  assert(note, "Leave her a little love note")',
  "  return {",
  "    song = playlist.for_claire,",
  "    message = note,",
  "    delivered = true,",
  "  }",
  "end",
  "",
  'return anniversary("Meet me after the last save.")',
})
vim.bo.filetype = "lua"
vim.bo.modified = false
vim.api.nvim_win_set_cursor(0, { 7, 0 })
require("lualine").setup({
  options = {
    theme = require("yggdrasil.themes.actions").lualine_theme(themes.palette()),
    globalstatus = true,
    section_separators = skin.current().statusline.section,
    component_separators = skin.current().statusline.component,
  },
  sections = {
    lualine_a = { chrome.label },
    lualine_b = { "filename" },
    lualine_c = {},
    lualine_x = { chrome.status },
    lualine_y = { "filetype" },
    lualine_z = { "location" },
  },
})
vim.api.nvim_create_user_command("YggDemoRole", function(opts)
  dress(opts.args)
  require("lualine").setup({
    options = {
      theme = require("yggdrasil.themes.actions").lualine_theme(themes.palette()),
      section_separators = skin.current().statusline.section,
    },
  })
end, { nargs = 1 })
vim.schedule(function()
  for _, spec in ipairs(require("plugins.ui")) do
    if spec[1] == "folke/noice.nvim" then
      require("noice").setup(spec.opts)
    end
  end
end)

vim.api.nvim_create_user_command("YggDemoPicker", function()
  Snacks.picker.pick({
    title = "Love notes",
    items = {
      { text = "anniversary.lua" },
      { text = "playlist.lua" },
      { text = "letters/claire.md" },
      { text = "letters/inde.md" },
      { text = "haligtree/bloom.lua" },
    },
    format = "text",
    preview = function(ctx)
      ctx.preview:set_lines({
        "-- A little note for Claire.",
        "local evening = {",
        '  song = "Lovesong",',
        '  place = "our favorite rooftop",',
        "}",
        "",
        "return evening",
      })
    end,
  })
end, {})
