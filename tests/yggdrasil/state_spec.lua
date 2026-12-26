local state = require("yggdrasil.state")

describe("a state file", function()
  local dir, path, notify, told
  before_each(function()
    dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    path, notify, told = dir .. "/letters.json", vim.notify, 0
    vim.notify = function()
      told = told + 1
    end
  end)
  after_each(function()
    vim.notify = notify
    vim.uv.fs_chmod(path, 420)
    vim.fn.delete(dir, "rf")
  end)

  local function add_letter()
    local saved
    state.update(path, function(data)
      data.letters = (data.letters or 0) + 1
      return data
    end, function(ok)
      saved = ok
    end)
    vim.wait(20, function()
      return false
    end)
    return saved
  end

  local function broken_copies()
    return vim.fn.glob(path .. ".corrupt-*", false, true)
  end

  it("starts over when it is broken and keeps the old one aside", function()
    vim.fn.writefile({ '{"letters": 3' }, path)
    assert.is_true(add_letter())
    assert.equal(1, vim.json.decode(vim.fn.readfile(path)[1]).letters)
    assert.same({ '{"letters": 3' }, vim.fn.readfile(broken_copies()[1]))
  end)

  it("tells Claire once", function()
    vim.fn.writefile({ "love" }, path)
    add_letter()
    add_letter()
    assert.equal(1, told)
  end)

  it("starts over when it is empty", function()
    vim.fn.writefile({}, path)
    assert.is_true(add_letter())
    assert.equal(1, #broken_copies())
  end)

  it("never touches a file that could not be read", function()
    vim.fn.writefile({ '{"letters": 3}' }, path)
    vim.uv.fs_chmod(path, 0)
    if io.open(path) then
      -- root reads anything, so there is nothing to see
      return
    end
    assert.is_false(add_letter())
    vim.uv.fs_chmod(path, 420)
    assert.same({ '{"letters": 3}' }, vim.fn.readfile(path))
    assert.equal(0, #broken_copies())
  end)
end)
