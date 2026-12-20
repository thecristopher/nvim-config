-- scripts/check-core.sh supplies isolated configuration, state and cache paths.
assert(
  vim.env.YGG_SMOKE_HOME and vim.env.XDG_STATE_HOME == vim.env.YGG_SMOKE_HOME .. "/state",
  "Run through scripts/check-core.sh"
)
vim.g.yggdrasil_opt_in = { "elizabeth" }
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.o.columns = 136
vim.o.lines = 48
vim.g.yggdrasil_franchise = "elizabeth"
vim.g.yggdrasil_region = "moonrise_towers"
for _, flag in ipairs({
  "motion",
  "studio",
  "voice",
  "sound",
  "ci",
  "music",
  "threads",
  "reviews",
  "logins",
}) do
  vim.g["yggdrasil_" .. flag] = false
end
local modules = { "settings", "sound", "voice", "workbench", "music", "hud", "map" }
require("yggdrasil").setup({ only = modules })
local engine = require("yggdrasil.engine")
for _, name in ipairs(modules) do
  assert(engine.modules[name].ok, name)
end
for _, command in ipairs({ "YggMixer", "YggProvider", "YggMemories", "YggPerformance", "Map" }) do
  assert(vim.fn.exists(":" .. command) == 2, command)
end
vim.cmd("YggMixer scope global")
vim.cmd("YggMixer voice 75")
vim.cmd("YggMixer scope character")
vim.cmd("YggMixer voice 20")
local mixer = require("yggdrasil.sound.mixer")
assert(mixer.gain("voice") == 0.12)
vim.g.yggdrasil_region = "limgrave"
vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled" })
assert(mixer.gain("voice") == 0.45)
vim.cmd("YggMixer")
assert(vim.api.nvim_buf_line_count(0) == 6)
vim.cmd.close()
vim.cmd("YggProvider review codex")
assert(require("yggdrasil.git.provider").get("review") == "codex")
vim.cmd("YggMemories")
vim.cmd.close()
local hud = require("yggdrasil.hud")
hud.open()
hud.refresh(true)
hud.refresh()
local function dashboard()
  return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end
local initial = dashboard()
assert(initial:find("█   █", 1, true))
vim.fn.maparg("<Tab>", "n", false, true).callback()
assert(dashboard():find("02 / 08", 1, true))
vim.cmd("YggHUD classic")
assert(not dashboard():find("█   █", 1, true))
vim.cmd("YggHUD atlas")
assert(dashboard():find("02 / 08", 1, true))
print("Core smoke passed")
