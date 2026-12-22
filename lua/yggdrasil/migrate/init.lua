-- Eldentree is now Yggdrasil. Once per machine this moves what the old name left behind: the
-- state, cache and data under stdpath, the snapshots folder, Ghostty's include, Claude Code's
-- theme, the iTerm profiles link and the sigils font. Old `vim.g.eldentree_*` switches are read on
-- every start under their new names, with a warning, so a config not renamed yet keeps working.
-- Once more it hands Aelith and the Shadowfell what they earned under their old names.
local actions = require("yggdrasil.migrate.actions")
local utils = require("yggdrasil.utils")

local M = {}

local MARKER = vim.fs.joinpath(vim.fn.stdpath("state"), "yggdrasil_migrated")
local home = vim.uv.os_homedir() or ""
local moved_this_session = false
local warned = false

local function is_dir(path)
  local stat = vim.uv.fs_lstat(path)
  return stat ~= nil and stat.type == "directory"
end

-- something already wrote the new folder, so it gets only what it lacks and the old one goes
-- when nothing is left in it
local function merge(from, to)
  if not (is_dir(from) and is_dir(to)) then
    return 0
  end
  local count = 0
  for _, name in ipairs(actions.missing(utils.list_dir(from), utils.list_dir(to))) do
    if vim.uv.fs_rename(vim.fs.joinpath(from, name), vim.fs.joinpath(to, name)) then
      count = count + 1
    end
  end
  vim.uv.fs_rmdir(from)
  return count
end

-- renames every entry Eldentree named in a folder, returns how many moved
local function move_entries(dir)
  local count = 0
  for _, move in ipairs(actions.moves(utils.list_dir(dir))) do
    local from, to = vim.fs.joinpath(dir, move.from), vim.fs.joinpath(dir, move.to)
    if move.merge then
      count = count + merge(from, to)
    elseif vim.uv.fs_rename(from, to) then
      count = count + 1
    end
  end
  return count
end

local function read(path)
  local file = io.open(path, "rb")
  if not file then
    return nil
  end
  local text = file:read("*a")
  file:close()
  return text
end

-- points a config file at the new names, byte for byte otherwise
local function rewrite_file(path, pairs_)
  local text = read(path)
  local changed = text and actions.rewrite(text, pairs_)
  if not changed then
    return 0
  end
  local file = io.open(path, "wb")
  if not file then
    return 0
  end
  file:write(changed)
  file:close()
  return 1
end

local function ghostty()
  local configs = {
    vim.fs.joinpath(home, "Library", "Application Support", "com.mitchellh.ghostty", "config"),
    vim.fs.joinpath(
      home,
      "Library",
      "Application Support",
      "com.mitchellh.ghostty",
      "config.ghostty"
    ),
    vim.fs.joinpath(home, ".config", "ghostty", "config"),
    vim.fs.joinpath(home, ".config", "ghostty", "config.ghostty"),
  }
  local count = 0
  for _, path in ipairs(configs) do
    count = count + rewrite_file(path, actions.GHOSTTY)
  end
  -- core/terminal writes the new file the next time it dresses Ghostty
  os.remove(vim.fs.joinpath(home, ".config", "ghostty", "eldentree"))
  return count
end

local function claude()
  local dir = vim.env.CLAUDE_CONFIG_DIR or vim.fs.joinpath(home, ".claude")
  local count = rewrite_file(vim.fs.joinpath(dir, "settings.json"), actions.CLAUDE)
  -- core/claude_ui writes the new theme as soon as it sets up
  os.remove(vim.fs.joinpath(dir, "themes", "eldentree.json"))
  return count
end

-- the iTerm link and the font point at files the repo renamed, so they are made again
local function mac_installs()
  local count = 0
  local profiles =
    vim.fs.joinpath(home, "Library", "Application Support", "iTerm2", "DynamicProfiles")
  local link = vim.fs.joinpath(profiles, "Eldentree.json")
  local stat = vim.uv.fs_lstat(link)
  if stat and stat.type == "link" then
    os.remove(link)
    vim.uv.fs_symlink(
      vim.fs.joinpath(utils.root(), "terminal", "iterm", "Yggdrasil.json"),
      vim.fs.joinpath(profiles, "Yggdrasil.json")
    )
    count = count + 1
  end
  local fonts = vim.fs.joinpath(home, "Library", "Fonts")
  local old_font = vim.fs.joinpath(fonts, "EldentreeSigils.otf")
  if vim.uv.fs_stat(old_font) then
    local font = vim.fs.joinpath(utils.root(), "fonts", "YggdrasilSigils.otf")
    if vim.uv.fs_copyfile(font, vim.fs.joinpath(fonts, "YggdrasilSigils.otf")) then
      os.remove(old_font)
      count = count + 1
    end
  end
  return count
end

local function move_everything()
  local count = 0
  for _, kind in ipairs({ "state", "cache", "data" }) do
    count = count + move_entries(vim.fn.stdpath(kind) --[[@as string]])
  end
  count = count + move_entries(vim.fs.joinpath(home, "Pictures"))
  count = count + ghostty() + claude()
  if utils.platform() == "mac" then
    count = count + mac_installs()
  end
  return count
end

local function move_once()
  if moved_this_session or vim.uv.fs_stat(MARKER) then
    return
  end
  moved_this_session = true
  local count = move_everything()
  utils.write_state(MARKER, { tostring(os.time()) })
  if count > 0 then
    vim.schedule(function()
      vim.notify(
        ("Eldentree is now Yggdrasil, %d of its files moved to the new name"):format(count),
        vim.log.levels.INFO,
        { title = "Yggdrasil" }
      )
    end)
  end
end

local RECAST_MARKER = vim.fs.joinpath(vim.fn.stdpath("state"), "yggdrasil_recast")

local function recast_json(path, keep, spoken)
  local text = read(path)
  local ok, held = pcall(vim.json.decode, text or "")
  if not ok or type(held) ~= "table" then
    return
  end
  local new = actions.recast(held, spoken)
  if not vim.deep_equal(new, held) and vim.uv.fs_copyfile(path, keep(path)) then
    utils.write_state(path, { vim.json.encode(new) })
  end
end

-- Aelith and the Shadowfell take over what their old names earned. Every file that changes leaves a
-- copy behind first
local function recast_once()
  if vim.uv.fs_stat(RECAST_MARKER) then
    return
  end
  local state = vim.fn.stdpath("state") --[[@as string]]
  local copies = vim.fs.joinpath(state, "yggdrasil_before_recast")
  vim.fn.mkdir(copies, "p")
  local function keep(path)
    return vim.fs.joinpath(copies, vim.fs.basename(path))
  end
  for _, name in ipairs({ "approval", "companions", "portraits", "voice_recent" }) do
    recast_json(vim.fs.joinpath(state, ("yggdrasil_%s.json"):format(name)), keep, false)
  end
  local data = vim.fn.stdpath("data") --[[@as string]]
  recast_json(vim.fs.joinpath(data, "yggdrasil", "voices", "lines.json"), keep, true)
  local region = vim.fs.joinpath(state, "yggdrasil_region")
  local line = vim.trim(read(region) or "")
  if line ~= actions.recast_region(line) then
    utils.write_state(region, { actions.recast_region(line) })
  end
  local outfit = vim.fs.joinpath(state, "yggdrasil_aelith_outfit.json")
  if not vim.uv.fs_stat(outfit) then
    vim.uv.fs_rename(vim.fs.joinpath(state, "yggdrasil_triss_outfit.json"), outfit)
  end
  utils.write_state(RECAST_MARKER, { tostring(os.time()) })
end

local function adopt_globals()
  local old = vim.fn.getcompletion(actions.OLD .. "_", "var")
  if #old == 0 then
    return
  end
  for name, value in
    pairs(actions.globals(old, function(old_name)
      return vim.g[old_name]
    end))
  do
    vim.g[name] = value
  end
  if warned then
    return
  end
  warned = true
  vim.schedule(function()
    vim.notify(
      ("Rename these to vim.g.yggdrasil_*, the old names stop working later:\n%s"):format(
        table.concat(old, "\n")
      ),
      vim.log.levels.WARN,
      { title = "Yggdrasil" }
    )
  end)
end

--- Moves Eldentree's files once per machine and reads its old vim.g names. Cheap after the first
--- time: one stat, and the old names are only listed.
function M.run()
  move_once()
  recast_once()
  adopt_globals()
end

return M
