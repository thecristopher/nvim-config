-- The text objects of plugins/treesitter and the keys that share a letter with Vim or a plugin
local moved

local function spec_of(module, name)
  for _, spec in ipairs(require(module)) do
    if spec[1] == name then
      return spec
    end
  end
end

describe("text objects", function()
  before_each(function()
    moved = nil
    package.loaded["nvim-treesitter-textobjects"] = { setup = function() end }
    package.loaded["nvim-treesitter-textobjects.select"] = {}
    package.loaded["nvim-treesitter-textobjects.swap"] = {}
    package.loaded["nvim-treesitter-textobjects.move"] = setmetatable({}, {
      __index = function(_, method)
        return function(query)
          moved = method .. " " .. query
        end
      end,
    })
    spec_of("plugins.treesitter", "nvim-treesitter/nvim-treesitter-textobjects").config()
  end)

  after_each(function()
    vim.cmd("diffoff!")
    vim.cmd("only!")
    vim.cmd("enew!")
    for _, name in ipairs({ "", ".select", ".swap", ".move" }) do
      package.loaded["nvim-treesitter-textobjects" .. name] = nil
    end
  end)

  it("leaves Vim's parentheses and braces alone", function()
    for _, keys in ipairs({ "ib", "ab", "iB", "aB" }) do
      assert.equal("", vim.fn.maparg(keys, "o"), keys)
    end
    assert.equal("inner block", vim.fn.maparg("ik", "o", false, true).desc)
  end)

  it("jumps to the next class in a plain file", function()
    vim.api.nvim_feedkeys("]c", "xt", false)
    assert.equal("goto_next_start @class.outer", moved)
  end)

  it("walks the changes when Claire compares two letters", function()
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Dear Inde", "roses", "yours", "Claire" })
    vim.cmd("diffthis | vnew")
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Dear Inde", "roses", "always yours", "Claire" })
    vim.cmd("diffthis")
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys("]c", "xt", false)
    assert.is_nil(moved)
    assert.equal(3, vim.api.nvim_win_get_cursor(0)[1])
  end)
end)

describe("a selection", function()
  it("keeps S for surround", function()
    for _, key in ipairs(spec_of("plugins.editor", "folke/flash.nvim").keys) do
      if key[1] == "S" then
        assert.is_false(vim.tbl_contains(key.mode, "x"))
      end
    end
  end)
end)
