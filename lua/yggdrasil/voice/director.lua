-- Remember facts, never file contents or branch names. Reactions borrow the normal voice queue.
local M = {}
local path = vim.fn.stdpath("state") .. "/yggdrasil_companions.json"
local stories = require("yggdrasil.voice.story_registry")
local continuity = require("yggdrasil.voice.continuity")
local tracked = {
  quest_delegated = true,
  quest_reviewed = true,
  quest_resolved = true,
  editor_done = true,
  trial_passed = true,
  trial_failed = true,
  committed = true,
  morning = true,
  region_arrived = true,
  song_noticed = true,
  boss_felled = true,
  spirit_review = true,
  editor_idle = true,
  editor_plugin = true,
  editor_todo = true,
}
local function remember(data, entry)
  data.gallery = data.gallery or {}
  table.insert(data.gallery, 1, entry)
  data.gallery[41] = nil
end

-- Keep suite streaks even when the runner cannot identify an individual failure.
function M.advance(data, hero, moment, ctx)
  if not stories.has(hero) then
    return
  end
  data.roles = data.roles or {}
  local role = data.roles[hero] or { commits = 0 }
  data.roles[hero] = role
  local event
  local away = role.last and ctx.time - role.last or 0
  local switched = data.previous and data.previous ~= hero
  if away >= 86400 and ctx.tier then
    role.returning = { other = switched and data.previous, at = ctx.time }
  end
  if moment:match("^quest_") then
    event = moment
  elseif moment == "morning" or moment == "region_arrived" then
    local visit = role.returning
    role.returning = nil
    if visit and ctx.time - visit.at < 3600 and (ctx.tier or 0) > 0 then
      event = (visit.other and "handoff" or "return") .. ctx.tier
      event = event .. stories.handoff_suffix(visit.other)
      if visit.other then
        data.shared_win = nil
      end
      role.day = ctx.day
    elseif away >= 7 * 86400 then
      event = "returned"
    elseif switched and (moment == "morning" or role.last) then
      event = data.shared_win == data.previous and "rival" or "handoff"
      event = event .. stories.handoff_suffix(data.previous)
      data.shared_win = nil
    elseif
      moment == "morning"
      and role.win_at
      and ctx.time - role.win_at >= 6 * 3600
      and ctx.time - role.win_at < 48 * 3600
    then
      event = "aftermath"
      role.win_at = nil
    end
  elseif moment == "trial_failed" or moment == "trial_passed" then
    role.suites = role.suites or {}
    role.failures = role.failures or {}
    local prior = role.failures[ctx.project]
    local count = role.suites[ctx.project] or 0
    if moment == "trial_failed" then
      count = count + 1
      role.suites[ctx.project] = count
      event = ({ [3] = "third", [5] = "fifth" })[count]
      local n = prior and prior.key == ctx.failed_case and prior.count + 1 or 1
      role.failures[ctx.project] = ctx.failed_case and { key = ctx.failed_case, count = n } or nil
      if ctx.failed_case then
        event = ({ [3] = "repeat_case", [5] = "repeat_five" })[n] or event
      end
    else
      ctx = vim.tbl_extend(
        "force",
        ctx,
        { previous_case = prior and prior.key, repeated = prior and prior.count >= 2 }
      )
      role.suites[ctx.project] = nil
      role.failures[ctx.project] = nil
      if count >= 3 then
        local stage = "recovered_" .. (ctx.stage or "")
        event = stories.writing(hero, stage) and stage or "recovered"
        role.win_at = ctx.time
        data.shared_win = hero
      end
    end
  elseif moment == "spirit_review" then
    role.reviews = (role.reviews or 0) + 1
    if role.reviews == 1 or role.reviews % 5 == 0 then
      local stage = "review_" .. (ctx.stage or "guarded")
      event = stories.writing(hero, stage) and stage or "review_guarded"
    end
  elseif moment == "committed" then
    role.commits = role.commits + 1
    if role.commits == 100 then
      event = "century"
    elseif ctx.hour < 5 and ctx.roll < 0.25 then
      event = "night"
    end
  elseif moment == "boss_felled" then
    role.victory = ctx.song
  elseif moment == "song_noticed" and ctx.song then
    if ctx.song == role.victory then
      event = "win"
    elseif ctx.song == role.song then
      event = "song"
    end
    role.song = ctx.song
  else
    event = ({ editor_idle = "idle", editor_todo = "comment", editor_plugin = "plugin" })[moment]
  end
  local rarity
  event, rarity = continuity.observe(data, hero, moment, ctx, event)
  data.previous = hero
  role.last = ctx.time
  local line = event and (continuity.line(hero, event) or stories.writing(hero, event)) or nil
  if line or moment == "boss_felled" then
    remember(data, {
      hero = hero,
      event = event or moment,
      at = ctx.time,
      rarity = rarity,
      mood = continuity.mood(role, ctx),
    })
  end
  return line
end

function M.take(region, moment, vars)
  local hero = region.character
  if not stories.has(hero) or not tracked[moment] or vim.g.yggdrasil_director == false then
    return
  end
  local song
  if moment == "boss_felled" or moment == "song_noticed" then
    local music = package.loaded["yggdrasil.music"]
    local track = music and music.now_playing()
    if track and track.playing then
      song = vim.fn.sha256(track.artist .. "|" .. track.title)
    end
  end
  local stage, tier = require("yggdrasil.approval").progress(region)
  local ctx = {
    time = os.time(),
    day = os.date("%Y-%m-%d"),
    hour = tonumber(os.date("%H")),
    roll = math.random(),
    song = song,
    stage = stage,
    tier = tier,
    failed_case = vars.failed_case,
    project = vim.fn.sha256(vars.trial_root or require("yggdrasil.git").repo() or ""),
  }
  local result
  require("yggdrasil.state").update(path, function(data)
    local line = M.advance(data, hero, moment, ctx)
    return data, line
  end, function(ok, line)
    if ok then
      result = line
    end
  end)
  -- If another instance owns the lock, keep the usual line and save the facts asynchronously.
  return result
end

function M.upcoming(role)
  local hero = role.character
  if not stories.has(hero) or vim.g.yggdrasil_director == false then
    return {}
  end
  local data = require("yggdrasil.utils").read_json_state(path) or {}
  local memory = (data.roles or {})[hero]
  if not memory then
    return {}
  end
  local lines = {}
  local root = require("yggdrasil.git").repo()
  local streak = root and (memory.suites or {})[vim.fn.sha256(root)] or 0
  local preview
  if streak == 2 then
    preview = stories.writing(hero, "third")
  elseif streak >= 3 then
    preview = stories.writing(hero, "recovered_" .. (role.stage or ""))
      or stories.writing(hero, "recovered")
  end
  if preview then
    table.insert(lines, preview)
  end
  local key = stories.chapters(hero) and continuity.chapter(data, hero)
  local next_line = key and continuity.line(hero, key .. ((memory[key] or 0) + 1))
  if next_line then
    table.insert(lines, next_line)
  end
  return lines
end

function M.gallery()
  local entries = (require("yggdrasil.utils").read_json_state(path) or {}).gallery or {}
  local lines = {}
  for _, entry in ipairs(entries) do
    local text = continuity.line(entry.hero, entry.event)
      or stories.writing(entry.hero, entry.event)
    local body = text and require("yggdrasil.voice.studio.actions").plain(text)
      or (entry.event == "boss_felled" and "Boss defeated" or "Earlier memory")
    table.insert(
      lines,
      ("%s  %s  ·  %s"):format(
        os.date("%b %d", entry.at),
        entry.hero .. " · " .. (entry.rarity or entry.mood or "memory"),
        body
      )
    )
  end
  if #lines == 0 then
    lines[1] = "No milestones yet. Your next victory belongs here."
  end
  local win =
    require("yggdrasil.ui.panel").open({ title = "Companion memories", width = 108, lines = lines })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
end

function M.setup(group)
  local focused = true
  local last = vim.uv.now()
  local touched = last
  local function aside(moment)
    local now = vim.uv.now()
    if
      not focused
      or vim.g.yggdrasil_director == false
      or vim.g.yggdrasil_voice == false
      or now - last < 900000
      or #vim.api.nvim_list_uis() == 0
    then
      return
    end
    if not stories.has(require("yggdrasil.themes").current().character) then
      return
    end
    last = now
    require("yggdrasil.voice").say(moment)
  end
  local api = vim.api
  api.nvim_create_autocmd({ "FocusLost", "FocusGained" }, {
    group = group,
    callback = function(ev)
      focused = ev.event == "FocusGained"
      touched = vim.uv.now()
    end,
  })
  api.nvim_create_autocmd({ "CursorMoved", "InsertLeave" }, {
    group = group,
    callback = function()
      touched = vim.uv.now()
    end,
  })
  api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
    group = group,
    callback = function(ev)
      local b = ev.buf
      if
        vim.bo[b].buftype ~= ""
        or vim.g.yggdrasil_director == false
        or api.nvim_buf_get_offset(b, api.nvim_buf_line_count(b)) > 262144
      then
        vim.b[b].ygg_todos = nil
        return
      end
      local count = 0
      for _, line in ipairs(api.nvim_buf_get_lines(b, 0, -1, false)) do
        if line:find("TODO", 1, true) then
          count = count + 1
        end
      end
      local old = vim.b[b].ygg_todos
      vim.b[b].ygg_todos = count
      if
        ev.event == "BufWritePost"
        and old
        and old ~= count
        and b == api.nvim_get_current_buf()
      then
        aside(count < old and "editor_done" or "editor_todo")
      end
    end,
  })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "LazyInstall",
    callback = function()
      aside("editor_plugin")
    end,
  })
  local motion = require("yggdrasil.motion")
  if M.idle then
    M.idle:stop()
  end
  M.idle = motion.loop({
    interval = 30000,
    on_tick = function()
      local elapsed = vim.uv.now() - touched
      if elapsed >= 60000 and elapsed < 90000 and vim.fn.mode() == "n" and vim.bo.buftype == "" then
        aside("editor_idle")
      end
    end,
  })
  api.nvim_create_user_command("YggMemories", M.gallery, { desc = "Recent companion milestones" })
end
return M
