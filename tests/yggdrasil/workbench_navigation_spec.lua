local index = require("yggdrasil.tree.index")
local context = require("yggdrasil.workbench.context")
describe("tree activity index", function()
  it("updates ancestors once per file and clears the final mark", function()
    local data = index.new()
    assert.is_true(index.set(data, "src/ui/a.lua", true))
    assert.is_false(index.set(data, "src/ui/a.lua", true))
    index.set(data, "src/api/b.lua", true)
    assert.same({ src = 2, ["src/ui"] = 1, ["src/api"] = 1 }, data.dirs)
    index.set(data, "src/ui/a.lua", false)
    assert.same({ src = 1, ["src/api"] = 1 }, data.dirs)
    index.set(data, "src/api/b.lua", false)
    assert.same({}, data.dirs)
  end)
  it("gives code more room when a second split opens", function()
    assert.equals(20, index.width(60, 1))
    assert.equals(44, index.width(340, 1))
    assert.is_true(index.width(150, 2) < index.width(150, 1))
  end)
end)
describe("quest file hints", function()
  it("rejects traversal, malformed and oversized lists", function()
    assert.same(
      { "src/a b.lua" },
      context.references({
        "src/a b.lua",
        "../x",
        "src/../b",
        "/etc/x",
        "C:/x",
        "a\nb",
        ".git/config",
        false,
      })
    )
    assert.same({}, context.references({ "a", "b", "c", "d", "e", "f", "g", "h", "i" }))
    assert.same({}, context.references({ path = "foo" }))
  end)
  it("deduplicates paths and excludes files outside the repository", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/tests", "p")
    vim.fn.writefile({ "ok" }, dir .. "/tests/a.lua")
    local outside = vim.fn.tempname()
    vim.fn.writefile({ "external" }, outside)
    assert(vim.uv.fs_symlink(outside, dir .. "/external"))
    local rows = context.collect(
      dir,
      { { path = "tests/a.lua", code = " M" } },
      { outside },
      { "external", "tests/a.lua" }
    )
    vim.fn.delete(dir, "rf")
    vim.fn.delete(outside)
    assert.equals(1, #rows)
    assert.equals("Git  M · test  tests/a.lua", rows[1].label)
  end)
end)

local workbench = require("yggdrasil.workbench")
describe("repository navigation", function()
  local snacks, git
  before_each(function()
    snacks, git = Snacks, package.loaded["yggdrasil.git"]
    package.loaded["yggdrasil.git"] = {
      repo = function()
        return "/haligtree/anniversary"
      end,
    }
  end)
  after_each(function()
    Snacks, package.loaded["yggdrasil.git"] = snacks, git
  end)
  it("opens changes with a diff preview and no restore shortcut", function()
    local options
    Snacks = {
      picker = {
        git_status = function(opts)
          options = opts
        end,
      },
    }
    workbench.status()
    assert.equal("/haligtree/anniversary", options.cwd)
    assert.equal("Changes · anniversary", options.title)
    assert.is_false(options.win.input.keys["<C-r>"])
  end)
  it("opens searchable commit history in the active repository", function()
    local options
    Snacks = { picker = {
      git_log = function(opts)
        options = opts
      end,
    } }
    workbench.history()
    assert.equal("/haligtree/anniversary", options.cwd)
    assert.equal("History · anniversary", options.title)
  end)
end)
