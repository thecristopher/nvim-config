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

describe("Rennala's amber", function()
  local sprite = require("yggdrasil.cinema.sprite")
  local queen = figures.Rennala

  it("keeps the drawing when the sprite cannot be read", function()
    assert.is_nil(sprite.load("images/bosses/missing.rgba"))
    assert.is_nil(sprite.load("images/bosses/rennala.png"))
    local scene = plant({ figure = queen })
    assert.is_true(next(battle.held(scene, 950)) ~= nil)
  end)

  it("floats inside the pane and takes the last blow with it", function()
    local scene = plant({ figure = queen })
    scene.sprite = assert(sprite.load(queen.sprite))
    local first = battle.held(scene, 950)
    local count = 0
    for key, cell in pairs(first) do
      if cell[1] == "▀" then
        assert.is_true(key >= 0 and key < COLUMNS * LINES)
        count = count + 1
      end
    end
    assert.is_true(count > 100)
    assert.are_not.same(first, battle.held(scene, 1050))
    for _, elapsed in ipairs({ 950, 2200, 2700, 4000 }) do
      assert.equals(LINES, #actions.compose(scene, elapsed, COLORS, TEXT))
    end
  end)

  it("shares the same sprite with the commit", function()
    local scene = commit({ figure = queen })
    scene.sprite = assert(sprite.load(queen.sprite))
    assert.equals(LINES, #strike.compose(scene, 860, COLORS, TEXT))
  end)
end)

describe("Rennala in Ghostty", function()
  local graphics = require("yggdrasil.cinema.ghostty")
  local layers = require("yggdrasil.cinema.layers")
  local function view()
    return {
      cw = 10,
      ch = 21,
      w = 2160,
      h = 1680,
      commands = {},
      ids = {
        pose0 = 1,
        moon = 2,
        amber = 3,
        star = 4,
        hit = 5,
        pose1 = 6,
        pose2 = 7,
        pose3 = 8,
        pose4 = 9,
        pose5 = 10,
        eyes = 11,
        eclipse = 12,
      },
    }
  end

  local lore = require("yggdrasil.franchise.lore.elizabeth")
  local contact = require("yggdrasil.cinema.actions.contact")
  for _, name in ipairs(lore.ladders.limgrave) do
    it("clears both faces before the kick breaks " .. name .. " into shards", function()
      local screen, bytes = view(), ""
      local figure = figures[name]
      if figure.effect then
        screen.w, screen.h = 1150, 1155
      end
      screen.write = function(data)
        bytes = data
      end
      local scene = plant({
        figure = figure,
        columns = screen.w / screen.cw,
        lines = screen.h / screen.ch,
        target = contact.native(screen, figure.effect),
      })
      scene.layers = screen
      assert.is_true(layers.prepare(scene))
      assert.is_nil(screen.ids.edge)
      assert.is_true(#screen.parts > 2)
      local hero = "a=p,i=" .. screen.ids.hero .. ","
      local foe = "a=p,i=" .. screen.ids.foe .. ","
      layers.draw(screen, scene, 1940, 5200)
      assert.is_truthy(bytes:find(hero, 1, true))
      assert.is_truthy(bytes:find(foe, 1, true))
      if name == "Rennala" then
        assert.is_truthy(bytes:find("a=p,i=" .. screen.ids.eyes .. ",", 1, true))
      end
      local kick = scene.times.kick
      local u, v = scene.move.sweep(scene, 0, kick.to - kick.from)(1)
      assert.same({ scene.heart.x * 2, scene.heart.y * 2 }, { u, v })
      layers.draw(screen, scene, kick.to, kick.to + layers.HOLD)
      assert.is_nil(bytes:find(hero, 1, true))
      assert.is_nil(bytes:find(foe, 1, true))
      layers.draw(screen, scene, 2440, 2440 + layers.HOLD)
      assert.is_truthy(bytes:find("a=p,i=" .. screen.ids.glass .. ",", 1, true))
      graphics.commit(screen, true)
    end)
  end

  it("holds before the kick without replaying a hit", function()
    assert.equals(950, layers.elapsed(2100, 950))
    assert.equals(1940, layers.elapsed(4150, 950))
    assert.equals(1940, layers.elapsed(5710, 950))
    assert.equals(2200, layers.elapsed(2200 + layers.HOLD, 950))
    assert.equals(actions.DURATION, layers.elapsed(actions.DURATION + layers.HOLD, 950))
  end)

  it("opens the eyes before the frozen image breaks", function()
    local screen = view()
    local scene = plant({ figure = figures.Rennala, columns = 216, lines = 80 })
    local commands = ""
    screen.write = function(bytes)
      commands = bytes
    end
    layers.draw(screen, scene, 1940, 5420)
    assert.is_truthy(commands:find("a=p,i=11,", 1, true))
    assert.is_truthy(commands:find("a=p,i=12,", 1, true))
    assert.is_truthy(commands:find("x=0,y=1254,w=1450,h=1254", 1, true))
  end)

  it("addresses native pixels without stretching the PNG", function()
    local screen = view()
    graphics.place(screen, "pose0", 3, 53, 50, { 0, 240, 1254, 1014 })
    assert.equals(
      "\27[3;6H\27_Ga=p,i=1,p=1,C=1,q=2,z=3,X=3,Y=8,x=0,y=240,w=1254,h=1014;\27\\",
      screen.commands[1]
    )
    graphics.place(screen, "pose0", 3, -5, 0)
    assert.equals(1, #screen.commands)
  end)

  it("draws through the editor's own queue, never beside it", function()
    local original, sent = vim.api.nvim_ui_send, {}
    ---@diagnostic disable-next-line: duplicate-set-field
    vim.api.nvim_ui_send = function(bytes)
      table.insert(sent, bytes)
    end
    local screen = view()
    graphics.place(screen, "pose0", 3, 53, 50)
    local ok, err = pcall(graphics.commit, screen)
    vim.api.nvim_ui_send = original
    assert.is_true(ok, err)
    assert.equals(1, #sent)
    assert.is_truthy(sent[1]:find("a=p,i=1,", 1, true))
  end)

  it("keeps the layers moving during the hold and releases only this fight", function()
    local scene = plant({ figure = figures.Rennala, columns = 216, lines = 80 })
    local screen, writes = view(), {}
    screen.write = function(bytes)
      table.insert(writes, bytes)
    end
    scene.layers = screen
    assert.is_true(layers.prepare(scene))
    assert.is_true(#screen.parts > 0)
    writes = {}
    layers.draw(screen, scene, 950, 950)
    layers.draw(screen, scene, 950, 1520)
    layers.draw(screen, scene, 2440, 4640)
    layers.draw(screen, scene, 3700, 5900)
    graphics.commit(screen, true)
    local hit = commit({ figure = figures.Rennala, columns = 216, lines = 80 })
    local next_view = view()
    next_view.write = screen.write
    layers.draw(next_view, hit, 860, 860)
    layers.draw(next_view, hit, 1850, 1850)
    assert.equals(6, #writes)
    assert.is_truthy(writes[5]:find("w=1450,h=1254", 1, true))
    assert.is_truthy(writes[6]:find("d=I", 1, true))
    assert.is_true(#writes[1] < 4096)
    assert.is_not.equal(writes[1], writes[2])
    assert.is_truthy(writes[3]:find("a=p,i=" .. screen.ids.glass .. ",", 1, true))
    for _, id in pairs(screen.ids) do
      assert.is_truthy(writes[4]:find("d=I,i=" .. id .. ",", 1, true))
    end
    assert.is_nil(writes[4]:find("a=p", 1, true))
  end)
end)

describe("the cut through Rennala", function()
  local fragments = require("yggdrasil.cinema.actions.fragments")
  it("keeps every pixel exactly once on its side of a diagonal", function()
    local box = { x = 3, y = 1, w = 30, h = 25, cw = 2, ch = 4 }
    local seeds = { { x = 3, y = 5 }, { x = 9, y = 9 }, { x = 13, y = 1 } }
    local source = {}
    for index = 1, box.w * box.h do
      source[index] = string.char(index % 251, 13, 25, 255)
    end
    local parts, bytes, width = fragments.pack(seeds, box, table.concat(source))
    local seen = {}
    for _, part in ipairs(parts) do
      for y = 0, part.h - 1 do
        for x = 0, part.w - 1 do
          local start = ((part.v + y) * width + part.u + x) * 4
          if bytes:byte(start + 4) ~= 0 then
            local index = (part.top + y) * box.w + part.left + x + 1
            assert.is_nil(seen[index])
            seen[index] = bytes:sub(start + 1, start + 4)
            local function distance(seed)
              local dx = (part.x + x + 0.5) / box.cw - seed.x
              local dy = (part.y + y + 0.5) * 2 / box.ch - seed.y
              return dx * dx + dy * dy
            end
            for _, seed in ipairs(seeds) do
              assert.is_true(distance(part.seed) <= distance(seed))
            end
          end
        end
      end
    end
    assert.same(source, seen)
  end)

  it("clips the texture instead of losing a piece at the left edge", function()
    local part = {
      x = 0,
      y = 0,
      u = 7,
      v = 10,
      w = 40,
      h = 50,
      seed = { x = 0, y = 0, vx = 0, vy = 0, turn = 0 },
    }
    local view = { w = 100, h = 200, cw = 10, ch = 20 }
    local x, y, rect = fragments.position(part, 0, view, -1, -1)
    assert.same({ 0, 0, { 17, 30, 30, 30 } }, { x, y, rect })
  end)
end)

describe("Aelith's week in Ghostty", function()
  local lore = require("yggdrasil.franchise.lore.elizabeth")
  local layers = require("yggdrasil.cinema.layers")
  local omens = require("yggdrasil.cinema.actions.omens")
  local regions = require("yggdrasil.franchise.lore.elizabeth.regions")
  local victory = require("yggdrasil.pr.victory")
  local region = vim.tbl_filter(function(item)
    return item.name == "limgrave"
  end, regions)[1]

  for _, boss in ipairs(lore.ladders.limgrave) do
    it("can show " .. boss .. " in either renderer and hand the PR to Aelith", function()
      local figure = figures[boss]
      assert.is_string(require("yggdrasil.cinema.sprite").load(figure.sprite))
      local line =
        victory.line(region, boss, "https://github.com/thecristopher/nvim-config/pull/134")
      assert.is_truthy(line:find("134", 1, true))
      local path = figure.layers .. "/"
      for _, name in ipairs({ "star", "moon", "eclipse", "pose0", "pose1", "pose2" }) do
        assert.is_string(vim.api.nvim_get_runtime_file(path .. name .. ".png", false)[1])
      end
      local file = vim.api.nvim_get_runtime_file(path .. "kick.idx", false)[1]
      assert.equals(1024 + (figure.effect and 960 * 960 or 1450 * 1254), vim.fn.getfsize(file))
    end)
  end

  it("keeps four distinct winds on the shards without rotating their texture", function()
    local winds = {}
    for _, effect in ipairs({ "margit", "godrick", "radahn", "godfrey" }) do
      local shard = { vx = 11, vy = -9, turn = 2 }
      omens.scatter(effect, shard)
      assert.equals(0, shard.turn)
      winds[shard.vx] = true
      local x, y = omens.spark(effect, 5, 4500, true)
      assert.is_true(math.abs(x) < 700 and math.abs(y) < 700)
    end
    assert.equals(4, vim.tbl_count(winds))
  end)

  it("holds frame five through the kick and opens the second phase only on PRs", function()
    local screen = {
      cw = 10,
      ch = 21,
      w = 1600,
      h = 1302,
      commands = {},
      ids = { moon = 1, star = 2, hit = 3, pose0 = 4, pose1 = 5, pose2 = 6, eclipse = 7 },
    }
    local writes = {}
    screen.write = function(bytes)
      table.insert(writes, bytes)
    end
    layers.draw(screen, commit(), 860, 860)
    local scene = plant()
    layers.draw(screen, scene, 2200, 2200 + layers.HOLD)
    layers.draw(screen, scene, 2400, 2400 + layers.HOLD)
    assert.is_nil(writes[1]:find("a=p,i=7,", 1, true))
    for i = 2, 3 do
      assert.is_truthy(writes[i]:find("a=p,i=7,", 1, true))
      assert.is_truthy(writes[i]:find("a=p,i=5,", 1, true))
      assert.is_truthy(writes[i]:find("x=960,y=0,w=960,h=960", 1, true))
    end
  end)
end)

describe("where the glass breaks", function()
  local contact = require("yggdrasil.cinema.actions.contact")
  local aim = require("yggdrasil.cinema.actions.aim")
  local fragments = require("yggdrasil.cinema.actions.fragments")
  local lore = require("yggdrasil.franchise.lore.elizabeth")

  local function near_crack(scene, x, y)
    for line = math.floor(y / 2) - 1, math.floor(y / 2) + 1 do
      for col = math.floor(x) - 1, math.floor(x) + 1 do
        if scene.glass.cracks[line * scene.columns + col] then
          return true
        end
      end
    end
    return false
  end

  local function read_pose(figure, size)
    local path = vim.api.nvim_get_runtime_file(figure.layers .. "/kick.idx", false)[1]
    local handle = assert(io.open(path, "rb"))
    local data = handle:read("*a")
    handle:close()
    return assert(fragments.expand(data, size))
  end

  for _, name in ipairs(lore.ladders.limgrave) do
    it("hits opaque pixels and the same cracks on " .. name, function()
      local figure = figures[name]
      local width = figure.effect and 960 or 1450
      local height = figure.effect and 960 or 1254
      local pose = read_pose(figure, width * height)
      local view = { cw = 10, ch = 21, w = 2160, h = 1680 }
      local opts =
        { columns = 216, lines = 80, figure = figure, target = contact.native(view, figure.effect) }
      local scene = plant(opts)
      local hit = commit(opts)
      assert.same(scene.heart, hit.heart)
      assert.same(scene.glass.cracks, hit.glass.cracks)
      for _, blow in ipairs(scene.blows) do
        local x, y = aim.on_boss(scene, blow.x, blow.y)
        local u = math.floor(x * view.cw - (view.w - height) / 2)
        local v = math.floor(y * view.ch / 2 - (view.h * 0.88 - height) / 2)
        assert.is_true(pose:byte(4 * (v * width + u + 1)) > 240)
        assert.is_true(near_crack(scene, x, y))
      end
    end)
  end

  it("keeps every hit near a fracture on a small cell grid", function()
    for _, name in ipairs(lore.ladders.limgrave) do
      local figure = figures[name]
      local scene = plant({
        columns = 80,
        lines = 24,
        figure = figure,
        target = contact.cells(80, 24, figure.effect),
      })
      for _, blow in ipairs(scene.blows) do
        assert.is_true(near_crack(scene, aim.on_boss(scene, blow.x, blow.y)))
      end
    end
  end)

  it("rejects a truncated or oversized palette image", function()
    assert.is_nil(fragments.expand(nil, 1))
    assert.is_nil(fragments.expand(string.rep("x", 1024), 1))
    assert.is_nil(fragments.expand(string.rep("x", 1026), 1))
  end)
end)

describe("Shadowheart's spells", function()
  local layers = require("yggdrasil.cinema.layers")
  local contact = require("yggdrasil.cinema.actions.contact")
  local lore = require("yggdrasil.franchise.lore.elizabeth")
  local aim = require("yggdrasil.cinema.actions.aim")

  it("pairs the cleric with each Shadowfell boss at both portrait sizes", function()
    local graphics = require("yggdrasil.cinema.ghostty")
    local move = plant({ move = "moonlight" }).move
    assert.equals("images/cinema/shadowheart", move.clash)
    for _, name in ipairs(lore.ladders.shadowfell) do
      for _, width in ipairs({ 1100, 2550 }) do
        local screen = { w = width, ids = { moon = 1 }, write = function() end }
        graphics.clash(screen, move.clash, figures[name].layers)
        assert.equals(width == 1100 and 640 or 1024, screen.panel)
        assert.is_number(screen.ids.hero)
        assert.is_number(screen.ids.foe)
      end
    end
  end)

  it("cycles casts by commit count and keeps the final spear", function()
    local scars = {}
    local scene = plant({ move = "moonlight" })
    for i, name in ipairs({
      "Ignis",
      "Sacred Flame",
      "Guiding Bolt",
      "Ignis",
      "Sacred Flame",
      "Guiding Bolt",
    }) do
      local hit = commit({ move = "moonlight", scars = scars })
      assert.equals(name, hit.blows[1].spell.name)
      assert.equals(name, scene.blows[i].spell.name)
      assert.is_table(strike.compose(hit, 740, COLORS, TEXT))
      table.insert(scars, "hook")
    end
    assert.is_true(scene.blows[7].last)
    assert.is_nil(scene.blows[7].spell)
  end)

  it("keeps the centre of every cast on the sprite at both window sizes", function()
    for _, name in ipairs(lore.ladders.shadowfell) do
      local figure = figures[name]
      assert.is_true(figure.spells)
      local pixels = assert(require("yggdrasil.cinema.sprite").load(figure.sprite))
      for _, asset in ipairs({
        "moon",
        "star",
        "eclipse",
        "pose0",
        "pose1",
        "pose2",
        "clash",
        "clash-small",
      }) do
        assert.is_string(
          vim.api.nvim_get_runtime_file(figure.layers .. "/" .. asset .. ".png", false)[1]
        )
      end
      for _, size in ipairs({ { 255, 79 }, { 110, 36 } }) do
        local columns, lines = unpack(size)
        local target = contact.cells(columns, lines, figure.effect)
        local scene = plant({
          move = "moonlight",
          figure = figure,
          target = target,
          columns = columns,
          lines = lines,
        })
        local width = math.min(columns, math.floor(lines * 1.57))
        for _, blow in ipairs(scene.blows) do
          local x, y = aim.on_boss(scene, blow.x, blow.y)
          local u = math.floor((x - math.floor((columns - width) / 2)) * 128 / width)
          local v = math.floor((y - lines * 0.2) * 128 / width)
          assert.is_true(pixels:byte((v * 128 + u) * 4 + 4) > 127, name)
        end
      end
    end
  end)

  it("uses the frozen pose until the wave arrives and releases every placement", function()
    local figure = figures[lore.ladders.shadowfell[4]]
    local bytes
    local view = {
      cw = 10,
      ch = 21,
      w = 2550,
      h = 1659,
      commands = {},
      ids = {
        moon = 1,
        star = 2,
        hit = 3,
        pose0 = 4,
        pose1 = 5,
        pose2 = 6,
        eclipse = 7,
        spells = 8,
      },
      write = function(data)
        bytes = data
      end,
    }
    local scene = plant({
      move = "moonlight",
      columns = 255,
      lines = 79,
      figure = figure,
      target = contact.native(view, figure.effect),
    })
    scene.layers = view
    assert.is_true(layers.prepare(scene))
    assert.is_nil(view.ids.glass)
    assert.is_string(vim.api.nvim_get_runtime_file("images/bosses/spells.png", false)[1])
    layers.draw(view, scene, 1080, 3280)
    assert.is_truthy(bytes:find("a=p,i=8,", 1, true))
    local hero = "a=p,i=" .. view.ids.hero .. ","
    local foe = "a=p,i=" .. view.ids.foe .. ","
    assert.is_nil(bytes:find(hero, 1, true))
    assert.is_nil(view.ids.edge)
    layers.draw(view, scene, 1940, 5600)
    assert.is_truthy(bytes:find(hero, 1, true))
    assert.is_truthy(bytes:find(foe, 1, true))
    layers.draw(view, scene, 2150, 2150 + layers.HOLD)
    assert.is_truthy(bytes:find("a=p,i=" .. view.ids.hit .. ",", 1, true))
    layers.draw(view, scene, 2200, 2200 + layers.HOLD)
    assert.is_nil(bytes:find(hero, 1, true))
    assert.is_nil(bytes:find(foe, 1, true))
    layers.draw(view, scene, 2420, 2420 + layers.HOLD)
    assert.is_truthy(bytes:find("a=p,i=5,", 1, true))
    local area = 0
    for _, tile in ipairs(view.ash) do
      assert.equals("pose1", tile.sheet)
      local age = scene.move.wave(scene, (tile.x + 40) / 10, (tile.y + 40) * 2 / 21, tile.start)
      assert.is_true(math.abs(age) < 0.00001)
      area = area + 80 * 80
    end
    assert.equals(960 * 960, area)
    layers.draw(view, scene, 3020, 3020 + layers.HOLD)
    assert.is_truthy(bytes:find("a=p,i=2,", 1, true))
    layers.draw(view, scene, 3700, 3700 + layers.HOLD)
    assert.is_true(view.closed)
  end)
end)

describe("Magik in Limbo", function()
  local rift = require("yggdrasil.cinema.actions.rift")
  local lore = require("yggdrasil.franchise.lore.elizabeth")
  local contact = require("yggdrasil.cinema.actions.contact")
  local layers = require("yggdrasil.cinema.layers")
  local aim = require("yggdrasil.cinema.actions.aim")

  it("keeps Mephisto on Tuesday and Belasco on Friday", function()
    assert.same({ "Limbo Imp", "Mephisto", "S'ym", "N'astirh", "Belasco" }, lore.ladders.limbo)
    local regions = require("yggdrasil.franchise.lore.elizabeth.regions")
    local region = vim.tbl_filter(function(item)
      return item.name == "limbo"
    end, regions)[1]
    for _, name in ipairs(lore.ladders.limbo) do
      local line = require("yggdrasil.pr.victory").line(
        region,
        name,
        "https://github.com/thecristopher/nvim-config/pull/138"
      )
      assert.is_truthy(line:find("138", 1, true))
      assert.is_string(require("yggdrasil.cinema.sprite").load(figures[name].sprite))
    end
  end)

  it("uses the same four techniques for the branch and the volley", function()
    local scene = plant({ move = "soulsword" })
    local scars = {}
    for n, name in ipairs({ "Soulsword", "Stepping Discs", "Umbral Incursion", "Eldritch Whirl" }) do
      local hit = commit({ move = "soulsword", scars = scars })
      assert.equals(name, hit.blows[1].technique)
      assert.equals(name, scene.blows[n].technique)
      table.insert(scars, "jab")
    end
  end)

  it("splits through the heart and carries the page in the same direction", function()
    local scene = plant({ move = "soulsword" })
    local a, b = unpack(rift.seeds(scene))
    assert.equals(scene.heart.x, (a.x + b.x) / 2)
    assert.equals(scene.heart.y, (a.y + b.y) / 2)
    assert.same({ 0, 0 }, { rift.slide(scene, 0) })
    local dx, dy = rift.slide(scene, 0.3)
    local x, y = math.floor(scene.heart.x), math.floor(scene.heart.y / 2) - 2
    local cells = scene.move.scatter(scene, { [y * COLUMNS + x] = { "C", "page", 1 } }, 0.3, 1)
    assert.equals("C", cells[(y + dy) * COLUMNS + x + dx][1])
  end)

  it("keeps both faces clear of the health bar on a narrow grid", function()
    local clash = require("yggdrasil.cinema.actions.clash")
    local view = {
      w = 1100,
      write = function() end,
      h = 1120,
      cw = 10,
      ch = 20,
      commands = {},
      ids = { moon = 1, star = 3, hit = 4 },
    }
    local scene = plant({ move = "soulsword", columns = 110, lines = 56 })
    require("yggdrasil.cinema.ghostty").clash(view, scene.move.clash, figures.Mephisto.layers)
    assert.equals(640, view.panel)
    for age = 400, 1740, 40 do
      view.commands = {}
      clash.draw(view, scene, age, 1940, 0, 0)
      for index, id in ipairs({ view.ids.hero, view.ids.foe }) do
        local cmd = view.commands[index]
        assert.is_truthy(cmd:find("a=p,i=" .. id .. ",", 1, true))
        local row = tonumber(cmd:match("%[(%d+);"))
        local offset = tonumber(cmd:match("Y=(%d+)"))
        local height = tonumber(cmd:match("h=(%d+)"))
        assert.is_true((row - 1) * view.ch + offset + height <= view.h - 6 * view.ch)
      end
    end
  end)

  it("skips the duel when either face is missing", function()
    local graphics = require("yggdrasil.cinema.ghostty")
    local view = {
      w = 1100,
      ids = { moon = 1 },
      write = function()
        error("unexpected upload")
      end,
    }
    graphics.clash(view, "images/cinema/missing", "images/bosses/imp")
    graphics.clash(view, "images/cinema/clash", "images/bosses/missing")
    assert.is_nil(view.ids.hero)
    assert.is_nil(view.ids.foe)
  end)

  for _, name in ipairs(lore.ladders.limbo) do
    it("cuts " .. name .. " into exactly two painted halves", function()
      local figure = figures[name]
      local bytes
      local view = {
        w = 2550,
        h = 1659,
        cw = 10,
        ch = 21,
        commands = {},
        ids = { moon = 1, star = 2, hit = 3, pose0 = 4, pose1 = 5, pose2 = 6, eclipse = 7 },
        write = function(data)
          bytes = data
        end,
      }
      local scene = plant({
        move = "soulsword",
        figure = figure,
        columns = 255,
        lines = 79,
        target = contact.native(view, figure.effect),
      })
      scene.layers = view
      assert.is_true(layers.prepare(scene))
      local hero = "a=p,i=" .. view.ids.hero .. ","
      local foe = "a=p,i=" .. view.ids.foe .. ","
      layers.draw(view, scene, 1940, 4500)
      assert.is_truthy(bytes:find(hero, 1, true))
      assert.is_truthy(bytes:find(foe, 1, true))
      assert.is_truthy(bytes:find("a=p,i=" .. view.ids.eclipse .. ",", 1, true))
      local entrance = bytes
      layers.draw(view, scene, 1940, 5200)
      assert.is_not.equal(entrance, bytes)
      assert.is_truthy(bytes:find(hero, 1, true))
      assert.is_truthy(bytes:find(foe, 1, true))
      layers.draw(view, scene, 2110, 2110 + layers.HOLD)
      assert.is_truthy(bytes:find(hero, 1, true))
      assert.is_truthy(bytes:find("a=p,i=" .. view.ids.edge .. ",", 1, true))
      layers.draw(view, scene, 2200, 2200 + layers.HOLD)
      assert.is_nil(bytes:find(hero, 1, true))
      assert.is_nil(bytes:find(foe, 1, true))
      assert.equals(2, #view.parts)
      local first = view.parts[1]
      local x0, y0 = first.x - first.left, first.y - first.top
      local file =
        assert(io.open(vim.api.nvim_get_runtime_file(figure.layers .. "/kick.idx", false)[1], "rb"))
      local data = file:read("*a")
      file:close()
      for _, blow in ipairs(scene.blows) do
        local x, y = aim.on_boss(scene, blow.x, blow.y)
        local pixel = math.floor(y * view.ch / 2 - y0) * 960 + math.floor(x * view.cw - x0)
        assert.is_true(data:byte(data:byte(1025 + pixel) * 4 + 4) > 127)
      end
      layers.draw(view, scene, 2600, 2600 + layers.HOLD)
      assert.equals(2, select(2, bytes:gsub("a=p,i=" .. view.ids.glass .. ",", "")))
      layers.draw(view, scene, 3700, 3700 + layers.HOLD)
      assert.is_true(view.closed)
    end)
  end
end)
