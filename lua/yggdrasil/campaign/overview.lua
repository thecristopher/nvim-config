-- One snapshot per landing screen. Keep the mapping from project hashes to paths in Neovim.
local M = {}
local repos = require("yggdrasil.repos")
local store = require("yggdrasil.campaign.store")

function M.load(refresh)
  local snapshot = { active = {}, by_path = {}, paths = repos.list(12) }
  local projects, paths = {}, {}
  for _, dir in ipairs(snapshot.paths) do
    local key = vim.fn.sha256(dir)
    paths[key] = dir
    table.insert(projects, key)
  end
  if #projects > 0 and store.exists() then
    store.request(nil, { op = "overview", projects = projects }, function(data)
      for _, quest in ipairs(data.active) do
        local dir = paths[quest.project]
        if dir then
          quest.dir = dir
          snapshot.by_path[dir] = quest
          table.insert(snapshot.active, quest)
        end
      end
      snapshot.memory = data.memory
      refresh()
    end)
  end
  return snapshot
end

function M.reaction(memory, hero)
  if not memory or memory.hero == hero or not hero then
    return
  end
  local stories = require("yggdrasil.voice.story_registry")
  if not stories.has(memory.hero) then
    return
  end
  local key = memory.failures > 1 and "campaign_recovered" or "campaign_return"
  local line = stories.writing(hero, key)
  if line then
    return (
      line:gsub(
        "{(%w+)}",
        { ticket = memory.ticket, other = memory.hero, count = tostring(memory.failures) }
      )
    )
  end
end

function M.travel(dir, q)
  if not repos.is_repo(dir) then
    return vim.notify("Project unavailable · " .. dir, vim.log.levels.WARN, { title = "Quests" })
  end
  repos.open(dir, nil, q and (q.ticket .. " · " .. q.stage) or nil)
end

--- The tickets open across every project, only the kinds that have some. The reviews count themselves
--- in the list under it.
---@param active integer
---@param blocked integer
---@return string empty when no ticket is open
function M.summary(active, blocked)
  local parts = {}
  for _, part in ipairs({
    { active, "active" },
    { blocked, "blocked" },
  }) do
    if part[1] > 0 then
      table.insert(parts, ("%d %s"):format(part[1], part[2]))
    end
  end
  return table.concat(parts, "  ·  ")
end

--- The landing screen's items: what to open first, and every quest across projects.
---@param snapshot table
---@param queued? boolean true when the queue already leads with the quests and the reviews
---@return table[] home, table[] quests
function M.items(snapshot, queued)
  local home, quests = {}, {}
  local folder = {
    icon = "＋",
    name = "Open folder",
    slot = "Projects",
    desc = "Choose another project",
    use = repos.open_folder,
  }
  local blocked = 0
  for _, q in ipairs(snapshot.active) do
    local item = {
      name = q.ticket .. " · " .. q.stage,
      icon = q.stage == "blocked" and "◇" or "◆",
      slot = q.role,
      desc = vim.fn.fnamemodify(q.dir, ":~") .. " · " .. q.branch .. " · " .. q.role,
      use = function()
        M.travel(q.dir, q)
      end,
    }
    table.insert(quests, item)
    if q.stage == "blocked" then
      blocked = blocked + 1
    elseif #home == 0 and not queued then
      table.insert(home, item)
    end
  end
  table.insert(home, folder)
  if #quests == 0 then
    table.insert(quests, folder)
  end
  local reviews = package.loaded["yggdrasil.reviews"]
  local inbox = not queued and reviews and reviews.hub_item()
  if inbox then
    table.insert(home, inbox)
  end
  snapshot.summary = M.summary(#snapshot.active - blocked, blocked)
  return home, quests
end
return M
