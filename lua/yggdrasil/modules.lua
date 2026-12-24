-- The modules the Yggdrasil engine sets up, in the order they need each other, and the choice of
-- which ones a config wants. Pure logic only.
local M = {}

---@class YggdrasilModuleOpts
---@field only? string[] set up only these, plus the required ones
---@field skip? string[] never set these up

-- every other module reads the world, its skin and the animation clock, so these always run
M.REQUIRED = { "franchise", "skin", "motion" }

-- the setup order: settings first so every switch is set before a module reads it, franchise next
-- since everything reads it, leader and later last since they bind and queue what the others defined
M.ORDER = {
  "settings",
  "franchise",
  "sigils",
  "skin",
  "signature",
  "chrome",
  "terminal",
  "tab_title",
  "neovide",
  "title",
  "opening",
  "sound",
  "repos",
  "motion",
  "banner",
  "boss",
  "conflicts",
  "branch_fight",
  "bestiary",
  "phantom",
  "zones",
  "snapshot",
  "hub",
  "approval",
  "ladder",
  "voice",
  "drift",
  "pixel",
  "hud",
  "fog",
  "messages",
  "trial",
  "tasks",
  "runes",
  "ecg",
  "heartbeat",
  "map",
  "results",
  "chronicle",
  "feats",
  "wrapped",
  "season",
  "expedition",
  "ci",
  "reviews",
  "jira",
  "standup",
  "logins",
  "threads",
  "tree",
  "rest",
  "trace",
  "music",
  "links",
  "claude_ui",
  "desktop",
  "claude_panel",
  "summon",
  "combat",
  "cinema",
  "resize",
  "desk",
  "agents",
  "memory",
  "campaign",
  "quest",
  "queue",
  "workbench",
  "instinct",
  "next",
  "keys",
  "plugin_audit",
  "leader",
  "later",
}

-- Live stopping is opt-in. Legacy modules still require an editor restart.
M.MANAGED = { keys = true, agents = true }

-- Dependencies here require successful setup, not just a require of another module's functions.
-- Add a dependency only when a module needs the other's initialized runtime.
M.DEPENDENCIES = {
  skin = { "franchise" },
  signature = { "skin" },
  chrome = { "skin" },
  quest = { "memory" },
  queue = { "memory" },
}

--- Returns a module's setup dependencies without exposing the registry.
---@param name string
---@return string[]
function M.dependencies(name)
  return vim.deepcopy(M.DEPENDENCIES[name] or {})
end

local function set(list)
  local lookup = {}
  for _, name in ipairs(list or {}) do
    lookup[name] = true
  end
  return lookup
end

--- The modules to set up, in order: every one by default, only the ones named in `only`, never
--- the ones named in `skip`, and always the required ones.
---@param opts YggdrasilModuleOpts|nil
---@return string[]
function M.selected(opts)
  opts = opts or {}
  local only = opts.only and set(opts.only) or nil
  local skip, required = set(opts.skip), set(M.REQUIRED)
  local wanted = {}
  for _, name in ipairs(M.ORDER) do
    if required[name] or ((not only or only[name]) and not skip[name]) then
      wanted[name] = true
    end
  end
  local function include(name)
    for _, dependency in ipairs(M.dependencies(name)) do
      if not skip[dependency] and not wanted[dependency] then
        wanted[dependency] = true
        include(dependency)
      end
    end
  end
  for _, name in ipairs(M.ORDER) do
    if wanted[name] then
      include(name)
    end
  end
  local chosen = {}
  for _, name in ipairs(M.ORDER) do
    if wanted[name] then
      table.insert(chosen, name)
    end
  end
  return chosen
end

--- The names in a list that are not Yggdrasil modules, so a typo fails loudly.
---@param names string[]|nil
---@return string[]
function M.unknown(names)
  local known = set(M.ORDER)
  local unknown = {}
  for _, name in ipairs(names or {}) do
    if not known[name] then
      table.insert(unknown, name)
    end
  end
  return unknown
end

return M
