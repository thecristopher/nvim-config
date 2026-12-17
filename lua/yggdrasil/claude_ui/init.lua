-- Keeps Claude Code dressed like the editor: rewrites its custom theme (~/.claude/themes/yggdrasil.json)
-- and the spinner verbs in settings.json whenever the region or the franchise changes, so the
-- spinner speaks of the character in use, and the output style (~/.claude/output-styles/yggdrasil.md)
-- that lets a character who takes Claude's voice speak as it, from the stage of her arc. The statusline reads its bars from the region on its own.
-- The statusline and sound hooks live in claude/ at the repo root, claude/install.lua wires them
-- into settings.json, and the verbs are only rewritten once it has.
-- vim.g.yggdrasil_claude_ui = false leaves Claude Code alone.
local actions = require("yggdrasil.claude_ui.actions")

local M = {}

local function claude_dir()
  return vim.env.CLAUDE_CONFIG_DIR or vim.fs.joinpath(vim.uv.os_homedir() or "", ".claude")
end

--- Writes the theme for the region in use, if Claude Code is installed and the theme changed.
function M.write_theme()
  if vim.g.yggdrasil_claude_ui == false or not vim.uv.fs_stat(claude_dir()) then
    return
  end
  local dir = vim.fs.joinpath(claude_dir(), "themes")
  vim.fn.mkdir(dir, "p")
  local file = vim.fs.joinpath(dir, actions.THEME_SLUG .. ".json")
  local theme = actions.theme(
    require("yggdrasil.themes").current(),
    require("yggdrasil.franchise").current().title
  )
  local lines = vim.split(vim.json.encode(theme, { indent = "  ", sort_keys = true }), "\n")
  local ok, current = pcall(vim.fn.readfile, file)
  -- Claude Code reloads on every write, so an unchanged theme is left as it is
  if ok and vim.deep_equal(current, lines) then
    return
  end
  pcall(vim.fn.writefile, lines, file)
end

--- Puts the verbs of the role in use in Claude Code's spinner, once install.lua has wired it.
function M.write_verbs()
  if vim.g.yggdrasil_claude_ui == false then
    return
  end
  local file = vim.fs.joinpath(claude_dir(), "settings.json")
  local ok, lines = pcall(vim.fn.readfile, file)
  local decoded, data = pcall(vim.json.decode, ok and table.concat(lines, "\n") or "")
  if not decoded or type(data) ~= "table" or type(data.spinnerVerbs) ~= "table" then
    return
  end
  local settings = require("yggdrasil.claude_ui.actions.settings")
  local franchise = require("yggdrasil.franchise.actions")
  local verbs = settings.verbs_for(
    require("yggdrasil.franchise").current(),
    require("yggdrasil.themes").current()
  )
  local known = settings.known_verbs(vim.tbl_map(franchise.lore, franchise.all_names()))
  if not settings.set_verbs(data, verbs, known) then
    return
  end
  -- written beside it and renamed, so Claude Code never reads half a file
  local tmp = file .. ".yggdrasil.tmp"
  local encoded = vim.json.encode(data, { indent = "  ", sort_keys = true })
  if pcall(vim.fn.writefile, vim.split(encoded, "\n"), tmp) then
    vim.uv.fs_rename(tmp, file)
  end
end

-- who speaks as Claude this week: a region whose `claude.persona` is on, with the `persona` of the
-- stage her arc reached (where she stands with Cris, told to her in the second person, while the
-- studio's `brief` tells the writer about her), nil when the character does not take Claude's voice
local function persona_of(region)
  if not (region.claude and region.claude.persona) then
    return nil
  end
  local lore = require("yggdrasil.franchise").current()
  local script = require("yggdrasil.approval.actions").staged(
    (lore.script or {})[region.name],
    require("yggdrasil.approval").stage(region)
  )
  return {
    character = region.character,
    world = region.title or lore.title,
    stance = script and script.persona or nil,
  }
end

--- Writes the output style for the character in use. Claude Code reads it when a session starts,
--- so a session already open keeps the one it started with.
function M.write_style()
  if vim.g.yggdrasil_claude_ui == false or not vim.uv.fs_stat(claude_dir()) then
    return
  end
  local persona = require("yggdrasil.claude_ui.actions.persona")
  local dir = vim.fs.joinpath(claude_dir(), "output-styles")
  vim.fn.mkdir(dir, "p")
  local file = vim.fs.joinpath(dir, persona.STYLE .. ".md")
  local lines = persona.document(persona_of(require("yggdrasil.themes").current()))
  local ok, current = pcall(vim.fn.readfile, file)
  if ok and vim.deep_equal(current, lines) then
    return
  end
  require("yggdrasil.utils").write_state(file, lines)
end

local function dress()
  M.write_theme()
  M.write_verbs()
  M.write_style()
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_claude_ui", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = dress,
  })
  -- a scene of her arc moves her to another stage, and the next session hears her from there
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilApprovalStage",
    callback = function()
      M.write_style()
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = dress })
end

return M
