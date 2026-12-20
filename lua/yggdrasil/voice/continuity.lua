-- All decisions are made from the event and the last stored observations.
local M = {}
local scenes = require("yggdrasil.franchise.lore.elizabeth.scenes")
function M.rarity(roll)
  if roll < 0.55 then
    return "common"
  end
  if roll < 0.80 then
    return "unusual"
  end
  if roll < 0.92 then
    return "rare"
  end
  if roll < 0.98 then
    return "epic"
  end
  return "legendary"
end

function M.mood(role, ctx)
  if ctx.hour and ctx.hour < 5 then
    return "sleepy"
  end
  if role.until_time and role.until_time > ctx.time then
    return role.mood
  end
  if ctx.stage == "devoted" then
    return "affectionate"
  end
  return "relaxed"
end

-- The first two readers respond to each other's specific drawings. Magik can
-- add a paper doorway to either completed story.
function M.chapter(data, hero)
  local author = ({ Shadowheart = "Triss", Triss = "Shadowheart" })[hero]
  if (data.roles[hero].margin or 0) < 3 then
    for name, other in pairs(data.roles) do
      if name ~= hero and (not author or author == name) and other.page == 3 then
        return "margin"
      end
    end
  end
  return "page"
end

function M.observe(data, hero, moment, ctx, event)
  local role = data.roles[hero]
  local mood = ({
    trial_passed = "proud",
    committed = "proud",
    editor_plugin = "playful",
    editor_todo = "focused",
    editor_done = "proud",
    spirit_review = "focused",
    boss_felled = "proud",
    song_noticed = "playful",
  })[moment]
  if moment == "trial_failed" then
    local n = role.suites[ctx.project]
    mood = n >= 5 and "worried" or n >= 3 and "frustrated" or "focused"
    role.started = role.started or {}
    role.started[ctx.project] = role.started[ctx.project] or ctx.time
    if ctx.failed_case and role.last_fixed and role.last_fixed[ctx.project] == ctx.failed_case then
      if n == 1 then
        event = "regression"
      end
      role.last_fixed[ctx.project] = nil
    end
  elseif moment == "trial_passed" then
    if role.started and role.started[ctx.project] then
      if ctx.time - role.started[ctx.project] >= 86400 then
        event = "long_fight"
      end
      role.started[ctx.project] = nil
    end
    if ctx.previous_case and ctx.repeated and not event then
      event = "fixed"
    end
    if ctx.previous_case then
      role.last_fixed = role.last_fixed or {}
      role.last_fixed[ctx.project] = ctx.previous_case
    end
  elseif moment == "editor_done" then
    event = "todo_done"
  elseif moment == "song_noticed" and ctx.song then
    for name, other in pairs(data.roles) do
      if not event and name ~= hero and other.song == ctx.song then
        event = "shared_song"
      end
    end
    if not event and ctx.hour and ctx.hour < 5 then
      event = "night_song"
    end
  elseif moment == "morning" and ctx.day then
    -- Only advance on distinct mornings. The second reader replies to an actual finished page.
    if not role.last or event then
      role.day = ctx.day
    end
    if role.day ~= ctx.day then
      local prefix = M.chapter(data, hero)
      if (role[prefix] or 0) < 3 then
        role[prefix] = (role[prefix] or 0) + 1
        role.day = ctx.day
        event = prefix .. role[prefix]
      end
    end
  elseif moment == "editor_idle" then
    if (role.heard or 0) < (ctx.tier or 0) then
      role.heard = (role.heard or 0) + 1
      return "bond" .. role.heard, "rare"
    end
    local rarity = M.rarity(ctx.roll or 0)
    local base = M.mood(role, ctx)
    local choice = rarity == "common" and base or "aside_" .. rarity
    if rarity == "legendary" and role.legendary then
      choice = base
    end
    if role.recent and role.recent[choice] and ctx.time - role.recent[choice] < 86400 then
      return nil
    end
    role.recent = role.recent or {}
    role.recent[choice] = ctx.time
    if choice == "aside_legendary" then
      role.legendary = true
    end
    return choice, choice == base and "common" or rarity
  end
  if mood then
    role.mood = mood
    role.until_time = ctx.time + 1800
  end
  return event
end

function M.line(hero, key)
  return scenes[hero] and scenes[hero][key]
end
return M
