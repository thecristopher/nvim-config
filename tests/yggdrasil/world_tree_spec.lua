local opening = require("yggdrasil.opening.actions")
local rest = require("yggdrasil.rest.actions")
local atlas = require("yggdrasil.hud.views.atlas")
local tree = require("yggdrasil.opening.tree")

local COLORS = setmetatable({ night = 0x101014, sky = 0x101014, water = 0x101014 }, {
  __index = function()
    return 0xE8B860
  end,
})

local function grown(changes)
  return opening.plant(vim.tbl_extend("force", {
    columns = 60,
    lines = 16,
    seed = 7,
    commits = 30,
    days = 5,
    grown = true,
    water = 0.88,
    name = false,
  }, changes or {}))
end

local function inked(rows)
  local cells = 0
  for _, row in ipairs(rows) do
    for _, cell in ipairs(row) do
      cells = cells + (cell[1] ~= " " and 1 or 0)
    end
  end
  return cells
end

describe("a grown tree", function()
  it("stands whole from its first frame in Claire's HUD", function()
    local first = inked(opening.compose(grown(), 1200, COLORS))
    local later = inked(opening.compose(grown(), 90000, COLORS))
    assert.is_true(first > 100)
    assert.is_true(math.abs(first - later) < first * 0.1)
  end)

  it("leaves the page's own color where it holds nothing", function()
    local rows = opening.compose(grown(), 5000, COLORS)
    assert.same({ " ", 0x101014, 0x101014 }, rows[2][1])
  end)

  it("keeps Inde's afternoon nap within a few thousand colors", function()
    local scene = grown({ columns = 120, lines = 40, name = "REST" })
    local seen = {}
    for at = 1, 20 do
      for _, row in ipairs(opening.compose(scene, at * 97000, COLORS)) do
        for _, cell in ipairs(row) do
          seen[cell[2] * 16777216 + cell[3]] = true
        end
      end
    end
    assert.is_true(vim.tbl_count(seen) < 4000)
  end)
end)

describe("the world of the week", function()
  it("draws the thread of light up to it", function()
    for _, here in ipairs({ 1, 4, 9 }) do
      local planted = grown({ here = here }).tree
      local last = planted.thread[#planted.thread]
      local world = planted.worlds[here]
      assert.same({ world.x, world.y + world.r }, last)
    end
  end)

  it("climbs to the top when Inde's franchise has no route", function()
    local planted = grown().tree
    assert.equal(planted.worlds[1].x, planted.thread[#planted.thread][1])
  end)
end)

describe("a tree that arrives", function()
  it("starts from bare ground and ends as the grown one", function()
    local rising = grown({ grown = false, arriving = true })
    local first = inked(opening.compose(rising, 0, COLORS))
    local last = inked(opening.compose(rising, opening.ARRIVAL.words.to, COLORS))
    local whole = inked(opening.compose(grown(), opening.ARRIVAL.words.to, COLORS))
    assert.is_true(first < last / 2)
    assert.is_true(math.abs(last - whole) < whole * 0.1)
  end)

  it("arrives before Claire finishes reading her tickets", function()
    assert.is_false(opening.arrived(1000))
    assert.is_true(opening.arrived(opening.ARRIVAL.words.to))
    for name, span in pairs(opening.ARRIVAL) do
      assert.is_true(span.to <= opening.ARRIVAL.words.to, name)
    end
  end)

  it("sinks its last line into the night so nothing cuts the water", function()
    local colors = setmetatable({ sky = 0x406080, water = 0x203040 }, { __index = COLORS })
    local rows = opening.compose(grown({ water = 0.6, melt = 4 }), 5000, colors)
    for _, cell in ipairs(rows[#rows]) do
      assert.equal(COLORS.night, cell[3])
    end
  end)

  it("keeps the sealed world dark", function()
    local function light(sealed)
      local colors = setmetatable({ world9 = 0xFFFFFF }, { __index = COLORS })
      local scene = grown({ here = 4, sealed = sealed })
      local world, brightest = scene.tree.worlds[9], 0
      local row = opening.compose(scene, 5000, colors)[math.floor(world.y / 4) + 1]
      for column = math.floor((world.x - world.r) / 2), math.floor((world.x + world.r) / 2) do
        brightest = math.max(brightest, row[column + 1][2] % 256)
      end
      return brightest
    end
    assert.is_true(light({ [9] = true }) < light({}))
  end)
end)

describe("carvable", function()
  it("carves the words the tree says", function()
    assert.is_true(opening.carvable("YGGDRASIL"))
    assert.is_true(opening.carvable("REST"))
  end)

  it("carves the name of every open world", function()
    local lore = require("yggdrasil.franchise.lore.elizabeth")
    for _, region in ipairs(lore.regions) do
      if region.skin.scene then
        assert.is_true(opening.carvable(region.title:upper()), region.title)
      end
    end
  end)

  it("refuses a letter nobody drew, and an empty word", function()
    assert.is_false(opening.carvable("CLAIRE"))
    assert.is_false(opening.carvable(""))
  end)
end)

describe("the rest under the tree", function()
  it("carves the world's own word when it can", function()
    assert.equal("REST", rest.carved_word({ resting = "Rest" }))
    assert.equal("REST", rest.carved_word({ resting = "Love letter" }))
  end)

  it("moves by the fire when Malenia's window is small", function()
    assert.equal("world_tree", rest.style_for("world_tree", 120, 40))
    assert.equal("embers", rest.style_for("world_tree", 60, 40))
    assert.equal("embers", rest.style_for("embers", 60, 10))
  end)

  it("stops swaying in the tabs nobody looks at", function()
    assert.is_true(rest.sways(60000, true))
    assert.is_true(rest.sways(100, false))
    assert.is_false(rest.sways(60000, false))
  end)

  it("says where you are and how to come back", function()
    local words = { back_soon = "The road waits", rise = "press any key" }
    local lines = rest.tree_words(words, "Haligtree", { words_row = 30, lines = 40 })
    assert.equal("Haligtree   ·   The road waits", lines[1].text)
    assert.equal(39, lines[2].row)
  end)
end)

describe("the dark under the rest under the tree", function()
  local resting = require("yggdrasil.rest")
  local motion = require("yggdrasil.motion")
  local columns, lines, enabled = vim.o.columns, vim.o.lines, motion.enabled
  before_each(function()
    vim.o.columns, vim.o.lines = 100, 40
    -- the clock sleeps without a UI, and a headless run has none
    rawset(motion, "enabled", function()
      return true
    end)
  end)
  after_each(function()
    resting.wake({ follow = true })
    motion.enabled = enabled
    vim.o.columns, vim.o.lines = columns, lines
  end)

  local function hides_the_editor()
    local veil = vim.api.nvim_get_hl(0, { name = "YggRestVeil" })
    return veil.bg ~= nil and (veil.blend or 0) == 0
  end

  it("hides Claire's HUD however soon the tree is planted", function()
    resting.rest({ follow = true })
    assert.is_true(vim.wait(rest.FADE_MS * 3, hides_the_editor))
  end)

  it("comes back after a colorscheme clears it", function()
    resting.rest({ follow = true })
    vim.wait(rest.FADE_MS * 3, hides_the_editor)
    vim.api.nvim_set_hl(0, "YggRestVeil", {})
    assert.is_true(vim.wait(2000, hides_the_editor))
  end)
end)

describe("the tree in the HUD", function()
  local function render(width, height, face)
    local model = {
      width = width,
      height = height,
      tabs = { { title = "Home", items = {} }, { title = "Notes", items = {} } },
      tab = 1,
      focus = "items",
      cursor = {},
      offset = {},
      status = {},
      words = {},
      hud = {},
      overview = "2 active",
      face = face,
      character = "Malenia",
    }
    return atlas.render(model)
  end

  it("is a scene as wide as the window over Malenia's portrait", function()
    local drawn = render(150, 50, "neutral")
    local at = drawn.anchors.tree
    assert.same({ 0, 0, 150 }, { at.row, at.col, at.width })
    assert.is_true(at.scene and at.named)
    assert.is_true(at.height >= 20)
    assert.is_true(drawn.anchors.face.row > at.height)
    assert.is_true(#drawn.lines < 50)
  end)

  it("leaves the name to the logo when there is no room to carve it", function()
    local drawn = render(150, 38, "neutral")
    assert.is_true(drawn.anchors.tree.scene)
    assert.is_false(drawn.anchors.tree.named)
    assert.is_truthy(table.concat(drawn.lines):find("█   █", 1, true))
    assert.is_nil(table.concat(render(150, 50, "neutral").lines):find("█   █", 1, true))
  end)

  it("gives its rows back on a short window", function()
    assert.is_nil(render(150, 34, "neutral").anchors.tree)
  end)

  it("takes the companion's place there when she has no portrait", function()
    local drawn = render(150, 34, nil)
    assert.is_true(drawn.anchors.tree.row > 0)
    assert.is_true(drawn.anchors.tree.width < 40)
    assert.is_nil(drawn.anchors.tree.scene)
    assert.is_nil(drawn.anchors.face)
  end)
end)

describe("the tree's colors", function()
  local function groups()
    return #vim.fn.getcompletion("YggTreeSpec", "highlight")
  end

  it("wears the same names when Claire plants another one in the same place", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ (" "):rep(60) }, 16))
    local ns = vim.api.nvim_create_namespace("yggdrasil_tree_spec")
    local planted
    tree.plant(function(done)
      planted = done
    end, { columns = 60, lines = 16, grown = true, name = false, page = true, owner = "Spec" })
    vim.wait(3000, function()
      return planted ~= nil
    end)
    tree.draw(buf, ns, planted, 5000)
    local first = groups()
    assert.is_true(first > 0)
    tree.draw(buf, ns, tree.replant(planted), 5000)
    assert.equal(first, groups())
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("starts over from its first name instead of piling them up through a long opening", function()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ (" "):rep(100) }, 30))
    local ns = vim.api.nvim_create_namespace("yggdrasil_tree_spec")
    local planted
    tree.plant(function(done)
      planted = done
    end, { columns = 100, lines = 30, owner = "Long" })
    vim.wait(3000, function()
      return planted ~= nil
    end)
    for at = 0, opening.TIMES.leave.to, 200 do
      tree.draw(buf, ns, planted, at)
    end
    assert.is_true(#vim.fn.getcompletion("YggTreeLong", "highlight") < 6000)
    vim.api.nvim_buf_delete(buf, { force = true })
  end)
end)
