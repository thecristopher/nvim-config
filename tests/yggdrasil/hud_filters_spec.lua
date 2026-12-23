local filters = require("yggdrasil.hud.actions.filters")
local actions = require("yggdrasil.queue.actions")

local function ticket()
  local rows = actions.build({
    issues = {
      { key = "HAL-1", summary = "Playlist", status = "To Do", category = "new" },
    },
    mentions = {
      { key = "HAL-1", author = "Claire", ask = "Which song?", at = 1 },
    },
    run = { state = "failed", branch = "feature/HAL-1-playlist", workflow = "Music" },
  }, { now = 1, today = "2026-12-21" })
  local row = rows[1]
  return {
    id = row.id,
    badge = row.group,
    subject = row.label,
    reasons = row.reasons,
    name = row.why[1],
    use = function() end,
  }
end

describe("Atlas filters", function()
  it("wraps from either end of the category bar", function()
    assert.equal("Reviews", filters.cycle(nil, 1))
    assert.equal("Decisions", filters.cycle(nil, -1))
    assert.equal("Reviews", filters.cycle("Decisions", 1))
    assert.equal("Decisions", filters.cycle("Reviews", -1))
  end)

  it("distinguishes zero, unavailable and partial counts outside the picker", function()
    local tab = { items = { ticket() }, missing = { Reviews = true, Mentions = true } }
    filters.apply(tab, "Reviews")
    assert.equal("?", tab.categories[1].badge)
    assert.equal("1+", tab.categories[3].badge)
    assert.equal("0", tab.categories[5].badge)
    assert.equal("Source unavailable", tab.items[1].name)
  end)

  it("uses the selected category for the icon and next action", function()
    local row = ticket()
    row.hint_for = function(name)
      return name .. " action"
    end
    local tab = { items = { row } }
    filters.apply(tab, "Mentions")
    assert.equal("@", tab.items[1].icon)
    assert.equal("Mentions action", tab.items[1].next_step)
  end)

  it("keeps Refined in To do until Campaign checks for a saved analysis", function()
    local issue = { key = "HAL-2", status = "Refined", category = "indeterminate", project = "HAL" }
    local rows = actions.build({ issues = { issue } }, { now = 1, today = "2026-12-21" })
    assert.is_true(rows[1].assigned)
    assert.equal("analyze", rows[1].preferred["To do"].kind)
    local board = actions.unowned({ issue }, {})
    assert.is_nil(board[1].assigned)
  end)

  it("opens the chosen filter with its own action", function()
    local item = ticket()
    local selected
    item.filtered = function(group)
      selected = group
    end
    local tab = { items = { item } }
    filters.apply(tab, "Mentions")
    tab.items[1].use()
    assert.equal("Mentions", selected)
  end)

  it("counts one ticket in each category it belongs to", function()
    local tab = { items = { ticket() } }
    filters.apply(tab, nil, true)
    local counts = {}
    for _, item in ipairs(tab.items) do
      counts[item.name] = item.count
    end
    assert.equal(1, counts["PR / CI"])
    assert.equal(1, counts.Mentions)
    assert.equal(1, counts["To do"])
    assert.equal(0, counts.Reviews)
  end)

  it("shows Claire's question without changing the original action or the ranked row", function()
    local item = ticket()
    local tab = { items = { item, { name = "Music" } } }
    filters.apply(tab, "Mentions")
    assert.equal(1, #tab.items)
    assert.equal("HAL-1  Claire asked: Which song?", tab.items[1].name)
    assert.equal(item.use, tab.items[1].use)
    filters.apply(tab)
    assert.equal(2, #tab.items)
    assert.equal("PR / CI", tab.items[1].badge)
    assert.equal("CI failed on this branch", tab.items[1].name)
  end)

  it("keeps a warning visible even if the source returned no reviews", function()
    local warning = { id = "queue:state" }
    local tab = { items = { warning, ticket() } }
    filters.apply(tab, "Reviews")
    assert.same({ warning }, tab.items)
  end)

  it("offers a way out of an empty filter", function()
    local tab = { items = {} }
    filters.apply(tab, "Reviews")
    assert.equal("No matches", tab.items[1].name)
    filters.apply(tab)
    assert.same({}, tab.items)
  end)
end)
