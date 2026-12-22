-- Picks the franchise the whole config speaks: a new one every week, pinned with
-- vim.g.yggdrasil_franchise, taking turns from vim.g.yggdrasil_rotation, or switched with
-- :Franchise until the week ends.
local actions = require("yggdrasil.franchise.actions")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_franchise"
local active

--- Returns this week's Monday as YYYY-MM-DD, the key the franchise and the region are kept under.
---@return string
function M.week()
  return actions.week_of(os.date("*t") --[[@as osdate]])
end

local function read_choice()
  local ok, lines = pcall(vim.fn.readfile, state_file, "", 1)
  return ok and actions.choice_for(lines[1], M.week()) or nil
end

-- a season's franchise only stands in for the one of the week, a choice made with :Franchise wins
local function season_pick()
  local ok, name = pcall(function()
    return require("yggdrasil.season").franchise()
  end)
  return ok and vim.tbl_contains(actions.names(), name) and name or nil
end

--- Returns this week's turn of vim.g.yggdrasil_rotation, nil without one or when its franchise
--- does not play on this machine.
---@return { franchise: string, region: string }|nil
function M.rotation()
  local turn =
    actions.rotation_of_the_week(os.date("*t") --[[@as osdate]], vim.g.yggdrasil_rotation)
  if not (turn and vim.tbl_contains(actions.names(), turn.franchise)) then
    return nil
  end
  return turn
end

local function rotation_pick()
  local turn = M.rotation()
  return turn and turn.franchise or nil
end

--- Returns the name of the franchise in use right now.
---@return string
function M.name()
  if vim.g.yggdrasil_franchise then
    return actions.resolve(vim.g.yggdrasil_franchise)
  end
  active = active
    or read_choice()
    or rotation_pick()
    or season_pick()
    or actions.of_the_week(os.date("*t") --[[@as osdate]])
  return actions.resolve(active)
end

--- Returns the lore of the franchise in use: regions, bosses, weather, banners and words.
---@return table
function M.current()
  return actions.lore(M.name())
end

--- Returns which version of a mechanic plays right now, like "door" for travel: the world of the
--- region in use may bring its own, the franchise's plays otherwise.
---@param name string mechanic name: travel, boss, status, rest or ranking
---@return any
function M.mechanic(name)
  local lore = M.current()
  local universe = (lore.universes or {})[require("yggdrasil.themes").current().universe] or {}
  local own = (universe.mechanics or {})[name]
  if own ~= nil then
    return own
  end
  return lore.mechanics[name]
end

-- what every line can use: the region's character, what the world calls you and its name
local function common_vars()
  local lore = M.current()
  return {
    character = require("yggdrasil.themes").current().character,
    traveler = lore.words.traveler,
    world = lore.title,
  }
end

--- Returns what the franchise says for a key, in its own words, like "commit.drafting".
--- See lua/yggdrasil/franchise/lines.lua for every key and its plain line.
---@param key string
---@param vars table<string, any>|nil values for the line's own holes, like branch or number
---@return string
function M.line(key, vars)
  local all = vim.tbl_extend("force", common_vars(), vars or {})
  return actions.line(
    M.current().lines,
    require("yggdrasil.franchise.lines"),
    key,
    all,
    math.random()
  )
end

--- Returns every line under a prefix, keyed by what follows it, like lines("hud").quest.
---@param prefix string like "hud"
---@param vars table<string, any>|nil values for the lines' own holes
---@return table<string, string>
function M.lines(prefix, vars)
  local found = {}
  for key in pairs(require("yggdrasil.franchise.lines")) do
    local name = key:match("^" .. vim.pesc(prefix) .. "%.(.+)$")
    if name then
      found[name] = M.line(key, vars)
    end
  end
  return found
end

--- Switches franchise for the rest of the week and repaints the editor in it.
--- Everything that dresses up per franchise listens to the YggdrasilFranchise event.
---@param name string franchise name
function M.switch(name)
  if vim.g.yggdrasil_franchise then
    return vim.notify(
      "vim.g.yggdrasil_franchise pins " .. M.current().title,
      vim.log.levels.WARN,
      { title = "Franchise" }
    )
  end
  if not vim.tbl_contains(actions.names(), name) then
    return vim.notify(
      "Franchise unavailable: " .. tostring(name),
      vim.log.levels.WARN,
      { title = "Franchise" }
    )
  end
  active = actions.resolve(name)
  pcall(vim.fn.writefile, { actions.encode_choice(M.week(), active) }, state_file)
  require("yggdrasil.themes").follow_franchise()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilFranchise", modeline = false })
end

function M.pick()
  vim.ui.select(actions.names(), {
    prompt = "Choose this week's franchise",
    format_item = function(name)
      return actions.lore(name).title
    end,
  }, function(name)
    if name then
      M.switch(name)
    end
  end)
end

local function lore_dir(name)
  return require("yggdrasil.utils").root() .. "/lua/yggdrasil/franchise/lore/" .. name
end

--- Creates a new franchise from the template and opens its lore to fill in.
---@param text string the franchise's name as a person writes it, like "Silent Hill"
function M.create(text)
  local name = actions.slug(text)
  if not name then
    return vim.notify(
      "Name the franchise, like :Franchise new Silent Hill",
      vim.log.levels.WARN,
      { title = "Franchise" }
    )
  end
  local dir = lore_dir(name)
  if vim.uv.fs_stat(dir) then
    return vim.notify(name .. " already exists", vim.log.levels.WARN, { title = "Franchise" })
  end

  vim.fn.mkdir(dir, "p")
  local template = require("yggdrasil.utils").root() .. "/lua/yggdrasil/franchise/template/"
  for _, file in ipairs({
    "init.lua",
    "regions.lua",
    "skin.lua",
    "voices.lua",
    "script.lua",
    "lines.lua",
    "hud.lua",
  }) do
    local text_lines = vim.fn.readfile(template .. file)
    local filled =
      vim.split(actions.fill_template(table.concat(text_lines, "\n"), name), "\n", { plain = true })
    vim.fn.writefile(filled, dir .. "/" .. file)
  end
  actions.rediscover()
  vim.cmd.edit(vim.fn.fnameescape(dir .. "/init.lua"))
  vim.notify(
    ("%s is born. Fill its lore, then :checkhealth yggdrasil"):format(actions.title(name)),
    vim.log.levels.INFO,
    { title = "Franchise" }
  )
end

local function run(cmd)
  local first, rest = cmd.args:match("^(%S*)%s*(.-)$")
  if first == "" then
    return M.pick()
  end
  if first == "new" then
    return M.create(rest)
  end
  M.switch(first)
end

function M.setup()
  vim.api.nvim_create_user_command("Franchise", run, {
    nargs = "*",
    complete = function()
      return vim.list_extend({ "new" }, vim.deepcopy(actions.names()))
    end,
    desc = "Switch this week's franchise, or :Franchise new <name> to create one",
  })
end

return M
