-- Draws the World Tree in the opening's window: turns the colors of every cell into highlight groups and
-- only draws the rows that changed.
local actions = require("yggdrasil.opening.actions")
local color = require("yggdrasil.motion.actions")

local M = {}

local FORTNIGHT = "--since=14.days"

-- every group made for this tree, forgotten on the next since a new colorscheme clears them
local groups = {}

local function group_for(front, back)
  local key = front * 16777216 + back
  local name = groups[key]
  if not name then
    name = ("YggTree%06x%06x"):format(front, back)
    vim.api.nvim_set_hl(0, name, { fg = front, bg = back })
    groups[key] = name
  end
  return name
end

local function colors()
  local p = require("yggdrasil.themes").palette()
  local function tone(from, to, share)
    return color.mix(color.to_int(from), color.to_int(to), share)
  end
  return {
    night = tone(p.crust, "#000000", 0.45),
    sky = tone(p.blue, p.crust, 0.55),
    water = tone(p.crust, p.blue, 0.12),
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

local function plant(facts)
  local tree = actions.plant({
    columns = vim.o.columns,
    lines = vim.o.lines,
    seed = facts.seed,
    commits = facts.commits,
    days = facts.days,
  })
  groups = {}
  tree.facts, tree.colors, tree.drawn = facts, colors(), {}
  return tree
end

--- Plants the same tree again for the size the screen has now.
---@param tree table
---@return table
function M.replant(tree)
  return plant(tree.facts)
end

--- Plants this repo's tree and hands over its scene.
---@param done fun(tree: table)
function M.plant(done)
  local root = require("yggdrasil.git").repo()
  local seed = require("yggdrasil.utils").hash(vim.fs.basename(root or vim.fn.getcwd()))
  local function ready(commits)
    done(plant({ seed = seed, commits = commits, days = lit_days() }))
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
local function chunks_of(row)
  local chunks, text, last = {}, {}, nil
  for _, cell in ipairs(row) do
    -- a blank cell has no ink, so its front color never splits a chunk
    local name = group_for(cell[1] == " " and cell[3] or cell[2], cell[3])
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

--- Draws the tree at a moment.
---@param buf integer
---@param ns integer
---@param tree table
---@param elapsed number
function M.draw(buf, ns, tree, elapsed)
  for line, row in ipairs(actions.compose(tree, elapsed, tree.colors)) do
    local chunks = chunks_of(row)
    if not vim.deep_equal(chunks, tree.drawn[line]) then
      tree.drawn[line] = chunks
      vim.api.nvim_buf_set_extmark(
        buf,
        ns,
        line - 1,
        0,
        { id = line, virt_text = chunks, virt_text_win_col = 0, priority = 50 }
      )
    end
  end
end

return M
