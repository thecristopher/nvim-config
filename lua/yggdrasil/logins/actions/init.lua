-- The logins the day needs: which ones are configured, which are due, which wait on another that
-- failed, and how the HUD tells them. Pure logic only.
local M = {}

---@class YggLogin
---@field name string what the progress bar and the HUD call it
---@field login string[] the command that logs in, like { "aws", "sso", "login", "--profile", "x" }
---@field check? string[] a command that exits 0 while the login still holds, so it is skipped
---@field every_hours? number run the login again only when the last success is this old
---@field after? string[] names of logins that must succeed first

---@class YggLoginRecord
---@field at integer epoch seconds of the last attempt
---@field ok boolean

---@class YggLoginState
---@field busy_until? integer epoch seconds, another nvim is logging in until then
---@field pid? integer the nvim that is logging in
---@field cut? boolean that nvim closed before it was done
---@field last? table<string, YggLoginRecord>

-- one nvim logs in at a time, the others leave it alone while the lock holds
M.LOCK_S = 10 * 60
-- a browser approval can take a while, a login stuck longer than this failed
M.TIMEOUT_MS = 5 * 60 * 1000
M.GLYPH = "󰌆"

local function is_command(value)
  return type(value) == "table" and #value > 0 and type(value[1]) == "string"
end

--- The configured logins that can run, in order, and the reason for each one left out.
---@param list any vim.g.yggdrasil_login_list
---@return YggLogin[] logins
---@return string[] problems
function M.normalize(list)
  if type(list) ~= "table" then
    return {}, {}
  end
  local logins, problems = {}, {}
  for i, entry in ipairs(list) do
    if type(entry) ~= "table" or type(entry.name) ~= "string" then
      table.insert(problems, ("login %d has no name"):format(i))
    elseif not is_command(entry.login) then
      table.insert(problems, ("%s has no login command list"):format(entry.name))
    else
      table.insert(logins, entry)
    end
  end
  return logins, problems
end

--- Whether another nvim is logging in right now. One that died holds nothing.
---@param state YggLoginState|nil
---@param now integer epoch seconds
---@param alive fun(pid: integer): boolean
---@return boolean
function M.locked(state, now, alive)
  if state == nil or type(state.busy_until) ~= "number" or state.busy_until <= now then
    return false
  end
  return state.pid == nil or alive(state.pid)
end

--- Whether an nvim closed or died halfway through the logins.
---@param state YggLoginState
---@param alive fun(pid: integer): boolean
---@return boolean
function M.abandoned(state, alive)
  return state.cut == true or (state.pid ~= nil and not alive(state.pid))
end

--- The state with the lock taken by an nvim.
---@param state YggLoginState
---@param pid integer
---@param now integer epoch seconds
---@return YggLoginState
function M.claimed(state, pid, now)
  return { busy_until = now + M.LOCK_S, pid = pid, last = state.last }
end

--- The state once an nvim lets go of the lock, nil when another one took it meanwhile.
---@param state YggLoginState
---@param pid integer
---@param cut? boolean it leaves before it was done
---@return YggLoginState|nil
function M.released(state, pid, cut)
  if state.pid ~= pid then
    return nil
  end
  return { cut = cut or nil, last = state.last }
end

--- What a command said last, for the reason a login failed.
---@param stderr string|nil
---@return string|nil
function M.last_line(stderr)
  local found
  for line in (stderr or ""):gsub("\27%[[%d;]*%a", ""):gmatch("[^\r\n]+") do
    local text = vim.trim(line)
    found = text ~= "" and text or found
  end
  return found and vim.fn.strcharpart(found, 0, 160)
end

--- Whether a login with every_hours is old enough to run again. One without it is always due,
--- its check decides.
---@param login YggLogin
---@param record YggLoginRecord|nil
---@param now integer epoch seconds
---@return boolean
function M.due(login, record, now)
  if not login.every_hours or not record or not record.ok then
    return true
  end
  return now - record.at >= login.every_hours * 3600
end

--- The first login this one waits on that failed in this run, nil when none did.
---@param login YggLogin
---@param failed table<string, boolean>
---@return string|nil
function M.blocked_by(login, failed)
  for _, name in ipairs(login.after or {}) do
    if failed[name] then
      return name
    end
  end
  return nil
end

--- A short age like "5m", "3h" or "2d".
---@param seconds integer
---@return string
function M.ago(seconds)
  if seconds < 3600 then
    return ("%dm"):format(math.max(0, math.floor(seconds / 60)))
  end
  if seconds < 86400 then
    return ("%dh"):format(math.floor(seconds / 3600))
  end
  return ("%dd"):format(math.floor(seconds / 86400))
end

--- One line per login: its name, whether it holds and how long ago it was settled.
---@param logins YggLogin[]
---@param last table<string, YggLoginRecord>|nil
---@param now integer epoch seconds
---@param reasons? table<string, string> why each one failed, as its command said it
---@return string[]
function M.rows(logins, last, now, reasons)
  return vim.tbl_map(function(login)
    local record = (last or {})[login.name]
    if not record then
      return ("%s: not yet"):format(login.name)
    end
    local status = record.ok and "ok" or "failed"
    local reason = not record.ok and (reasons or {})[login.name]
    return ("%s: %s %s ago"):format(login.name, status, M.ago(now - record.at))
      .. (reason and ", " .. reason or "")
  end, logins)
end

--- The logins whose last attempt failed.
---@param logins YggLogin[]
---@param last table<string, YggLoginRecord>|nil
---@return string[]
function M.failed(logins, last)
  local names = {}
  for _, login in ipairs(logins) do
    local record = (last or {})[login.name]
    if record and not record.ok then
      table.insert(names, login.name)
    end
  end
  return names
end

return M
