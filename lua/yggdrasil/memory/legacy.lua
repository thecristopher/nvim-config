-- Moves what older versions kept in loose files into the memory. A file goes away only once the
-- database has what it held.
local spaces = require("yggdrasil.memory.spaces")

local M = {}

local function add(found, space, key, value)
  table.insert(found.items, {
    space = space,
    key = key,
    value = vim.json.encode(value),
    days = spaces.days(space, value),
  })
end

local function read_map(found, file, space)
  local saved = require("yggdrasil.utils").read_json_state(file)
  if not saved then
    return
  end
  for key, value in pairs(saved) do
    add(found, space, key, value)
  end
  table.insert(found.files, file)
end

--- What the old files hold.
---@param state string the folder of Neovim's state
---@return { items: table[], files: string[] }
function M.read(state)
  local found = { items = {}, files = {} }
  read_map(found, state .. "/yggdrasil_quests.json", "quest")
  read_map(found, state .. "/yggdrasil_queue_dismissed.json", "dismissed")
  for _, file in ipairs(vim.fn.glob(state .. "/yggdrasil/drafts/*.md", false, true)) do
    add(found, "draft", vim.fn.fnamemodify(file, ":t:r"), vim.fn.readfile(file))
    table.insert(found.files, file)
  end
  return found
end

--- Moves them, telling when nothing is left to move.
---@param request fun(args: table, done: fun(), fail: fun())
---@param done fun()
function M.move(request, done)
  local state = vim.fn.stdpath("state") --[[@as string]]
  local found = M.read(state)
  if #found.files == 0 then
    return done()
  end
  request({ op = "adopt", items = found.items }, function()
    for _, file in ipairs(found.files) do
      vim.uv.fs_unlink(file)
    end
    -- only goes when it is empty
    vim.uv.fs_rmdir(state .. "/yggdrasil/drafts")
    done()
  end, done)
end

return M
