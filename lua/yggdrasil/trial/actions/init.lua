-- Figures out how a project runs its tests, so :Trial works without being told.
local M = {}

-- checked in order, the first file that exists decides the command
M.RUNNERS = {
  { file = "scripts/test.sh", cmd = { "./scripts/test.sh" } },
  { file = "package.json", cmd = { "npm", "test", "--silent" } },
  { file = "Cargo.toml", cmd = { "cargo", "test" } },
  { file = "go.mod", cmd = { "go", "test", "./..." } },
  { file = "pyproject.toml", cmd = { "pytest", "-q" } },
  { file = "Makefile", cmd = { "make", "test" } },
}

function M.detect(exists)
  for _, runner in ipairs(M.RUNNERS) do
    if exists(runner.file) then
      return runner.cmd
    end
  end
  return nil
end

-- the tail of the output is where test runners put the verdict
function M.tail(output, count)
  local lines = vim.split(vim.trim(output or ""), "\n", { plain = true })
  return table.concat(vim.list_slice(lines, math.max(1, #lines - count + 1)), "\n")
end

-- Recognize only unambiguous failed test identifiers. Persist only the digest.
function M.failure(output)
  local found
  for line in output:gsub("\27%[[%d;]*m", ""):gmatch("[^\r\n]+") do
    local test = line:match("^FAILED (.+)$")
    local name = test and test:match("^(.+::.-) %-%s")
      or line:match("^FAILED (%S+::%S+)$")
      or line:match("^%s*%-%-%- FAIL: (%S+)")
      or line:match("^test (%S+) %.%.%. FAILED$")
    if name then
      if found and found ~= name then
        return nil
      end
      found = name
    end
  end
  if found then
    return vim.fn.sha256(found)
  end
end

return M
