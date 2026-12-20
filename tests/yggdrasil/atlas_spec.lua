local atlas = require("yggdrasil.hud.views.atlas")
local glance = require("yggdrasil.voice.editor_avatar")
local function scene(w, h)
  local m = {
    width = w,
    height = h,
    date = "Friday 22 June  ·  19:00",
    area = "Limgrave",
    character = "Triss",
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
  it("renders the operational heading at narrow and wide Atlas sizes", function()
    for _, w in ipairs({ 76, 100, 174 }) do
      local m = scene(w, 32)
      m.command_center = true
      local result = atlas.render(m)
      assert.is_truthy(table.concat(result.lines):find("COMMAND CENTER", 1, true))
      for _, row in ipairs(result.lines) do
        assert.is_true(vim.api.nvim_strwidth(row) <= w)
      end
    end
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
    assert.same({}, atlas.render(m).anchors)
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
  it("retains an anchor for empty lists and replaces missing pictures with text", function()
    local m = scene(132, 43)
    m.tabs[1].items = {}
    m.chest.items = {}
    m.quest = {}
    m.selected = nil
    m.face = nil
    m.portrait = false
    local result = atlas.render(m)
    assert.same({}, result.anchors)
    assert.is_truthy(result.lines[result.cursor.row]:find("INVENTORY"))
    assert.is_truthy(table.concat(result.lines):find("▂▃"))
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
