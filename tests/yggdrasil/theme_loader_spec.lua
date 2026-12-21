local loader = require("yggdrasil.themes.loader")

describe("character theme loading", function()
  it("loads Malenia's palette when the runtime also ships a Catppuccin theme", function()
    local root = vim.fn.tempname()
    local builtin, plugin = root .. "/builtin", root .. "/plugin"
    vim.fn.mkdir(builtin .. "/colors", "p")
    vim.fn.mkdir(plugin .. "/colors", "p")
    vim.fn.writefile({ 'let g:ygg_theme_source = "builtin"' }, builtin .. "/colors/catppuccin.vim")
    vim.fn.writefile({
      'vim.g.ygg_theme_source = "plugin"',
      'vim.api.nvim_set_hl(0, "Normal", { bg = vim.g.ygg_theme_palette })',
    }, plugin .. "/colors/catppuccin-mocha.lua")
    local original = {
      rtp = vim.o.rtp,
      catppuccin = package.loaded.catppuccin,
      compiler = package.loaded["catppuccin.lib.compiler"],
      normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false }),
    }
    vim.opt.rtp:prepend(plugin)
    vim.opt.rtp:prepend(builtin)
    package.loaded.catppuccin = {
      setup = function(opts)
        vim.g.ygg_theme_palette = opts.color_overrides.mocha.base
      end,
    }
    local palette = require("yggdrasil.franchise.lore.elizabeth.regions")[8].palette
    local ok, err = pcall(loader.load, { color_overrides = { mocha = palette } })
    local source = vim.g.ygg_theme_source
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    vim.o.rtp = original.rtp
    package.loaded.catppuccin = original.catppuccin
    package.loaded["catppuccin.lib.compiler"] = original.compiler
    vim.api.nvim_set_hl(0, "Normal", original.normal --[[@as vim.api.keyset.highlight]])
    vim.g.ygg_theme_palette, vim.g.ygg_theme_source = nil, nil
    vim.fn.delete(root, "rf")
    assert.is_true(ok, tostring(err))
    assert.equal("plugin", source)
    assert.equal(tonumber(palette.base:sub(2), 16), normal.bg)
  end)
end)
