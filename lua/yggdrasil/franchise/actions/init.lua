-- Which franchise the config speaks: a new one every week, or the one chosen for this week.
-- Every folder in lua/yggdrasil/franchise/lore/ is a franchise, dropping one in is all it takes.
local M = {}

-- the fallback for anything unknown
M.DEFAULT = "elden_ring"

local discovered, playable

--- Lists every franchise found in the lore folder, the ones waiting for an opt in included,
--- sorted so the weekly rotation is stable.
---@return string[]
function M.all_names()
  if discovered then
    return discovered
  end
  local seen, names = {}, {}
  for _, path in
    ipairs(vim.api.nvim_get_runtime_file("lua/yggdrasil/franchise/lore/*/init.lua", true))
  do
    local name = vim.fs.basename(vim.fs.dirname(path))
    if not seen[name] then
      seen[name] = true
      table.insert(names, name)
    end
  end
  table.sort(names)
  discovered = names
  return names
end

--- Tells whether a franchise is played here: always, unless its lore asks for an opt in that
--- the opted list does not give.
---@param lore { name: string, opt_in?: boolean }
---@param opted string[]|nil names opted in, like vim.g.yggdrasil_opt_in
---@return boolean
function M.plays(lore, opted)
  return not lore.opt_in or vim.tbl_contains(opted or {}, lore.name)
end

--- Lists the franchises this config plays: every folder, minus the opt in ones nobody opted
--- into with vim.g.yggdrasil_opt_in.
---@return string[]
function M.names()
  if playable then
    return playable
  end
  playable = vim.tbl_filter(function(name)
    return M.plays(require("yggdrasil.franchise.lore." .. name), vim.g.yggdrasil_opt_in)
  end, M.all_names())
  return playable
end

--- Forgets the franchises found so far, so a freshly created one shows up.
function M.rediscover()
  discovered, playable = nil, nil
end

--- Returns the franchise name when it exists, the default otherwise.
---@param name string|nil
---@return string
function M.resolve(name)
  return vim.tbl_contains(M.names(), name) and name or M.DEFAULT
end

--- Returns everything a franchise brings: regions, bosses, weather, banners, words and skin.
---@param name string|nil franchise name
---@return table lore
function M.lore(name)
  -- an opt in franchise still loads by name, for checkhealth and the specs
  local known = vim.tbl_contains(M.all_names(), name) and name or M.DEFAULT
  return (require("yggdrasil.franchise.lore." .. known))
end

--- Counts days since the epoch for a calendar date, the same in every timezone.
---@param date { year: integer, month: integer, day: integer }
---@return integer
function M.day_number(date)
  -- noon keeps daylight saving shifts from landing the date on its neighbor
  return math.floor(
    os.time({ year = date.year, month = date.month, day = date.day, hour = 12 }) / 86400
  )
end

--- Counts weeks since the epoch, each one starting on a Monday.
---@param date { year: integer, month: integer, day: integer }
---@return integer
function M.week_number(date)
  -- the epoch fell on a Thursday, three days after its week's Monday
  return math.floor((M.day_number(date) + 3) / 7)
end

--- Returns the Monday a date's week starts on, the key every weekly pick is saved under.
---@param date { year: integer, month: integer, day: integer }
---@return string date as YYYY-MM-DD
function M.week_of(date)
  local days_since_monday = (M.day_number(date) + 3) % 7
  local noon = os.time({ year = date.year, month = date.month, day = date.day, hour = 12 })
  return tostring(os.date("%Y-%m-%d", noon - days_since_monday * 86400))
end

--- Returns the franchise for a date's week, rotating through all of them one week at a time,
--- so there is time to live in each world.
---@param date { year: integer, month: integer, day: integer }
---@param names string[]|nil franchises to rotate through, every discovered one by default
---@return string franchise name
function M.of_the_week(date, names)
  names = names or M.names()
  return names[M.week_number(date) % #names + 1]
end

--- Returns the franchise and region a rotation hands a date's week, taking turns one week at a
--- time, so the same characters come back every other week.
---@param date { year: integer, month: integer, day: integer }
---@param rotation any like { "elizabeth/moonrise_towers", "elizabeth/limgrave" }
---@return { franchise: string, region: string }|nil nil without a rotation or with a malformed turn
function M.rotation_of_the_week(date, rotation)
  if type(rotation) ~= "table" or #rotation == 0 then
    return nil
  end
  local turn = rotation[M.week_number(date) % #rotation + 1]
  local franchise, region = tostring(turn):match("^([%w_]+)/([%w_]+)$")
  if not franchise then
    return nil
  end
  return { franchise = franchise, region = region }
end

--- Writes a choice so it only holds for the week it was made.
---@param week string the week's Monday as YYYY-MM-DD
---@param name string franchise name
---@return string
function M.encode_choice(week, name)
  return week .. " " .. name
end

--- Reads a saved choice back, nil when it was made another week or names nothing known.
---@param line string|nil saved line
---@param week string this week's Monday as YYYY-MM-DD
---@return string|nil franchise name
function M.choice_for(line, week)
  local saved_week, name = (line or ""):match("^(%S+)%s+(%S+)$")
  if saved_week ~= week or not vim.tbl_contains(M.names(), name) then
    return nil
  end
  return name
end

--- Turns a name typed by a person into a folder name: lowercase words joined by underscores.
---@param text string like "Silent Hill"
---@return string|nil name like "silent_hill", nil when nothing usable is left
function M.slug(text)
  local slug = vim.trim(text or ""):lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
  return slug ~= "" and slug or nil
end

--- Turns a folder name back into a title.
---@param name string like "silent_hill"
---@return string like "Silent Hill"
function M.title(name)
  return (
    name:gsub("_", " "):gsub("(%a)([%w]*)", function(first, rest)
      return first:upper() .. rest
    end)
  )
end

--- Fills the template's placeholders for a new franchise.
---@param text string template file contents
---@param name string folder name
---@return string
function M.fill_template(text, name)
  return (text:gsub("__name__", name):gsub("__title__", M.title(name)))
end

--- Fills a line's holes, like {character} or {branch}, leaving the ones it has no value for.
---@param text string
---@param vars table<string, any>|nil
---@return string
function M.fill(text, vars)
  return (
    text:gsub("{(%w+)}", function(name)
      local value = (vars or {})[name]
      return value ~= nil and tostring(value) or nil
    end)
  )
end

--- Returns what a franchise says for a key: its own line, or the plain one when it has none.
--- A line that is a list picks one of its entries.
---@param lines table<string, string|string[]>|nil the lore's lines
---@param defaults table<string, string|string[]> the plain lines
---@param key string like "commit.drafting"
---@param vars table<string, any>|nil values for the holes
---@param roll number|nil between 0 and 1, which entry of a list to say, the first by default
---@return string
function M.line(lines, defaults, key, vars, roll)
  local text = (lines or {})[key] or defaults[key] or key
  if type(text) == "table" then
    text = text[math.min(#text, math.floor((roll or 0) * #text) + 1)] or key
  end
  return M.fill(text, vars)
end

return M
