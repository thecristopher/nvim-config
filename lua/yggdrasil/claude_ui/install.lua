-- Wires the Yggdrasil statusline, sound hooks, spinner verbs and theme into Claude Code's
-- settings.json, keeping everything already there and a backup next to it.
--   nvim -l claude/install.lua            apply
--   nvim -l claude/install.lua --dry-run  only list what would change
local settings = require("yggdrasil.claude_ui.actions.settings")
local franchise = require("yggdrasil.franchise.actions")

local M = {}

local function claude_dir()
  return vim.env.CLAUDE_CONFIG_DIR or vim.fs.joinpath(vim.uv.os_homedir() or "", ".claude")
end

local function read_settings(file)
  local ok, lines = pcall(vim.fn.readfile, file)
  if not ok or #lines == 0 then
    return vim.empty_dict()
  end
  return vim.json.decode(table.concat(lines, "\n"))
end

local function plan(root)
  -- the PATH entry survives upgrades, progpath points inside a versioned install folder
  local nvim = ('"%s" -l'):format(
    vim.fn.exepath("nvim") ~= "" and vim.fn.exepath("nvim") or vim.v.progpath
  )
  return {
    statusline = ('%s "%s/claude/statusline.lua"'):format(nvim, root),
    hook = ('%s "%s/claude/hook.lua"'):format(nvim, root),
    verbs = settings.verbs_for(
      require("yggdrasil.franchise").current(),
      require("yggdrasil.themes").current()
    ),
    known = settings.known_verbs(vim.tbl_map(franchise.lore, franchise.all_names())),
    theme = require("yggdrasil.claude_ui.actions").THEME_SLUG,
  }
end

--- Merges the Yggdrasil pieces into settings.json, or lists them with --dry-run.
---@param root string repo root
---@param args string[] command line arguments
function M.run(root, args)
  local file = vim.fs.joinpath(claude_dir(), "settings.json")
  local data = read_settings(file)
  local changes = settings.merge(data, plan(root))
  if #changes == 0 then
    return print("Claude Code already wears Yggdrasil, nothing to change")
  end
  print("Changes to " .. file .. ":\n  " .. table.concat(changes, "\n  "))
  if vim.tbl_contains(args, "--dry-run") then
    return
  end
  -- the first backup is the settings from before Yggdrasil, later runs never overwrite it
  if vim.uv.fs_stat(file) and not vim.uv.fs_stat(file .. ".yggdrasil.bak") then
    vim.uv.fs_copyfile(file, file .. ".yggdrasil.bak")
  end
  vim.fn.mkdir(claude_dir(), "p")
  vim.fn.writefile(
    vim.split(vim.json.encode(data, { indent = "  ", sort_keys = true }), "\n"),
    file
  )
  require("yggdrasil.claude_ui").write_theme()
  require("yggdrasil.claude_ui").write_style()
  print("Done. The settings from before Yggdrasil are in " .. file .. ".yggdrasil.bak")
end

return M
