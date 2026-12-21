-- scripts/check-core.sh supplies isolated configuration, state and cache paths.
assert(
  vim.env.YGG_SMOKE_HOME and vim.env.XDG_STATE_HOME == vim.env.YGG_SMOKE_HOME .. "/state",
  "Run through scripts/check-core.sh"
)
vim.g.yggdrasil_opt_in = { "elizabeth" }
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.o.columns = 136
vim.o.lines = 48
assert(vim.api.nvim_win_get_width(0) == vim.o.columns, "Smoke test needs a resized UI")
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
  "jira",
}) do
  vim.g["yggdrasil_" .. flag] = false
end
-- Avoid a background swiftc build outliving this temporary home on macOS.
rawset(require("yggdrasil.sound.player"), "start", function() end)
-- A saved assignment must apply before the remaining modules read their settings.
local settings = require("yggdrasil.settings")
local profile_key = vim.fn.sha256(vim.fs.root(vim.fn.getcwd(), ".git") or vim.fn.getcwd())
vim.g.yggdrasil_workspace_profiles_persist = true
vim.fn.mkdir(vim.fs.dirname(settings.WORKSPACE_FILE), "p")
vim.fn.writefile(
  { vim.json.encode({ version = 1, profiles = { [profile_key] = "focus" } }) },
  settings.WORKSPACE_FILE
)
local modules =
  { "settings", "sound", "voice", "campaign", "workbench", "music", "hud", "map", "jira" }
local setup_started = vim.uv.hrtime()
require("yggdrasil").setup({ only = modules })
local setup_ms = (vim.uv.hrtime() - setup_started) / 1e6
local setup_budget = tonumber(vim.env.YGG_CORE_SETUP_BUDGET_MS)
assert(
  not vim.env.YGG_CORE_SETUP_BUDGET_MS or (setup_budget and setup_budget > 0),
  "Invalid core setup budget"
)
if setup_budget then
  assert(
    setup_ms <= setup_budget,
    ("Core setup %.1f ms exceeded %.1f ms"):format(setup_ms, setup_budget)
  )
end
vim.fn.writefile({ ("Core setup: %.1f ms"):format(setup_ms) }, vim.env.YGG_SMOKE_HOME .. "/metrics")
local engine = require("yggdrasil.engine")
for _, name in ipairs(modules) do
  assert(engine.modules[name].ok, name)
end
for _, command in ipairs({
  "YggMixer",
  "YggProvider",
  "YggMemories",
  "YggPerformance",
  "Map",
  "Jira",
  "CompanionMotion",
  "YggGuide",
}) do
  assert(vim.fn.exists(":" .. command) == 2, command)
end
-- Loading a long queue must resize the existing float and preserve its selected issue.
do
  local panel = require("yggdrasil.jira.panel")
  local latest, selected_project
  local win, buf = panel.open(nil, {
    running = true,
    snapshot = function()
      return latest, { fetched = os.time() }
    end,
    project = function(project)
      selected_project = project
    end,
    refresh = function() end,
    browse = function() end,
  })
  assert(vim.api.nvim_win_get_height(win) == 4)
  latest = {}
  for i = 1, 37 do
    latest[i] = { key = "HAL-" .. i, project = "HAL", status = "To do", summary = "Playlist " .. i }
  end
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilJiraChanged" })
  assert(vim.api.nvim_win_get_height(win) == 24)
  local _, rows = panel.content(latest, {})
  local selected_row
  for row, issue in pairs(rows) do
    if issue.key == "HAL-20" then
      selected_row = row
    end
  end
  vim.api.nvim_win_set_cursor(win, { assert(selected_row), 0 })
  table.remove(latest, 1)
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilJiraChanged" })
  assert(vim.api.nvim_get_current_line():find("HAL-20", 1, true))
  vim.fn.maparg("1", "n", false, true).callback()
  assert(selected_project == "HAL" and not vim.api.nvim_win_is_valid(win))
  assert(not vim.api.nvim_buf_is_valid(buf))
end
assert(vim.g.yggdrasil_banners == false)
vim.cmd("YggWorkspaceProfile off")
assert(vim.g.yggdrasil_banners ~= false)
assert(
  not require("yggdrasil.utils").read_json_state(settings.WORKSPACE_FILE).profiles[profile_key]
)
-- A workspace profile applies only while its working directory is active.
do
  local root = vim.fn.getcwd()
  local other = vim.env.YGG_SMOKE_HOME .. "/other"
  vim.fn.mkdir(other, "p")
  local prior = vim.g.yggdrasil_banners ~= false
  vim.cmd("YggWorkspaceProfile focus")
  assert(vim.g.yggdrasil_banners == false)
  assert(
    require("yggdrasil.utils").read_json_state(settings.WORKSPACE_FILE).profiles[profile_key]
      == "focus"
  )
  vim.cmd.cd(vim.fn.fnameescape(other))
  assert((vim.g.yggdrasil_banners ~= false) == prior)
  vim.cmd.cd(vim.fn.fnameescape(root))
  assert(vim.g.yggdrasil_banners == false)
  vim.cmd("YggWorkspaceProfile off")
  assert((vim.g.yggdrasil_banners ~= false) == prior)
  assert(
    not require("yggdrasil.utils").read_json_state(settings.WORKSPACE_FILE).profiles[profile_key]
  )
end
-- Verify that a real disk round trip through both writers keeps each companion's week.
local approval = require("yggdrasil.approval")
approval.witness("committed")
local earned = approval.hub_item().count
assert(earned > 0)
vim.g.yggdrasil_region = "limgrave"
assert(approval.hub_item().count == 0)
approval.tally("trial_passed")
assert(approval.hub_item().count > 0)
vim.g.yggdrasil_region = "moonrise_towers"
assert(approval.hub_item().count == earned)
approval.show()
assert(vim.api.nvim_buf_get_lines(0, 1, 2, false)[1]:find("Lifetime affinity " .. earned))
vim.cmd.close()
do
  local avatar = require("yggdrasil.voice.avatar")
  local function armor()
    return avatar.file("Triss", "happy"):find("/armor/", 1, true)
  end
  vim.g.yggdrasil_region = "limgrave"
  vim.cmd("TrissOutfit armor")
  assert(not armor())
  for _ = 1, 100 do
    approval.tally("trial_passed")
  end
  assert(approval.triss_armor() and not armor())
  vim.cmd("TrissOutfit armor")
  assert(armor())
  for _, face in ipairs(avatar.faces) do
    assert(vim.fn.filereadable(assert(avatar.file("Triss", face))) == 1)
  end
  vim.cmd("TrissOutfit classic")
  assert(not armor())
  require("yggdrasil.voice.dialogue").hide()
  vim.g.yggdrasil_region = "moonrise_towers"
end
do
  local panel = require("yggdrasil.claude_panel")
  panel.setup()
  vim.g.yggdrasil_summon = false
  local prior = vim.o.winminwidth
  local buf = vim.api.nvim_create_buf(false, true)
  vim.b[buf].sidekick_cli = { name = "codex" }
  local win = vim.api.nvim_open_win(buf, true, { split = "right", width = 44 })
  vim.cmd("CodexFullscreen")
  assert(panel.is_fullscreen() and vim.api.nvim_win_get_width(win) >= vim.o.columns - 1)
  vim.cmd("CodexFullscreen")
  assert(vim.api.nvim_win_get_width(win) == 44 and not panel.is_fullscreen())
  vim.cmd("CodexFullscreen")
  vim.api.nvim_win_close(win, true)
  assert(not panel.is_fullscreen() and vim.o.winminwidth == prior)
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
-- Inspect real Neovim float coordinates on first draw, replacement and resize.
do
  local avatar = require("yggdrasil.voice.avatar")
  local dialogue = require("yggdrasil.voice.dialogue")
  local terminal = require("yggdrasil.terminal")
  local available, pending = avatar.available, terminal.awaiting_images
  -- selene: allow(global_usage)
  local globals = _G
  local can_draw, snacks = terminal.can_draw, rawget(globals, "Snacks")
  local file = assert(avatar.file("Shadowheart", "smug"))
  rawset(avatar, "available", function()
    return file
  end)
  rawset(terminal, "awaiting_images", function()
    return false
  end)
  rawset(terminal, "can_draw", function()
    return true
  end)
  local closed = 0
  rawset(globals, "Snacks", {
    image = {
      placement = {
        new = function()
          return {
            close = function()
              closed = closed + 1
            end,
          }
        end,
      },
    },
  })
  local function check_card(line)
    dialogue.write("Shadowheart", line, "smug")
    vim.cmd.redraw()
    local positions, heights = {}, {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local config = vim.api.nvim_win_get_config(win)
      if config.zindex then
        positions[config.zindex] = vim.api.nvim_win_get_position(win)
        heights[config.zindex] = config.height
      end
    end
    local frame, face = positions[200], positions[201]
    local inset = math.floor((heights[200] - heights[201]) / 2)
    assert(inset >= 1)
    assert(face[1] == frame[1] + 1 + inset and face[2] == frame[2] + 2)
    return face
  end
  local pos = check_card("Hey.")
  assert(vim.deep_equal(pos, check_card(string.rep("One more test. ", 8))))
  vim.o.columns = 100
  vim.api.nvim_exec_autocmds("VimResized", {})
  assert(check_card("Done.")[2] < pos[2])
  dialogue.hide()
  assert(closed == 2)
  vim.o.columns = 136
  rawset(globals, "Snacks", snacks)
  rawset(avatar, "available", available)
  rawset(terminal, "awaiting_images", pending)
  rawset(terminal, "can_draw", can_draw)
end
-- Observe renderer requests without launching external image jobs during teardown.
local portrait = require("yggdrasil.hud.portrait")
local slots = {}
rawset(portrait, "show", function(_, file, _, slot)
  slots[slot or "hud"] = file
end)
rawset(portrait, "close", function(slot)
  slots[slot or "hud"] = nil
end)
local hud = require("yggdrasil.hud")
hud.open()
hud.refresh(true)
hud.refresh()
local function dashboard()
  return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end
assert(not slots.hud)
if slots.hud_face then
  assert(slots.hud_face:find("/companions/triss/", 1, true))
end
local initial = dashboard()
assert(initial:find("█   █", 1, true))
vim.fn.maparg("<Tab>", "n", false, true).callback()
assert(dashboard():find("02 / 03", 1, true))
vim.cmd("YggHUD classic")
assert(not slots.hud_face)
assert(not dashboard():find("█   █", 1, true))
vim.cmd("YggHUD atlas")
assert(not slots.hud)
assert(dashboard():find("01 / 03", 1, true))
local world = require("yggdrasil.hud.world")
for _, name in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
  vim.g.yggdrasil_franchise = name
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilFranchise" })
  assert(world.layout() == (name == "elizabeth" and "atlas" or "classic"), name)
  assert((dashboard():find("█   █", 1, true) ~= nil) == (name == "elizabeth"), name)
end
assert(dashboard():find("01 / 03", 1, true))
vim.o.columns = 70
vim.api.nvim_exec_autocmds("VimResized", {})
assert(not dashboard():find("█   █", 1, true))
vim.o.columns = 136
vim.api.nvim_exec_autocmds("VimResized", {})
assert(dashboard():find("01 / 03", 1, true))
local store = require("yggdrasil.campaign.store")
local campaign = require("yggdrasil.campaign")
local dir = require("yggdrasil.git").repo()
local select, input = vim.ui.select, vim.ui.input
local choices = { "Record analysis", "Delegate", "Record confirmed assignment" }
local inputs = { "Acceptance criteria", "Hakim" }
rawset(vim.ui, "select", function(items, _, cb)
  local choice = table.remove(choices, 1)
  assert(choice and vim.tbl_contains(items, choice), vim.inspect(items))
  cb(choice)
end)
rawset(vim.ui, "input", function(_, cb)
  cb(table.remove(inputs, 1))
end)
vim.cmd("Quest DEV-42 triage")
assert(
  vim.wait(5000, function()
    return #inputs == 0
  end),
  "Campaign handoff timed out"
)
local detail
store.request(dir, { op = "detail", id = 1 }, function(item)
  detail = item
end)
assert(vim.wait(5000, function()
  return detail ~= nil
end))
assert(
  detail.owner == "Hakim"
    and detail.stage == "delegated"
    and detail.summary == "Acceptance criteria",
  vim.inspect(detail)
)
assert(campaign.statusline() == "")
rawset(vim.ui, "select", select)
rawset(vim.ui, "input", input)

-- Simulate the post-success callbacks without touching the Git index or any remote.
local repos = require("yggdrasil.repos")
local original_branch = repos.branch
rawset(repos, "branch", function()
  return "feat/DEV-43"
end)
local function request(args)
  local response
  store.request(dir, args, function(data)
    response = data
  end)
  assert(
    vim.wait(5000, function()
      return response ~= nil
    end),
    args.op
  )
  return response
end
local quest = request({
  op = "create",
  ticket = "DEV-43",
  role = "implementation",
  branch = "feat/DEV-43",
  head = "abc",
}).current
for _, kind in ipairs({ "analyzed", "implement", "implemented", "tested" }) do
  quest = request({
    op = "event",
    id = quest.id,
    rev = quest.rev,
    kind = kind,
    detail = "known criteria",
  }).current
end
-- A new active quest takes precedence over the previous handoff.
local next_prompt
rawset(vim.ui, "select", function(_, opts, cb)
  next_prompt = opts.prompt
  cb(nil)
end)
campaign.next()
assert(vim.wait(5000, function()
  return next_prompt and next_prompt:find("DEV-43", 1, true) ~= nil
end))
rawset(vim.ui, "select", select)
local ctx = { root = dir, branch = quest.branch, quest = campaign.capture(dir) }
local context
campaign.draft(ctx, "commit", function(_, text)
  context = text
end)
assert(context and context:find("known criteria", 1, true) and not context:find("Hakim", 1, true))
campaign.git_event(ctx, "committed", "confirmed subject")
assert(vim.wait(5000, function()
  return campaign.statusline() == "DEV-43 · publish"
end))
ctx.quest = campaign.capture(dir)
campaign.git_event(ctx, "published", "https://example.org/pull/43")
assert(vim.wait(5000, function()
  return campaign.statusline() == ""
end))
assert(request({ op = "detail", id = quest.id }).stage == "delivered")
rawset(repos, "branch", original_branch)
-- Re-open the landing screen with a real database and a controlled recent project.
local old_list, old_open = repos.list, repos.open
rawset(repos, "list", function()
  return { dir }
end)
campaign.next()
assert(
  vim.wait(5000, function()
    return dashboard():find("0 active · 0 blocked", 1, true) ~= nil
  end),
  dashboard()
)
local trip
rawset(repos, "open", function(path, _, context_label)
  trip = { path, context_label }
end)
request({ op = "create", ticket = "DEV-88", role = "support", branch = "main", head = "abc" })
vim.g.yggdrasil_region = "limbo"
vim.cmd("YggHUD global")
assert(
  vim.wait(5000, function()
    return dashboard():find("DEV-88", 1, true) ~= nil
  end),
  dashboard()
)
assert(dashboard():find("DIMENSIONS", 1, true), dashboard())
assert(dashboard():find("DEV-43", 1, true), dashboard())
local chosen = assert(hud.selected())
assert(chosen.use)
chosen.use()
assert(trip and trip[1] == dir and trip[2] == "DEV-88 · support")
vim.fn.maparg("1", "n", false, true).callback()
assert(trip and trip[1] == dir)
local pick, open_folder = repos.pick, repos.open_folder
local picked
rawset(repos, "pick", function()
  picked = "pick"
end)
rawset(repos, "open_folder", function()
  picked = "folder"
end)
vim.fn.maparg("p", "n", false, true).callback()
assert(picked == "pick")
vim.fn.maparg("o", "n", false, true).callback()
assert(picked == "folder")
rawset(repos, "pick", pick)
rawset(repos, "open_folder", open_folder)
rawset(repos, "list", old_list)
rawset(repos, "open", old_open)
vim.cmd("YggHUD atlas")
assert(not dashboard():find("1 active · 0 blocked", 1, true))
for _, motion in ipairs({ false, true }) do
  vim.g.yggdrasil_motion = motion
  for _, effect in ipairs({ "portal", "eclipse", "grace", "door" }) do
    local arrivals, finished = 0, false
    require("yggdrasil.fog").roll("Project · DEV-88", {
      effect = effect,
      on_covered = function()
        arrivals = arrivals + 1
      end,
      on_done = function()
        finished = true
      end,
    })
    assert(vim.wait(2000, function()
      return finished
    end) and arrivals == 1, effect)
  end
end
print("Core smoke passed")
