-- A headless editor before Neovim 0.13 reports changed columns without resizing its grid.
-- A small terminal lets the smoke test inspect actual window geometry on every supported version.
local report = vim.env.YGG_SMOKE_HOME .. "/result"
local run = [[
  local ok, err = xpcall(function()
    dofile("scripts/check-core.lua")
  end, debug.traceback)
  vim.fn.writefile(vim.split(ok and "Core smoke passed" or err, "\n", { plain = true }), vim.env.YGG_SMOKE_HOME .. "/result")
  vim.cmd(ok and "qa!" or "cquit!")
]]
local child = vim.fn.jobstart({
  vim.v.progpath,
  "-u",
  "NONE",
  "-n",
  "-i",
  "NONE",
  "-c",
  "lua " .. run,
}, {
  pty = true,
  width = 136,
  height = 48,
  env = { TERM = "xterm-256color" },
})
assert(child > 0, "Could not start the smoke test")
local status = vim.fn.jobwait({ child }, 30000)[1]
if status == -1 then
  vim.fn.jobstop(child)
  error("Core smoke timed out")
end
assert(vim.fn.filereadable(report) == 1, "Core smoke exited without a report")
local metrics = vim.env.YGG_SMOKE_HOME .. "/metrics"
if vim.fn.filereadable(metrics) == 1 then
  print(table.concat(vim.fn.readfile(metrics), "\n"))
end
print(table.concat(vim.fn.readfile(report), "\n"))
assert(status == 0, "Core smoke failed")
