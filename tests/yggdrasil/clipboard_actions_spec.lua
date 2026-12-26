local actions = require("yggdrasil.clipboard.actions")

local WSLG = { WAYLAND_DISPLAY = "wayland-0", DISPLAY = ":0" }

local function with(...)
  local bins = { ... }
  return function(bin)
    return vim.tbl_contains(bins, bin)
  end
end

describe("choose", function()
  it("takes win32yank first when Claire has every tool", function()
    local has = with("win32yank.exe", "wl-copy", "wl-paste", "xclip")
    assert.equal("win32yank", actions.choose(has, WSLG))
  end)

  it("takes wl-copy before xclip", function()
    assert.equal("wl-copy", actions.choose(with("wl-copy", "wl-paste", "xclip"), WSLG))
  end)

  it("skips the tools that need a display Leon does not have", function()
    assert.equal("osc52", actions.choose(with("wl-copy", "wl-paste", "xclip"), {}))
  end)

  it("falls back to OSC 52 with nothing installed", function()
    assert.equal("osc52", actions.choose(with(), WSLG))
  end)
end)

describe("provider", function()
  it("builds one nvim accepts for every tool", function()
    for _, tool in ipairs({ "win32yank", "wl-copy", "xclip", "osc52" }) do
      vim.g.clipboard = actions.provider(tool, function() end)
      vim.g.loaded_clipboard_provider = nil
      vim.cmd.runtime("autoload/provider/clipboard.vim")
      assert.equal(2, vim.g.loaded_clipboard_provider, tool)
    end
    vim.g.clipboard = nil
    vim.g.loaded_clipboard_provider = nil
  end)

  it("copies Malenia's love letter to the terminal and pastes it back without asking", function()
    local sent
    vim.g.clipboard = actions.provider("osc52", function(lines)
      sent = lines
    end)
    vim.g.loaded_clipboard_provider = nil
    vim.cmd.runtime("autoload/provider/clipboard.vim")
    vim.fn.setreg("+", { "Dear Inde", "see you at the Haligtree" }, "V")
    -- nvim ends a linewise copy with an empty line, so it lands with its newline
    assert.same({ "Dear Inde", "see you at the Haligtree", "" }, sent)
    assert.same({ "Dear Inde", "see you at the Haligtree" }, vim.fn.getreg("+", 1, true))
    assert.equal("V", vim.fn.getregtype("+"))
    vim.g.clipboard = nil
    vim.g.loaded_clipboard_provider = nil
  end)
end)

describe("apply", function()
  it("leaves the provider Inde chose alone", function()
    vim.g.clipboard = "wl-copy"
    require("yggdrasil.clipboard").apply()
    assert.equal("wl-copy", vim.g.clipboard)
    vim.g.clipboard = nil
  end)
end)
