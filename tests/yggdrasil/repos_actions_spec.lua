local actions = require("yggdrasil.repos.actions")

local LEYNDELL = "/Users/godrick/Documents/GitHub/leyndell"
local STORMVEIL = "/Users/godrick/Documents/GitHub/stormveil"
local RAYA_LUCARIA = "/Users/godrick/Documents/GitHub/raya-lucaria"

describe("parse_scan_output", function()
  it("turns .git folders into repo roots", function()
    local stdout = LEYNDELL .. "/.git/\n" .. STORMVEIL .. "/.git/\n"
    assert.same({ LEYNDELL, STORMVEIL }, actions.parse_scan_output(stdout))
  end)

  it("accepts .git files from worktrees", function()
    assert.same({ RAYA_LUCARIA }, actions.parse_scan_output(RAYA_LUCARIA .. "/.git\n"))
  end)

  it("skips lines that are not .git entries", function()
    assert.same({}, actions.parse_scan_output("/Users/godrick/notes.txt\n"))
  end)

  it("drops duplicates", function()
    local stdout = LEYNDELL .. "/.git/\n" .. LEYNDELL .. "/.git\n"
    assert.same({ LEYNDELL }, actions.parse_scan_output(stdout))
  end)

  it("returns nothing for empty output", function()
    assert.same({}, actions.parse_scan_output(nil))
  end)
end)

describe("display_path", function()
  it("shortens the home folder to a tilde", function()
    assert.equal("~/Documents/GitHub/leyndell", actions.display_path(LEYNDELL, "/Users/godrick"))
  end)

  it("treats dots in the home path literally", function()
    local path = "/Users/leonXkennedy/raccoon"
    assert.equal(path, actions.display_path(path, "/Users/leon.kennedy"))
  end)

  it("leaves paths outside home alone", function()
    assert.equal("/opt/umbrella", actions.display_path("/opt/umbrella", "/Users/wesker"))
  end)
end)

describe("branch_from_head", function()
  it("reads the branch name from a symbolic ref", function()
    assert.equal("main", actions.branch_from_head("ref: refs/heads/main\n"))
  end)

  it("keeps slashes in branch names", function()
    assert.equal(
      "feature/elden-hub",
      actions.branch_from_head("ref: refs/heads/feature/elden-hub\n")
    )
  end)

  it("shortens a detached sha to seven characters", function()
    assert.equal("c266bff", actions.branch_from_head("c266bff0123456789abcdef\n"))
  end)

  it("returns nil for empty contents", function()
    assert.is_nil(actions.branch_from_head(""))
  end)
end)

describe("gitdir_from_file", function()
  it("reads an absolute gitdir from a worktree file", function()
    local contents = "gitdir: /Users/ada/umbrella/.git/worktrees/hive\n"
    assert.equal(
      "/Users/ada/umbrella/.git/worktrees/hive",
      actions.gitdir_from_file(contents, "/Users/ada/hive")
    )
  end)

  it("resolves a relative gitdir against the repo", function()
    local contents = "gitdir: ../.git/modules/lab"
    assert.equal(
      "/Users/ada/umbrella/lab/../.git/modules/lab",
      actions.gitdir_from_file(contents, "/Users/ada/umbrella/lab")
    )
  end)

  it("returns nil for anything else", function()
    assert.is_nil(actions.gitdir_from_file("not a pointer", "/Users/ada/hive"))
  end)
end)

describe("rank", function()
  it("puts tracked repos first in visit order", function()
    local ranked = actions.rank({ STORMVEIL, LEYNDELL }, { LEYNDELL, RAYA_LUCARIA, STORMVEIL }, {})
    assert.same({ STORMVEIL, LEYNDELL, RAYA_LUCARIA }, ranked)
  end)

  it("sorts scanned repos by most recent activity", function()
    local activity = { [LEYNDELL] = 10, [STORMVEIL] = 30, [RAYA_LUCARIA] = 20 }
    local ranked = actions.rank({}, { LEYNDELL, STORMVEIL, RAYA_LUCARIA }, activity)
    assert.same({ STORMVEIL, RAYA_LUCARIA, LEYNDELL }, ranked)
  end)

  it("respects the limit", function()
    assert.same({ LEYNDELL }, actions.rank({ LEYNDELL }, { STORMVEIL }, {}, 1))
  end)
end)

describe("remember", function()
  it("moves a revisited repo to the front", function()
    assert.same({ LEYNDELL, STORMVEIL }, actions.remember({ STORMVEIL, LEYNDELL }, LEYNDELL))
  end)

  it("caps the list size", function()
    assert.same(
      { RAYA_LUCARIA, STORMVEIL },
      actions.remember({ STORMVEIL, LEYNDELL }, RAYA_LUCARIA, 2)
    )
  end)
end)

describe("returning", function()
  it("continues in Leyndell, where Malenia and Inde left off", function()
    assert.is_true(actions.returning({ STORMVEIL, LEYNDELL }, LEYNDELL))
  end)

  it("starts anew in Raya Lucaria, a place Claire never visited", function()
    assert.is_false(actions.returning({ STORMVEIL }, RAYA_LUCARIA))
  end)

  it("stays quiet outside of a repo", function()
    assert.is_false(actions.returning({ STORMVEIL }, nil))
  end)
end)

describe("is_ignored", function()
  it("ignores files inside node_modules", function()
    assert.is_true(actions.is_ignored(STORMVEIL .. "/node_modules/react/index.js", {}))
  end)

  it("ignores files under a listed folder", function()
    local plugins = "/Users/melina/.local/share/nvim"
    assert.is_true(actions.is_ignored(plugins .. "/lazy/snacks.nvim/init.lua", { plugins }))
  end)

  it("keeps regular project files", function()
    assert.is_false(
      actions.is_ignored(STORMVEIL .. "/src/gate.ts", { "/Users/melina/.local/share/nvim" })
    )
  end)
end)

describe("should_change_root", function()
  it("hops to a repo opened from somewhere else", function()
    assert.is_true(actions.should_change_root(STORMVEIL .. "/gate.ts", LEYNDELL, STORMVEIL))
  end)

  it("stays put when the file is under the current folder", function()
    local github = "/Users/godrick/Documents/GitHub"
    assert.is_false(actions.should_change_root(STORMVEIL .. "/gate.ts", github, STORMVEIL))
  end)

  it("stays put when already at the root", function()
    assert.is_false(actions.should_change_root(STORMVEIL .. "/gate.ts", STORMVEIL, STORMVEIL))
  end)

  it("stays put when the file has no repo", function()
    assert.is_false(actions.should_change_root("/tmp/scratch.md", LEYNDELL, nil))
  end)

  it("does not confuse sibling folders sharing a prefix", function()
    assert.is_true(actions.should_change_root("/repo-two/a.lua", "/repo", "/repo-two"))
  end)
end)

describe("browse_root", function()
  local roots = { "/Users/ada/Documents/GitHub", "/Users/ada/work" }

  it("starts in the dev folder Ada is already standing in", function()
    assert.equals(
      "/Users/ada/work",
      actions.browse_root(roots, "/Users/ada/work/umbrella", "/Users/ada")
    )
  end)

  it("falls back to the first dev folder when cwd is elsewhere", function()
    assert.equals(
      "/Users/ada/Documents/GitHub",
      actions.browse_root(roots, "/Users/ada", "/Users/ada")
    )
  end)

  it("starts at home when there are no dev folders at all", function()
    assert.equals("/Users/ada", actions.browse_root({}, "/tmp/raccoon", "/Users/ada"))
  end)
end)

describe("subfolders", function()
  it("lists Claire's folders by name, ignoring case", function()
    local entries = {
      { name = "terrasave", type = "directory" },
      { name = "Raccoon", type = "directory" },
      { name = "love-notes.md", type = "file" },
    }
    assert.same({ "Raccoon", "terrasave" }, actions.subfolders(entries))
  end)

  it("keeps hidden folders out of Malenia's way", function()
    local entries = { { name = ".git", type = "directory" }, { name = "haligtree", type = "link" } }
    assert.same({ "haligtree" }, actions.subfolders(entries))
  end)
end)

describe("after_travel", function()
  it("opens the picker Inde asked for, even on a return visit", function()
    assert.equal("grep", actions.after_travel(false, "grep"))
  end)

  it("opens the files picker on a first visit", function()
    assert.equal("files", actions.after_travel(true, nil))
  end)

  it("lets the session speak on a return visit", function()
    assert.is_nil(actions.after_travel(false, nil))
  end)
end)

describe("pick_root", function()
  local real =
    { ["/realms/haligtree"] = true, ["/realms"] = false, ["/realms/haligtree/rot"] = false }
  local function is_repo(dir)
    return real[dir] == true
  end

  it("finds Malenia's repo from its own .git", function()
    assert.equal("/realms/haligtree", actions.pick_root({ "/realms/haligtree/.git" }, is_repo))
  end)

  it("skips a bare .git that tools left in the parent folder", function()
    assert.is_nil(actions.pick_root({ "/realms/.git" }, is_repo))
  end)

  it("walks past a stray marker to the real repo above it", function()
    local markers = { "/realms/haligtree/rot/.git", "/realms/haligtree/.git" }
    assert.equal("/realms/haligtree", actions.pick_root(markers, is_repo))
  end)

  it("finds nothing outside of any repo", function()
    assert.is_nil(actions.pick_root({}, is_repo))
  end)
end)

describe("buffers_to_close", function()
  local function buffer(id, extra)
    return vim.tbl_extend("force", {
      id = id,
      name = "/haligtree/love_letter.lua",
      listed = true,
      modified = false,
      buftype = "",
    }, extra or {})
  end

  it("clears the files Malenia left saved", function()
    assert.same({ 1 }, actions.buffers_to_close({ buffer(1) }))
  end)

  it("never closes a love letter Inde has not saved yet", function()
    assert.same({}, actions.buffers_to_close({ buffer(2, { modified = true }) }))
  end)

  it("leaves terminals and other special buffers alone", function()
    assert.same({}, actions.buffers_to_close({ buffer(3, { buftype = "terminal" }) }))
  end)

  it("skips unlisted and unnamed buffers", function()
    assert.same(
      {},
      actions.buffers_to_close({ buffer(4, { listed = false }), buffer(5, { name = "" }) })
    )
  end)
end)

describe("worth_saving", function()
  it("keeps a session when Claire has a file open", function()
    assert.is_true(
      actions.worth_saving({ { name = "/terrasave/plan.md", listed = true, buftype = "" } })
    )
  end)

  it("skips a project with only the dashboard and terminals", function()
    assert.is_false(actions.worth_saving({
      { name = "", listed = true, buftype = "nofile" },
      { name = "term://zsh", listed = true, buftype = "terminal" },
    }))
  end)
end)

describe("a session script", function()
  local function script(first, second, current)
    return {
      "badd +1 claire.lua",
      "tabnew +setlocal\\ bufhidden=wipe",
      "tabrewind",
      first,
      "tabnext",
      second,
      "tabnext " .. current,
      "nohlsearch",
    }
  end

  it("keeps the tab Inde was in", function()
    assert.same(
      { "badd +1 claire.lua", "edit inde.lua", "nohlsearch" },
      actions.one_tab(script("edit claire.lua", "edit inde.lua", 2))
    )
  end)

  it("keeps the tab with Claire's file when the last one was a tool's", function()
    assert.same(
      { "badd +1 claire.lua", "edit claire.lua", "nohlsearch" },
      actions.one_tab(script("edit claire.lua", "wincmd t", 2))
    )
  end)

  it("leaves Malenia's single tab as it was", function()
    local lines = { "edit malenia.lua", "tabnext 1", "nohlsearch" }
    assert.same(lines, actions.one_tab(lines))
  end)

  it("lands on the file Inde used last, else the last one listed", function()
    local files = { "claire.lua", "inde.lua", "malenia.lua" }
    assert.equal(
      "inde.lua",
      actions.landing_file(files, { "wesker.lua", "inde.lua", "claire.lua" })
    )
    assert.equal("malenia.lua", actions.landing_file(files, {}))
    assert.is_nil(actions.landing_file({}, { "wesker.lua" }))
  end)
end)
