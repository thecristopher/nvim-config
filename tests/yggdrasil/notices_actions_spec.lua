-- selene: allow(global_usage)
local globals = _G
local notices = require("yggdrasil.chrome.actions.notices")
local overview = require("yggdrasil.campaign.overview")

describe("notices", function()
  it("counts a note Inde sends twice instead of stacking it", function()
    local seen = {}
    local first, one = notices.gather(seen, "Dinner is on me", 0, 3000)
    local second, two = notices.gather(seen, "Dinner is on me", 1000, 3000)
    assert.equal(first, second)
    assert.same({ 1, 2 }, { one, two })
  end)

  it("starts over once Claire's note left the screen", function()
    local seen = {}
    local first = notices.gather(seen, "Love, Claire", 0, 3000)
    local later, count = notices.gather(seen, "Love, Claire", 3000, 3000)
    assert.are_not.equal(first, later)
    assert.equal(1, count)
  end)

  it("keeps different notes apart", function()
    local seen = {}
    local claire = notices.gather(seen, "Love, Claire", 0, 3000)
    assert.are_not.equal(claire, (notices.gather(seen, "Love, Malenia", 0, 3000)))
  end)

  it("cuts an error at its stack and says where the rest is", function()
    local lines = { "Malenia's letter failed", "stack traceback:", "\ta", "\tb" }
    assert.same(
      { "Malenia's letter failed", "3 more lines  <leader>uN" },
      notices.brief(lines, "error", "<leader>uN")
    )
  end)

  it("bounds an endless warning and leaves a long message whole", function()
    local lines = vim.split(("Claire\n"):rep(20), "\n")
    assert.equal(notices.LINES, #notices.brief(lines, "warn", "<leader>uN"))
    assert.same(lines, notices.brief(lines, "info", "<leader>uN"))
  end)

  it("burns the line down from whole to nothing", function()
    assert.same({ ("━"):rep(notices.FUSE), "" }, { notices.fuse(0) })
    assert.same({ "", ("─"):rep(notices.FUSE) }, { notices.fuse(1) })
  end)
end)

describe("notifications on screen", function()
  local chrome = require("yggdrasil.chrome.notify")
  local snacks

  before_each(function()
    snacks = rawget(globals, "Snacks")
  end)

  after_each(function()
    rawset(globals, "Snacks", snacks)
  end)

  it("sends a repeat under the same id and respects one the caller chose", function()
    local sent = {}
    rawset(globals, "Snacks", {
      notifier = {
        notify = function(_, _, opts)
          sent[#sent + 1] = opts
        end,
      },
    })
    chrome.send("Playlist ready", vim.log.levels.INFO, { title = "Inde" })
    chrome.send("Playlist ready", vim.log.levels.INFO, { title = "Inde" })
    chrome.send("Playlist ready", vim.log.levels.INFO, { id = "playlist" })
    assert.equal(sent[1].id, sent[2].id)
    assert.equal(2, sent[2].times)
    assert.equal("playlist", sent[3].id)
  end)
end)

describe("the character's condition", function()
  it("says a word only when Claire's buffer needs one", function()
    local condition = require("yggdrasil.chrome.condition")
    local skin = require("yggdrasil.skin")
    local original = skin.presentation
    local surface = { motif = "seal", mark = "*", states = { fine = "VIGIL", changed = "UNREST" } }
    rawset(skin, "presentation", function()
      return { surface = surface }
    end)
    local columns, buf = vim.o.columns, vim.api.nvim_create_buf(true, false)
    vim.o.columns = 160
    vim.api.nvim_set_current_buf(buf)
    local calm = condition.statusline()
    vim.bo[buf].modified = true
    local edited = condition.statusline()
    vim.o.columns = columns
    rawset(skin, "presentation", original)
    vim.api.nvim_buf_delete(buf, { force = true })
    assert.is_nil(calm:find("VIGIL", 1, true))
    assert.is_truthy(edited:find("UNREST", 1, true))
  end)
end)

describe("what waits across projects", function()
  it("names only the kinds that have something", function()
    assert.equal("2 active  ·  1 blocked", overview.summary(2, 1))
    assert.equal("1 blocked", overview.summary(0, 1))
  end)

  it("stays quiet when Claire has no ticket open", function()
    assert.equal("", overview.summary(0, 0))
  end)
end)
