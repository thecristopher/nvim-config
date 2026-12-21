-- Pure pieces of the cinema: the letterbox bars, the damage numbers, the lantern's falloff and the
-- burning front of a buffer transition.
local M = {}

-- each letterbox bar covers this share of the screen once it is in
M.LETTERBOX_SHARE = 0.11
-- share of the scene the bars take to slide in, and again to slide out
M.LETTERBOX_EDGE = 0.18
-- the banners big enough to deserve a cutscene
M.LETTERBOX_KINDS = { felled = true, great = true }

M.DAMAGE_MS = 1100
-- rows a damage number floats up before it is gone
M.DAMAGE_RISE = 3
-- more felled at once than this shows the strongest ones only
M.DAMAGE_MAX = 3
-- ms between two numbers felled by the same edit
M.DAMAGE_STAGGER = 140

-- lines either side of the cursor in full light, then how many lines each darker step spans
M.LANTERN_LIT = 4
M.LANTERN_STEPS = { 3, 4 }
-- how much of the text color each step keeps, the last one beyond every step
M.LANTERN_KEEP = { 0.55, 0.32, 0.16 }

M.TRANSITION_MS = 340
-- the glyphs at the burning edge, from the side already gone to the side still there
M.BURN = { "░", "▒", "▓" }
-- cells the front leans over from the top row to the bottom one
M.BURN_SLANT = 18
-- cells a row's edge can run ahead of its neighbors
M.BURN_RAGGED = 3

local function smooth(x)
  x = math.max(0, math.min(1, x))
  return x * x * (3 - 2 * x)
end

--- Rows each letterbox bar covers at a moment of the scene: sliding in, holding, sliding out.
---@param lines integer screen height
---@param t number progress of the scene, 0 to 1
---@return integer rows 0 while hidden
function M.letterbox_rows(lines, t)
  local full = math.max(1, math.floor(lines * M.LETTERBOX_SHARE + 0.5))
  local edge = M.LETTERBOX_EDGE
  local share = 1
  if t < edge then
    share = t / edge
  elseif t > 1 - edge then
    share = (1 - t) / edge
  end
  return math.floor(full * smooth(share) + 0.5)
end

--- Tells whether a banner plays inside a cutscene.
---@param name string banner kind
---@return boolean
function M.letterboxed(name, kind)
  return M.LETTERBOX_KINDS[name] == true and (not kind or kind.letterbox ~= false)
end

--- The damage a felled foe takes, the same number for the same foe on every machine.
---@param key string the foe's bestiary key
---@return integer between 100 and 999
function M.damage(key)
  return 100 + require("yggdrasil.utils").hash(key) % 900
end

--- The foes worth a number, the ones felled the most first, at most DAMAGE_MAX of them.
---@param kills table<string, integer> felled count by bestiary key
---@return string[] keys
function M.strongest(kills)
  local keys = vim.tbl_keys(kills)
  table.sort(keys, function(a, b)
    if kills[a] ~= kills[b] then
      return kills[a] > kills[b]
    end
    return a < b
  end)
  return vim.list_slice(keys, 1, M.DAMAGE_MAX)
end

--- How many rows above where it was struck a damage number sits at a moment.
---@param t number progress of the number, 0 to 1
---@return integer
function M.damage_rise(t)
  return math.floor(M.DAMAGE_RISE * (1 - (1 - t) ^ 3) + 0.5)
end

--- How dark a line sits from the lantern, 0 in full light.
---@param distance integer lines between the line and the cursor
---@return integer level 0 to #LANTERN_KEEP
function M.lantern_level(distance)
  local edge = M.LANTERN_LIT
  if distance <= edge then
    return 0
  end
  for level, span in ipairs(M.LANTERN_STEPS) do
    edge = edge + span
    if distance <= edge then
      return level
    end
  end
  return #M.LANTERN_KEEP
end

--- The ragged offset of every row, picked once per transition so the edge does not jitter.
---@param rows integer
---@param seed integer
---@return integer[]
function M.ragged_edges(rows, seed)
  local edges = {}
  for row = 1, rows do
    edges[row] = require("yggdrasil.utils").hash(("%d:%d"):format(seed, row)) % (M.BURN_RAGGED + 1)
  end
  return edges
end

--- Cells of a row already burnt away at a moment: a slanted front sweeping left to right, the top
--- going first, every row with its own ragged edge.
---@param row integer 1 based
---@param rows integer rows in the window
---@param width integer cells in a row
---@param t number progress of the transition, 0 to 1
---@param ragged integer this row's offset from ragged_edges
---@return integer cells from 0 to width
function M.burnt(row, rows, width, t, ragged)
  local lean = math.floor(M.BURN_SLANT * (row - 1) / math.max(rows - 1, 1) + 0.5)
  local travel = width + M.BURN_SLANT + #M.BURN + M.BURN_RAGGED
  local front = math.floor(t * travel + 0.5) - lean + ragged - M.BURN_RAGGED
  return math.max(0, math.min(width, front))
end

--- The overlay of one row: the burnt cells as spaces, then the glowing edge, never past the width.
---@param burnt integer cells gone
---@param width integer cells in a row
---@return { [1]: string, [2]: string }[] chunks of text and the group that paints it
function M.burn_chunks(burnt, width)
  local chunks = {}
  if burnt > 0 then
    chunks[1] = { (" "):rep(burnt), "YggBurnt" }
  end
  for step, glyph in ipairs(M.BURN) do
    if burnt + step > width then
      break
    end
    chunks[#chunks + 1] = { glyph, "YggBurn" .. step }
  end
  return chunks
end

--- Tells whether moving from one buffer to another in a window deserves a transition.
---@param from { win: integer, buf: integer, buftype: string, floating: boolean }|nil what was left
---@param to { win: integer, buf: integer, buftype: string, floating: boolean }
---@return boolean
function M.transitions(from, to)
  if not from or from.win ~= to.win or from.buf == to.buf then
    return false
  end
  return not to.floating and from.buftype == "" and to.buftype == ""
end

return M
