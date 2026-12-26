-- The approval heart in the statusline: its glyph, its beat and the path of everything that flies out
-- of it. Pure logic only.
local M = {}

local WHOLE, OUTLINE, BROKEN = "󰋑", "󰋕", "󰋔"

-- colder while she keeps her distance, warmer as she comes closer
local STAGES = { guarded = "lavender", thawing = "peach", turned = "pink", devoted = "red" }

M.WIDTH = 34
M.HEIGHT = 9
-- what one glyph flies for, and how long after the one before it leaves
local LIFE_MS, STAGGER_MS = 1500, 90
local FEWEST, MOST = 5, 14
-- how high each one gets, as a share of the air, and how far it opens to the sides
local HIGH = { 1, 0.72, 0.9, 0.55, 0.82, 0.64 }
local ASIDE = { -0.35, 0.7, -0.85, 0.2, 1, -0.6, 0.45, -0.1 }
local BEAT_MS = 700

--- The palette slot the heart wears.
---@param stage string stage of her arc
---@param gained integer what you have not looked at yet
---@return string
function M.color(stage, gained)
  if gained < 0 then
    return "red"
  end
  return STAGES[stage] or STAGES.guarded
end

--- The heart: an outline while she is guarded, whole once she warms, broken over a loss not seen yet.
---@param stage string
---@param gained integer
---@return string
function M.glyph(stage, gained)
  if gained < 0 then
    return BROKEN
  end
  return (stage == "guarded" and gained == 0) and OUTLINE or WHOLE
end

--- What the statusline shows: the heart, with what changed since you last looked and a question mark
--- while she waits for an answer.
---@param stage string
---@param gained integer
---@param waiting? boolean
---@return string
function M.label(stage, gained, waiting)
  local glyph = M.glyph(stage, gained)
  local label = gained == 0 and glyph or ("%s %+d"):format(glyph, gained)
  return waiting and label .. " ?" or label
end

--- Whether the heart is at the bright end of its beat.
---@param elapsed number milliseconds since it began
---@return boolean
function M.beating(elapsed)
  return elapsed % BEAT_MS < BEAT_MS / 2
end

--- How many glyphs fly for a gain: a small one still shows, a big one never floods the corner.
---@param gained integer
---@return integer
function M.count(gained)
  return math.max(FEWEST, math.min(MOST, gained * 2))
end

--- How long a flight of that many glyphs lasts.
---@param count integer
---@return integer milliseconds
function M.duration(count)
  return LIFE_MS + (count - 1) * STAGGER_MS
end

--- Where every glyph is: each leaves from the heart fast, slows as it opens to a side and fades up high.
---@param count integer
---@param elapsed number milliseconds since the first one left
---@param air { origin: integer, width: integer, height: integer } origin is the heart's column in the air
---@return { row: integer, col: integer, strength: number, kind: integer }[] row 0 is the highest
function M.flight(count, elapsed, air)
  local flying = {}
  for index = 1, count do
    local life = (elapsed - (index - 1) * STAGGER_MS) / LIFE_MS
    if life >= 0 and life < 1 then
      local risen = 1 - (1 - life) ^ 2.2
      local high = HIGH[(index - 1) % #HIGH + 1] * (air.height - 1)
      local aside = ASIDE[(index - 1) % #ASIDE + 1]
      -- a side with less room gets a narrower fan, so nothing piles up against the screen's edge
      local room = aside < 0 and air.origin or air.width - 2 - air.origin
      local col = air.origin + aside * math.max(0, room) * risen + math.sin(life * 7 + index) * 0.6
      table.insert(flying, {
        row = air.height - 1 - math.floor(risen * high + 0.5),
        col = math.max(0, math.min(air.width - 2, math.floor(col + 0.5))),
        strength = 1 - life ^ 2,
        kind = index,
      })
    end
  end
  return flying
end

--- The column of the heart in a drawn statusline, the last one since it sits at the right end.
---@param line string the statusline's text
---@param label string what the heart says there
---@return integer|nil column from 0, nil when it is not there
function M.column(line, label)
  local found, from = nil, 1
  while true do
    local at = line:find(label, from, true)
    if not at then
      break
    end
    found, from = at, at + 1
  end
  return found and vim.api.nvim_strwidth(line:sub(1, found - 1)) or nil
end

-- the effects that cross the screen are drawn from here up, however short they are: the git route, the
-- letterbox bars, the banners, the travels and the opening
local EFFECTS_ZINDEX = 170

--- Whether a float belongs to a transition the heart must not interrupt: anything that crosses the whole
--- screen as an effect, or a page that takes most of it.
---@param float { width: integer, height: integer, zindex?: integer }
---@param columns integer
---@param lines integer
---@return boolean
function M.covers(float, columns, lines)
  local crosses = float.width >= columns - 2 and (float.zindex or 50) >= EFFECTS_ZINDEX
  return crosses or (float.width >= columns * 0.8 and float.height >= lines * 0.6)
end

return M
