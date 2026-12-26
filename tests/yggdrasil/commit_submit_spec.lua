-- a draft sent for real: a throwaway repo, a real pre-commit hook, and only the scenes left out
describe("sending a commit", function()
  local api = vim.api
  local root, kept, notices, events, answers, group

  local STUBS = {
    "yggdrasil.cinema.sendoff",
    "yggdrasil.cinema.route",
    "yggdrasil.branch_fight",
    "yggdrasil.banner",
    "yggdrasil.voice",
    "yggdrasil.campaign",
    "yggdrasil.git.provider",
    "yggdrasil.progress",
    "yggdrasil.commit",
    "snacks",
  }

  local function git(...)
    local result = vim.system({ "git", "-C", root, ... }, { text = true }):wait()
    assert.equal(0, result.code, result.stderr)
    return result.stdout
  end

  local function write(name, text)
    vim.fn.writefile({ text }, root .. "/" .. name)
  end

  local function stub_modules()
    package.loaded["yggdrasil.cinema.sendoff"] = {
      warm = function() end,
      strike = function(_, opts)
        opts.on_covered()
        opts.on_done(false, false)
      end,
    }
    package.loaded["yggdrasil.cinema.route"] =
      { show = function() end, stop = function() end, compare = function() end }
    package.loaded["yggdrasil.branch_fight"] = { strike = function() end, check = function() end }
    package.loaded["yggdrasil.banner"] = { show = function() end }
    package.loaded["yggdrasil.voice"] = { say = function() end }
    package.loaded["yggdrasil.campaign"] = {
      capture = function() end,
      git_event = function() end,
      draft = function(_, _, done)
        done("", "")
      end,
    }
    package.loaded["yggdrasil.git.provider"] = {
      choose = function(_, _, done)
        done(true)
      end,
      run = function(_, _, done)
        table.insert(answers, done)
      end,
    }
    package.loaded["yggdrasil.progress"] = {
      start = function()
        local function tell(_, text)
          table.insert(notices, text)
        end
        return {
          stream = require("yggdrasil.progress.actions.stream").new(),
          update = function() end,
          done = tell,
          fail = tell,
        }
      end,
    }
    -- the picker takes the files whose names the test chose
    package.loaded["snacks"] = {
      picker = {
        pick = function(opts)
          local chosen = vim.tbl_filter(function(item)
            return item.text == "vows.txt"
          end, opts.items)
          opts.confirm({
            selected = function()
              return chosen
            end,
            close = function() end,
          })
        end,
      },
    }
  end

  local function wait_for(what, check)
    assert.is_true(vim.wait(8000, check, 5), "never got " .. what)
  end

  local function answer(message)
    wait_for("asked for a draft", function()
      return #answers > 0
    end)
    table.remove(answers, 1)({ code = 0, stdout = message })
  end

  local function draft_buffer(name)
    local found
    wait_for("a draft with " .. name, function()
      for _, buf in ipairs(api.nvim_list_bufs()) do
        local mine = api.nvim_buf_get_name(buf):match("^draft://")
        if mine and vim.tbl_contains(api.nvim_buf_get_lines(buf, 0, -1, false), name) then
          found = buf
        end
      end
      return found ~= nil
    end)
    return found
  end

  local function press(key)
    vim.fn.maparg(key, "n", false, true).callback()
  end

  local function submit()
    local before = #notices
    press("<C-s>")
    wait_for("an answer to the submit", function()
      return #notices > before
    end)
    return notices[#notices]
  end

  before_each(function()
    root, notices, events, answers, kept = vim.fn.tempname(), {}, {}, {}, {}
    vim.fn.mkdir(root)
    root = assert(vim.uv.fs_realpath(root))
    git("init", "-q", "-b", "feature/vows")
    git("config", "user.name", "Claire Redfield")
    git("config", "user.email", "claire.redfield@terrasave.org")
    git("config", "commit.gpgsign", "false")
    git("config", "core.hooksPath", ".git/hooks")
    vim.fn.mkdir(root .. "/.git/hooks", "p")
    local hook = root .. "/.git/hooks/pre-commit"
    vim.fn.writefile({ "#!/bin/sh", "! git grep --cached -q BUG" }, hook)
    vim.fn.setfperm(hook, "rwxr-xr-x")
    for _, name in ipairs(STUBS) do
      kept[name] = package.loaded[name] or false
      package.loaded[name] = nil
    end
    stub_modules()
    kept.repo = require("yggdrasil.git").repo
    rawset(require("yggdrasil.git"), "repo", function()
      return root
    end)
    kept.notify = vim.notify
    vim.notify = function(text)
      table.insert(notices, text)
    end
    group = api.nvim_create_augroup("commit_submit_spec", { clear = true })
    api.nvim_create_autocmd("User", {
      group = group,
      pattern = { "YggdrasilCommitted", "YggdrasilCommitSettled" },
      callback = function(ev)
        table.insert(events, { ev.match, ev.data.root, ev.data.branch })
      end,
    })
  end)

  after_each(function()
    api.nvim_del_augroup_by_id(group)
    vim.notify = kept.notify
    rawset(require("yggdrasil.git"), "repo", kept.repo)
    for _, name in ipairs(STUBS) do
      package.loaded[name] = kept[name] or nil
    end
    vim.cmd("silent! %bwipeout!")
    vim.fn.delete(root, "rf")
  end)

  it("shows Claire's fix after a hook says no, then commits it with her message", function()
    write("vows.txt", "I love you, BUG")
    require("yggdrasil.commit").open({ direct = true })
    answer("Add the vows")
    local buf = draft_buffer("Add the vows")
    api.nvim_buf_set_lines(buf, 0, 1, false, { "Add the vows for Inde" })
    assert.is_truthy(submit():find("git commit failed", 1, true))

    write("vows.txt", "I love you")
    assert.is_truthy(submit():find("nothing was committed", 1, true))
    assert.equal("Add the vows for Inde", api.nvim_buf_get_lines(buf, 0, 1, false)[1])

    submit()
    assert.equal("Add the vows for Inde\n\n", git("log", "--format=%B"))
    assert.equal("I love you\n", git("show", "HEAD:vows.txt"))
    assert.is_false(api.nvim_buf_is_valid(buf))
    assert.same({
      { "YggdrasilCommitted", root, "feature/vows" },
      { "YggdrasilCommitSettled", root, "feature/vows" },
    }, events)
  end)

  it("names a new file the fix needed in the comments of the draft", function()
    write("vows.txt", "I love you, BUG")
    require("yggdrasil.commit").open({ direct = true })
    answer("Add the vows")
    local buf = draft_buffer("#   vows.txt")
    submit()
    write("ring.txt", "silver")
    submit()
    assert.is_true(vim.tbl_contains(api.nvim_buf_get_lines(buf, 0, -1, false), "#   ring.txt"))
  end)

  it("keeps the draft in front until the one with other files is written", function()
    write("vows.txt", "I love you")
    write("ring.txt", "silver")
    require("yggdrasil.commit").open({ direct = true })
    answer("Add the vows and the ring")
    local first = draft_buffer("Add the vows and the ring")
    press("<C-f>")
    wait_for("asked for the next draft", function()
      return #answers > 0
    end)
    assert.is_true(api.nvim_buf_is_valid(first))
    answer("Add the vows alone")
    draft_buffer("Add the vows alone")
    assert.is_false(api.nvim_buf_is_valid(first))
    submit()
    assert.equal("vows.txt\n", git("ls-tree", "--name-only", "HEAD"))
  end)

  it("keeps the draft when the one with other files fails", function()
    write("vows.txt", "I love you")
    write("ring.txt", "silver")
    require("yggdrasil.commit").open({ direct = true })
    answer("Add the vows and the ring")
    local first = draft_buffer("Add the vows and the ring")
    press("<C-f>")
    wait_for("asked for the next draft", function()
      return #answers > 0
    end)
    table.remove(answers, 1)({ code = 1, stdout = "" })
    assert.is_true(api.nvim_buf_is_valid(first))
  end)

  it("commits only the files chosen after a hook said no to all of them", function()
    write("vows.txt", "I love you")
    write("ring.txt", "BUG")
    require("yggdrasil.commit").open({ direct = true })
    answer("Add the vows and the ring")
    draft_buffer("Add the vows and the ring")
    submit()
    press("<C-f>")
    answer("Add the vows alone")
    draft_buffer("Add the vows alone")
    submit()
    assert.equal("vows.txt\n", git("ls-tree", "--name-only", "HEAD"))
  end)

  it("says which files are in conflict", function()
    write("vows.txt", "I love you")
    git("add", ".")
    git("commit", "-q", "-m", "Vows")
    git("switch", "-q", "-c", "inde")
    write("vows.txt", "I adore you")
    git("commit", "-q", "-am", "Inde's vows")
    git("switch", "-q", "feature/vows")
    write("vows.txt", "I miss you")
    git("commit", "-q", "-am", "Claire's vows")
    vim.system({ "git", "-C", root, "merge", "inde" }):wait()
    require("yggdrasil.commit").open()
    wait_for("told why", function()
      return #notices > 0
    end)
    assert.is_truthy(notices[1]:find("In conflict: vows.txt", 1, true))
  end)

  it("says that HEAD is detached", function()
    git("commit", "-q", "--allow-empty", "-m", "Vows")
    git("switch", "-q", "--detach")
    require("yggdrasil.commit").open()
    wait_for("told why", function()
      return #notices > 0
    end)
    assert.is_truthy(notices[1]:find("HEAD is detached", 1, true))
  end)
end)
