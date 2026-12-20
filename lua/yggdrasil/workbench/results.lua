-- Terminal output is only a status hint. Never execute it or grant approval from a marker.
local M = {}
local pending = {}
local skills = require("yggdrasil.summon.actions.skills")
local api = vim.api
function M.request(skill, provider, scope)
  local now = vim.uv.hrtime()
  for key, run in pairs(pending) do
    if now - run.at > 7200e9 then
      pending[key] = nil
    end
  end
  local key = vim.fn.sha256(tostring(now) .. ":" .. skill):sub(1, 12)
  pending[key] = { skill = skill, at = now, provider = provider or "Codex", scope = scope }
  return key
end

function M.consume(line, scope)
  local result = skills.result(line)
  if not result or type(result.run) ~= "string" then
    return
  end
  local run = pending[result.run]
  if
    not run
    or scope ~= run.scope
    or result.skill ~= run.skill
    or run.status == result.status
    or (run.status == "waiting_confirmation" and result.status == "running")
    or vim.uv.hrtime() - run.at > 7200e9
  then
    return
  end
  run.status = result.status
  if run.status ~= "running" and run.status ~= "waiting_confirmation" then
    pending[result.run] = nil
  end
  -- Only pass bounded structured labels to the HUD. No free-form terminal text.
  local verdict = result.verdict
  if verdict and (#verdict > 40 or not verdict:match("^[%a_-]+$")) then
    verdict = nil
  end
  return {
    skill = run.skill,
    status = run.status,
    run = result.run,
    provider = run.provider,
    ticket = result.ticket and #result.ticket <= 40 and result.ticket or nil,
    pr = result.pr and tostring(result.pr):sub(1, 20) or nil,
    verdict = verdict,
    priority = result.priority,
  }
end

function M.scan(lines, scope)
  for id, run in pairs(pending) do
    if vim.uv.hrtime() - run.at > 7200e9 then
      pending[id] = nil
    end
  end
  local marker
  for _, line in ipairs(lines) do
    local start = vim.trim(line):gsub("^•%s*", "")
    if start:match("^YGG_RESULT%s+{") then
      marker = start
    elseif marker then
      marker = marker .. start
    end
    if marker and #marker > 2060 then
      marker = nil
    end
    if marker and marker:sub(-1) == "}" then
      local result = M.consume(marker, scope)
      if result then
        require("yggdrasil.engine").emit("SkillResult", result)
        vim.notify(
          result.skill .. " · " .. result.status,
          vim.log.levels.INFO,
          { title = result.provider, id = "ygg_skill_" .. result.run }
        )
      end
      marker = nil
    end
  end
end

function M.attach(buf)
  if not api.nvim_buf_is_valid(buf) then
    return
  end
  local tool = vim.b[buf].sidekick_cli
  if not tool or not (tool.name == "codex" or tool.cmd and tool.cmd[1] == "codex") then
    return
  end
  M.watch(buf)
end

function M.watch(buf, scope)
  local scheduled = false
  api.nvim_buf_attach(buf, false, {
    on_lines = function()
      if scheduled or not next(pending) then
        return
      end
      scheduled = true
      vim.defer_fn(function()
        scheduled = false
        if not api.nvim_buf_is_loaded(buf) then
          return
        end
        local first = math.max(0, api.nvim_buf_line_count(buf) - 80)
        M.scan(api.nvim_buf_get_lines(buf, first, -1, false), scope)
      end, 250)
    end,
  })
end
return M
