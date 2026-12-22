-- Draws the world of the week, or the World Tree when it has no scene of its own, wherever it lives:
-- the opening, the HUD and the rest. Turns the colors of every cell into highlight groups and only
-- draws the rows that changed.
local actions = require("yggdrasil.opening.actions")
local color = require("yggdrasil.motion.actions")
local dive = require("yggdrasil.opening.actions.dive")

local M = {}

local FORTNIGHT = "--since=14.days"

-- a colorscheme clears every group, so each tree paints its own again
local generation = 0
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("yggdrasil_tree_colors", { clear = true }),
  callback = function()
    generation = generation + 1
  end,
})

-- nvim never frees a group's name and stops at about twenty thousand, so each place numbers its
-- own and the next tree there wears the same ones. Past this many the tree starts over from its
-- first name and paints every row again
local FULL = 3000

local function group_for(tree, front, back)
  local key = front * 16777216 + back
  local name = tree.groups[key]
  if not name then
    tree.count = tree.count + 1
    name = ("YggTree%s%d"):format(tree.place.owner or "Opening", tree.count)
    vim.api.nvim_set_hl(0, name, { fg = front, bg = back })
    tree.groups[key] = name
  end
  return name
end

local function undress(tree)
  tree.groups, tree.count, tree.drawn, tree.generation = {}, 0, {}, generation
end

local function night()
  local p = require("yggdrasil.themes").palette()
  return color.mix(color.to_int(p.crust), 0, 0.45)
end

--- The color behind the tree where nothing shines, for whatever stands beside it.
---@return string hex
function M.night()
  return ("#%06X"):format(night())
end

-- on the page the night is the page itself, so the tree stands on it without an edge
local function colors(page, here, stage, tints)
  local p = require("yggdrasil.themes").palette()
  local function tone(from, to, share)
    return color.mix(color.to_int(from), color.to_int(to), share)
  end
  local base = color.to_int(p.base)
  local tones = {
    night = page and base or night(),
    sky = page and base or tone(p.blue, p.crust, 0.55),
    water = page and base or tone(p.crust, p.blue, 0.12),
    bark = tone(p.peach, p.surface2, 0.5),
    ground = tone(p.green, p.surface2, 0.5),
    leaf = color.to_int(p.yellow),
    bud = color.to_int(p.peach),
    star = color.to_int(p.text),
    light = tone(p.yellow, "#FFFFFF", 0.7),
    thread = color.to_int(p.yellow),
    world1 = color.to_int(p.yellow),
    world2 = color.to_int(p.sky),
    world3 = color.to_int(p.teal),
    world4 = color.to_int(p.red),
    world5 = color.to_int(p.pink),
    world6 = color.to_int(p.green),
    world7 = color.to_int(p.mauve),
    world8 = color.to_int(p.sapphire),
    world9 = color.to_int(p.rosewater),
  }
  -- the world you are in wears the region's own color, and lends its old one to the world on top
  local mine = "world" .. (here or 1)
  tones.world1, tones[mine] = tones[mine], tones.world1
  for name, own in pairs(stage.colors and stage.colors(p, tone) or {}) do
    -- on the page only its own shapes keep their color
    if not (page and (name == "sky" or name == "water")) then
      tones[name] = own
    end
  end
  for order, hex in pairs(tints or {}) do
    tones["world" .. order] = color.to_int(hex)
  end
  return tones
end

-- the days with work in the last four weeks
local function lit_days()
  local path = vim.fn.stdpath("state") .. "/yggdrasil_chronicle.json"
  local history = require("yggdrasil.utils").read_json_state(path) or {}
  local days = 0
  for back = 0, 27 do
    if history[os.date("%Y-%m-%d", os.time() - back * 86400)] then
      days = days + 1
    end
  end
  return days
end

-- where this week's world hangs, nil when the franchise has no route
local function this_world()
  local lore = require("yggdrasil.franchise").current()
  local region = require("yggdrasil.themes").current()
  local stop = require("yggdrasil.franchise.universe").stop(lore, region)
  return stop and stop.order
end

local function sealed_worlds()
  return require("yggdrasil.franchise.universe").sealed(require("yggdrasil.franchise").current())
end

--- The name to carve: the world you are in, nil when its letters cannot be carved.
---@return string|nil
function M.world_name()
  local name = (require("yggdrasil.themes").current().title or ""):upper()
  return actions.carvable(name) and name or nil
end

--- The line under the name: who walks this world with you and where it is on the route. It names the
--- world only when the water could not, and it is the franchise's own when the region names nobody.
---@return string
function M.caption()
  local region = require("yggdrasil.themes").current()
  local lore = require("yggdrasil.franchise").current()
  local stop = require("yggdrasil.franchise.universe").stop(lore, region)
  local place = not M.world_name() and region.title or nil
  local billing = require("yggdrasil.title.actions").billing(region.character, place, stop)
  return billing or lore.skin.title.subtitle or ""
end

local function plant(facts, place)
  local here = place.here or this_world()
  local scene = place.scene or require("yggdrasil.themes").current().skin.scene
  local name = place.name
  if name == nil then
    name = M.world_name()
  end
  local tree = actions.plant({
    scene = scene,
    columns = place.columns or vim.o.columns,
    lines = place.lines or vim.o.lines,
    seed = facts.seed,
    commits = facts.commits,
    days = facts.days,
    grown = place.grown,
    water = place.water,
    name = name,
    arriving = place.arriving,
    melt = place.melt,
    footer = place.footer,
    here = here,
    sealed = sealed_worlds(),
  })
  tree.facts, tree.place = facts, place
  tree.colors = colors(place.page, here, tree.stage, place.tints)
  undress(tree)
  return tree
end

--- Plants the same tree again for the size the screen has now, or another one in its place.
---@param tree table
---@param place? table the tree's own by default, see plant
---@return table
function M.replant(tree, place)
  return plant(tree.facts, place or tree.place)
end

--- Points a World Tree at another world, which stays its own when the tree is planted again.
---@param tree table
---@param here integer
function M.aim(tree, here)
  tree.place.here = here
  tree.stage.aim(tree, here)
end

--- Plants this repo's tree and hands over its scene.
---@param done fun(tree: table)
---@param place? { columns?: integer, lines?: integer, grown?: boolean, water?: number, name?: string|false, page?: boolean, owner?: string, arriving?: boolean, melt?: integer, footer?: integer, scene?: string, here?: integer, tints?: table<integer, string> } the whole screen by
---default, owner tells its colors from another tree's, page stands it on the editor's background, scene,
---here and tints stand in for the region's scene, its world and the colors of the worlds
function M.plant(done, place)
  local root = require("yggdrasil.git").repo()
  local seed = require("yggdrasil.utils").hash(vim.fs.basename(root or vim.fn.getcwd()))
  local function ready(commits)
    done(plant({ seed = seed, commits = commits, days = lit_days() }, place or {}))
  end
  if not root then
    return ready(0)
  end
  vim.system(
    { "git", "-C", root, "rev-list", "--count", FORTNIGHT, "HEAD" },
    { timeout = 1500 },
    vim.schedule_wrap(function(result)
      ready(tonumber(vim.trim(result.stdout or "")) or 0)
    end)
  )
end

-- neighbors in the same colors share a chunk, and the row's own signature tells if it changed
local function chunks_of(tree, row)
  local chunks, text, last = {}, {}, nil
  for _, cell in ipairs(row) do
    -- a blank cell has no ink, so its front color never splits a chunk
    local name = group_for(tree, cell[1] == " " and cell[3] or cell[2], cell[3])
    if name ~= last and last then
      chunks[#chunks + 1] = { table.concat(text), last }
      text = {}
    end
    text[#text + 1] = cell[1]
    last = name
  end
  chunks[#chunks + 1] = { table.concat(text), last }
  return chunks
end

-- writes the tree's words over a row, on whatever stands behind them
local function write_words(tree, line, row)
  for _, words in ipairs(tree.words or {}) do
    if words.row == line - 1 then
      local col = words.col or math.floor((tree.columns - vim.fn.strdisplaywidth(words.text)) / 2)
      for index, letter in ipairs(vim.fn.split(words.text, "\\zs")) do
        local cell = row[col + index]
        if cell then
          row[col + index] =
            { letter, color.mix(cell[3], color.to_int(words.fg), words.alpha), cell[3] }
        end
      end
    end
  end
end

--- Draws the tree at a moment. Its words are lines over it, each one with its row, text, fg, alpha
--- and col, centered without one, in tree.words. tree.dived is how far the view is into its world.
---@param buf integer
---@param ns integer
---@param tree table
---@param elapsed number
---@param at? { row: integer, col: integer } its top left corner, the buffer's own by default
function M.draw(buf, ns, tree, elapsed, at)
  if tree.generation ~= generation or tree.count > FULL then
    undress(tree)
  end
  local top, left = at and at.row or 0, at and at.col or 0
  local rows = actions.compose(tree, elapsed, tree.colors)
  if tree.dived then
    rows = dive.through(rows, tree, tree.dived, tree.colors)
  end
  for line, row in ipairs(rows) do
    write_words(tree, line, row)
    local chunks = chunks_of(tree, row)
    if not vim.deep_equal(chunks, tree.drawn[line]) then
      tree.drawn[line] = chunks
      vim.api.nvim_buf_set_extmark(
        buf,
        ns,
        top + line - 1,
        0,
        { id = line, virt_text = chunks, virt_text_win_col = left, priority = 50 }
      )
    end
  end
end

return M
