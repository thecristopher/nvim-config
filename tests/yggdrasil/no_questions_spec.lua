local function swap(name, value)
  local before = package.loaded[name]
  package.loaded[name] = value
  return function()
    package.loaded[name] = before
  end
end

describe("the questions before opening things", function()
  local restore, asked, select

  before_each(function()
    restore, asked, select = {}, 0, vim.ui.select
    vim.ui.select = function()
      asked = asked + 1
    end
  end)

  after_each(function()
    vim.ui.select = select
    for _, undo in ipairs(restore) do
      undo()
    end
    pcall(vim.api.nvim_del_user_command, "ClaudeCode")
  end)

  it("starts the Claude Inde chooses, and never one before she does", function()
    local ran
    vim.api.nvim_create_user_command("ClaudeCode", function(opts)
      ran = opts.args
    end, { nargs = "*" })
    table.insert(
      restore,
      swap("claudecode.terminal", { get_active_terminal_bufnr = function() end })
    )
    require("yggdrasil.summon.ritual").toggle()
    assert.equal(1, asked)
    assert.is_nil(ran)
  end)

  describe("a commit from a quest", function()
    local prepared

    -- the selection Inde has in the repository, given to the commit without touching git
    local function commit_with(plan)
      local selection, prepare = function() end, function() end
      prepared = false
      table.insert(
        restore,
        swap("yggdrasil.commit.index", {
          selection = selection,
          prepare = prepare,
          request = function(fn, _, done)
            if fn == selection then
              return done(plan)
            end
            prepared = true
          end,
        })
      )
      table.insert(restore, swap("yggdrasil.commit", nil))
      require("yggdrasil.commit").open({ direct = true })
    end

    it("drafts every related change", function()
      commit_with({ root = "/vows", branch = "vows", paths = { "love.lua" }, skipped = {} })
      assert.equal(0, asked)
      assert.is_true(prepared)
    end)

    it("still asks when Inde staged only some of it", function()
      commit_with({
        root = "/vows",
        branch = "vows",
        paths = { "love.lua" },
        skipped = {},
        staged = true,
      })
      assert.equal(1, asked)
      assert.is_false(prepared)
    end)
  end)
end)
