-- How work leaves your hands. A commit crosses the screen in its world's light with its subject
-- under the world's own words, and a new PR plays the whole world. The draft closes behind the
-- cover and the character waits for the end. With no scene to play, the banner says it as always.
local actions = require("yggdrasil.cinema.actions.sendoff")

local M = {}

---@class SendoffOpts
---@field banner string the banner this moment earns, its words and its sound
---@field subtitle string the commit's subject or the PR's title
---@field caption? string the line under the title of a premiere
---@field on_covered fun() closes the draft, once nothing of it shows
---@field on_done fun(played: boolean) what waits for the screen to clear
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

local function finish(opts, played)
  if not opts.settles then
    -- a commit pays its runes without the merchant, he only comes for the purse elsewhere
    if played then
      require("yggdrasil.runes").after_banner(opts.banner, { merchant = false })
    else
      require("yggdrasil.banner").show(opts.banner, { subtitle = opts.subtitle, merchant = false })
    end
  end
  opts.on_done(played)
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
    caption = opts.subtitle,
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

--- Plays the week's world over the whole screen, or the crossing where it does not fit.
---@param buf integer the draft being sent, the scene only plays while it is in front
---@param opts SendoffOpts
function M.premiere(buf, opts)
  if not may_play(buf) or not has_room() then
    return M.crossing(buf, opts)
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

--- Plays a scene with nothing sent and no runes paid.
---@param kind string commit or pr, commit when empty
function M.preview(kind)
  local salute = require("yggdrasil.franchise").current().words.salute
  local play = kind == "pr" and M.premiere or M.crossing
  local caption = { number = 1, branch = "feature/love-letter", base = "main" }
  play(vim.api.nvim_get_current_buf(), {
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
end

return M
