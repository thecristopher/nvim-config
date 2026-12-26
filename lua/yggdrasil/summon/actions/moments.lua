-- What the character says about Claude's work, read from one event of its hooks: she speaks as the
-- one who did it, only at the moments that change something, with a calm between them so she never
-- covers the work. Pure logic only, yggdrasil/summon says them.
local M = {}

-- every moment Claude's work can bring: the voice hears the first three from every character
-- (SPOKEN) and the rest only from the ones with words for them (CLAUDE_WORK)
M.MOMENTS = {
  "claude_waiting",
  "claude_compacted",
  "claude_wrapped",
  "claude_failed",
  "claude_tests_passed",
  "claude_tests_failed",
  "claude_committed",
  "claude_pushed",
  "claude_pr_opened",
  "claude_todos_done",
  "claude_subagent",
}

-- the quiet she keeps after speaking about Claude's work before the next small thing
M.CALM_MS = 60000

-- what she says right away even inside the calm: a call to answer, a failure and a new PR
M.PRESSING = {
  claude_waiting = true,
  claude_failed = true,
  claude_tests_failed = true,
  claude_pr_opened = true,
}

-- the commands that run a test suite, matched as whole words in the command Claude ran
M.TEST_RUNNERS = {
  "npm test",
  "npm run test",
  "yarn test",
  "pnpm test",
  "bun test",
  "npx jest",
  "npx vitest",
  "jest",
  "vitest",
  "pytest",
  "go test",
  "cargo test",
  "busted",
  "rspec",
  "phpunit",
  "mocha",
  "make test",
  "mix test",
  "dotnet test",
  "scripts/test.sh",
  "PlenaryBusted",
}

-- whether text holds a runner as a whole word: nothing glued before it and nothing but the end, a
-- space or a shell separator after it
local function holds(text, runner)
  local from = 1
  while true do
    local start, finish = text:find(runner, from, true)
    if not start then
      return false
    end
    local before = start == 1 and " " or text:sub(start - 1, start - 1)
    local after = text:sub(finish + 1, finish + 1)
    if before:match("[%s/;&|(]") and (after == "" or after:match("[%s;&|)]")) then
      return true
    end
    from = finish + 1
  end
end

---Whether a command runs a test suite.
---@param command string|nil the command Claude ran
---@return boolean
function M.is_test(command)
  if type(command) ~= "string" then
    return false
  end
  for _, runner in ipairs(M.TEST_RUNNERS) do
    if holds(command, runner) then
      return true
    end
  end
  return false
end

---Whether a todo list just got done: it had something left before and nothing now, with at least
---two items so a one line list is no milestone.
---@param before table[]|nil todos as summon keeps them, each with a status
---@param after table[]|nil
---@return boolean
function M.todos_done(before, after)
  if type(after) ~= "table" or #after < 2 then
    return false
  end
  for _, todo in ipairs(after) do
    if todo.status ~= "completed" then
      return false
    end
  end
  for _, todo in ipairs(before or {}) do
    if todo.status ~= "completed" then
      return true
    end
  end
  return false
end

-- what a Bash call that finished is worth saying: the biggest git step first, then a green suite
local function after_command(event)
  local git = event.git or {}
  if git.pr and git.pr.action == "created" then
    return {
      moment = "claude_pr_opened",
      vars = { number = tostring(git.pr.number), url = git.pr.url },
    }
  end
  if git.push then
    return { moment = "claude_pushed", vars = { branch = git.push } }
  end
  if git.commit then
    return { moment = "claude_committed" }
  end
  if M.is_test(event.command) then
    return { moment = "claude_tests_passed" }
  end
  return nil
end

-- what a tool that finished is worth saying
local function after_tool(before, after, event)
  if event.tool == "Bash" then
    return after_command(event)
  end
  if event.tool == "TodoWrite" and M.todos_done(before.todos, after.todos) then
    return { moment = "claude_todos_done" }
  end
  return nil
end

-- what the end of a turn is worth saying: a failure always, a success only after a long turn
local function after_turn(before, after, event, long_ms)
  if event.hook == "StopFailure" then
    return { moment = "claude_failed" }
  end
  local turn = after.last_turn
  local working = before.phase ~= "idle" or before.turn ~= nil
  if working and turn and not turn.failed and turn.duration_ms >= long_ms then
    return { moment = "claude_wrapped" }
  end
  return nil
end

---The moment one event is worth, nil when it is not worth a word. A finished skill speaks about
---what came out of it instead of anything else.
---@param before table summon's state before the event
---@param after table summon's state after it
---@param event table from yggdrasil.claude_ui.actions.bridge
---@param long_ms integer how long a turn runs before its end is worth a word
---@return { moment: string, vars?: table<string, string> }|nil
function M.detect(before, after, event, long_ms)
  if after.skill_done then
    return { moment = after.skill_done.moment, vars = after.skill_done.vars }
  end
  local hook = event.hook
  if hook == "PermissionRequest" then
    return { moment = "claude_waiting" }
  end
  if hook == "PreCompact" then
    return { moment = "claude_compacted" }
  end
  if hook == "PostToolUseFailure" then
    return M.is_test(event.command) and { moment = "claude_tests_failed" } or nil
  end
  if hook == "PostToolUse" then
    return after_tool(before, after, event)
  end
  if hook == "PreToolUse" and event.tool == "Task" and (before.crew or 0) == 0 then
    return { moment = "claude_subagent" }
  end
  if hook == "Stop" or hook == "StopFailure" then
    return after_turn(before, after, event, long_ms)
  end
  return nil
end

---The moment one hook event is worth when Claude runs outside the editor, where nothing keeps
---summon's state: the end of a long turn, a failed one, a call to answer and what a command did.
---@param event table|nil from yggdrasil.claude_ui.actions.bridge
---@param long_turn boolean whether the turn that ended ran long enough to be worth a word
---@return { moment: string, vars?: table<string, string> }|nil
function M.outside(event, long_turn)
  if not event then
    return nil
  end
  local hook = event.hook
  if hook == "Stop" then
    return long_turn and { moment = "claude_wrapped" } or nil
  end
  if hook == "StopFailure" then
    return { moment = "claude_failed" }
  end
  if hook == "PermissionRequest" then
    return { moment = "claude_waiting" }
  end
  if hook == "PostToolUseFailure" then
    return M.is_test(event.command) and { moment = "claude_tests_failed" } or nil
  end
  if hook == "PostToolUse" and event.tool == "Bash" then
    return after_command(event)
  end
  return nil
end

---Whether she says a moment now or lets it pass in silence: a pressing one or a finished skill
---always, anything else only once the calm since her last word about Claude is over.
---@param moment string
---@param last_at integer|nil when she last spoke about Claude's work, in milliseconds
---@param now integer
---@return boolean
function M.speaks(moment, last_at, now)
  if M.PRESSING[moment] or not vim.tbl_contains(M.MOMENTS, moment) then
    return true
  end
  return not last_at or now - last_at >= M.CALM_MS
end

return M
