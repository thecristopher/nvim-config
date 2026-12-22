local actions = require("yggdrasil.cinema.actions.finisher")
local battle = require("yggdrasil.cinema.actions.battle")
local strike = require("yggdrasil.cinema.actions.strike")
local drawing = require("yggdrasil.cinema.actions.figure")
local figures = require("yggdrasil.franchise.lore.elizabeth.figures")
local canvas = require("yggdrasil.opening.actions.canvas")

local COLUMNS, LINES = 90, 28
local TIMES = actions.TIMES

local function note()
  local page = {}
  for row = 1, LINES do
    page[row] = vim.split(("love you, Inde "):rep(6), "")
  end
  return page
end

local TEXT = {
  name = "Margit",
  deed = "GREAT",
  title = "Add Inde's anniversary playlist",
  caption = "PR #14",
}

local function plant(changes)
  return actions.plant(vim.tbl_extend("force", {
    columns = COLUMNS,
    lines = LINES,
    page = note(),
    figure = figures["Margit"],
    move = "fists",
    health = 1,
    scars = {},
    seed = 14,
  }, changes or {}))
end

local function commit(changes)
  return strike.plant(vim.tbl_extend("force", {
    columns = COLUMNS,
    lines = LINES,
    page = note(),
    figure = figures["Margit"],
    move = "fists",
    health = 1,
    left = 0.8,
    scars = {},
    seed = 14,
    diff = { added = { "hug(Claire)" }, removed = { "goodbye" }, power = "hook" },
  }, changes or {}))
end

local COLORS = setmetatable({ night = 0x050805, light = 0xE0B56A, page = 0xE5E8DA }, {
  __index = function()
    return 0xAAAAAA
  end,
})

local function text_of(row)
  return table.concat(vim.tbl_map(function(cell)
    return cell[1]
  end, row))
end

describe("blend", function()
  it("starts and ends on Claire's code and hides it in between", function()
    assert.equal(100, battle.blend(TIMES, 0))
    assert.equal(0, battle.blend(TIMES, TIMES.enter.to))
    assert.equal(0, battle.blend(TIMES, TIMES.leave.from))
    assert.equal(100, battle.blend(TIMES, actions.DURATION))
  end)
end)

describe("health", function()
  local scene = plant()

  it("drops with every blow and never dies before the last one", function()
    local before = 1
    for nth = 1, #scene.blows - 1 do
      local fill = battle.health(scene, scene.blows[nth].at).fill
      assert.is_true(fill < before and fill > 0)
      before = fill
    end
    assert.equal(before, battle.health(scene, TIMES.kick.to - 1).fill)
    assert.equal(0, battle.health(scene, TIMES.kick.to).fill)
  end)

  it("starts from what the branch's fight left", function()
    assert.equal(0.4, battle.health(plant({ health = 0.4 }), 500).fill)
  end)
end)

describe("compose", function()
  it("shows Inde's page untouched before the boss rises", function()
    local rows = actions.compose(plant(), 0, COLORS, TEXT)
    assert.equal(LINES, #rows)
    assert.equal(("love you, Inde "):rep(6), text_of(rows[3]))
  end)

  it("fills every cell at every beat of the fight", function()
    local scene = plant()
    for elapsed = 0, actions.DURATION, 90 do
      local rows = actions.compose(scene, elapsed, COLORS, TEXT)
      assert.equal(LINES, #rows)
      for _, row in ipairs(rows) do
        assert.equal(COLUMNS, #row)
      end
    end
  end)

  it("leaves nothing of the page once the glass fell", function()
    local rows = actions.compose(plant(), TIMES.leave.from, COLORS, TEXT)
    for _, row in ipairs(rows) do
      assert.is_nil(text_of(row):find("love"))
    end
  end)
end)

describe("the words", function()
  local function written(elapsed, words)
    local rows = actions.compose(plant(), elapsed, COLORS, words or TEXT)
    return table.concat(vim.tbl_map(text_of, rows), "\n")
  end

  it("name Inde's PR only after the glass breaks", function()
    assert.is_nil(written(TIMES.kick.to):find(TEXT.title, 1, true))
    assert.is_truthy(written(TIMES.words.to):find(TEXT.title, 1, true))
  end)

  it("cut a love letter longer than Malenia's screen", function()
    local long = vim.tbl_extend("force", TEXT, { title = ("love "):rep(60) })
    assert.is_nil(written(TIMES.words.to, long):find(long.title, 1, true))
  end)
end)

local function cracked(rows)
  local count = 0
  for _, row in ipairs(rows) do
    for _, cell in ipairs(row) do
      count = count + (cell[2] == 0xFEDCBA and 1 or 0)
    end
  end
  return count
end

describe("the scars", function()
  -- a color of their own, whole where the crack is fully open
  local colors = setmetatable({ crack = 0xFEDCBA }, { __index = COLORS })

  it("of Claire's commits are there before the flurry begins", function()
    local before = TIMES.rise.to + 20
    assert.equal(0, cracked(actions.compose(plant(), before, colors, TEXT)))
    local worn = plant({ scars = { "jab", "heavy" } })
    assert.is_true(cracked(actions.compose(worn, before, colors, TEXT)) > 0)
  end)

  it("open where the same commit opened them", function()
    local hit = commit({ diff = { added = {}, removed = {}, power = "heavy" } })
    local scar, blow = battle.scars("fists", { "heavy" })[1], hit.blows[1]
    assert.same({ scar.x, scar.y, scar.reach }, { blow.x, blow.y, blow.reach })
    assert.same(hit.glass.cracks, plant().glass.cracks)
  end)
end)

describe("read_diff", function()
  local function diff(added)
    local lines =
      { "diff --git a/date.lua b/date.lua", "--- a/date.lua", "+++ b/date.lua", "@@ -1 +1 @@" }
    for index = 1, added do
      table.insert(lines, "+  kiss(" .. index .. ")")
    end
    table.insert(lines, "--- the old plan")
    return table.concat(lines, "\n")
  end

  it("takes the lines and leaves the headers", function()
    local read = strike.read_diff(diff(1))
    assert.same({ "kiss(1)" }, read.added)
    assert.same({ "-- the old plan" }, read.removed)
  end)

  it("hits as hard as Malenia's change is large", function()
    assert.equal("jab", strike.read_diff(diff(3)).power)
    assert.equal("hook", strike.read_diff(diff(60)).power)
    assert.equal("heavy", strike.read_diff(diff(400)).power)
  end)

  it("throws a jab when there is no diff to read", function()
    assert.same({ added = {}, removed = {}, power = "jab" }, strike.read_diff(nil))
  end)
end)

describe("a commit's blow", function()
  local text = { name = "Margit", title = "Write Inde a letter" }

  local function shown(elapsed)
    return table.concat(
      vim.tbl_map(text_of, strike.compose(commit({ page = {} }), elapsed, COLORS, text)),
      "\n"
    )
  end

  it("fills every cell at every beat, whatever the diff brings", function()
    for _, changes in ipairs({ {}, { diff = { added = {}, removed = {}, power = "heavy" } } }) do
      local scene = commit(changes)
      for elapsed = 0, strike.DURATION, 70 do
        for _, row in ipairs(strike.compose(scene, elapsed, COLORS, text)) do
          assert.equal(COLUMNS, #row)
        end
      end
    end
  end)

  it("takes the added lines off the page before it lands", function()
    assert.is_truthy(shown(strike.TIMES.gather.from):find("hug(Claire)", 1, true))
    assert.is_nil(shown(strike.TIMES.hit.from):find("hug", 1, true))
  end)

  it("signs the blow with the subject", function()
    assert.is_nil(shown(strike.TIMES.hit.from):find(text.title, 1, true))
    assert.is_truthy(shown(strike.TIMES.words.to):find(text.title, 1, true))
  end)
end)

describe("every world's move", function()
  local colors = setmetatable({ scar = 0xFEDCBA }, { __index = COLORS })
  local hits = { name = "Margit", title = "Write Inde a letter" }

  for name, move in pairs(battle.MOVES) do
    it(name .. " fights Malenia's boss from the first beat to the last", function()
      local ending, blow = plant({ move = name }), commit({ move = name })
      for elapsed = 0, actions.DURATION, 110 do
        for _, row in ipairs(actions.compose(ending, elapsed, COLORS, TEXT)) do
          assert.equal(COLUMNS, #row)
        end
      end
      for elapsed = 0, strike.DURATION, 90 do
        for _, row in ipairs(strike.compose(blow, elapsed, COLORS, hits)) do
          assert.equal(COLUMNS, #row)
        end
      end
    end)

    it(name .. " leaves nothing of Inde's page behind", function()
      local rows = actions.compose(plant({ move = name }), TIMES.leave.from, COLORS, TEXT)
      for _, row in ipairs(rows) do
        assert.is_nil(text_of(row):find("love"))
      end
    end)

    it(name .. " remembers the blows of Claire's commits", function()
      local before = TIMES.rise.to + 20
      local fresh = cracked(actions.compose(plant({ move = name }), before, colors, TEXT))
      local worn = plant({ move = name, scars = { "jab", "heavy" } })
      local marked = cracked(actions.compose(worn, before, colors, TEXT))
      assert.equal(0, fresh)
      assert.equal(move.scar ~= nil, marked > 0)
    end)
  end

  it("goes dark before Shadowheart's last spear and nobody else's", function()
    local function brightest(name)
      local most = 0
      local rows = actions.compose(plant({ move = name }), TIMES.kick.from, COLORS, TEXT)
      for column = 1, 20 do
        most = math.max(most, rows[3][column][2] % 256)
      end
      return most
    end
    assert.is_true(brightest("moonlight") < brightest("fists"))
  end)

  it("is one the lore can ask for", function()
    local universes = require("yggdrasil.franchise.lore.elizabeth.universes")
    local asked = {}
    for _, universe in pairs(universes) do
      local finisher = type(universe) == "table" and (universe.mechanics or {}).finisher
      if finisher then
        asked[finisher] = true
        assert.is_truthy(battle.MOVES[finisher], finisher)
      end
    end
    assert.equal(vim.tbl_count(battle.MOVES), vim.tbl_count(asked))
  end)
end)

describe("cues", function()
  it("come in the order they play", function()
    local cues = actions.cues()
    for index = 2, #cues do
      assert.is_true(cues[index].at > cues[index - 1].at)
    end
  end)
end)

describe("draw", function()
  local spot = { columns = 40, lines = 20, x = 40, y = 0, scale = 0.8 }

  local function count(part)
    part.tone, part.fill = "cloak", 1
    return vim.tbl_count(drawing.draw({ parts = { part }, colors = {} }, spot, 0))
  end

  it("fills a shape that never came back to its start", function()
    local open, closed = "M 5 20 L 35 20 L 35 60 L 5 60", "M 5 20 L 35 20 L 35 60 L 5 60 L 5 20"
    assert.equal(count({ path = closed }), count({ path = open }))
  end)

  it("draws both of Malenia's wings from one", function()
    local wing = "M 5 20 L 35 20 L 35 60 L 5 60"
    assert.is_true(count({ path = wing, mirror = true }) > 1.8 * count({ path = wing }))
  end)
end)

describe("the figures", function()
  local palette = require("yggdrasil.franchise.lore.elizabeth.regions")[1].palette

  for name, figure in pairs(figures) do
    it(name .. " can be drawn with colors any world has", function()
      for _, part in ipairs(figure.parts) do
        assert.is_truthy(figure.colors[part.tone], part.tone)
        assert.is_true(#canvas.pieces(part.path) > 0)
      end
      for tone, mixed in pairs(figure.colors) do
        assert.is_truthy(palette[mixed[1]] and palette[mixed[2]], tone)
      end
      assert.is_truthy(figure.colors.eye)
    end)
  end

  it("leave no boss of a ladder in the shadows", function()
    for _, ladder in pairs(require("yggdrasil.franchise").current().ladders) do
      for _, boss in ipairs(ladder) do
        assert.is_truthy(figures[boss], boss)
      end
    end
  end)

  it("stand where the blows land", function()
    local spot = { columns = 100, lines = 40, x = 100, y = 16, scale = 1.44 }
    for name, figure in pairs(figures) do
      local cells = drawing.draw(figure, spot, 0)
      for _, move in pairs(battle.MOVES) do
        for _, hit in ipairs(move.spots) do
          local column = math.floor((spot.x + hit.x * spot.scale) / 2)
          local line = math.floor((spot.y + hit.y * spot.scale) / 4)
          local where = name .. " at " .. hit.x .. "," .. hit.y
          assert.is_truthy(cells[line * spot.columns + column], where)
        end
      end
    end
  end)

  it("only name bosses of the lore", function()
    local lore = require("yggdrasil.franchise").current()
    local known = { shadow = true }
    for _, boss in pairs(lore.bosses) do
      known[boss] = true
    end
    for _, ladder in pairs(lore.ladders) do
      for _, boss in ipairs(ladder) do
        known[boss] = true
      end
    end
    for name in pairs(lore.figures) do
      assert.is_true(known[name], name)
    end
  end)
end)
