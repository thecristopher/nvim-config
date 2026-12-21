--- Keeps a milestone tied to the repository that produced it.
local M = {}
local context = require("yggdrasil.instinct.context")
local function repo()
  return require("yggdrasil.git").repo()
end

local event, show, enabled

--- Tries again when a source window becomes available.
function M.resume()
  if not event then
    return
  end
  if vim.uv.now() > event.deadline or not enabled() then
    event = nil
    return
  end
  if not context.source() or vim.fn.mode() ~= "n" then
    return
  end
  local dir = repo()
  if dir ~= event.root then
    event = nil
    return
  end
  local branch = require("yggdrasil.repos").branch(dir) or ""
  local quest = context.quest(dir, branch)
  local kind = require("yggdrasil.instinct.actions").follow(event, dir, branch, quest)
  if not kind then
    event = nil
    return
  end
  if show(kind, kind == "quest" and quest or nil) then
    event = nil
  end
end

local events = {
  YggdrasilCommitted = "committed",
  YggdrasilPublished = "published",
  YggdrasilQuestHint = "quest",
}
local function receive(ev)
  if not enabled() then
    return
  end
  local data = ev.data or {}
  local kind = events[ev.match]
  if not data.root then
    return
  end
  event = {
    kind = kind,
    id = data.id,
    rev = data.rev,
    root = data.root,
    branch = data.branch,
    deadline = vim.uv.now() + 60000,
  }
  local current = event
  vim.defer_fn(function()
    if event == current then
      M.resume()
    end
  end, 650)
end

--- Drops an outstanding suggestion when preferences change.
function M.clear()
  event = nil
end

--- Registers only confirmed Git actions and validated Campaign hints.
---@param group integer
---@param allowed fun():boolean
---@param display fun(kind:string,quest?:table):boolean
function M.setup(group, allowed, display)
  enabled, show = allowed, display
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = vim.tbl_keys(events), callback = receive }
  )
end
return M
