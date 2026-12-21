-- Terminal output is only a status hint. Never execute it or grant approval from a marker.
local M = {}
local pending = {}
local skills = require("yggdrasil.summon.actions.skills")
local api = vim.api
local watched = {}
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

function M.consume(line, scope, provider)
  local result = skills.result(line)
  if not result or type(result.run) ~= "string" then
    return
  end
  local run = pending[result.run]
  if
    not run
    or (provider and provider ~= run.provider)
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
  },
    result.files
end

local function publish(result, files, buf)
  if buf then
    require("yggdrasil.workbench.signals").report(buf, result.status)
  end
  local campaign = package.loaded["yggdrasil.campaign"]
  if campaign and files then
    campaign.remember(result, files)
  end
  require("yggdrasil.engine").emit("SkillResult", result)
  vim.notify(
    result.skill .. " · " .. result.status,
    vim.log.levels.INFO,
    { title = result.provider, id = "ygg_skill_" .. result.run }
  )
end

--- Reads wrapped result markers from the originating terminal.
---@param lines string[]
---@param scope? string
---@param provider? string
---@param buf? integer
function M.scan(lines, scope, provider, buf)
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
      local result, files = M.consume(marker, scope, provider)
      if result then
        publish(result, files, buf)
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

--- Attaches one bounded observer to a terminal, scoped to its worktree when applicable.
---@param buf integer
---@param scope? string
---@param provider? string
function M.watch(buf, scope, provider)
  provider = provider or "Codex"
  if watched[buf] or not api.nvim_buf_is_loaded(buf) then
    return
  end
  local queued, scheduled = {}, false
  local function flush()
    scheduled = false
    local batches = queued
    queued = {}
    for _, batch in ipairs(batches) do
      M.scan(batch, scope, provider, buf)
    end
  end
  local attached = api.nvim_buf_attach(buf, false, {
    on_lines = function(_, _, _, first, _, last)
      if not next(pending) then
        return
      end
      -- Capture changed rows before another terminal repaint replaces them.
      local start = math.max(0, first - 8, last - 200)
      local finish = math.min(api.nvim_buf_line_count(buf), last + 8)
      if start < finish then
        queued[#queued + 1] = api.nvim_buf_get_lines(buf, start, finish, false)
      end
      if #queued > 8 then
        table.remove(queued, 1)
      end
      if not scheduled then
        scheduled = true
        vim.defer_fn(flush, 100)
      end
    end,
    on_detach = function()
      watched[buf] = nil
      vim.schedule(function()
        local gateway = package.loaded["yggdrasil.agents"]
        if gateway then
          gateway.terminal(provider, buf, false)
        end
      end)
    end,
  })
  if attached then
    watched[buf] = true
    local gateway = package.loaded["yggdrasil.agents"]
    if gateway then
      gateway.terminal(provider, buf, true)
    end
    api.nvim_create_autocmd("TermClose", {
      buffer = buf,
      once = true,
      callback = function()
        if gateway then
          gateway.terminal(provider, buf, false)
        end
      end,
    })
  end
end
return M
