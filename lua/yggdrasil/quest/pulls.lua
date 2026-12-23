-- Asks GitHub where the PRs of a quest stand.
local actions = require("yggdrasil.quest.actions")

local M = {}

--- Reads every PR and says where they stand together. A PR that does not answer says nothing, so
--- the quest waits for the next time.
---@param urls string[]
---@param done fun(state: "merged"|"closed"|"open", base: string)
function M.read(urls, done)
  local pulls, left = {}, #urls
  for _, url in ipairs(urls) do
    vim.system(
      { "gh", "pr", "view", url, "--json", actions.PULL_FIELDS },
      { text = true, timeout = 20000 },
      vim.schedule_wrap(function(result)
        left = left - 1
        local pull = result.code == 0 and actions.pull(result.stdout)
        if pull then
          table.insert(pulls, pull)
        end
        if left == 0 and #pulls == #urls then
          done(actions.pulls_state(pulls), actions.base_of(pulls))
        end
      end)
    )
  end
end

return M
