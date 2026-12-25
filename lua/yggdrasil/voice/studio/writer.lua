-- Asks the background writer for fresh takes in a role's voice, from its voice sheet and
-- the takes it already has, and keeps them in the studio's library.
local store = require("yggdrasil.voice.studio.store")
local writer = require("yggdrasil.voice.studio.actions.writer")

local M = {}

local writing = false

local function sheet(franchise, character)
  local path = ("%s/docs/voices/%s.md"):format(require("yggdrasil.utils").root(), franchise)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and writer.sheet_section(table.concat(lines, "\n"), character) or nil
end

-- every take a moment already has, banned ones too, so a paraphrase of any never joins
local function known(role, fresh, seeds)
  local all = {}
  for _, moment in ipairs(role.order) do
    all[moment] = vim.list_extend(vim.deepcopy(role.takes[moment] or {}), fresh[moment] or {})
    vim.list_extend(all[moment], role.banned or {})
  end
  for key, seed in pairs(seeds) do
    all[key] = vim.list_extend({ seed }, fresh[key] or {})
    vim.list_extend(all[key], role.banned or {})
  end
  all.affinity_banter = fresh.affinity_banter or {}
  return all
end

local variants = require("yggdrasil.voice.studio.variants")
local scene = require("yggdrasil.voice.studio.actions.scene")
local author = require("yggdrasil.voice.studio.author")

-- Only event names are remembered. No project paths, ticket text or branch names.
local memory = require("yggdrasil.voice.studio.memory")
local history = {}
--- Record an eligible event for the next writing session.
---@param role table
---@param moment string
function M.observe(role, moment)
  if role and role.region then
    return memory.note(role, moment)
  end
  if not role or not role.takes[moment] then
    return
  end
  local seen = history[role.key] or {}
  table.insert(seen, 1, moment)
  history[role.key] = vim.list_slice(seen, 1, 8)
end

local function next_scenes(role, seeds, visited, fresh, last)
  local keys = vim.tbl_keys(seeds)
  local victories = role.region and role.region.pr_victories or {}
  local imminent = last == "pushed"
    or last == "committed"
    or last == "ci_passed"
    or last == "pr_drafting"
  local next_line = imminent and next(victories) and victories[require("yggdrasil.boss").guard()]
  local function rank(key)
    if seeds[key] == next_line then
      return 1
    end
    if visited[key] then
      return 2
    end
    return 3
  end
  table.sort(keys, function(a, b)
    local x, y = rank(a), rank(b)
    if x == y then
      return a < b
    end
    return x < y
  end)
  return writer.moments_to_write(keys, fresh, 3)
end

--- Choose events and scenes for the existing batch allowance.
---@param role table
---@param fresh table
---@return string[], string, table
function M.plan(role, fresh)
  local seeds = variants.seeds(role)
  local recall, visited, recent = memory.recall(role, seeds)
  local seen = role.region and recent or history[role.key] or {}
  local moments = writer.moments_to_write(role.order, fresh, writer.MOMENTS_PER_RUN)
  if seen[1] and not vim.tbl_contains(moments, seen[1]) then
    table.insert(moments, 1, seen[1])
  end
  local pairs = role.franchise == "elizabeth"
    and require("yggdrasil.franchise.lore.elizabeth.banter")[role.character]
  local affinity = role.region and require("yggdrasil.approval").affinity(role.region) or 0
  local extra = ("Story stage %s. Lifetime affinity %d. Recent events, newest first: %s. Use these for tone only. Keep ordinary lines non-suggestive."):format(
    role.stage or "initial",
    affinity,
    table.concat(seen, ", ")
  )
  if
    pairs
    and vim.g.yggdrasil_banter ~= false
    and affinity >= require("yggdrasil.voice.banter").threshold
  then
    table.insert(moments, scene.key)
    extra = extra .. "\n" .. scene.brief(pairs)
  end
  extra = extra .. recall
  for _, key in ipairs(next_scenes(role, seeds, visited, fresh, seen[1])) do
    table.insert(moments, key)
    extra = extra
      .. "\n"
      .. key
      .. " rewrite this exact scene in character. Preserve meaning, objects, outcome and exact placeholders, add none: "
      .. seeds[key]
  end
  return moments, extra, seeds
end

---Whether a run is on its way, so two never ask for the same moments.
---@return boolean
function M.busy()
  return writing
end

---Asks the writer for one fresh take per moment for the role's moments with the fewest, and adds the
---answer to the library.
---@param role { key: string, franchise: string, character: string, world: string, bond?: string, voice?: string, takes: table<string, string[]>, banned: string[], order: string[], language?: string }
---@param cb fun(added: integer) called on the main loop with how many takes joined the library
function M.write(role, cb)
  if writing then
    return cb(0)
  end
  writing = true
  local fresh = store.library()[role.key] or {}
  local moments, extra, seeds = M.plan(role, fresh)
  local prompt = writer.prompt({
    character = role.character,
    world = role.world,
    sheet = sheet(role.franchise, role.character),
    bond = role.bond,
    moments = moments,
    takes = role.takes,
    fresh = fresh,
    banned = role.banned,
    language = role.language,
    context = require("yggdrasil.voice.actions").context(os.date("*t") --[[@as osdate]]),
    extra = extra,
  })
  author.run(prompt, function(res)
    writing = false
    local new = res.code == 0
        and writer.parse(
          res.stdout,
          moments,
          known(role, fresh, seeds),
          role.language ~= nil,
          seeds
        )
      or {}
    if vim.tbl_isempty(new) then
      return cb(0)
    end
    store.update_library(function(library)
      library[role.key] = writer.merge(library[role.key], new, function(take)
        return role.voice ~= nil and store.cached(role.voice, take) ~= nil
      end)
      return library
    end, function(ok)
      cb(ok and vim.tbl_count(new) or 0)
    end)
  end)
end

return M
