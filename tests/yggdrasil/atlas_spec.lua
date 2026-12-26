local atlas = require("yggdrasil.hud.views.atlas")
local glance = require("yggdrasil.voice.editor_avatar")
local function scene(w, h)
  local m = {
    width = w,
    height = h,
    date = "Friday 22 June  ·  19:00",
    area = "Limgrave",
    character = "Aelith",
    face = "happy",
    bond = "turned",
    portrait = true,
    figure = true,
    focus = "items",
    tab = 1,
    tabs = {},
    chest = { title = "Projects", items = {} },
    quest = {},
    offset = {},
    cursor = { items = 1, chest = 1, quest = 1 },
    status = { project = "One", branch = "main", changes = {} },
    words = {},
    message = "Another day",
    stats = "Neovim",
  }
  for i = 1, 8 do
    m.tabs[i] = { title = "Inventory " .. i, icon = "★", items = {} }
  end
  for i = 1, 30 do
    local item = {
      name = "item " .. i .. " " .. ("漢"):rep(30),
      key = tostring(i),
      desc = ("試験"):rep(80),
    }
    table.insert(m.tabs[1].items, item)
    table.insert(m.chest.items, item)
    table.insert(m.quest, item)
  end
  m.selected = m.quest[1]
  return m
end
describe("Atlas dashboard", function()
  it("keeps all six filters clickable at every Atlas size", function()
    local filters = require("yggdrasil.hud.actions.filters")
    for _, width in ipairs({ 76, 100, 148, 174 }) do
      for _, height in ipairs({ 22, 24, 30, 44, 54 }) do
        local m = scene(width, height)
        filters.apply(m.tabs[1])
        local result = atlas.render(m)
        local hits = 0
        for _, hit in ipairs(result.hits) do
          if hit.filter then
            hits = hits + 1
            assert.is_true(hit.col + hit.width <= width)
          end
        end
        assert.equal(6, hits)
        assert.is_true(#result.lines < height)
        for _, row in ipairs(result.lines) do
          assert.is_true(vim.api.nvim_strwidth(row) <= width, row)
        end
      end
    end
  end)

  it("bounds all rows, cursors and artwork from compact to wide", function()
    for _, w in ipairs({ 76, 80, 99, 100, 112, 134, 174 }) do
      for _, h in ipairs({ 22, 24, 27, 28, 30, 34, 43, 54 }) do
        local model = scene(w, h)
        local result = atlas.render(model)
        assert.is_true(#result.lines < h)
        for _, row in ipairs(result.lines) do
          assert.is_true(vim.api.nvim_strwidth(row) <= w, row)
        end
        assert.is_truthy(result.lines[result.cursor.row]:find("item 1"))
        for _, anchor in pairs(result.anchors) do
          assert.is_true(
            anchor.row >= 0
              and anchor.col >= 0
              and anchor.row + anchor.height <= h
              and anchor.col + anchor.width <= w
          )
        end
        assert.is_nil(result.anchors.portrait)
        assert.is_truthy(result.anchors.face)
        assert.equal(result.anchors.face.width, result.anchors.face.height * 2)
      end
    end
  end)
  it("renders the franchise heading on short windows at every width", function()
    for _, w in ipairs({ 76, 100, 174 }) do
      local m = scene(w, 32)
      local result = atlas.render(m)
      assert.is_truthy(table.concat(result.lines):find("█   █", 1, true))
      for _, row in ipairs(result.lines) do
        assert.is_true(vim.api.nvim_strwidth(row) <= w)
      end
    end
  end)
  it("names the world once and never repeats what the sheet already counts", function()
    local m = scene(150, 46)
    m.status = { project = "One", branch = "love-notes", changes = { "a", "b" } }
    local text = table.concat(atlas.render(m).lines, "\n")
    assert.is_nil(text:find("Limgrave", 1, true))
    assert.is_nil(text:find("2 changed", 1, true))
    assert.is_nil(text:find(m.date, 1, true))
    assert.is_nil(text:find("INVENTORY 1", 1, true))
    assert.is_truthy(text:find("love-notes", 1, true))
  end)
  it("writes a long world's name whole when its letters leave no room", function()
    local m = scene(76, 32)
    m.area = "Shadowfell"
    assert.is_truthy(table.concat(atlas.render(m).lines, "\n"):find("SHADOWFELL", 1, true))
  end)
  it("names all three tabs at Claire's 80 columns", function()
    local m = scene(80, 40)
    m.tabs = {}
    for i, title in ipairs({ "Site of Grace", "Contracts", "Remembrances" }) do
      m.tabs[i] = { title = title, icon = "◆", items = {} }
    end
    for open = 1, 3 do
      m.tab = open
      local text = table.concat(atlas.render(m).lines, "\n")
      for _, tab in ipairs(m.tabs) do
        assert.is_truthy(text:find(tab.title, 1, true), tab.title .. " with tab " .. open)
      end
    end
  end)
  it("gives Malenia's long project name the room it needs at 120 columns", function()
    local m = scene(120, 40)
    m.tabs[1].items = { { name = "Reviews", count = 3 } }
    m.chest.items = { { name = "haligtree-love-letters", count = 1, key = "1" } }
    local text = table.concat(atlas.render(m).lines, "\n")
    assert.is_truthy(text:find("haligtree-love-letters", 1, true))
  end)
  it("leaves out a count of nothing", function()
    local m = scene(150, 46)
    m.tabs[1].items = { { name = "Spirit Summons", count = 0 }, { name = "Reviews", count = 3 } }
    local text = table.concat(atlas.render(m).lines, "\n")
    assert.is_nil(text:match("Spirit Summons%s+0"))
    assert.is_truthy(text:match("Reviews%s+3"))
  end)
  it("keeps a single avatar stable when a reaction changes length", function()
    local m = scene(128, 42)
    local first = atlas.render(m)
    m.reaction = ("Another day "):rep(30)
    m.face = "proud"
    m.stats = "unused stats"
    local next_frame = atlas.render(m)
    assert.same(first.anchors, next_frame.anchors)
    assert.is_nil(table.concat(next_frame.lines):find(m.stats))
    m.face = nil
    m.reaction = "Dinner is on me, Inde"
    local alone = atlas.render(m)
    assert.same({ "tree" }, vim.tbl_keys(alone.anchors))
    assert.is_truthy(table.concat(alone.lines):find(m.reaction, 1, true))
  end)
  it("lights the center before the wings and restores all letters", function()
    local light = require("yggdrasil.hud.actions.ambient").marquee
    assert.is_true(light(0.4, 0) > light(0.4, 4))
    for d = 0, 4 do
      assert.equal(0, light(0, d))
      assert.equal(1, light(1, d))
    end
  end)
  it("paginates each pane independently and shows the inventory menu", function()
    local m = scene(115, 32)
    for _, focus in ipairs({ "items", "chest", "quest" }) do
      m.focus = focus
      m.cursor[focus] = 30
      local result = atlas.render(m)
      assert.is_truthy(result.lines[result.cursor.row]:find("item 30"))
      assert.is_true(result.grids[focus].offset > 0)
    end
    m.menu = { index = 1, entries = { { label = "EQUIP", enabled = true } } }
    m.chest = nil
    assert.is_truthy(table.concat(atlas.render(m).lines):find("EQUIP"))
  end)
  it("retains an anchor for empty lists and gives a missing picture's place to the tree", function()
    local m = scene(132, 43)
    m.tabs[1].items = {}
    m.chest.items = {}
    m.quest = {}
    m.selected = nil
    m.face = nil
    m.portrait = false
    local result = atlas.render(m)
    assert.same({ "tree" }, vim.tbl_keys(result.anchors))
    assert.is_truthy(result.lines[result.cursor.row]:find("─ 0", 1, true))
  end)
end)
describe("editor glances", function()
  it("skips small or crowded windows and chooses the free corner", function()
    local function clear()
      return true
    end
    assert.is_nil(glance.room(80, 28, clear))
    assert.is_nil(glance.room(110, 32, function()
      return false
    end))
    assert.equal(23, glance.room(110, 32, clear).row)
    assert.equal(
      1,
      glance.room(110, 32, function(y)
        return y < 20
      end).row
    )
  end)
end)
