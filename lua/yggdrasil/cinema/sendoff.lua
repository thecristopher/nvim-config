-- How work leaves your hands. A commit lands a blow on its branch's boss, or crosses the screen in its
-- world's light where there is nobody to fight, and a new PR fells that boss, or plays the whole world
-- where no finishing move is known. The draft closes behind the cover and the character waits for the
-- end. With no scene to play, the banner says it as always.
local actions = require("yggdrasil.cinema.actions.sendoff")

local M = {}

---@class SendoffOpts
---@field banner string the banner this moment earns, its words and its sound
---@field subtitle string the commit's subject or the PR's title
---@field crossing_caption? string context under the short crossing
---@field caption? string the line under the title of a premiere
---@field on_covered fun() closes the draft, once nothing of it shows
---@field on_done fun(played: boolean, fought?: boolean) what waits for the screen to clear, fought when
---the scene felled the boss
---@field foe? BattleFoe who the branch fights
---@field left? number the boss's health after a commit's blow
---@field diff? { added: string[], removed: string[], power: string } what a commit's blow is made of
---@field settles? boolean on_done pays the runes and shows the banner by itself

local function may_play(buf)
  return actions.may_play({
    enabled = require("yggdrasil.cinema").enabled(),
    banners = vim.g.yggdrasil_banners ~= false,
    watching = vim.api.nvim_get_current_buf() == buf,
    focused = require("yggdrasil.motion").focused(),
    busy = require("yggdrasil.signpost").traveling() or require("yggdrasil.opening").playing(),
  })
end

local function finish(opts, played, fought)
  if not opts.settles then
    -- a commit pays its runes without the merchant, he only comes for the purse elsewhere
    if played then
      require("yggdrasil.runes").after_banner(opts.banner, { merchant = false })
    else
      require("yggdrasil.banner").show(opts.banner, { subtitle = opts.subtitle, merchant = false })
    end
  end
  opts.on_done(played, fought)
end

local function without_scene(opts)
  opts.on_covered()
  finish(opts, false)
end

--- Crosses the screen in the world's light, about two seconds.
---@param buf integer the draft being sent, the scene only plays while it is in front
---@param opts SendoffOpts
function M.crossing(buf, opts)
  if not may_play(buf) or vim.g.yggdrasil_fog == false then
    return without_scene(opts)
  end
  require("yggdrasil.portal").open(require("yggdrasil.banner.actions").kind(opts.banner).text, {
    caption = opts.crossing_caption or opts.subtitle,
    sound = opts.banner,
    skippable = true,
    on_covered = opts.on_covered,
    on_done = function()
      finish(opts, true)
    end,
  })
end

local function has_room()
  local stage = require("yggdrasil.opening.actions")
  return vim.o.columns >= stage.MIN_COLUMNS and vim.o.lines >= stage.MIN_LINES
end

-- how the world fights, nil where it has no move or the fights are off
local function move_for(opts)
  if not opts.foe or vim.g.yggdrasil_boss == false then
    return nil
  end
  return require("yggdrasil.franchise").mechanic("finisher")
end

--- Load the assigned boss while the draft is open. Reading the fight does not advance it.
---@param root string
---@param branch string
function M.warm(root, branch)
  if
    vim.env.TERM_PROGRAM ~= "ghostty"
    or vim.g.yggdrasil_boss == false
    or vim.g.yggdrasil_boss_png == false
  then
    return
  end
  if require("yggdrasil.cinema").enabled() and has_room() then
    local foe = require("yggdrasil.branch_fight").foe(root, branch)
    require("yggdrasil.cinema.battle").warm(foe.boss)
  end
end

--- Lands a commit on its branch's boss, or crosses the screen without one.
---@param buf integer the draft being sent, the scene only plays while it is in front
---@param opts SendoffOpts
function M.strike(buf, opts)
  local move = move_for(opts)
  if not move or not may_play(buf) or not has_room() then
    return M.crossing(buf, opts)
  end
  require("yggdrasil.cinema.battle").strike({
    move = move,
    foe = opts.foe,
    left = opts.left,
    diff = opts.diff,
    title = opts.subtitle,
    on_covered = opts.on_covered,
    on_done = function()
      finish(opts, true, true)
    end,
  })
end

local function fell(move, opts)
  require("yggdrasil.cinema.battle").finish({
    move = move,
    foe = opts.foe,
    deed = require("yggdrasil.banner.actions").kind(opts.banner).text,
    title = opts.subtitle,
    caption = opts.caption or "",
    on_covered = opts.on_covered,
    on_done = function()
      finish(opts, true, true)
    end,
  })
end

--- Lands the week's finishing move on the boss, or plays its world where the world has none, or the
--- crossing where neither fits.
---@param buf integer the draft being sent, the scene only plays while it is in front
---@param opts SendoffOpts
function M.premiere(buf, opts)
  if not may_play(buf) or not has_room() then
    return M.crossing(buf, opts)
  end
  local move = move_for(opts)
  if move then
    return fell(move, opts)
  end
  require("yggdrasil.opening.tree").plant(function(planted)
    -- counting the commits takes a moment, enough to go somewhere else
    if not may_play(buf) then
      return without_scene(opts)
    end
    require("yggdrasil.sound").play(opts.banner)
    require("yggdrasil.cinema.premiere").play(planted, {
      title = opts.subtitle,
      caption = opts.caption or "",
      on_covered = opts.on_covered,
      on_done = function()
        finish(opts, true)
      end,
    })
  end, { arriving = true, owner = "Premiere" })
end

-- the commits previewed so far, so their cracks add up until a previewed PR ends that fight
local rehearsed = { done = {} }
local POWERS = { "jab", "hook", "heavy" }

local function rehearse(kind, boss)
  local fight = require("yggdrasil.branch_fight.actions")
  local before, blows = fight.health(rehearsed), fight.blows(rehearsed)
  local power = POWERS[#blows % #POWERS + 1]
  rehearsed = kind == "pr" and { done = {} } or fight.strike(rehearsed, power)
  local lines = vim.tbl_map(function(line)
    return "+" .. line
  end, vim.api.nvim_buf_get_lines(0, 0, 60, false))
  local diff = require("yggdrasil.cinema.actions.strike").read_diff(
    "@@\n"
      .. table.concat(lines, "\n")
      .. "\n-the days before I met you\n-every night without a letter"
  )
  diff.power = power
  return {
    foe = {
      boss = boss,
      name = require("yggdrasil.boss").titled(boss),
      health = before,
      scars = blows,
      seed = require("yggdrasil.utils").hash(boss),
    },
    left = fight.health(rehearsed),
    diff = diff,
  }
end

--- Plays a scene with nothing sent and no runes paid. Every commit previewed hits harder than the one
--- before and leaves its crack, and a PR ends that fight.
---@param args string commit or pr, commit when empty, and after it the boss, today's by default
function M.preview(args)
  local kind, boss = args:match("^(%S*)%s*(.-)%s*$")
  boss = boss ~= "" and boss or require("yggdrasil.boss").guard()
  local salute = require("yggdrasil.franchise").current().words.salute
  local play = kind == "pr" and M.premiere or M.strike
  local caption = { number = 1, branch = "feature/love-letter", base = "main" }
  play(
    vim.api.nvim_get_current_buf(),
    vim.tbl_extend("force", rehearse(kind, boss), {
      banner = kind == "pr" and "great" or "felled",
      subtitle = salute or "",
      caption = require("yggdrasil.franchise").line("pr.scene", caption),
      on_covered = function() end,
      on_done = function(played)
        if not played then
          vim.notify("No scene can play here now", vim.log.levels.WARN, { title = "Cutscene" })
        end
      end,
      settles = true,
    })
  )
end

return M
