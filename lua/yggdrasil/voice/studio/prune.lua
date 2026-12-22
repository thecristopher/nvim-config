-- Keeps the studio's cache lean: deletes free takes that have a paid version, and takes no role says
-- anymore (dropped fresh ones, a branch's take) once they are a month old. Runs once a day on its
-- own, :Voice prune runs it now and :Voice prune all empties the cache, recorded clips untouched.
local actions = require("yggdrasil.voice.studio.actions")
local approval = require("yggdrasil.approval.actions")
local budget = require("yggdrasil.voice.studio.actions.budget")
local store = require("yggdrasil.voice.studio.store")

local M = {}

-- a take with holes is cached per branch or boss, and lives this long after nobody can name it
local GRACE_S = 30 * 86400

-- marks every take of the sources as a cache name still said, in both models
local function mark_live(names, sources)
  for _, source in ipairs(sources) do
    for _, takes in pairs(source) do
      for _, take in ipairs(takes) do
        names[actions.cache_name(budget.PAID, take)] = true
        names[actions.cache_name(budget.FREE, take)] = true
      end
    end
  end
end

-- what a character answers back to every choice of her scenes, as takes
local function replies(choices)
  local takes = {}
  for _, scenes in pairs(choices or {}) do
    for _, list in pairs(scenes) do
      for _, choice in ipairs(list) do
        table.insert(takes, choice.reply)
      end
    end
  end
  return takes
end

-- every cache name a cast role can still say, by voice, across every franchise with a script
local function live_names()
  local franchises = require("yggdrasil.franchise.actions")
  local library = store.library()
  local live = {}
  for _, name in ipairs(franchises.all_names()) do
    for region, script in pairs(franchises.lore(name).script or {}) do
      if script.voice then
        live[script.voice] = live[script.voice] or {}
        local choices = franchises.lore(name).choices or {}
        mark_live(live[script.voice], { { replies(choices[region]) } })
        if name == "elizabeth" then
          local hero = ({ limbo = "Magik", shadowfell = "Shadowheart", limgrave = "Aelith" })[region]
          if hero then
            local dialogue = require("yggdrasil.franchise.lore.elizabeth.companion")[hero]
            local scenes = require("yggdrasil.franchise.lore.elizabeth.scenes")[hero]
            mark_live(live[script.voice], { { vim.tbl_values(dialogue), vim.tbl_values(scenes) } })
          end
        end
        for _, stage in ipairs(approval.every_stage(script)) do
          local key = name .. "/" .. region .. (stage.stage and "/" .. stage.stage or "")
          mark_live(live[script.voice], { stage.entry.takes or {}, library[key] or {} })
        end
      end
    end
    for _, foe in pairs(franchises.lore(name).foes or {}) do
      live[foe.voice] = live[foe.voice] or {}
      mark_live(live[foe.voice], { foe.takes or {} })
    end
  end
  return live
end

-- the audio files of one voice's folder with their age
local function files_of(dir, now)
  local files = {}
  for name, kind in vim.fs.dir(dir) do
    local stat = kind == "file" and name:match("%.mp3$") and vim.uv.fs_stat(dir .. "/" .. name)
    if stat then
      table.insert(files, { name = name, age_s = now - stat.mtime.sec })
    end
  end
  return files
end

---Deletes what the cache no longer needs.
---@return integer deleted how many files went
function M.run()
  local root = store.root()
  if vim.fn.isdirectory(root) == 0 then
    return 0
  end
  local live = live_names()
  local now = os.time()
  local deleted = 0
  for voice, kind in vim.fs.dir(root) do
    if kind == "directory" then
      local dir = root .. "/" .. voice
      for _, name in ipairs(actions.prune_plan(files_of(dir, now), live[voice] or {}, GRACE_S)) do
        deleted = deleted + (vim.uv.fs_unlink(dir .. "/" .. name) and 1 or 0)
      end
    end
  end
  return deleted
end

---Empties the cache: every voiced take and every fresh take. Clips recorded in the repo and the
---takes banned with :Voice ban stay.
function M.all()
  local banned = store.banned()
  vim.fn.delete(store.root(), "rf")
  if not vim.tbl_isempty(banned) then
    store.save_banned(banned)
  end
end

---Prunes once a day, remembered in the ledger.
function M.daily()
  local ledger = store.ledger()
  if ledger.pruned == ledger.day then
    return
  end
  local root = store.root()
  if vim.fn.isdirectory(root) == 0 then
    return
  end
  local live = live_names()
  local next_dir = vim.fs.dir(root)
  local function step()
    local voice, kind = next_dir()
    if not voice then
      store.update(function(data)
        data.pruned = ledger.day
        return data
      end)
      return
    end
    local dir = root .. "/" .. voice
    if kind == "directory" and vim.fn.isdirectory(dir) == 1 then
      for _, name in
        ipairs(actions.prune_plan(files_of(dir, os.time()), live[voice] or {}, GRACE_S))
      do
        vim.uv.fs_unlink(dir .. "/" .. name)
      end
    end
    vim.defer_fn(step, 5)
  end
  vim.defer_fn(step, 5)
end

return M
