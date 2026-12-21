-- Everything a HUD view draws, gathered from the rest of Yggdrasil: the quest, the stats, the
-- attributes or condition only one view shows, the portrait and the song playing.
local actions = require("yggdrasil.hud.actions")
local items = require("yggdrasil.hud.items")
local world = require("yggdrasil.hud.world")

local M = {}

-- when this nvim started, the call time on the dressing room's call sheet
local session_start = tostring(os.date("%H:%M"))

-- the review threads still open on the branch's PR, nil without one or before GitHub answered
local function open_threads()
  local ok, threads = pcall(require, "yggdrasil.threads")
  if not ok or type(threads.count) ~= "function" then
    return nil
  end
  local found, count = pcall(threads.count)
  return found and count or nil
end

local function status()
  local region = require("yggdrasil.themes").current()
  local last = require("yggdrasil.results").last()
  return vim.tbl_extend("force", items.quest(), {
    character = region.character,
    area = region.title,
    purse = require("yggdrasil.runes").held(),
    threads = open_threads(),
    last_run = last and ("Rank %s  ·  %s"):format(
      last.rank,
      require("yggdrasil.results.actions").duration(last.seconds)
    ) or nil,
  })
end

local function read_chronicle()
  local ok, lines = pcall(vim.fn.readfile, vim.fn.stdpath("state") .. "/yggdrasil_chronicle.json")
  local decoded_ok, decoded = pcall(vim.json.decode, ok and table.concat(lines, "\n") or "")
  return decoded_ok and type(decoded) == "table" and decoded or {}
end

-- the language servers at work right now, one per name
local function servers()
  local names = {}
  for _, client in ipairs(vim.lsp.get_clients()) do
    names[client.name] = true
  end
  return vim.tbl_count(names)
end

-- the champion's attributes on the Roundtable, read from what the run already counts
local function attributes()
  local said = world.lore().stats or {}
  local run = require("yggdrasil.results").current()
  local streak = require("yggdrasil.hud.actions.trophies").current_streak(
    read_chronicle(),
    tostring(os.date("%Y-%m-%d"))
  )
  local held = require("yggdrasil.runes").held():gsub("^%S+%s+", "")
  return {
    { said.level or "Level", require("yggdrasil.results.actions").rank(run) or "-" },
    { said.runes or "Runes", held },
    { said.vigor or "Vigor", tostring(run.saves) },
    { said.mind or "Mind", tostring(servers()) },
    { said.endurance or "Endurance", tostring(streak) },
    { said.arcane or "Arcane", tostring(run.fixes) },
  }
end

local CONDITION_HL = { fine = "YggHudFine", caution = "YggHudCaution", danger = "YggHudDanger" }

-- the survivor's condition, read from every open buffer's diagnostics the way the ECG reads one
local function condition()
  local severity = vim.diagnostic.severity
  local counts = vim.diagnostic.count(nil)
  local key = require("yggdrasil.ecg.actions").condition(
    counts[severity.ERROR] or 0,
    counts[severity.WARN] or 0
  )
  local said = world.lore().stats or {}
  return { word = said[key] or key:upper(), hl = CONDITION_HL[key] }
end

-- what only one view draws: the Roundtable's attributes, the safe room's condition and ribbons
local function view_extras()
  local style = world.style()
  if style == "roundtable" then
    return { attributes = attributes() }
  end
  if style == "inventory" then
    local words = require("yggdrasil.franchise").current().words
    return {
      condition = condition(),
      ribbons = {
        word = (world.lore().stats or {}).ribbons or words.ink_ribbons or "INK RIBBON",
        count = require("yggdrasil.results").current().saves,
      },
    }
  end
  return {}
end

local function greeting()
  local hour = tonumber(tostring(os.date("%H")))
  local part = hour < 5 and "night"
    or hour < 12 and "morning"
    or hour < 18 and "afternoon"
    or "evening"
  return require("yggdrasil.franchise").line("hud.greeting_" .. part)
end

-- a config that loads Yggdrasil as a plugin may not use lazy.nvim, then the plugin tally is zero
local function lazy_stats()
  local ok, lazy = pcall(require, "lazy")
  return ok and lazy.stats() or { count = 0, startuptime = 0 }
end

--- The stats line: Neovim's version, the plugins, the startup time and the repos found.
---@return string
function M.stats()
  local lazy = lazy_stats()
  return ("Neovim %s  ·  %d plugins  ·  %.0fms  ·  %d %s"):format(
    tostring(vim.version()):match("^[%d.]+"),
    lazy.count,
    lazy.startuptime,
    #require("yggdrasil.repos").list(),
    require("yggdrasil.franchise").current().words.sites_found
  )
end

-- the region's image for the view in use, from the look picked or the day's, and whether it is a
-- whole figure
local function portrait_path(name)
  return require("yggdrasil.utils").root() .. "/images/portraits/" .. (name or "")
end

local function portrait_image(region, photos, day, advance)
  local pick = photos.pick_of(region)
  if advance then
    pick = ((pick or day) % math.max(1, #actions.looks(region))) + 1
  end
  return actions.image_for(region, world.view().SHOWS_FIGURES == true, day, pick)
end

function M.next_portrait()
  local photos = require("yggdrasil.hud.photos")
  local name = portrait_image(require("yggdrasil.themes").current(), photos, photos.day(), true)
  if name then
    return portrait_path(name)
  end
end

-- Keep photo preferences out of the animation loop. A reload also picks up other instances.
local function portrait_for(state, region)
  local photos = require("yggdrasil.hud.photos")
  local day = photos.day()
  local cached = state.photo
  if
    not cached
    or cached.region ~= region
    or cached.day ~= day
    or cached.version ~= photos.version()
  then
    local name, figure = portrait_image(region, photos, day, false)
    cached = {
      file = portrait_path(name),
      figure = figure,
      day = day,
      version = photos.version(),
      region = region,
    }
    state.photo = cached
  end
  return cached
end

-- a region without its portrait yet, or a terminal that can draw neither pixels nor chafa, goes without
local function portrait_available(file)
  if vim.fn.filereadable(file) == 0 then
    return false
  end
  local terminal = require("yggdrasil.terminal")
  return vim.fn.executable("chafa") == 1 or terminal.awaiting_images() or terminal.can_draw(file)
end

--- The song playing, as the mini player draws it, nil while nothing plays or yggdrasil/music has no
--- now_playing yet.
---@return table|nil
function M.now_playing()
  local ok, music = pcall(require, "yggdrasil.music")
  if not ok or type(music.now_playing) ~= "function" then
    return nil
  end
  local track = music.now_playing()
  if type(track) ~= "table" or not track.title then
    return nil
  end
  return {
    title = track.title,
    artist = track.artist ~= "" and track.artist or nil,
    elapsed = music.elapsed(),
    duration = track.duration,
    playing = track.playing,
    bar = require("yggdrasil.skin").current().music.bar,
  }
end

-- the items may have changed since the HUD was left, so the cursor never points past them
local function clamp_cursor(state)
  state.cursor.items =
    actions.clamp(state.cursor.items, 1, math.max(1, #state.tabs[state.tab].items))
  state.cursor.chest =
    actions.clamp(state.cursor.chest, 1, math.max(1, #(state.chest and state.chest.items or {})))
end

-- the changes arrive and leave with git, so the quest is gathered again and the cursor kept in it
local function gather_quest(state, quest_status)
  state.quest = items.quest_items(quest_status)
  state.cursor.quest = math.max(1, math.min(state.cursor.quest or 1, #state.quest))
  if state.focus == "quest" and #state.quest == 0 then
    state.focus = "items"
  end
end

--- Everything the view draws, from the HUD's state. Keeps the state's cursor inside the items.
---@param state table the HUD's state, its cursor and quest updated in place
---@param selected fun(): table|nil the item under the cursor, asked once the cursor is kept inside
---@param avatar_only? boolean skip all photography, including in compact fallback views
---@return table
function M.build(state, selected, avatar_only)
  clamp_cursor(state)
  local global = state.campaign and state.landing
  local quest_status = global and {} or status()
  if global then
    state.quest = {}
    if state.focus == "quest" then
      state.focus = "items"
    end
  else
    gather_quest(state, quest_status)
  end
  local region = require("yggdrasil.themes").current()
  local words = require("yggdrasil.franchise").current().words
  local photo = not avatar_only and portrait_for(state, region) or nil
  return vim.tbl_extend("force", view_extras(), {
    width = vim.api.nvim_win_get_width(state.win),
    height = vim.api.nvim_win_get_height(state.win),
    tabs = state.tabs,
    tab = state.tab,
    focus = state.focus,
    cursor = state.cursor,
    offset = state.offset,
    chest = state.chest,
    menu = state.menu,
    message = '"' .. require("yggdrasil.hub").message() .. '"',
    character = region.character,
    area = region.title,
    -- the handwritten name under the portrait, when the skin carries a signature
    signature = (require("yggdrasil.skin").current().signature or {}).name,
    hub = words.hub,
    sites = words.sites,
    greeting = greeting(),
    date = tostring(os.date("%A %d %B  ·  %H:%M")),
    date_short = tostring(os.date("%a %d  ·  %H:%M")),
    date_day = tostring(os.date("%a %d")),
    clock = tostring(os.date("%H:%M")),
    session_start = session_start,
    hud = world.lore(),
    stats = state.stats,
    portrait = photo and portrait_available(photo.file) or false,
    figure = photo and photo.figure or false,
    examine = require("yggdrasil.franchise").current().chrome.examine,
    -- every label and hint in the franchise's own words
    words = require("yggdrasil.franchise").lines("hud", { sites = words.sites }),
    status = quest_status,
    quest = state.quest,
    selected = selected(),
    -- how much of the description has typed itself in, nil once it is whole
    typed = state.typed,
    -- how far the glint has run along the selected frame, nil once it settled
    glint = state.glint,
    music = M.now_playing(),
  })
end

return M
