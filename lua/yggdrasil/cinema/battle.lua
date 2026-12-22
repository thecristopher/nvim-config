-- Plays the scenes of a branch's fight over what is on screen: a commit's blow (actions/strike.lua) and
-- the end a new PR brings (actions/finisher.lua). The bosses are drawn from the lore's figures.
local actions = require("yggdrasil.cinema.actions.battle")
local cells = require("yggdrasil.ui.cells")
local color = require("yggdrasil.motion.actions")
local signpost = require("yggdrasil.signpost")
local stage = require("yggdrasil.cinema.stage")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_battle")

-- every glyph on screen, floats too. A wide one would push its row, so it leaves a gap instead
local function read_screen()
  local page = {}
  for row = 1, vim.o.lines do
    page[row] = {}
    for col = 1, vim.o.columns do
      local glyph = vim.fn.screenstring(row, col)
      page[row][col] = vim.fn.strdisplaywidth(glyph) == 1 and glyph or " "
    end
  end
  return page
end

local function figure_of(boss)
  local figures = require("yggdrasil.franchise").current().figures or {}
  return figures[boss] or figures.shadow
end

--- Every boss with a figure of its own.
---@return string[]
function M.drawn()
  local names = vim.tbl_filter(function(name)
    return name ~= "shadow"
  end, vim.tbl_keys(require("yggdrasil.franchise").current().figures or {}))
  table.sort(names)
  return names
end

local function colors_for(figure, move)
  local p, way = require("yggdrasil.themes").palette(), actions.MOVES[move]
  local colors = require("yggdrasil.boss.actions").bar_colors(p)
  for tone, mixed in pairs(figure.colors) do
    colors[tone] = color.mix(color.to_int(p[mixed[1]]), color.to_int(p[mixed[2]]), mixed[3])
  end
  return vim.tbl_extend("force", colors, {
    night = color.to_int(require("yggdrasil.opening.tree").night()),
    light = color.to_int(p[way.light]),
    behind = color.to_int(p[way.behind or way.light]),
    scar = color.mix(color.to_int(p[way.light]), 0xFFFFFF, 0.5),
    page = color.to_int(p.text),
    title = color.to_int(p.text),
    caption = color.to_int(p.subtext1),
    crack = 0xFFFFFF,
    added = color.to_int(p.green),
    removed = color.to_int(p.red),
  })
end

local function play_cues(state, elapsed)
  local cue = state.cues[1]
  while cue and elapsed >= cue.at do
    require("yggdrasil.sound").play(cue.sound)
    table.remove(state.cues, 1)
    cue = state.cues[1]
  end
end

local function draw(state, elapsed)
  if vim.o.columns ~= state.scene.columns or vim.o.lines ~= state.scene.lines then
    -- the page it was breaking is gone
    return signpost.skip(state, function()
      stage.close(state)
    end)
  end
  local buf = state.buf
  signpost.keep_cover(state, stage.open)
  if state.buf ~= buf then
    -- a new page has none of the rows drawn before
    state.painter.drawn = {}
  end
  play_cues(state, elapsed)
  vim.wo[state.win].winblend = actions.blend(state.scene.times, elapsed)
  cells.begin(state.painter)
  local rows = state.script.compose(state.scene, elapsed, state.colors, state.text)
  for line, row in ipairs(rows) do
    cells.row(state.painter, state.buf, ns, line, row)
  end
end

---@class BattleOpts
---@field move string how the world fights, a key of MOVES in actions/battle.lua
---@field foe BattleFoe
---@field title string the commit's subject or the PR's title
---@field on_covered fun()
---@field on_done fun()

---@class BattleFoe
---@field boss string its name in the lore
---@field name string the one its bar wears
---@field health number before this scene, from 0 to 1
---@field scars string[] how hard each commit before it hit
---@field seed integer the branch's own, so its glass always cracks the same way

local function play(script, opts, planted)
  local figure = figure_of(opts.foe.boss)
  local scene = script.plant(vim.tbl_extend("force", {
    columns = vim.o.columns,
    lines = vim.o.lines,
    page = read_screen(),
    figure = figure,
    move = opts.move,
    health = opts.foe.health,
    scars = opts.foe.scars,
    seed = opts.foe.seed,
  }, planted or {}))
  local state = vim.tbl_extend("force", stage.open(), {
    script = script,
    scene = scene,
    colors = colors_for(figure, opts.move),
    painter = cells.painter("Battle"),
    cues = script.cues(),
    text = { name = opts.foe.name, title = opts.title, deed = opts.deed, caption = opts.caption },
    on_covered = opts.on_covered,
    on_done = opts.on_done,
  })
  signpost.play(state, {
    duration = script.DURATION,
    covered = script.COVERED,
    frame_ms = actions.FRAME_MS,
    skippable = true,
    frame = function(raw)
      draw(state, raw * script.DURATION)
    end,
    close = function()
      stage.close(state)
    end,
  })
end

--- Lands a commit's blow.
---@param opts BattleOpts|{ left: number, diff: { added: string[], removed: string[], power: string } } left is the boss's health after it
function M.strike(opts)
  play(require("yggdrasil.cinema.actions.strike"), opts, { left = opts.left, diff = opts.diff })
end

--- Ends the fight with the world's finishing move.
---@param opts BattleOpts|{ deed: string, caption: string }
function M.finish(opts)
  play(require("yggdrasil.cinema.actions.finisher"), opts)
end

return M
