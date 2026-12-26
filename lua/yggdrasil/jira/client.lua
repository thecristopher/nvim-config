-- Credentials are read from Keychain, secret-tool or the environment (actions/credentials.lua) and
-- passed to curl through stdin only.
local M = {}

local function escaped(value)
  return value:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("[\r\n]", "")
end

local function request(cfg, token, method, path, body, done)
  local input = 'user = "' .. escaped(cfg.email .. ":" .. token) .. '"\n'
  if body then
    input = input .. 'data-binary = "' .. escaped(vim.json.encode(body)) .. '"\n'
  end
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
      method,
      "--header",
      "Accept: application/json",
      "--header",
      "Content-Type: application/json",
      "--write-out",
      "\n%{http_code}",
      cfg.site .. "/rest/api/3/" .. path,
    },
    { text = true, timeout = 22000, stdin = input },
    vim.schedule_wrap(function(result)
      local raw, code = (result.stdout or ""):match("^(.*)\n(%d%d%d)$")
      if result.code ~= 0 or not code or not code:match("^2") then
        return done(
          nil,
          "Jira request failed ("
            .. (code or "transport")
            .. "). Check API permissions and workflow."
        )
      end
      if code == "204" and method ~= "GET" then
        return done({})
      end
      local ok, data = pcall(vim.json.decode, raw)
      if not ok or type(data) ~= "table" then
        return done(nil, "Invalid Jira response.")
      end
      done(data)
    end)
  )
end

local function search(cfg, token, cursor, done)
  local body = require("yggdrasil.jira.actions").query(cursor)
  request(cfg, token, "POST", "search/jql", body, function(data, err)
    if not data or type(data.issues) ~= "table" then
      return done(nil, err or "Invalid Jira search response.")
    end
    done(data)
  end)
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

-- hands over the token of one source, nil when it has none
local function read_source(source, done)
  if source.env then
    return done(vim.trim(vim.env[source.env] or ""))
  end
  vim.system(
    source.command,
    { text = true, timeout = 10000 },
    vim.schedule_wrap(function(result)
      done(result.code == 0 and vim.trim(result.stdout or "") or nil)
    end)
  )
end

local function credentials(cfg, done)
  local platform = require("yggdrasil.platform")
  if not platform.has("curl") then
    return done(nil, "Jira needs curl.")
  end
  local actions = require("yggdrasil.jira.actions.credentials")
  local name = platform.name()
  local sources = actions.sources(name, cfg, platform.has)
  local function try(index)
    local source = sources[index]
    if not source then
      return done(nil, actions.missing(name, sources))
    end
    read_source(source, function(token)
      if token and token ~= "" then
        return done(token)
      end
      try(index + 1)
    end)
  end
  try(1)
end

--- Retrieves every page of assigned issues.
---@param cfg table
---@param done fun(issues:table[]?,error:string?)
function M.fetch(cfg, done)
  credentials(cfg, function(token, err)
    if not token then
      return done(nil, err)
    end
    pages(cfg, token, done)
  end)
end

--- Provides a short lived Jira API client scoped to the configured site.
---@param cfg table
---@param done fun(call:function?,err:string?)
function M.session(cfg, done)
  credentials(cfg, function(token, err)
    if not token then
      return done(nil, err)
    end
    done(function(method, path, body, callback)
      request(cfg, token, method, path, body, callback)
    end)
  end)
end

return M
