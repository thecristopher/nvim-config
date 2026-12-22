-- :Yggdrasil (or <leader>jo) shows every on and off switch in one panel, <CR> flips one, and
-- :Yggdrasil profile <name|off> wears a profile that flips several. Choices are kept in
-- yggdrasil_settings.json in state and applied at startup, except the switches init.lua sets itself.
local actions = require("yggdrasil.settings.actions")

local M = {}

M.STATE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_settings.json"
M.WORKSPACE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_workspace_profiles.json"

local pinned = {}
local panel = nil

local function read_state()
  local ok, lines = pcall(vim.fn.readfile, M.STATE_FILE)
  if not ok then
    return {}
  end
  local decoded_ok, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
  return (decoded_ok and type(decoded) == "table") and decoded or {}
end

--- The saved settings: the switches chosen and the profile worn.
---@return { switches?: table<string, boolean>, profile?: string, before?: table<string, boolean> }
function M.state()
  return read_state()
end

local function write_state(saved)
  require("yggdrasil.utils").write_state(M.STATE_FILE, { vim.json.encode(saved) })
end

local function current()
  local values = {}
  for _, switch in ipairs(actions.SWITCHES) do
    values[switch.name] = actions.is_on(vim.g, switch.name)
  end
  return values
end

-- the switches whose modules have to hear about a flip to follow it right away
local FOLLOW = {
  studio = function()
    local studio = package.loaded["yggdrasil.voice.studio"]
    if studio then
      studio.refresh()
    end
  end,
  avatars = function()
    if vim.g.yggdrasil_avatars == false then
      require("yggdrasil.voice.animation").stop()
      require("yggdrasil.voice.avatar").close()
      require("yggdrasil.voice.editor_avatar").close()
    end
    local hud = package.loaded["yggdrasil.hud"]
    if hud and hud.refresh then
      hud.refresh()
    end
  end,
  motion = function()
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMotion", modeline = false })
  end,
  boss = function()
    require("yggdrasil.boss").refresh()
  end,
  shaders = function()
    require("yggdrasil.terminal").apply()
  end,
  backdrop = function()
    require("yggdrasil.terminal").apply()
  end,
  terminal_background = function()
    require("yggdrasil.terminal").apply()
  end,
}

local function set_live(changes)
  for name, value in pairs(changes) do
    vim.g[actions.var(name)] = value
  end
  for name in pairs(changes) do
    if name == "music" or name == "ci" or name == "reviews" or name == "threads" then
      local service = package.loaded["yggdrasil." .. name]
      if service and service.apply_settings then
        service.apply_settings()
      end
    end
    if FOLLOW[name] then
      pcall(FOLLOW[name])
    end
  end
  require("yggdrasil.engine").emit("SettingsChanged", changes)
  require("yggdrasil.utils").refresh_statusline()
end

local auto
local power = require("yggdrasil.settings.power")
local function stop_auto()
  if auto then
    power.stop()
    set_live(actions.changes({ switches = auto.before }, current()))
    auto = nil
  end
end

-- Workspace assignments come from the editor, never a project-controlled config file.
local workspaces = {}
local workspace_before = {}
local workspace_name
local function workspace_root()
  local cwd = vim.fn.getcwd()
  return vim.fs.root(cwd, ".git") or cwd
end

local function apply_workspace()
  local name = workspaces[vim.fn.sha256(workspace_root())]
  if name == workspace_name then
    return
  end
  local changed, before = actions.workspace(name, current(), workspace_before, pinned)
  workspace_name, workspace_before = name, before
  if next(changed) then
    set_live(changed)
  end
end

local function clear_workspaces()
  workspaces = {}
  apply_workspace()
end

local function draw()
  if not panel or not vim.api.nvim_win_is_valid(panel.win) then
    return
  end
  local saved = read_state()
  local lines, marks, switch_at = actions.rows(current(), pinned)
  panel.switch_at = switch_at
  vim.bo[panel.buf].modifiable = true
  vim.api.nvim_buf_set_lines(panel.buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(panel.buf, panel.ns, 0, -1)
  for row, line_marks in ipairs(marks) do
    for _, mark in ipairs(line_marks) do
      vim.api.nvim_buf_set_extmark(
        panel.buf,
        panel.ns,
        row - 1,
        mark[1],
        { end_col = mark[2], hl_group = mark[3] }
      )
    end
  end
  vim.bo[panel.buf].modifiable = false
  vim.api.nvim_win_set_config(panel.win, {
    footer = actions.footer(
      workspace_name and ("workspace · " .. workspace_name)
        or auto and ("auto · " .. auto.name)
        or saved.profile
    ),
    footer_pos = "center",
  })
end

--- Flips one switch, keeps the choice and lets its module follow.
---@param name string
function M.flip(name)
  if not actions.find(name) then
    return vim.notify("No switch named " .. name, vim.log.levels.WARN, { title = "Settings" })
  end
  local value = not actions.is_on(vim.g, name)
  clear_workspaces()
  stop_auto()
  write_state(actions.set(read_state(), name, value))
  set_live({ [name] = value })
  draw()
end

--- Wears a profile, or takes the worn one off with "off".
---@param name string
function M.profile(name)
  if name == "auto" or name == "off" or actions.PROFILES[name] then
    clear_workspaces()
  end
  if name == "auto" then
    if auto then
      return
    end
    local before = {}
    for _, mode in ipairs({ "balanced", "battery" }) do
      for key in pairs(actions.PROFILES[mode].switches) do
        if not pinned[key] then
          before[key] = actions.is_on(vim.g, key)
        end
      end
    end
    if
      power.start(function(mode)
        auto.name = mode
        local switches = vim.deepcopy(before)
        for key, value in pairs(actions.PROFILES[mode].switches) do
          if not pinned[key] then
            switches[key] = value
          end
        end
        set_live(actions.changes({ switches = switches }, current()))
        draw()
        vim.notify(
          "Automatic profile · " .. mode,
          vim.log.levels.INFO,
          { title = "Settings", id = "ygg_power" }
        )
      end)
    then
      auto = { before = before, name = "detecting" }
    end
    return
  end
  if name == "off" and auto then
    stop_auto()
    draw()
    return
  end
  if actions.PROFILES[name] then
    stop_auto()
  end
  local saved = read_state()
  local next_state = name == "off" and actions.take_off(saved)
    or actions.wear(saved, name, current())
  if not next_state then
    return vim.notify("No profile named " .. name, vim.log.levels.WARN, { title = "Settings" })
  end
  write_state(next_state)
  set_live(actions.changes(next_state, current()))
  draw()
  local said = name == "off" and "Profile off" or ("Profile " .. name .. " on")
  vim.notify(said, vim.log.levels.INFO, { title = "Settings" })
end

--- Picks a profile to wear.
function M.pick_profile()
  local names = actions.profile_names()
  table.insert(names, "auto")
  table.insert(names, "off")
  vim.ui.select(names, {
    prompt = "Profile",
    format_item = function(name)
      if name == "auto" then
        return "auto  follow power source this session"
      end
      local profile = actions.PROFILES[name]
      return profile and ("%s  %s"):format(name, profile.desc) or "off  as before the profile"
    end,
  }, function(choice)
    if choice then
      M.profile(choice)
    end
  end)
end

local function flip_under_cursor()
  if not panel then
    return
  end
  local row = vim.api.nvim_win_get_cursor(panel.win)[1]
  local name = panel.switch_at[row]
  if name then
    M.flip(name)
  end
end

--- Opens the settings panel.
function M.open()
  if panel and vim.api.nvim_win_is_valid(panel.win) then
    return vim.api.nvim_set_current_win(panel.win)
  end
  local lines = actions.rows(current(), pinned)
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line) + 2)
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    width = math.min(width, vim.o.columns - 4),
    height = math.min(#lines, vim.o.lines - 6),
    row = 2,
    col = math.floor((vim.o.columns - width) / 2),
    title = " " .. require("yggdrasil.skin").title("Settings") .. " ",
    title_pos = "center",
  })
  vim.wo[win].cursorline = true
  panel = { buf = buf, win = win, ns = vim.api.nvim_create_namespace("yggdrasil_settings") }
  draw()
  local function close()
    pcall(vim.api.nvim_win_close, win, true)
    panel = nil
  end
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, close, { buffer = buf, nowait = true })
  end
  for _, key in ipairs({ "<CR>", "<Space>" }) do
    vim.keymap.set("n", key, flip_under_cursor, { buffer = buf, nowait = true })
  end
  vim.keymap.set("n", "p", M.pick_profile, { buffer = buf, nowait = true })
end

local function command(opts)
  local args = opts.fargs
  if #args == 0 then
    return M.open()
  end
  if args[1] == "profile" then
    if args[2] then
      return M.profile(args[2])
    end
    return M.pick_profile()
  end
  M.flip(args[1])
end

local function complete(_, line)
  if line:match("^%S+%s+profile%s+%S*$") then
    local names = actions.profile_names()
    table.insert(names, "auto")
    table.insert(names, "off")
    return names
  end
  local names = { "profile" }
  for _, switch in ipairs(actions.SWITCHES) do
    table.insert(names, switch.name)
  end
  return names
end

--- Assigns a profile to the current repository; persistence is opt-in.
function M.workspace(name)
  local root = workspace_root()
  local key = vim.fn.sha256(root)
  if name == "pick" then
    return vim.ui.select(
      vim.list_extend(actions.profile_names(), { "off" }),
      { prompt = "Workspace profile" },
      function(choice)
        if choice and workspace_root() == root then
          M.workspace(choice)
        end
      end
    )
  end
  if name == "" then
    return vim.notify(
      root .. ": " .. (workspaces[key] or "no workspace profile"),
      vim.log.levels.INFO,
      { title = "Settings" }
    )
  end
  if name ~= "off" and not actions.PROFILES[name] then
    return vim.notify("No profile named " .. name, vim.log.levels.WARN, { title = "Settings" })
  end
  stop_auto()
  workspaces[key] = name ~= "off" and name or nil
  if vim.g.yggdrasil_workspace_profiles_persist == true then
    local choice = workspaces[key]
    require("yggdrasil.state").update(M.WORKSPACE_FILE, function(data)
      return actions.save_workspace(data, key, choice)
    end, function(ok)
      if not ok then
        vim.notify(
          "Workspace profile applied for this session but could not be saved",
          vim.log.levels.WARN,
          { title = "Settings" }
        )
      end
    end)
  end
  apply_workspace()
  draw()
end

function M.setup()
  local values
  values, pinned = actions.startup(read_state(), vim.g)
  for name, value in pairs(values) do
    vim.g[actions.var(name)] = value
  end
  if vim.g.yggdrasil_workspace_profiles_persist == true then
    workspaces =
      actions.saved_workspaces(require("yggdrasil.utils").read_json_state(M.WORKSPACE_FILE) or {})
    workspace_name = workspaces[vim.fn.sha256(workspace_root())]
    local changed
    changed, workspace_before = actions.workspace(workspace_name, current(), {}, pinned)
    -- Other modules have not started. Apply globals without calling their live hooks.
    for name, value in pairs(changed) do
      vim.g[actions.var(name)] = value
    end
  end
  local group = vim.api.nvim_create_augroup("yggdrasil_workspace_profiles", { clear = true })
  vim.api.nvim_create_autocmd({ "DirChanged", "TabEnter", "WinEnter" }, {
    group = group,
    callback = function()
      if next(workspaces) or workspace_name then
        apply_workspace()
        draw()
      end
    end,
  })
  vim.api.nvim_create_user_command("YggWorkspaceProfile", function(opts)
    M.workspace(opts.args)
  end, {
    nargs = "?",
    complete = function()
      return vim.list_extend(actions.profile_names(), { "off", "pick" })
    end,
    desc = "Profile for the active repository",
  })
  vim.api.nvim_create_user_command("Yggdrasil", command, {
    nargs = "*",
    complete = complete,
    desc = "Yggdrasil settings, a switch to flip or a profile",
  })
end

return M
