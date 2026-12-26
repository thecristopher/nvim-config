-- Where the Jira token may come from on each platform. Pure logic: it names the places and never
-- holds the token.
local M = {}

---@class YggdrasilTokenSource
---@field name string how to call it in a message
---@field command? string[] prints the token
---@field env? string environment variable that holds the token

local function env_name(cfg)
  local name = cfg.token_env
  return type(name) == "string" and name:match("^[%a_][%w_]*$") or nil
end

--- The places to look for the token, in order.
---@param platform YggdrasilPlatform
---@param cfg { email: string, service: string, token_env?: string }
---@param has fun(bin: string): boolean
---@return YggdrasilTokenSource[]
function M.sources(platform, cfg, has)
  if platform == "mac" then
    return {
      {
        name = "macOS Keychain",
        command = { "security", "find-generic-password", "-a", cfg.email, "-s", cfg.service, "-w" },
      },
    }
  end
  local sources = {}
  if has("secret-tool") then
    sources[#sources + 1] = {
      name = "secret-tool",
      command = { "secret-tool", "lookup", "service", cfg.service, "account", cfg.email },
    }
  end
  local env = env_name(cfg)
  if env then
    sources[#sources + 1] = { name = "the token_env variable", env = env }
  end
  return sources
end

--- Says that no source had the token. token_env is never repeated, someone may paste the token there.
---@param platform YggdrasilPlatform
---@param sources YggdrasilTokenSource[]
---@return string
function M.missing(platform, sources)
  if platform == "mac" then
    return "Jira token unavailable in macOS Keychain."
  end
  if #sources == 0 then
    return "No Jira token: install secret-tool or name a variable in vim.g.yggdrasil_jira.token_env."
  end
  local names = vim.tbl_map(function(source)
    return source.name
  end, sources)
  return "No Jira token in " .. table.concat(names, " or ") .. "."
end

return M
