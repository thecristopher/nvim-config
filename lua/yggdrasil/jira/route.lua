-- Finds the clone a ticket is worked in. A Jira project can span many repositories, so its prefix
-- alone only suggests one.
local actions = require("yggdrasil.jira.actions.route")

local M = {}

-- clones found through a ticket's fields, so a second visit does not ask Jira again
local linked = {}
-- only the latest ticket asked for travels, an answer that arrives late is dropped
local asked = 0

local function analyzed(key, clones)
  local dir = require("yggdrasil.desk").state_dir()
  local path = dir and ("%s/analyses/%s.json"):format(dir, key)
  local analysis = path and require("yggdrasil.utils").read_json_state(path)
  return actions.from_analysis(analysis, clones)
end

local function read_fields(cfg, key, done)
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      return done(nil, err)
    end
    call(
      "GET",
      ("issue/%s?fields=summary,labels,description"):format(key),
      nil,
      function(data, problem)
        done(data and data.fields, problem)
      end
    )
  end)
end

local function from_ticket(cfg, key, clones, done)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_jira_route",
    title = "Jira",
    message = "Finding the repository of " .. key,
  })
  read_fields(cfg, key, function(fields, problem)
    local dir = actions.from_fields(fields, clones)
    linked[key] = dir
    if problem then
      task:fail(problem)
    else
      task:done(dir and (key .. " lives in " .. vim.fs.basename(dir)) or "Choose its repository")
    end
    done(dir)
  end)
end

-- an analysis clones what it needs, and the background scan may not know that clone yet
local function with_new_clones(repos)
  local clones = vim.list_slice(repos.list())
  local cfg = require("yggdrasil.desk").config()
  local folder = cfg and vim.fn.expand(cfg.repos_dir)
  if not folder then
    return clones
  end
  for _, name in ipairs(require("yggdrasil.utils").list_dir(folder)) do
    local dir = folder .. "/" .. name
    if not vim.tbl_contains(clones, dir) and repos.is_repo(dir) then
      table.insert(clones, dir)
    end
  end
  return clones
end

--- Finds a ticket's clone: the one chosen for it, its Desk analysis, then its own title, labels
--- and links. A fresh search skips what was found before, since an analysis just wrote in the ticket.
---@param key string
---@param opts { chosen?: string, connection?: table, fresh?: boolean }
---@param done fun(dir: string|nil) nil when nothing names a single clone
function M.find(key, opts, done)
  asked = asked + 1
  local turn = asked
  local repos = require("yggdrasil.repos")
  if opts.chosen and repos.is_repo(opts.chosen) then
    return done(opts.chosen)
  end
  local clones = with_new_clones(repos)
  local known = analyzed(key, clones) or (not opts.fresh and linked[key] or nil)
  if known and repos.is_repo(known) then
    return done(known)
  end
  if not opts.connection then
    return done(nil)
  end
  from_ticket(opts.connection, key, clones, function(dir)
    if turn == asked then
      done(dir)
    end
  end)
end

return M
