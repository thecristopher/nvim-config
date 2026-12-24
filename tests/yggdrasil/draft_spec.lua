local draft = require("yggdrasil.ui.draft")

describe("a draft that was sent", function()
  local state
  before_each(function()
    state, vim.env.XDG_STATE_HOME = vim.env.XDG_STATE_HOME, vim.fn.tempname()
  end)
  after_each(function()
    require("yggdrasil.campaign.store").drain()
    vim.env.XDG_STATE_HOME = state
  end)

  local function open(key)
    return draft.open({
      kind = "commit",
      title = "Vows",
      label = "haligtree",
      filetype = "gitcommit",
      key = key or tostring(vim.uv.hrtime()),
      lines = { "Promise Malenia a dance" },
      diff = "",
      submit = function() end,
      cleanup = function() end,
    })
  end

  it("leaves no empty box, even with no file open behind it", function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      vim.bo[buf].buflisted = false
    end
    local before = #vim.api.nvim_list_wins()
    local buf = assert(open())
    assert.equal(before + 1, #vim.api.nvim_list_wins())
    draft.finish(buf)
    assert.equal(before, #vim.api.nvim_list_wins())
    assert.is_false(vim.api.nvim_buf_is_valid(buf))
  end)

  it("keeps Inde's edits without a save, and nothing once it is sent", function()
    local buf = assert(open("anniversary"))
    local key = vim.api.nvim_buf_get_name(buf):match("^draft://(.+)$")
    local memory = require("yggdrasil.memory")
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "Two dances" })
    vim.api.nvim_exec_autocmds("InsertLeave", { buffer = buf })
    assert.same({ "Two dances" }, memory.get("draft", key))
    vim.cmd.close()
    local ask = vim.fn.confirm
    rawset(vim.fn, "confirm", function()
      return 1
    end)
    buf = assert(open("anniversary"))
    rawset(vim.fn, "confirm", ask)
    assert.same({ "Two dances" }, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
    draft.finish(buf)
    assert.is_nil(memory.get("draft", key))
  end)

  it("keeps the split Inde moved it to", function()
    local buf = assert(open())
    vim.cmd.close()
    assert.is_false(vim.api.nvim_buf_is_valid(buf))
    vim.cmd.split()
    local split = vim.api.nvim_get_current_win()
    local other = assert(open())
    vim.api.nvim_set_current_win(split)
    draft.finish(other)
    assert.is_true(vim.api.nvim_win_is_valid(split))
    vim.cmd.close()
  end)
end)
