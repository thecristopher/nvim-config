local keys = require("yggdrasil.motion.actions.keys")

describe("what a key was", function()
  local function raw(name)
    return vim.api.nvim_replace_termcodes(name, true, false, true)
  end

  it("knows the ones Claire presses", function()
    for _, key in ipairs({ "j", "<Esc>", "<C-R>", "<Space>", "<S-Tab>" }) do
      assert.equal("key", keys.kind(key), key)
    end
  end)

  it("tells a click from the mouse doing anything else", function()
    for _, key in ipairs({ "<LeftMouse>", "<2-LeftMouse>", "<C-RightMouse>" }) do
      assert.equal("click", keys.kind(key), key)
    end
    for _, key in ipairs({ "<MouseMove>", "<LeftDrag>", "<LeftRelease>", "<ScrollWheelUp>" }) do
      assert.equal("mouse", keys.kind(key), key)
    end
  end)

  it("says nothing of a key a plugin fed", function()
    assert.is_nil(keys.kind(""))
    assert.is_false(keys.pressed(nil))
  end)

  it("reads the raw keys the terminal sends", function()
    assert.is_true(keys.pressed(raw("<CR>")))
    assert.is_false(keys.pressed(raw("<MouseMove>")))
    assert.is_false(keys.pressed(raw("<LeftMouse>")))
  end)
end)
