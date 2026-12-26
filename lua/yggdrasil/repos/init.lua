-- Repo radar: scans your dev folders in the background, remembers where
-- you have been, and feeds the dashboard plus the <leader>fp picker.
--
-- Override the scan folders with vim.g.yggdrasil_repo_roots = { "~/somewhere" }
-- Turn off auto root hopping with vim.g.yggdrasil_autoroot = false
local actions = require("yggdrasil.repos.actions")

local M = {}

local state_dir = vim.fn.stdpath("state")
-- the old dashboard already wrote visits here, so keep reading it
local visits_file = state_dir .. "/yggdrasil_recent_projects.json"
local scan_file = state_dir .. "/yggdrasil_scanned_repos.json"

local function read_json_list(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return {}
  end
  local decoded_ok, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
  return (decoded_ok and type(decoded) == "table") and decoded or {}
end

-- the ranked list checks every scanned repo on disk, and the HUD asks for it on every rebuild, so
-- the whole ranking is kept a few seconds, sliced per limit, and dropped whenever a list is written
local LIST_TTL_MS = 10000
local listed

local function write_json_list(path, list)
  listed = nil
  require("yggdrasil.utils").write_state(path, { vim.json.encode(list) })
end

local function last_activity(repo)
  -- the index is rewritten on every stage, checkout and commit
  local stat = vim.uv.fs_stat(repo .. "/.git/index") or vim.uv.fs_stat(repo .. "/.git")
  return stat and stat.mtime.sec or 0
end

-- straight through libuv, readfile goes through vimscript first
local function first_line(path)
  local fd = vim.uv.fs_open(path, "r", 438)
  if not fd then
    return nil
  end
  local data = vim.uv.fs_read(fd, 512, 0)
  vim.uv.fs_close(fd)
  return data and data:match("^[^\r\n]*") or nil
end

function M.branch(repo)
  local git_path = repo .. "/.git"
  -- worktrees and submodules have a .git file pointing at the real git folder
  if vim.fn.filereadable(git_path) == 1 then
    git_path = actions.gitdir_from_file(first_line(git_path), repo)
    if not git_path then
      return nil
    end
  end
  return actions.branch_from_head(first_line(git_path .. "/HEAD"))
end

--- Tells whether a folder is a real git repo, one whose .git leads to a readable HEAD.
---@param dir string
---@return boolean
function M.is_repo(dir)
  local git = vim.uv.fs_stat(dir .. "/.git")
  if not git then
    return false
  end
  -- opening a file costs ten times a stat here, and the HUD checks every scanned repo, so a .git
  -- folder only needs a HEAD with something in it. Worktrees and submodules read their .git file
  if git.type == "directory" then
    local head = vim.uv.fs_stat(dir .. "/.git/HEAD")
    return head ~= nil and head.type == "file" and head.size > 0
  end
  return M.branch(dir) ~= nil
end

local function git_root(path)
  if not path or path == "" then
    return nil
  end
  local markers = vim.fs.find(".git", { path = path, upward = true, limit = math.huge })
  return actions.pick_root(markers, M.is_repo)
end

--- Returns the git repo a path lives in, nil outside of one.
---@param path string|nil defaults to the working directory
---@return string|nil
function M.root(path)
  return git_root(path or vim.fn.getcwd())
end

function M.record_visit(dir)
  local root = git_root(dir)
  if not root then
    return
  end
  write_json_list(visits_file, actions.remember(read_json_list(visits_file), root, 30))
end

-- ranks the visited and scanned repos straight from disk, a folder that is gone has no HEAD either
local function rank_now()
  local visited = vim.tbl_filter(M.is_repo, read_json_list(visits_file))
  local scanned = vim.tbl_filter(M.is_repo, read_json_list(scan_file))

  local activity = {}
  for _, repo in ipairs(scanned) do
    activity[repo] = last_activity(repo)
  end

  return actions.rank(visited, scanned, activity)
end

--- The repos to offer, visited first then the most active, remembered for a few seconds.
---@param limit integer|nil
---@return string[]
function M.list(limit)
  if not listed or vim.uv.now() - listed.at >= LIST_TTL_MS then
    listed = { at = vim.uv.now(), repos = rank_now() }
  end
  return vim.list_slice(listed.repos, 1, limit or #listed.repos)
end

function M.roots()
  return actions.expand_roots(vim.g.yggdrasil_repo_roots or actions.DEFAULT_ROOTS)
end

function M.scan(on_done)
  local roots = M.roots()
  if #roots == 0 then
    -- whoever waits on the scan still hears back, so a progress bar never spins forever
    if on_done then
      on_done({})
    end
    return
  end

  -- vim.fn is off limits inside the process callback, so hop back to the main loop first
  vim.system(
    actions.scan_command(roots),
    { text = true },
    vim.schedule_wrap(function(result)
      local repos = actions.parse_scan_output(result.stdout)
      write_json_list(scan_file, repos)
      if on_done then
        on_done(repos)
      end
    end)
  )
end

-- the lua api skips the command parser, so Windows paths with spaces survive
local function show_tree(dir, focus)
  require("neo-tree.command").execute({
    action = focus and "focus" or "show",
    source = "filesystem",
    dir = dir,
  })
end

local PICKERS = {
  files = function(dir)
    Snacks.picker.files({ cwd = dir })
  end,
  grep = function(dir)
    Snacks.picker.grep({ cwd = dir })
  end,
  recent = function()
    require("yggdrasil.find").recent("repo")
  end,
}

-- the picker closes when another window grabs focus, so wait for the tree to finish drawing
local function picker_after_tree(dir, name)
  local events = require("neo-tree.events")
  local opened = false
  local subscription = { event = events.AFTER_RENDER, id = "yggdrasil_picker_after_tree" }

  local function open_picker()
    if opened then
      return
    end
    opened = true
    events.unsubscribe(subscription)
    vim.schedule(function()
      PICKERS[name](dir)
    end)
  end

  subscription.handler = function(state)
    if state.name == "filesystem" then
      open_picker()
    end
  end
  events.subscribe(subscription)
  -- in case the tree skips a redraw, the picker still shows up
  vim.defer_fn(open_picker, 800)
end

local function buffer_infos()
  return vim.tbl_map(function(buf)
    return {
      id = buf,
      name = vim.api.nvim_buf_get_name(buf),
      listed = vim.bo[buf].buflisted,
      modified = vim.bo[buf].modified,
      buftype = vim.bo[buf].buftype,
    }
  end, vim.api.nvim_list_bufs())
end

-- the folder whose session is open. Reading a file of another repo moves nvim's cwd there (auto
-- root), and saving by cwd would then write this project's files over that repo's session
local home
local hopping = false

local function same_folder(one, other)
  return (vim.uv.fs_realpath(one) or one) == (vim.uv.fs_realpath(other) or other)
end

--- Tells whether a repo is the project open here, the one whose session is kept.
---@param root string
---@return boolean
function M.is_home(root)
  local mine = M.root(home)
  return mine ~= nil and same_folder(mine, root)
end

-- persistence names a session after the cwd and writes it inside, so it has to stand at home
local function go_home()
  if home and not same_folder(home, vim.fn.getcwd()) then
    vim.cmd.cd({ args = { vim.fn.fnameescape(home) }, mods = { noautocmd = true, silent = true } })
  end
end

local function at_home(run)
  local cwd = vim.fn.getcwd()
  go_home()
  local ok, result = pcall(run)
  if vim.fn.getcwd() ~= cwd then
    vim.cmd.cd({ args = { vim.fn.fnameescape(cwd) }, mods = { noautocmd = true, silent = true } })
  end
  if not ok then
    error(result, 0)
  end
  return result
end

-- the tree window would come back as an empty husk, so it never goes into a session
local function save_session()
  pcall(vim.api.nvim_command, "Neotree close")
  at_home(require("persistence").save)
end

local function close_project_buffers(infos)
  for _, buf in ipairs(actions.buffers_to_close(infos)) do
    pcall(Snacks.bufdelete, { buf = buf, force = false })
  end
end

-- keeps the session of the repo you are leaving and clears its files, unsaved work stays open
local function leave_project()
  if not M.root(home) then
    return
  end
  local infos = buffer_infos()
  if not actions.worth_saving(infos) then
    return
  end
  save_session()
  close_project_buffers(infos)
end

--- Saves the files open on the branch about to be left, when there is anything worth keeping.
function M.save_branch_session()
  if vim.g.yggdrasil_project_sessions == false then
    return
  end
  if actions.worth_saving(buffer_infos()) then
    save_session()
  end
end

--- Brings back the files saved on the checked out branch, unsaved work stays open.
---@return boolean restored false when the branch has no session of its own
function M.restore_branch_session()
  local persistence = require("persistence")
  if vim.g.yggdrasil_project_sessions == false then
    return false
  end
  local file = at_home(persistence.current)
  if vim.fn.filereadable(file) == 0 then
    return false
  end
  close_project_buffers(buffer_infos())
  go_home()
  require("yggdrasil.repos.session").load()
  return true
end

-- a project with nothing to bring back opens its HUD instead of an empty [No Name]
local function greet_blank_page()
  local window = require("yggdrasil.hud.window")
  if window.blank(window.regular()) then
    require("yggdrasil.hud").open()
  end
end

-- swaps the project behind the travel: keeps the old session, moves in and brings the new one back
local function arrive(repo, first_visit, picker, guided, task)
  local sessions = vim.g.yggdrasil_project_sessions ~= false and not M.is_home(repo)
  if sessions then
    leave_project()
  end
  task:update("Opening " .. vim.fs.basename(repo))
  vim.fn.chdir(repo)
  -- a visit may have left the cwd there already, and then no DirChanged says so
  home = repo
  M.record_visit(repo)
  if not first_visit then
    require("yggdrasil.sound").play("continue")
  end
  if sessions then
    task:update("Restoring project session")
    require("yggdrasil.repos.session").load()
  end
  if guided then
    return
  end
  local arrival = actions.after_travel(first_visit, picker)
  if arrival then
    picker_after_tree(repo, arrival)
  else
    greet_blank_page()
  end
  show_tree(repo)
end

--- Travels to a repo: the travel covers the screen with its name, the old project's session is kept
--- behind it and the new one comes back with the files you had open there. A first visit, or a
--- picker asked for, opens that picker on arrival, and a first visit is announced once the screen clears.
---@param repo string
---@param picker? "files"|"grep"|"recent"
---@param context? string active ticket and step on the travel sign
---@param ready? fun(dir: string) continue after the session and travel finish
function M.open(repo, picker, context, ready)
  local name = vim.fs.basename(repo)
  local first_visit = not actions.returning(read_json_list(visits_file), repo)
  local route = require("yggdrasil.cinema.route")
  route.stop()
  local branch = M.branch(repo)
  local failed = false
  require("yggdrasil.fog").roll(context and (name .. " · " .. context) or name, {
    caption = vim.g.yggdrasil_cinema ~= false and branch or nil,
    effect = require("yggdrasil.franchise.universe").current().travel,
    duration = require("yggdrasil.signpost.actions").PROJECT_MS,
    on_covered = function()
      local task = require("yggdrasil.progress").start({
        id = "ygg_travel",
        root = repo,
        title = name,
        message = "Switching projects",
      })
      local ok, err = pcall(arrive, repo, first_visit, picker, ready ~= nil, task)
      if not ok then
        failed = true
        return task:fail(tostring(err))
      end
      task:done("Opened " .. name)
    end,
    -- only the first visit is spoken, coming back happens too often to hear the same line every time
    on_done = function()
      if failed then
        return
      end
      if branch and not picker and not first_visit and M.root() == repo then
        route.show(1, branch)
      end
      if ready then
        vim.schedule(function()
          ready(repo)
        end)
      end
      if not first_visit then
        return
      end
      require("yggdrasil.banner").show("grace", { subtitle = name })
      require("yggdrasil.voice").say("traveled")
    end,
  })
end

-- a repo travels with its session and fog, any other folder just becomes the cwd beside the tree
local function open_dir(dir)
  if M.is_repo(dir) then
    return M.open(dir)
  end
  vim.fn.chdir(dir)
  show_tree(dir, true)
end

local function folder_items(dir)
  local entries = {}
  -- a folder you cannot read lists as empty instead of breaking the browser
  pcall(function()
    for name, kind in vim.fs.dir(dir) do
      table.insert(entries, { name = name, type = kind })
    end
  end)
  return vim.tbl_map(function(name)
    local path = vim.fs.joinpath(dir, name)
    local repo = M.is_repo(path)
    return { text = name, file = path, dir = true, repo = repo, icon = repo and "󰊢 " or "󰉋 " }
  end, actions.subfolders(entries))
end

local function format_folder(item)
  return {
    { item.icon, item.repo and "SnacksPickerGitBranch" or "SnacksPickerDirectory" },
    { item.text, "SnacksPickerFile" },
  }
end

local BROWSE_KEYS = "l enter  h up  o open  . open here  / filter"

--- Browses folders with the keyboard in normal mode, starting at a dev folder. Enter travels to
--- a repo and goes into any other folder, a folder with nothing inside opens right away.
---@param dir? string
function M.browse(dir)
  dir = dir or actions.browse_root(M.roots(), vim.fn.getcwd(), vim.fn.expand("~"))
  local items = folder_items(dir)
  if #items == 0 then
    return open_dir(dir)
  end

  local function go(picker, target)
    picker:close()
    vim.schedule(function()
      M.browse(target)
    end)
  end

  Snacks.picker({
    title = actions.display_path(dir) .. "  " .. BROWSE_KEYS,
    items = items,
    focus = "list",
    preview = "directory",
    format = format_folder,
    confirm = function(picker, item)
      if item and item.repo then
        picker:close()
        return open_dir(item.file)
      end
      go(picker, item and item.file or dir)
    end,
    actions = {
      enter = function(picker, item)
        go(picker, item and item.file or dir)
      end,
      up = function(picker)
        go(picker, vim.fs.dirname(dir))
      end,
      open = function(picker, item)
        picker:close()
        open_dir(item and item.file or dir)
      end,
      open_here = function(picker)
        picker:close()
        open_dir(dir)
      end,
    },
    win = {
      list = {
        keys = { l = "enter", h = "up", ["-"] = "up", o = "open", ["."] = "open_here" },
      },
    },
  })
end

local function repo_items()
  local items = {}
  for index, repo in ipairs(M.list()) do
    table.insert(items, {
      idx = index,
      text = repo,
      file = repo,
      dir = true,
      icon = "󰊢 ",
      name = vim.fs.basename(repo),
      branch = M.branch(repo) or "",
      where = actions.display_path(vim.fs.dirname(repo)),
    })
  end
  return items
end

local function format_item(item)
  return {
    { item.icon, "SnacksPickerIcon" },
    { item.name, "SnacksPickerFile" },
    { "  " .. item.branch, "SnacksPickerGitBranch" },
    { "  " .. item.where, "SnacksPickerDir" },
  }
end

-- known repos first so most opens are a few letters and Enter, the browser is the escape hatch
function M.open_folder()
  local items = repo_items()
  if #items == 0 then
    return M.browse()
  end

  table.insert(items, {
    idx = #items + 1,
    text = "browse another folder",
    file = actions.browse_root(M.roots(), vim.fn.getcwd(), vim.fn.expand("~")),
    dir = true,
    browse = true,
    icon = "󰝰 ",
    name = "Browse another folder…",
    branch = "",
    where = "",
  })

  Snacks.picker({
    title = "Open Folder",
    items = items,
    preview = "directory",
    format = format_item,
    confirm = function(picker, item)
      picker:close()
      if not item then
        return
      end
      if item.browse then
        return M.browse()
      end
      open_dir(item.file)
    end,
  })
end

local function travel_with(name)
  return function(picker, item)
    picker:close()
    if item then
      M.open(item.file, name)
    end
  end
end

local TRAVEL_KEYS = {
  ["<C-f>"] = { "travel_files", mode = { "i", "n" } },
  ["<C-g>"] = { "travel_grep", mode = { "i", "n" } },
  ["<C-o>"] = { "travel_recent", mode = { "i", "n" } },
}

--- Sites of Grace: Enter travels, <C-f> <C-g> <C-o> travel and open files, grep or recent there.
function M.pick()
  Snacks.picker({
    title = require("yggdrasil.franchise").current().words.sites
      .. "  <C-f> files  <C-g> grep  <C-o> recent",
    items = repo_items(),
    preview = "directory",
    format = format_item,
    confirm = travel_with(nil),
    actions = {
      travel_files = travel_with("files"),
      travel_grep = travel_with("grep"),
      travel_recent = travel_with("recent"),
    },
    win = { input = { keys = TRAVEL_KEYS }, list = { keys = TRAVEL_KEYS } },
  })
end

local function maybe_change_root(buf)
  if vim.g.yggdrasil_autoroot == false then
    return
  end
  if vim.bo[buf].buftype ~= "" then
    return
  end

  local file = vim.api.nvim_buf_get_name(buf)
  local ignored_dirs = { vim.fn.stdpath("data"), vim.fn.stdpath("cache"), vim.fn.stdpath("state") }
  if actions.is_ignored(file, ignored_dirs) then
    return
  end

  local cwd = vim.fn.getcwd()
  local root = git_root(vim.fs.dirname(file))
  if root and actions.should_change_root(file, cwd, root) then
    -- with a project open this is only a visit, its session stays the one to keep
    hopping = M.root(home) ~= nil
    pcall(vim.fn.chdir, root)
    hopping = false
  end
end

-- launching inside a repo you know continues the game, unless the title screen already plays today
local function continue_on_launch()
  home = home or vim.fn.getcwd()
  local root = M.root()
  local returning = actions.returning(read_json_list(visits_file), root)
  M.record_visit(vim.fn.getcwd())
  if returning and not require("yggdrasil.title").due_today() then
    require("yggdrasil.sound").play("continue")
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_repos", { clear = true })

  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = continue_on_launch,
  })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function(ev)
      if ev.match == "global" and not hopping then
        home = vim.fn.getcwd()
      end
      M.record_visit(vim.fn.getcwd())
    end,
  })
  -- persistence saves by cwd when nvim closes, right after this
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "PersistenceSavePre",
    callback = go_home,
  })

  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(ev)
      maybe_change_root(ev.buf)
    end,
  })

  -- wait until the UI is up so startup time stays snappy
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "VeryLazy",
    once = true,
    callback = function()
      M.scan(function()
        require("yggdrasil.hud").refresh(true)
      end)
    end,
  })

  vim.api.nvim_create_user_command("Repos", M.pick, { desc = "Pick a repository" })
  vim.api.nvim_create_user_command(
    "OpenFolder",
    M.open_folder,
    { desc = "Open a folder with the tree" }
  )
  vim.api.nvim_create_user_command("BrowseFolders", function()
    M.browse()
  end, { desc = "Browse folders with hjkl" })
  vim.api.nvim_create_user_command("ReposRescan", function()
    local task = require("yggdrasil.progress").start({
      id = "yggdrasil_repos",
      title = "Repos",
      message = "Scanning for repositories…",
    })
    M.scan(function(repos)
      task:done(("Found %d repositories"):format(#repos))
    end)
  end, { desc = "Rescan repository folders" })
end

return M
