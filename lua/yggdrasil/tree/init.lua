-- The explorer dressed by the franchise: neo-tree's guides and folders come from skin.tree, a
-- folder that is a room of :Map with errors or TODOs left inside carries the skin's mark, files
-- carry their open review threads and ground messages, and the file just saved glows and fades.
-- bufferline's offset over the tree is its one title. Everything slow (the map survey) is
-- gathered in the background, rendering only reads what is cached.
local actions = require("yggdrasil.tree.actions")

local M = {}

-- how long a survey stays fresh before a render asks for another one
local index = require("yggdrasil.tree.index")
local SURVEY_TTL_MS = 120000
local DIAGNOSTICS_DEBOUNCE_MS = 110
local FRESH_MS = 340

-- Root-local file indices, dropped when their last explorer closes.
local repos = {}
-- folder path -> repo root, false when the folder is outside any repo
local roots = {}
local fresh = { path = nil, base = nil }
local diagnostics_timer

local active_path
local function visible()
  if not package.loaded["neo-tree"] then
    return false
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "neo-tree" then
      return true
    end
  end
  return false
end
local function skin_tree()
  return require("yggdrasil.skin").current().tree
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local groups = {
    YggTreeQuest = { fg = p.yellow, bold = true },
    YggTreeLeft = { fg = p.red, bold = true },
    YggTreeThread = { fg = p.sapphire, italic = true },
    YggTreeMessage = { fg = p.peach },
    -- bufferline's offset over the tree, its one title
    YggTreeTitle = {
      fg = p.yellow,
      bg = require("yggdrasil.themes.actions").derive(p).panel,
      bold = true,
    },
    YggTreeFresh = { fg = p.yellow, bold = true },
  }
  for name, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, name, attrs)
  end
end

--- Redraws every filesystem tree, without reading the disk again.
function M.redraw()
  if not visible() then
    return
  end
  local ok, manager = pcall(require, "neo-tree.sources.manager")
  if ok then
    pcall(manager.redraw, "filesystem")
  end
end

local function root_of(path)
  if roots[path] == nil then
    local root = vim.fs.root(path, ".git")
    roots[path] = root and vim.fs.normalize(root) or false
  end
  return roots[path] or nil
end

local function repo(root)
  repos[root] = repos[root] or { errors = index.new(), todos = index.new(), pending = {} }
  return repos[root]
end

local function read_messages(root)
  local ok, entries = pcall(require("yggdrasil.messages").entries, root)
  repo(root).messages = actions.count_by_file(ok and entries or {}, "file")
end

local function survey(root, entry, relative)
  if entry.surveying then
    if relative then
      entry.pending[relative] = true
    end
    return
  end
  entry.surveying = true
  local cmd = { "git", "--literal-pathspecs", "-C", root, "grep", "-Ilz", "-E", "TODO|FIXME", "--" }
  if relative then
    table.insert(cmd, relative)
  end
  vim.system(
    cmd,
    { timeout = 12000 },
    vim.schedule_wrap(function(result)
      if repos[root] ~= entry then
        return
      end
      entry.surveying = false
      if not relative then
        entry.surveyed_at = vim.uv.now()
      end
      if result.code == 0 or result.code == 1 then
        if relative then
          if index.set(entry.todos, relative, result.code == 0) then
            M.redraw()
          end
        else
          local next_index = index.new()
          for file in (result.stdout or ""):gmatch("[^%z]+") do
            index.set(next_index, file, true)
          end
          local changed = not vim.deep_equal(entry.todos.dirs, next_index.dirs)
          entry.todos = next_index
          if changed then
            M.redraw()
          end
        end
      end
      local next_file = next(entry.pending)
      if next_file then
        entry.pending[next_file] = nil
        if visible() then
          survey(root, entry, next_file)
        else
          entry.surveyed_at = nil
        end
      end
    end)
  )
end

local function known(root)
  local entry = repo(root)
  if not entry.messages then
    read_messages(root)
    for _, diagnostic in
      ipairs(vim.diagnostic.get(nil, { severity = vim.diagnostic.severity.ERROR }))
    do
      index.set(
        entry.errors,
        actions.relative(root, vim.api.nvim_buf_get_name(diagnostic.bufnr)),
        true
      )
    end
  end
  if not entry.surveyed_at or vim.uv.now() - entry.surveyed_at > SURVEY_TTL_MS then
    survey(root, entry)
  end
  return entry
end

local function on_diagnostics(ev)
  if not next(repos) or not vim.api.nvim_buf_is_valid(ev.buf) then
    return
  end
  local path = vim.api.nvim_buf_get_name(ev.buf)
  local changed = false
  for root, entry in pairs(repos) do
    local relative = actions.relative(root, path)
    if relative then
      local count = vim.diagnostic.count(ev.buf)[vim.diagnostic.severity.ERROR] or 0
      changed = index.set(entry.errors, relative, count > 0) or changed
    end
  end
  if not changed or not visible() then
    return
  end
  diagnostics_timer = diagnostics_timer or assert(vim.uv.new_timer())
  diagnostics_timer:stop()
  diagnostics_timer:start(DIAGNOSTICS_DEBOUNCE_MS, 0, vim.schedule_wrap(M.redraw))
end

local function room_component(_, node, state)
  local root = root_of(state.path)
  if not root or node:get_depth() == 1 then
    return {}
  end
  local relative = actions.relative(root, vim.fs.normalize(node.path))
  local entry = known(root)
  if not relative or not (entry.errors.dirs[relative] or entry.todos.dirs[relative]) then
    return {}
  end
  local mark = actions.folder_mark("left", skin_tree())
  if mark and not entry.errors.dirs[relative] then
    mark.highlight = "YggTreeMessage"
  end
  return mark or {}
end

local function marks_component(_, node, state)
  local root = root_of(state.path)
  if not root then
    return {}
  end
  local entry = known(root)
  local source = require("yggdrasil.threads").open_threads(root)
  if not entry.threads or entry.source ~= source then
    entry.source = source
    entry.threads = actions.count_by_file(source, "path")
  end
  local relative = actions.relative(root, vim.fs.normalize(node.path))
  local marks = actions.file_marks(relative, entry.threads, entry.messages or {}, skin_tree())
  local campaign = package.loaded["yggdrasil.campaign"]
  if relative and #marks == 0 and campaign and campaign.mentions(root, relative) then
    return { { text = " ◆ ", highlight = "YggTreeQuest" } }
  end
  if #marks > 1 then
    marks[2] = nil
  end
  return marks
end

-- the root shows the project's name, not a full path cut in half by the window edge, and the
-- file just saved wears the glow while it fades
local function name_component(config, node, state)
  local name = require("neo-tree.sources.common.components").name(config, node, state)
  if node:get_depth() == 1 and node.type ~= "message" then
    name.text = vim.fs.basename(node.path)
    local campaign = package.loaded["yggdrasil.campaign"]
    local ticket = campaign and campaign.label(root_of(state.path))
    if ticket then
      name.text = name.text .. "  ·  " .. ticket
    end
    return name
  end
  if active_path and node.type == "directory" and vim.startswith(active_path, node.path .. "/") then
    name.highlight = "YggTreePath" .. math.min(4, node:get_depth() - 1)
  elseif node.type == "directory" and name.highlight == "NeoTreeDirectoryName" then
    name.highlight = "YggTreeQuiet"
  end
  if fresh.path and vim.fs.normalize(node.path) == fresh.path then
    fresh.base = fresh.base or name.highlight
    name.highlight = "YggTreeFresh"
  end
  return name
end

-- the skin is read on every render, so a franchise switch only needs a redraw. No expanders: the
-- open or closed folder already says it
local function indent_component(config, node, state)
  local tree = skin_tree()
  config.indent_marker = tree.indent
  config.last_indent_marker = tree.last
  return require("neo-tree.sources.common.components").indent(config, node, state)
end

local function icon_component(config, node, state)
  local folder = skin_tree().folder
  config.folder_closed = folder.closed
  config.folder_open = folder.open
  config.folder_empty = folder.empty
  config.folder_empty_open = folder.empty
  return require("neo-tree.sources.common.components").icon(config, node, state)
end

-- the marks the tabs and the statusline wear, read on every render like the rest of the skin
local function diagnostics_component(config, node, state)
  local icon = require("yggdrasil.skin").icon
  config.symbols =
    { error = icon("error"), warn = icon("warn"), info = icon("info"), hint = icon("hint") }
  return require("neo-tree.sources.common.components").diagnostics(config, node, state)
end

local function modified_component(config, node, state)
  config.symbol = require("yggdrasil.skin").unsaved()
  return require("neo-tree.sources.common.components").modified(config, node, state)
end

--- The components the filesystem source renders with, see lua/plugins/neo-tree.lua.
---@return table<string, function>
function M.components()
  return {
    name = name_component,
    indent = indent_component,
    icon = icon_component,
    diagnostics = diagnostics_component,
    modified = modified_component,
    yggdrasil_room = room_component,
    yggdrasil_marks = marks_component,
  }
end

--- Lights a saved or revealed file and fades back to its original color.
---@param path string absolute file path
function M.glow(path)
  fresh.path, fresh.base = path, nil
  define_highlights()
  M.redraw()
  -- the redraw remembered which group the name normally wears, the glow fades into it
  local target = vim.api.nvim_get_hl(0, { name = fresh.base or "NeoTreeFileName", link = false })
  require("yggdrasil.motion").fade_hl("YggTreeFresh", target, { duration = FRESH_MS })
  local glowing = path
  vim.defer_fn(function()
    if fresh.path == glowing then
      fresh.path, fresh.base = nil, nil
      M.redraw()
    end
  end, FRESH_MS + 100)
end

local function on_save(ev)
  if vim.bo[ev.buf].buftype ~= "" or ev.file == "" then
    return
  end
  local path = vim.fs.normalize(vim.api.nvim_buf_get_name(ev.buf))
  local root = root_of(vim.fs.dirname(path))
  if root and repos[root] then
    if visible() then
      survey(root, repos[root], actions.relative(root, path))
    else
      repos[root].surveyed_at = nil
    end
  end
  if visible() and require("yggdrasil.motion").enabled() then
    M.glow(path)
  end
end

local function on_messages()
  for root in pairs(repos) do
    read_messages(root)
  end
  M.redraw()
end

local function on_franchise()
  define_highlights()
  M.redraw()
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_tree", { clear = true })
  local function on(event, callback, pattern)
    vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
  end
  -- Files written outside Neovim become visible on return from a terminal or another app.
  if vim.g.yggdrasil_tree_watch ~= true then
    local queued = false
    on({ "TermLeave", "FocusGained" }, function()
      if queued or not visible() then
        return
      end
      queued = true
      vim.defer_fn(function()
        queued = false
        if visible() then
          require("neo-tree.sources.manager").refresh("filesystem")
        end
      end, 120)
    end)
  end
  on("ColorScheme", define_highlights)
  on("BufWritePost", on_save)
  on("DiagnosticChanged", on_diagnostics)
  on("BufEnter", function(ev)
    if vim.bo[ev.buf].buftype == "" then
      active_path = vim.api.nvim_buf_get_name(ev.buf)
    end
  end)
  on("BufWinLeave", function(ev)
    if vim.bo[ev.buf].filetype == "neo-tree" then
      vim.schedule(function()
        if not visible() then
          repos, roots = {}, {}
        end
      end)
    end
  end)
  on("User", M.redraw, "YggdrasilTodayChanged")
  on("DirChanged", function()
    roots, repos = {}, {}
  end)
  on("User", M.redraw, "YggdrasilThreads")
  on("User", on_messages, "YggdrasilMessages")
  on("User", on_franchise, { "YggdrasilFranchise", "YggdrasilRegionSettled" })
end

return M
