-- The crown over Claude's panel: what Claude is doing, the context left, the helpers alive, the
-- tasks, the model and the cost, each a piece with a priority so a narrow panel drops the least
-- important first. Pure logic only, core/summon/crown.lua sets it as the panel's winbar.
local M = {}

-- cells of the context meter
M.METER_CELLS = 5
-- helpers drawn one glyph each, more than this are counted instead
M.CREW_SHOWN = 4
-- the gap between pieces
M.GAP = "  "

--- The meter for what is left, full cells first.
---@param left number 0 to 1
---@param meter { full: string, empty: string }
---@param cells? integer
---@return string
function M.meter(left, meter, cells)
  cells = cells or M.METER_CELLS
  local full = math.floor(math.max(0, math.min(1, left)) * cells + 0.5)
  return meter.full:rep(full) .. meter.empty:rep(cells - full)
end

--- The frames a compaction plays on the meter: the flask drunk and filled again, the ink ribbon
--- typing the page anew, or the reel spun out and threaded fresh.
---@param mechanic string "estus", "typewriter" or "reel"
---@param meter { full: string, empty: string }
---@param cells? integer
---@return string[]
function M.compact_frames(mechanic, meter, cells)
  cells = cells or M.METER_CELLS
  local frames = {}
  if mechanic == "reel" then
    -- the reel spins: one empty cell runs across, then it comes back full
    for spin = 1, cells * 2 do
      local hole = (spin - 1) % cells
      table.insert(frames, meter.full:rep(hole) .. meter.empty .. meter.full:rep(cells - hole - 1))
    end
    return frames
  end
  -- the flask and the page drain first, the page types back one cell at a time like keys
  for left = cells, 0, -1 do
    table.insert(frames, M.meter(left / cells, meter, cells))
  end
  local step = mechanic == "typewriter" and 1 or cells
  for filled = step, cells, step do
    table.insert(frames, M.meter(filled / cells, meter, cells))
  end
  return frames
end

local function crew_text(count, glyph)
  if count <= 0 then
    return nil
  end
  if count <= M.CREW_SHOWN then
    return glyph:rep(count, " ")
  end
  return ("%s ×%d"):format(glyph, count)
end

local function tasks_text(todos)
  if not todos or #todos == 0 then
    return nil
  end
  local done = 0
  for _, todo in ipairs(todos) do
    if todo.status == "completed" then
      done = done + 1
    end
  end
  return ("%d/%d"):format(done, #todos)
end

--- Formats dollars the way the statusline does.
---@param usd number|nil
---@return string|nil
function M.cost(usd)
  if not usd then
    return nil
  end
  return ("$%.2f"):format(usd)
end

--- Every piece the crown could show, before it is fit into the panel.
---@param state table from core.summon.actions
---@param ctx { glyphs: table, words: table<string, string>, meter_text?: string, tally?: boolean }
---@return { text: string, group: string, priority: integer }[]
function M.pieces(state, ctx)
  local glyphs = ctx.glyphs
  local pieces = {}
  local function add(text, group, priority)
    if text and text ~= "" then
      table.insert(pieces, { text = text, group = group, priority = priority })
    end
  end
  if ctx.tally then
    add("●", "EldenCrownTally", 1)
  end
  local sigil = glyphs.modes[state.mode] or glyphs.modes.default
  add(sigil .. " " .. (ctx.words[state.phase] or state.phase), "EldenCrownPhase", 1)
  local left = state.status.context and 1 - state.status.context or nil
  local meter = ctx.meter_text or (left and M.meter(left, glyphs.meter)) or nil
  add(meter and (glyphs.context .. " " .. meter) or nil, "EldenCrownMeter", 2)
  add(crew_text(state.crew, glyphs.crew), "EldenCrownCrew", 2)
  add(tasks_text(state.todos), "EldenCrownDim", 3)
  add(state.status.model, "EldenCrownDim", 4)
  add(M.cost(state.status.cost), "EldenCrownDim", 5)
  return pieces
end

--- Drops the least important pieces until the rest fit, keeping their order.
---@param pieces { text: string, group: string, priority: integer }[]
---@param width integer columns available
---@return { text: string, group: string, priority: integer }[]
function M.fit(pieces, width)
  local kept = vim.deepcopy(pieces)
  local function used()
    local total = 1
    for index, piece in ipairs(kept) do
      total = total + vim.api.nvim_strwidth(piece.text) + (index > 1 and #M.GAP or 0)
    end
    return total
  end
  while #kept > 1 and used() > width do
    local worst = 1
    for index, piece in ipairs(kept) do
      if piece.priority >= kept[worst].priority then
        worst = index
      end
    end
    table.remove(kept, worst)
  end
  return kept
end

--- Writes the pieces as a winbar string, each in its group.
---@param pieces { text: string, group: string }[]
---@return string
function M.render(pieces)
  local parts = {}
  for _, piece in ipairs(pieces) do
    table.insert(parts, ("%%#%s#%s"):format(piece.group, piece.text:gsub("%%", "%%%%")))
  end
  return "%#EldenCrown# " .. table.concat(parts, "%#EldenCrown#" .. M.GAP) .. "%#EldenCrown#"
end

return M
