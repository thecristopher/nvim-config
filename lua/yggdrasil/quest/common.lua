-- What every step of a quest shares: where you are, how it speaks and how it asks Jira.
local M = {}

---@param text string
---@param level? integer
function M.tell(text, level)
  vim.notify(text, level or vim.log.levels.INFO, { title = "Quest" })
end

---@param text string
function M.warn(text)
  M.tell(text, vim.log.levels.WARN)
end

function M.refresh()
  require("yggdrasil.queue").refresh(true)
end

--- The repository you are in, or the folder when it is none.
---@return string
function M.here()
  return require("yggdrasil.repos").root() or vim.fn.getcwd()
end

--- The folder that holds your clones.
---@return string
function M.repos_dir()
  local cfg = require("yggdrasil.desk").config()
  local dir = cfg and vim.fn.expand(cfg.repos_dir) or ""
  return vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd()
end

--- Whether another living nvim holds a step. After a restart its number may belong to anything.
---@param record QuestRecord
---@return boolean
function M.elsewhere(record)
  if not record.pid or record.pid == vim.uv.os_getpid() then
    return false
  end
  local process = vim.api.nvim_get_proc(record.pid)
  return type(process) == "table" and process.name == "nvim"
end

--- Reads the ticket of a Claude that ended its turn, offering to ask again when Jira does not answer.
---@param run QuestRun
---@param settle fun(run: QuestRun, ticket: QuestTicket, me: string)
function M.ask_jira(run, settle)
  if run.leaving or run.farewell then
    return
  end
  require("yggdrasil.quest.jira").read(run.key, function(ticket, me)
    if not ticket then
      M.warn(("Could not check %s in Jira: %s"):format(run.key, me))
      return require("yggdrasil.quest.talk").propose(run, "ask Jira again", function()
        M.ask_jira(run, settle)
      end)
    end
    if me and not run.leaving and not run.farewell then
      settle(run, ticket, me)
    end
  end)
end

return M
