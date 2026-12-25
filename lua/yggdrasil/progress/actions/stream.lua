-- Fast event callbacks only collect output. The existing animation clock paints the latest event.
local M = {}
local append = require("yggdrasil.tasks.actions").append

local tools = {
  { "lint%-staged", "lint-staged" },
  { "husky", "Husky" },
  { "eslint", "ESLint" },
  { "prettier", "Prettier" },
  { "tsc", "TypeScript" },
  { "vitest", "Vitest" },
  { "jest", "Jest" },
  { "pytest", "pytest" },
  { "plenary", "Plenary" },
  { "pre%-commit", "pre-commit" },
}

local function identify(line)
  local lower = line:lower()
  if lower:match("error ts%d+") then
    return "TypeScript"
  end
  if line:match("^Testing:") or line:match("^Starting tests in") then
    return "Plenary"
  end
  if line:match("%.py::") then
    return "pytest"
  end
  for _, pair in ipairs(tools) do
    if lower:find("%f[%w]" .. pair[1] .. "%f[%W]") then
      return pair[2]
    end
  end
end

local function clean(line)
  return vim.trim(
    line:gsub("\27%][^\7]*\7", ""):gsub("\27%[[%d;?]*[ -/]*[@-~]", ""):gsub("%c", " ")
  )
end

local function ratio(line)
  local percent = line:match("%[%s*(%d+)%%%]") or line:match(":%s*(%d+)%%%s*%(")
  if percent and tonumber(percent) <= 100 then
    return tonumber(percent) / 100
  end
  local n, total = line:match("^%[(%d+)/(%d+)%]")
  if total and tonumber(total) > 0 and tonumber(n) <= tonumber(total) then
    return tonumber(n) / tonumber(total)
  end
end

---Track the longest observed tool interval, including the final one.
---@param s table
---@param name? string
---@param now integer
function M.stage(s, name, now)
  if name == s.tool then
    return
  end
  local ms = now - s.since
  if s.tool and ms > (s.longest or 0) then
    s.longest, s.slowest = ms, s.tool
  end
  s.tool, s.since = name, now
end

local function plenary(s, line)
  local name = line:match("^Testing:%s*(.+)") or line:match("^Scheduling:%s*(.+)")
  if name then
    M.stage(s, "Plenary", vim.uv.now())
    local prefix = line:match("^Testing") and "Reported" or "Scheduled"
    return prefix .. " · " .. (name:match("[^/\\]+$") or name)
  end
  if s.tool ~= "Plenary" then
    return line
  end
  local result = line:match("^(%a+)%s*||")
  if result == "Pending" then
    return ""
  end
  if result then
    s.passed = (s.passed or 0) + (result == "Success" and 1 or 0)
    s.failed = (s.failed or 0) + (result == "Success" and 0 or 1)
    if result ~= "Success" then
      s.problem = s.problem or line:sub(1, 512)
    end
  end
  if result or line:match("^%a+%s*:%s*%d+$") then
    return ""
  end
  return line
end

local function tests(s, line)
  local pass = line:match("(%d+) passed")
  local fail = line:match("(%d+) failed")
  if
    (pass or fail)
    and (
      line:match("^Tests")
      or line:match("^=+")
      or line:match("^%d+ passed")
      or line:match("^%d+ failed")
    )
  then
    s.passed, s.failed = tonumber(pass) or 0, tonumber(fail) or 0
    s.total = tonumber(line:match("(%d+) total") or line:match("%((%d+)%)"))
  end
  local name = line:match("^RUNS%s+(.+)") or line:match("^RUN%s+(.+)")
  if name then
    return "Running · " .. name
  end
  return line
end

local function read(s, raw)
  local line = tests(s, plenary(s, clean(raw:sub(1, 4096))))
  if line == "" or line:match("^[=%-]+$") then
    return
  end
  local hash = line:match("^%[.+ (%x+)%] ")
  if hash and #hash >= 7 then
    s.hash = hash
  end
  local tool = identify(line)
  if tool and tool ~= s.tool then
    M.stage(s, tool, vim.uv.now())
  end
  if
    line:match("^FAIL")
    or line:match("^❯") and line:match("failed")
    or line:match("^×")
    or line:match("^Error:")
    or line:match("error TS%d+")
    or line:match(" FAILED")
    or line:match("^%[FAILED%]")
  then
    s.problem = s.problem or line:sub(1, 512)
  end
  s.line, s.fraction = line:sub(1, 512), ratio(line)
end

local function receiver(s)
  local partial = ""
  return function(err, chunk)
    if err then
      chunk = tostring(err) .. "\n"
    end
    if not chunk then
      read(s, partial)
      partial = ""
      return
    end
    s.last = vim.uv.now()
    s.log = append(s.log, chunk)
    local joined = partial .. chunk
    local start = 1
    for pos in joined:gmatch("()[\r\n]") do
      read(s, joined:sub(start, pos - 1))
      start = pos + 1
    end
    partial = joined:sub(start):sub(-4096)
  end
end

---Collect independent pipe fragments into a bounded shared transcript.
---@return table
function M.new()
  local s = { log = "", last = vim.uv.now(), since = vim.uv.now() }
  s.stdout, s.stderr = receiver(s), receiver(s)
  return s
end

---Remove terminal controls for the log viewer.
---@param output string
---@return string[]
function M.lines(output)
  return vim.tbl_map(clean, vim.split(output:gsub("\r\n?", "\n"), "\n", { plain = true }))
end

---Read compiler locations relative to the originating project.
---@param lines string[]
---@param root string
---@return table[]
function M.locations(lines, root)
  local items = {}
  local source
  for _, line in ipairs(lines) do
    local file, row, col, msg = line:match("^(.+)%((%d+),(%d+)%)%s*:%s*(.+)")
    if not file then
      file, row, col, msg = line:match("^(.+):(%d+):(%d+):?%s*(.*)")
    end
    if not file then
      file, row, msg = line:match("^(.+):(%d+):%s*(.+)")
    end
    if line:match("^/.*%.%w+$") or line:match("^%a:[/\\].*%.%w+$") then
      source = line
    end
    if not file and source then
      row, col, msg = line:match("^(%d+):(%d+)%s+(.+)")
      if row then
        file = source
      end
    end
    if file and not file:find("://", 1, true) then
      local name = file:match("^/") or file:match("^%a:[/\\]")
      table.insert(items, {
        filename = name and file or vim.fs.joinpath(root, file),
        lnum = tonumber(row),
        col = tonumber(col) or 1,
        text = msg,
      })
    end
  end
  return items
end

return M
