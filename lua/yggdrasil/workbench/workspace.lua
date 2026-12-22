-- Bookmarks connect a task to several repositories. Session restoration stays with repos.
local M = {}
local checkpoint = require("yggdrasil.workbench.checkpoint")
local file = vim.fn.stdpath("state") .. "/yggdrasil_workspaces.json"
local function stored()
  return require("yggdrasil.utils").read_json_state(file) or {}
end
local function update(key, change)
  require("yggdrasil.state").update(file, function(data)
    local task = data[key] or { repos = {} }
    change(task)
    data[key] = task
    return data
  end, function(ok)
    if ok then
      M.open(key)
    else
      vim.notify("Workspace could not be saved", vim.log.levels.ERROR, { title = "Workspace" })
    end
  end)
end
function M.files(key, root)
  local task = stored()[key]
  local files = {}
  local function visit(node)
    if type(node) ~= "table" then
      return
    end
    if node.kind == "file" and type(node.path) == "string" then
      table.insert(files, node.path)
    end
    for _, child in ipairs(node.children or {}) do
      visit(child)
    end
  end
  for _, entry in ipairs(task and task.repos or {}) do
    if
      entry.root == root and entry.branch == (require("yggdrasil.repos").branch(root) or "—")
    then
      visit(entry.layout)
    end
  end
  return files
end
function M.open(key)
  local tasks = stored()
  if not key then
    local list = vim.fn.sort(vim.tbl_keys(tasks))
    if #list == 0 then
      return vim.ui.input({ prompt = "Ticket or task name: " }, function(input)
        if input and vim.trim(input) ~= "" then
          M.open(vim.trim(input))
        end
      end)
    end
    return vim.ui.select(
      list,
      { prompt = "Workspaces · :YggWorkspace <name> to add" },
      function(choice)
        if choice then
          M.open(choice)
        end
      end
    )
  end
  local repos = require("yggdrasil.repos")
  local root = require("yggdrasil.git").repo()
  local task = tasks[key] or { repos = {} }
  local lines = { "  " .. (task.note or "No notes"), "" }
  for _, entry in ipairs(task.repos) do
    local current = repos.branch(entry.root) or "—"
    local previous = current ~= entry.branch and ("  (saved " .. entry.branch .. ")") or ""
    lines[#lines + 1] = "  "
      .. vim.fn.fnamemodify(entry.root, ":~")
      .. "   "
      .. current
      .. previous
      .. (entry.layout and "   ◆" or "")
  end
  if #task.repos == 0 then
    lines[3] = "  Press a to remember this repository"
  end
  local function restore(row, close, shells)
    local entry = task.repos[row - 2]
    if not entry or not entry.layout or not repos.is_repo(entry.root) then
      return vim.notify(
        "Save a checkpoint with a first",
        vim.log.levels.INFO,
        { title = "Workspace" }
      )
    end
    close()
    checkpoint.restore(entry.root, entry.layout, shells)
  end
  local win = require("yggdrasil.ui.panel").open({
    title = "Workspace · " .. key,
    lines = lines,
    width = 96,
    footer = "a save   r restore   R + shells   n note   Enter travel   s skill   g spirits   q close",
    keys = {
      r = function(row, close)
        restore(row, close, false)
      end,
      R = function(row, close)
        restore(row, close, true)
      end,
      a = function(_, close)
        if not repos.is_repo(root) then
          return vim.notify("Open a repository first", vim.log.levels.INFO, { title = "Workspace" })
        end
        close()
        local layout = checkpoint.capture(root)
        update(key, function(data)
          for _, entry in ipairs(data.repos) do
            if entry.root == root then
              entry.layout = layout
              entry.branch = repos.branch(root) or "—"
              return
            end
          end
          table.insert(
            data.repos,
            { root = root, layout = layout, branch = repos.branch(root) or "—" }
          )
        end)
      end,
      n = function(_, close)
        close()
        vim.ui.input({ prompt = "Task note: ", default = task.note or "" }, function(note)
          if note then
            update(key, function(data)
              data.note = note
            end)
          end
        end)
      end,
      ["<CR>"] = function(row, close)
        local entry = task.repos[row - 2]
        if entry and repos.is_repo(entry.root) then
          close()
          repos.open(entry.root)
        end
      end,
      g = function(row, close)
        local repo = task.repos[row - 2]
        close()
        require("yggdrasil.workbench.spirits").open(repo and repo.root or root, key)
      end,
      s = function(_, close)
        close()
        require("yggdrasil.workbench").skill(nil, key)
      end,
    },
  })
  vim.api.nvim_win_set_cursor(win, { 3, 0 })
end
function M.setup()
  vim.api.nvim_create_user_command("YggWorkspace", function(cmd)
    M.open(cmd.args ~= "" and cmd.args or nil)
  end, {
    nargs = "?",
    complete = function()
      return vim.tbl_keys(stored())
    end,
    desc = "Open a ticket workspace",
  })
end
return M
