-- The repo's World Tree living in the HUD. On a tall window it is a scene of its own: the night, the
-- water and the name carved on it, risen in a hurry every time the HUD opens. Anywhere else it stands
-- grown on the page. It sleeps with yggdrasil/motion, and a stilled one still shows the tree.
local actions = require("yggdrasil.opening.actions")
local tree = require("yggdrasil.opening.tree")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_hud_tree")
-- leaves in the wind need little more than the slow one, and the HUD stays open all day
local FRAME_MS = { arriving = 66, swaying = 160 }
-- once nobody has pressed a key for a minute, the wind only stirs the leaves this often
local QUIET = { after = 60000, every = 800 }
-- past the dawn, so a tree that is only drawn once is fully lit
local DAY = 1200
-- the water a tree on the page stands on, a sliver, and the one that mirrors a scene
local WATER = { page = 0.88, scene = 0.8, named = 0.62 }

local shown

local function motion()
  return require("yggdrasil.motion")
end

-- nobody sees the tree of another tab, nor the one under the opening or the rest, so it needs no frame
local function covered(buf)
  return vim.fn.bufwinid(buf) == -1
    or require("yggdrasil.opening").playing()
    or require("yggdrasil.rest").resting()
end

-- the first key brings the wind back on the next beat
local function still(mine, now)
  return not mine.arriving
    and require("yggdrasil.rest").quiet_ms() >= QUIET.after
    and now - (mine.drawn_at or 0) < QUIET.every
end

local function words_at(mine, elapsed)
  if not mine.at.named then
    return nil
  end
  local alpha = mine.arriving and actions.beat("words", elapsed, actions.ARRIVAL) or 1
  local fg = require("yggdrasil.themes").palette().text
  -- the day under the world's name, and the world's own line when its name could not be carved
  local text = tree.world_name() and tostring(os.date("%A %d %B  ·  %H:%M")) or tree.caption()
  return { { row = mine.tree.words_row, text = text, fg = fg, alpha = alpha } }
end

local function draw()
  if not (shown and shown.tree and vim.api.nvim_buf_is_valid(shown.buf)) then
    return false
  end
  local tick = vim.api.nvim_buf_get_changedtick(shown.buf)
  if tick ~= shown.tick then
    -- the HUD wrote its lines again and took the marks with them
    vim.api.nvim_buf_clear_namespace(shown.buf, ns, 0, -1)
    shown.tick, shown.tree.painter.drawn = tick, {}
  end
  local now = vim.uv.now()
  local elapsed = now - shown.since
  shown.drawn_at = now
  shown.tree.words = words_at(shown, elapsed)
  tree.draw(shown.buf, ns, shown.tree, shown.arriving and elapsed or DAY + elapsed, shown.at)
end

local function same_place(buf, at, key)
  local old = shown and shown.at
  return old
    and shown.buf == buf
    and shown.key == key
    and old.width == at.width
    and old.height == at.height
    and old.scene == at.scene
end

--- Takes the tree out of the HUD.
function M.close()
  if not shown then
    return
  end
  if shown.loop then
    shown.loop:stop()
  end
  if vim.api.nvim_buf_is_valid(shown.buf) then
    vim.api.nvim_buf_clear_namespace(shown.buf, ns, 0, -1)
  end
  shown = nil
end

local function animate(mine)
  if mine.loop then
    mine.loop:stop()
  end
  mine.loop = motion().loop({
    interval = mine.arriving and FRAME_MS.arriving or FRAME_MS.swaying,
    on_tick = function()
      if shown ~= mine then
        return false
      end
      if covered(mine.buf) or still(mine, vim.uv.now()) then
        return
      end
      if mine.arriving and actions.arrived(vim.uv.now() - mine.since) then
        -- it keeps its clock, so the leaves go on from where they were
        mine.arriving, mine.tree.arriving, mine.tree.grown = false, false, true
        mine.since = mine.since + DAY
        draw()
        animate(mine)
        return false
      end
      return draw()
    end,
  })
end

local function place_of(mine)
  local at = mine.at
  local place = {
    columns = at.width,
    lines = at.height,
    grown = not mine.arriving,
    arriving = mine.arriving,
    water = WATER.page,
    name = false,
    page = not at.scene,
    owner = "Hud",
  }
  if at.scene then
    place.water, place.melt = WATER.scene, math.ceil(at.height * 0.35)
  end
  if at.named then
    place.water, place.name, place.footer = WATER.named, nil, 3
  end
  return place
end

-- the old tree stays up while git counts the leaves of the new one, so nothing blinks
local function grow(mine)
  tree.plant(function(planted)
    if shown ~= mine then
      return
    end
    mine.tree, mine.tick = planted, nil
    -- it may have arrived while git counted, and a tree still told to arrive would play its curtain
    planted.arriving, planted.grown = mine.arriving, not mine.arriving
    if mine.arriving then
      mine.since = vim.uv.now()
    end
    draw()
    animate(mine)
  end, place_of(mine))
end

--- Shows the tree in its place, growing it again for another size or other colors.
---@param buf integer
---@param at { row: integer, col: integer, width: integer, height: integer, scene?: boolean, named?: boolean }
---@param fresh boolean|nil true to count the repo's commits and days again
function M.show(buf, at, fresh)
  local p = require("yggdrasil.themes").palette()
  local region = require("yggdrasil.themes").current().name
  local key = region .. p.base .. p.yellow
  if not same_place(buf, at, key) then
    -- it rises for a HUD that just opened or a new world, never for a resize or the hour's light
    local new = not shown or shown.buf ~= buf or shown.region ~= region
    M.close()
    shown = { buf = buf, at = at, key = key, region = region, since = vim.uv.now() }
    shown.arriving = at.scene and new and motion().enabled() or false
    return grow(shown)
  end
  if shown.at.row ~= at.row or shown.at.col ~= at.col then
    shown.at, shown.tick = at, nil
  end
  if fresh and not shown.arriving then
    grow(shown)
  end
  draw()
end

--- Whether the scene is on screen with the name of the world under it, so nothing else announces over it.
---@return boolean
function M.showing()
  return shown ~= nil and shown.at.scene == true and vim.fn.bufwinid(shown.buf) ~= -1
end

-- the opening leaves on the same tree, so the HUD's rises again where everyone can see it
vim.api.nvim_create_autocmd("User", {
  group = vim.api.nvim_create_augroup("yggdrasil_hud_tree", { clear = true }),
  pattern = "YggdrasilOpeningOver",
  callback = function()
    if shown and shown.at.scene and motion().enabled() then
      -- the clock that ran under the opening would call the new tree arrived before it is planted
      if shown.loop then
        shown.loop:stop()
      end
      shown.arriving, shown.since = true, vim.uv.now()
      grow(shown)
    end
  end,
})

return M
