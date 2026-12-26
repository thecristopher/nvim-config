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

describe("notices on a small window", function()
  it("calls Claire's split terminal small and her full screen not", function()
    assert.is_true(notices.small(63, 24))
    assert.is_true(notices.small(140, 20))
    assert.is_false(notices.small(136, 40))
  end)

  it("moves to the bottom only when it would cover the line under Inde's cursor", function()
    local small = { columns = 63, lines = 24, cursor = 3 }
    assert.is_false(notices.on_top(small, 4))
    assert.is_true(notices.on_top(vim.tbl_extend("force", small, { cursor = 15 }), 4))
    assert.is_true(notices.on_top({ columns = 136, lines = 40, cursor = 3 }, 4))
  end)

  it("never lets a long wait hold back Malenia's short notes", function()
    local wait, first, second = { timeout = 0 }, { timeout = 3000 }, { timeout = 3000 }
    assert.same({ first, second, wait }, notices.passing_first({ wait, first, second }))
  end)

  it("shows fewer lines of any notice and says where the rest is", function()
    local lines = vim.split(("Claire\n"):rep(9) .. "Inde", "\n")
    local shown = notices.brief(lines, "info", "<leader>uN", notices.SMALL_LINES)
    assert.equal(notices.SMALL_LINES, #shown)
    assert.equal("7 more lines  <leader>uN", shown[#shown])
  end)
end)

describe("the notifier of a small window", function()
  local chrome = require("yggdrasil.chrome.notify")
  local columns

  before_each(function()
    columns = vim.o.columns
    vim.o.columns = 60
  end)

  after_each(function()
    vim.o.columns = columns
  end)

  it("keeps one popup and makes the others wait their turn", function()
    local hidden = 0
    local function popup(id, timeout)
      return {
        id = id,
        timeout = timeout,
        shown = 1,
        layout = { top = 2 },
        win = {
          hide = function()
            hidden = hidden + 1
          end,
        },
      }
    end
    local queue = { popup("logins", 0), popup("claire", 3000), popup("inde", 3000) }
    local notifier = {
      opts = {},
      queue = queue,
      sort = function(_, given)
        return given or queue
      end,
    }
    local buf = vim.api.nvim_create_buf(false, true)
    chrome.style(
      buf,
      { id = "logins", timeout = 0, msg = "Logging in", level = "info", added = 1 },
      { opts = {}, hl = { title = "Title" }, notifier = notifier }
    )
    local sorted = notifier:sort()
    assert.equal(1, #sorted)
    assert.equal("claire", sorted[1].id)
    assert.equal(2, hidden)
    assert.is_nil(queue[1].shown)
    assert.equal(3, #notifier:sort(queue))
    assert.is_true(chrome.busy())
    vim.api.nvim_buf_delete(buf, { force = true })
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

describe("what waits across projects", function()
  it("names only the kinds that have something", function()
    assert.equal("2 active  ·  1 blocked", overview.summary(2, 1))
    assert.equal("1 blocked", overview.summary(0, 1))
  end)

  it("stays quiet when Claire has no ticket open", function()
    assert.equal("", overview.summary(0, 0))
  end)
end)
