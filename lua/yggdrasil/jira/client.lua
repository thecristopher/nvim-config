-- Credentials are read from Keychain and passed to curl through stdin only.
local M = {}

local function escaped(value)
  return value:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("[\r\n]", "")
end

local function search(cfg, token, cursor, done)
  local body = vim.json.encode(require("yggdrasil.jira.actions").query(cursor))
  vim.system(
    {
      "curl",
      "--disable",
      "--silent",
      "--show-error",
      "--fail-with-body",
      "--max-time",
      "20",
      "--config",
      "-",
      "--request",
      "POST",
      "--header",
      "Accept: application/json",
      "--header",
      "Content-Type: application/json",
      "--data-binary",
      body,
      cfg.site .. "/rest/api/3/search/jql",
    },
    {
      text = true,
      timeout = 22000,
      stdin = 'user = "' .. escaped(cfg.email .. ":" .. token) .. '"\n',
    },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return done(
          nil,
          "Jira request failed. Check connectivity, Keychain access and API permissions."
        )
      end
      local ok, data = pcall(vim.json.decode, result.stdout or "")
      if not ok or type(data) ~= "table" or type(data.issues) ~= "table" then
        return done(nil, "Jira returned an invalid search response.")
      end
      done(data)
    end)
  )
end

local function append(ctx, data)
  for _, raw in ipairs(data.issues) do
    local issue = require("yggdrasil.jira.actions").issue(raw)
    if issue and not ctx.keys[issue.key] then
      ctx.keys[issue.key] = true
      ctx.issues[#ctx.issues + 1] = issue
    end
  end
end

local function pages(cfg, token, done)
  local ctx = { token = token, issues = {}, keys = {}, cursors = {}, count = 0 }
  local function finish(issues, err)
    ctx.token = ""
    done(issues, err)
  end
  local page
  page = function(cursor)
    ctx.count = ctx.count + 1
    search(cfg, ctx.token, cursor, function(data, err)
      if not data then
        return finish(nil, err)
      end
      append(ctx, data)
      if data.isLast == true then
        return finish(ctx.issues)
      end
      local next_token = data.nextPageToken
      if next_token == nil and data.isLast ~= false then
        return finish(ctx.issues)
      end
      if
        type(next_token) ~= "string"
        or next_token == ""
        or ctx.cursors[next_token]
        or ctx.count >= 50
      then
        return finish(nil, "Jira pagination did not finish. Previous data was retained.")
      end
      ctx.cursors[next_token] = true
      page(next_token)
    end)
  end
  page()
end

--- Retrieves every search page with bounded requests and duplicate cursor protection.
---@param cfg table
---@param done fun(issues:table[]?, error:string?)
function M.fetch(cfg, done)
  vim.system(
    { "security", "find-generic-password", "-a", cfg.email, "-s", cfg.service, "-w" },
    { text = true, timeout = 10000 },
    vim.schedule_wrap(function(result)
      local token = vim.trim(result.stdout or "")
      if result.code ~= 0 or token == "" then
        return done(nil, "Jira token unavailable in macOS Keychain.")
      end
      pages(cfg, token, done)
    end)
  )
end

return M
