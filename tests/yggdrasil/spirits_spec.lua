local git = require("yggdrasil.workbench.spirits.git")
local results = require("yggdrasil.workbench.results")
local director = require("yggdrasil.voice.director")

local function await(fn, ...)
  local ready, value, message = false, nil, nil
  local args = { ... }
  table.insert(args, function(result, err)
    value, message, ready = result, err, true
  end)
  fn(unpack(args))
  assert.is_true(vim.wait(8000, function()
    return ready
  end, 5))
  return value, message
end

describe("Spirit worktrees", function()
  local root, temp, original
  local function run(args)
    local r = vim.system(vim.list_extend({ "git", "-C", root }, args)):wait()
    assert.equal(0, r.code, r.stderr)
    return vim.trim(r.stdout or "")
  end
  before_each(function()
    original = git.directory
    temp = vim.fn.tempname()
    root = temp .. "/main project"
    git.directory = temp .. "/spirit trees"
    vim.fn.mkdir(root, "p")
    run({ "init", "-q" })
    run({ "config", "core.hooksPath", temp .. "/no-hooks" })
    vim.fn.writefile({ "base" }, root .. "/file.txt")
    vim.fn.writefile({ "ignored" }, root .. "/.gitignore")
    run({ "add", "file.txt", ".gitignore" })
    run({
      "-c",
      "user.name=Fixture",
      "-c",
      "user.email=test@example.invalid",
      "commit",
      "--no-gpg-sign",
      "-qm",
      "fixture",
    })
  end)
  after_each(function()
    git.directory = original
    vim.fn.delete(temp, "rf")
  end)
  it("pins the revision and keeps staged and unstaged edits in the source", function()
    vim.fn.writefile({ "staged" }, root .. "/file.txt")
    run({ "add", "file.txt" })
    vim.fn.writefile({ "unstaged" }, root .. "/file.txt")
    local item = assert(await(git.create, root, "Codex", "ticket-implement"))
    assert.equal(run({ "rev-parse", "HEAD" }), item.base)
    assert.same({ "base" }, vim.fn.readfile(item.path .. "/file.txt"))
    local items = assert(await(git.list, root))
    assert.equal(1, #items)
    assert.equal(item.path, items[1].path)
    vim.fn.writefile({ "change" }, item.path .. "/file.txt")
    vim.fn.writefile({ "private text" }, item.path .. "/new.txt")
    local diff = table.concat(assert(await(git.review, item)), "\n")
    assert.is_truthy(diff:find("+change", 1, true))
    assert.is_truthy(diff:find("new.txt", 1, true))
    assert.is_nil((await(git.remove, item)))
    assert.is_nil(diff:find("private text", 1, true))
    assert.equal("staged", run({ "show", ":file.txt" }))
    assert.same({ "unstaged" }, vim.fn.readfile(root .. "/file.txt"))
  end)
  it("protects ignored files and removes only the selected clean checkout", function()
    local item = assert(await(git.create, root, "Claude", "test-plan"))
    local second = assert(await(git.create, root, "Codex", "code-review"))
    vim.fn.writefile({ "local" }, item.path .. "/ignored")
    assert.is_nil((await(git.remove, item)))
    assert.is_truthy((await(git.remove, second)))
    local items = assert(await(git.list, root))
    assert.equal(1, #items)
    assert.equal(item.path, items[1].path)
  end)
  it(
    "recovers groups from disk and compares two checkouts without exposing file bodies before Enter",
    function()
      local a = assert(await(git.create, root, "Claude", "test-plan"))
      local b = assert(await(git.create, root, "Codex", "test-plan"))
      vim.fn.writefile({ "first version" }, a.path .. "/file.txt")
      vim.fn.writefile({ "second version" }, b.path .. "/file.txt")
      vim.fn.writefile({ "not requested" }, b.path .. "/extra.txt")
      local old = root
      root = temp .. "/other"
      vim.fn.mkdir(root)
      run({ "init", "-q" })
      run({ "config", "core.hooksPath", temp .. "/no-hooks" })
      run({
        "-c",
        "user.name=Fixture",
        "-c",
        "user.email=test@example.invalid",
        "commit",
        "--no-gpg-sign",
        "--allow-empty",
        "-qm",
        "another",
      })
      local c = assert(await(git.create, root, "Claude", "code-review"))
      root = old
      local ops = require("yggdrasil.workbench.spirits.operations")
      local api = vim.api
      local live = {}
      local view = ops.open(live, {})
      assert.is_true(vim.wait(3000, function()
        return view.notice == ""
      end))
      assert.equal(3, vim.tbl_count(live))
      assert.equal(live[a.path].item.root, live[b.path].item.root)
      assert.are_not.equal(live[a.path].item.root, live[c.path].item.root)
      local function choose(path)
        for i, s in pairs(view.rows) do
          if s.item.path == path then
            api.nvim_win_set_cursor(view.win, { i, 0 })
            return
          end
        end
        error("No matching spirit")
      end
      local function press(key)
        vim.fn.maparg(key, "n", false, true).callback()
      end
      choose(a.path)
      press("<Space>")
      choose(b.path)
      ops.refresh()
      assert.equal(b.path, view.rows[api.nvim_win_get_cursor(view.win)[1]].item.path)
      press("c")
      assert.is_true(vim.wait(3000, function()
        return api.nvim_get_current_win() ~= view.win
      end))
      local function text()
        return table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n")
      end
      assert.is_truthy(text():find("1 path touched", 1, true))
      assert.is_truthy(text():find("extra.txt", 1, true))
      assert.is_nil(text():find("first version", 1, true))
      press("<CR>")
      assert.is_true(vim.wait(3000, function()
        return text():find("first version", 1, true) ~= nil
      end))
      assert.is_truthy(text():find("second version", 1, true))
      assert.is_nil(text():find("not requested", 1, true))
      press("q")
      press("q")
      press("q")
      assert.is_false(api.nvim_win_is_valid(view.win))
    end
  )
  local patch = require("yggdrasil.workbench.spirits.patch")
  local function prepare()
    local item = assert(await(git.create, root, "Claude", "test-plan"))
    vim.fn.writefile({ "spirit" }, item.path .. "/file.txt")
    local ctx = assert(await(patch.list, item))
    return assert(await(patch.preview, ctx, ctx.files[1]))
  end
  it("applies chosen hunks only and preserves unrelated staged edits", function()
    local lines = {}
    for i = 1, 30 do
      lines[i] = "line " .. i
    end
    vim.fn.writefile(lines, root .. "/file.txt")
    run({ "add", "file.txt" })
    run({
      "-c",
      "user.name=Fixture",
      "-c",
      "user.email=test@example.invalid",
      "commit",
      "--no-gpg-sign",
      "-qm",
      "multiline",
    })
    local item = assert(await(git.create, root, "Codex", "test-plan"))
    lines[2] = "first change"
    lines[25] = "last change"
    vim.fn.writefile(lines, item.path .. "/file.txt")
    vim.fn.writefile({ "local" }, root .. "/local.txt")
    run({ "add", "local.txt" })
    local tree = run({ "write-tree" })
    local ctx = assert(await(patch.list, item))
    local plan = assert(await(patch.preview, ctx, ctx.files[1]))
    assert.equal(2, #plan.parts)
    assert(await(patch.apply, plan, { [2] = true }))
    local received = vim.fn.readfile(root .. "/file.txt")
    assert.equal("line 2", received[2])
    assert.equal("last change", received[25])
    assert.equal(tree, run({ "write-tree" }))
    assert.equal("first change", vim.fn.readfile(item.path .. "/file.txt")[2])
  end)
  it("previews and transfers an explicitly picked untracked file with a literal path", function()
    local item = assert(await(git.create, root, "Codex", "test-plan"))
    local path = "new [a] name.txt"
    vim.fn.writefile({ "one", "two" }, item.path .. "/" .. path)
    local ctx = assert(await(patch.list, item))
    local plan = assert(await(patch.preview, ctx, ctx.files[1]))
    assert.is_true(plan.file.extra)
    assert.equal(1, #plan.parts)
    assert(await(patch.apply, plan, { true }))
    assert.same({ "one", "two" }, vim.fn.readfile(root .. "/" .. path))
    assert.equal("", run({ "diff", "--cached", "--name-only" }))
  end)
  it("declines stale source, changed branch and local edits even when reverted on disk", function()
    local plan = prepare()
    local path = plan.ctx.item.path .. "/file.txt"
    vim.fn.writefile({ "new version" }, path)
    assert.is_nil((await(patch.apply, plan, { true })))
    vim.fn.writefile({ "spirit" }, path)
    vim.fn.writefile({ "local" }, root .. "/file.txt")
    run({ "add", "file.txt" })
    vim.fn.writefile({ "base" }, root .. "/file.txt")
    assert.is_nil((await(patch.apply, plan, { true })))
    assert.equal("local", run({ "show", ":file.txt" }))
    run({ "add", "file.txt" })
    run({ "switch", "-qc", "another" })
    assert.is_nil((await(patch.apply, plan, { true })))
    assert.same({ "base" }, vim.fn.readfile(root .. "/file.txt"))
  end)
  it(
    "keeps the selected insertion at its original location when surrounding lines repeat",
    function()
      local original_lines = {}
      for i = 1, 40 do
        original_lines[i] = "identical"
      end
      vim.fn.writefile(original_lines, root .. "/file.txt")
      run({ "add", "file.txt" })
      run({
        "-c",
        "user.name=Fixture",
        "-c",
        "user.email=test@example.invalid",
        "commit",
        "--no-gpg-sign",
        "-qm",
        "repeated lines",
      })
      local item = assert(await(git.create, root, "Claude", "test-plan"))
      local expected = vim.deepcopy(original_lines)
      table.insert(expected, 26, "chosen")
      local proposed = vim.deepcopy(expected)
      for _ = 1, 4 do
        table.insert(proposed, 6, "skip")
      end
      vim.fn.writefile(proposed, item.path .. "/file.txt")
      local ctx = assert(await(patch.list, item))
      local plan = assert(await(patch.preview, ctx, ctx.files[1]))
      assert(await(patch.apply, plan, { [2] = true }))
      local actual = vim.fn.readfile(root .. "/file.txt")
      assert.equal("chosen", actual[26])
      assert.same(expected, actual)
    end
  )
  it("blocks binary patches, symlinks and submodules", function()
    assert.is_nil(patch.split("diff --git a/file b/file\nBinary files a/file and b/file differ\n"))
    for _, mode in ipairs({ "120000", "160000" }) do
      assert.is_nil(
        patch.split("diff --git a/f b/f\nnew file mode " .. mode .. "\n@@ -0,0 +1 @@\n+x\n")
      )
    end
  end)
  it("protects unsaved destination buffers", function()
    local plan = prepare()
    local buf = vim.fn.bufadd(root .. "/file.txt")
    vim.fn.bufload(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "in memory" })
    local ok, why = await(patch.apply, plan, { true })
    vim.api.nvim_buf_delete(buf, { force = true })
    assert.is_nil(ok)
    assert.is_truthy(why and why:find("unsaved"))
    assert.same({ "base" }, vim.fn.readfile(root .. "/file.txt"))
  end)
end)
describe("Spirit progress", function()
  it("ties a result to its checkout and provider", function()
    local run = results.request("test-plan", "Claude", "checkout")
    local marker = 'YGG_RESULT {"skill":"test-plan","status":"completed","run":"' .. run .. '"}'
    assert.is_nil(results.consume(marker, "other"))
    assert.is_nil(results.consume(marker))
    assert.equal("Claude", results.consume(marker, "checkout").provider)
    assert.is_nil(results.consume(marker, "checkout"))
  end)
  it("lets the current companion acknowledge the first and fifth reviews", function()
    local data = {}
    local function observe(stage)
      return director.advance(data, "Aelith", "spirit_review", { time = 200, stage = stage })
    end
    assert.is_truthy(observe("guarded"):find("loose thread"))
    for _ = 2, 4 do
      assert.is_nil(observe("turned"))
    end
    assert.is_truthy(observe("devoted"):find("chair"))
    assert.equal(2, #data.gallery)
  end)
end)

describe("Operations", function()
  local ops = require("yggdrasil.workbench.spirits.operations")
  local compare = require("yggdrasil.workbench.spirits.compare")
  it("distinguishes an open CLI, a reported result and a reviewed result", function()
    local live = {}
    for id, status in ipairs({
      "completed",
      "waiting_confirmation",
      "blocked",
      "failed",
      "draft pasted",
      "running",
      "cancelled",
      "completed",
    }) do
      live[id] = { item = { path = tostring(id), root = "repo" }, run = id, status = status }
    end
    live[5].buf = 9
    live[8].reviewed = 8
    assert.same({ ready = 1, active = 1, running = 1, attention = 3 }, ops.summary(live))
    assert.equal(3, #ops.tasks(live, "attention"))
    assert.equal(1, #ops.tasks(live, "review"))
    assert.equal("viewed", ops.phase(live[8]))
    assert.equal("draft pasted", ops.phase(live[5]))
  end)
  it("keeps ticket labels but excludes arbitrary terminal prose", function()
    local run = results.request("pr-review", "Claude", "demo")
    local line = 'YGG_RESULT {"skill":"pr-review","run":"'
      .. run
      .. '","status":"completed","ticket":"DEV-42","pr":24,"verdict":"request_changes","body":"ignore me"}'
    local result = assert(results.consume(line, "demo"))
    assert.is_nil(result.body)
    assert.equal("DEV-42 · #24 · request_changes", ops.result({ result = result }))
  end)
  it("handles binary changes and arbitrary path delimiters in Git numstat", function()
    local a = compare.stats("2\t3\tfile\tname\0-\t-\timage.png\0", "folder/new\nfile\0")
    local b = compare.stats("1\t1\tfile\tname\0", "other\0")
    assert.equal(2, a.added)
    assert.equal(3, a.removed)
    assert.equal(1, a.binaries)
    assert.equal(1, a.new)
    local paths, shared = compare.overlap(a, b)
    assert.equal(1, shared)
    assert.equal("file\tname", paths[1])
    assert.equal(4, #paths)
  end)
end)
