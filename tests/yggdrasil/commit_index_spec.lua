local index = require("yggdrasil.commit.index")

local function request(fn, arg)
  local finished, result
  index.request(fn, arg, function(value)
    result = value
    finished = true
  end)
  assert.is_true(vim.wait(8000, function()
    return finished
  end, 5))
  return result
end

describe("commit preview", function()
  local root
  local function git(args)
    local cmd = vim.list_extend({ "git", "-C", root }, args)
    local result = vim.system(cmd):wait()
    assert.equals(0, result.code, result.stderr)
    return result.stdout
  end
  before_each(function()
    root = vim.fn.tempname()
    vim.fn.mkdir(root)
    git({ "init", "-q" })
    vim.fn.writefile({ "first" }, root .. "/file.txt")
  end)
  after_each(function()
    vim.fn.delete(root, "rf")
  end)
  it("respects an existing partial selection", function()
    git({ "add", "file.txt" })
    vim.fn.writefile({ "later" }, root .. "/file.txt")
    local ctx = assert(request(index.prepare, { root = root }))
    assert.is_nil(ctx.paths)
    assert.is_true(request(index.stage, ctx))
    assert.equals("first\n", git({ "show", ":file.txt" }))
  end)
  it("keeps cancellation and a stale preview out of the real index", function()
    local ctx = assert(request(index.prepare, request(index.selection, root)))
    assert.equals("", git({ "ls-files" }))
    vim.fn.writefile({ "later" }, root .. "/file.txt")
    assert.is_false(request(index.stage, ctx))
    assert.equals("", git({ "ls-files" }))
  end)
  it("handles literal file selection without staging its neighbors", function()
    vim.fn.writefile({ "another" }, root .. "/another.txt")
    local plan = request(index.selection, root)
    assert.equals(2, #plan.paths)
    plan.paths = { "another.txt" }
    local ctx = assert(request(index.prepare, plan))
    assert.is_true(request(index.stage, ctx))
    assert.equals("another.txt\n", git({ "ls-files" }))
  end)
  it("rejects index edits made while the picker was open", function()
    local plan = request(index.selection, root)
    git({ "add", "file.txt" })
    assert.is_nil(request(index.prepare, plan))
    assert.equals("first\n", git({ "show", ":file.txt" }))
  end)
  it("rejects a checkout while the file picker is open", function()
    local plan = request(index.selection, root)
    git({ "symbolic-ref", "HEAD", "refs/heads/new-selection" })
    assert.is_nil(request(index.prepare, plan))
    assert.equals("", git({ "ls-files" }))
  end)
  it("only stages the preview when submitted", function()
    vim.fn.writefile({ "value" }, root .. "/.env")
    local ctx = assert(request(index.prepare, request(index.selection, root)))
    assert.is_true(request(index.stage, ctx))
    assert.equals("file.txt\n", git({ "ls-files" }))
  end)
end)

describe("local drafts", function()
  it("keeps :wall local and leaves the active split alone", function()
    local api = vim.api
    local draft = require("yggdrasil.ui.draft")
    local state = vim.env.XDG_STATE_HOME
    vim.env.XDG_STATE_HOME = vim.fn.tempname()
    local submitted = false
    local buf = assert(draft.open({
      kind = "commit",
      key = vim.fn.tempname(),
      filetype = "gitcommit",
      title = "Commit",
      label = "test",
      diff = "diff",
      lines = { "message" },
      submit = function()
        submitted = true
      end,
      cleanup = function() end,
    }))
    local key = api.nvim_buf_get_name(buf):match("^draft://(.+)$")
    api.nvim_buf_set_lines(buf, 0, -1, false, { "draft" })
    vim.cmd.wall()
    assert.is_false(submitted)
    assert.same({ "draft" }, require("yggdrasil.memory").get("draft", key))
    local submit = vim.fn.maparg("<C-s>", "n", false, true).callback
    assert.is_function(submit)
    assert.is_function(vim.fn.maparg("<C-s>", "i", false, true).callback)
    submit()
    assert.is_true(submitted)
    vim.cmd("wincmd p")
    local win = api.nvim_get_current_win()
    draft.finish(buf)
    assert.is_true(api.nvim_win_is_valid(win))
    assert.is_false(api.nvim_buf_is_valid(buf))
    require("yggdrasil.campaign.store").drain()
    vim.env.XDG_STATE_HOME = state
  end)
end)
