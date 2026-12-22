-- Join the active campaign, current working tree and manual checkpoint on demand.
local M = {}
local api = vim.api
function M.references(files)
  if type(files) ~= "table" or not vim.islist(files) or #files > 8 then
    return {}
  end
  local safe = {}
  for _, path in ipairs(files) do
    if
      type(path) == "string"
      and #path > 0
      and #path <= 180
      and not path:find("[%c\\:]")
      and not path:match("^[/~]")
      and not ("/" .. path .. "/"):find("/%.%./")
      and not ("/" .. path .. "/"):find("/%.git/")
    then
      table.insert(safe, path)
    end
  end
  return safe
end
function M.collect(dir, changed, saved, refs)
  local root = vim.uv.fs_realpath(dir)
  local list, seen = {}, {}
  if not root then
    return list
  end
  local function add(file, kind)
    local real = vim.uv.fs_realpath(file)
    if
      not real
      or seen[real]
      or not vim.startswith(real, root .. "/")
      or vim.fn.filereadable(real) ~= 1
    then
      return
    end
    local path = real:sub(#root + 2)
    if path:find("%c") or path:match("^%.git/") then
      return
    end
    seen[real] = true
    local test = path:find("[./_]spec[./_]")
      or path:find("[./_]test[./_]")
      or path:match("^tests?/")
      or path:find("/tests?/")
    list[#list + 1] = { file = real, label = kind .. (test and " · test" or "") .. "  " .. path }
  end
  for i, entry in ipairs(changed) do
    if i > 300 then
      break
    end
    add(dir .. "/" .. entry.path, "Git " .. entry.code)
  end
  for _, path in ipairs(refs) do
    add(dir .. "/" .. path, "Skill")
  end
  for _, file in ipairs(saved) do
    add(file, "Checkpoint")
  end
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" then
      add(api.nvim_buf_get_name(buf), "Open")
    end
  end
  return list
end
function M.open()
  local campaign = require("yggdrasil.campaign")
  local git = require("yggdrasil.git")
  local dir = git.repo()
  local q = campaign.active(dir)
  if not q then
    return vim.notify(
      "Select a quest on this branch first",
      vim.log.levels.INFO,
      { title = "Context" }
    )
  end
  local function current()
    return dir == git.repo() and campaign.matches(dir, q)
  end
  vim.system(
    { "git", "-C", dir, "status", "--porcelain=v1", "-z", "--untracked-files=normal" },
    { timeout = 6000 },
    vim.schedule_wrap(function(r)
      if not current() then
        return
      end
      if r.code ~= 0 then
        vim.notify("Git status unavailable", vim.log.levels.WARN, { title = "Context" })
      end
      local changes = require("yggdrasil.git.actions").parse_status(r.code == 0 and r.stdout or "")
      if #changes > 300 then
        vim.notify(
          "Showing the first 300 Git entries. Open repository status for all changes.",
          vim.log.levels.INFO,
          { title = "Context" }
        )
      end
      local saved = require("yggdrasil.workbench.workspace").files(q.ticket, dir)
      local list = M.collect(dir, changes, saved, campaign.references(dir))
      if #list == 0 then
        return vim.notify(
          "No files yet for " .. q.ticket,
          vim.log.levels.INFO,
          { title = "Context" }
        )
      end
      vim.ui.select(list, {
        prompt = q.ticket .. " · files",
        format_item = function(item)
          return item.label
        end,
      }, function(item)
        if item and current() then
          require("yggdrasil.workbench.preview").open(item.file)
        end
      end)
    end)
  )
end
return M
