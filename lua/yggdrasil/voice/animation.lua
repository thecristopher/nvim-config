-- A finite expression study, using the existing portrait cache and shared motion clock.
local M = {}
local active
M.sequence = { "neutral", "thinking", "happy", "neutral" }
M.FRAME_MS = 650

--- Selects a held expression without skipping outside the finite frame range.
---@param elapsed number milliseconds
---@return integer
function M.frame(elapsed)
  return math.min(#M.sequence, math.max(1, math.floor(elapsed / M.FRAME_MS) + 1))
end

--- Stops the study and closes only its own portrait and panel.
function M.stop()
  local study = active
  active = nil
  if not study then
    return
  end
  if study.handle then
    study.handle:stop()
  end
  if study.cleanup then
    study.cleanup()
  elseif not study.owl then
    require("yggdrasil.hud.portrait").close("expression_study")
  end
  if vim.api.nvim_win_is_valid(study.win) then
    vim.api.nvim_win_close(study.win, true)
  end
end

--- Plays four existing expressions once; no video decoding or continuous process is used.
---@param hero? string defaults to Aelith
function M.preview(hero)
  M.stop()
  hero = hero or "Aelith"
  local avatar = require("yggdrasil.voice.avatar")
  local files = {}
  for _, face in ipairs(M.sequence) do
    local file = avatar.available(hero, face)
    if not file then
      return vim.notify(
        "Expression study needs installed portraits and an image renderer.",
        vim.log.levels.INFO,
        { title = "Voice" }
      )
    end
    files[#files + 1] = file
  end
  local width, height = 28, 14
  if vim.o.columns < 40 or vim.o.lines < 22 then
    return vim.notify(
      "Expression study needs at least 40 columns and 22 rows.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
  end
  local win = require("yggdrasil.ui.panel").open({
    title = hero,
    width = width,
    height = height,
    lines = vim.fn["repeat"]({ "" }, height),
    footer = "Expression study · q close",
    keys = { q = M.stop, ["<Esc>"] = M.stop },
  })
  local study = { win = win, index = 0 }
  active = study
  local motion = require("yggdrasil.motion")
  local function draw(index)
    if active ~= study or not vim.api.nvim_win_is_valid(win) then
      return false
    end
    if study.index ~= index then
      study.index = index
      require("yggdrasil.hud.portrait").show(win, files[index], {
        row = 0,
        col = 0,
        width = width,
        height = height - 1,
        zindex = 130,
      }, "expression_study")
    end
    return true
  end
  if not motion.enabled() then
    return draw(1)
  end
  draw(1)
  study.handle = motion.loop({
    interval = M.FRAME_MS,
    from_start = true,
    on_tick = function(elapsed)
      if not draw(M.frame(elapsed)) then
        return false
      end
      return elapsed < #M.sequence * M.FRAME_MS
    end,
  })
end

local function preview_owl()
  M.stop()
  if vim.o.columns < 36 or vim.o.lines < 18 then
    return vim.notify(
      "Owl preview needs at least 36 columns and 18 rows.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
  end
  local win, buf = require("yggdrasil.ui.panel").open({
    title = "Night owl",
    width = 32,
    height = 13,
    lines = vim.fn["repeat"]({ "  " }, 13),
    footer = "r replay · q close",
    keys = { q = M.stop, ["<Esc>"] = M.stop, r = preview_owl },
  })
  vim.wo[win].cursorline = false
  local study = { win = win, owl = true }
  active = study
  local render = require("yggdrasil.voice.owl").renderer(buf)
  render(0)
  local motion = require("yggdrasil.motion")
  if motion.enabled() then
    study.handle = motion.loop({
      interval = 50,
      from_start = true,
      on_tick = function(ms)
        return active == study and vim.api.nvim_win_is_valid(win) and render(ms)
      end,
    })
  end
end

local function studio(args)
  M.stop()
  if vim.trim(args) == "coverage" then
    active = require("yggdrasil.voice.motion.coverage").open(M.stop)
    return
  end
  active = require("yggdrasil.voice.motion.studio").open(M.stop, args)
end

local function complete(_, line, pos)
  local args = line:sub(1, pos):gsub("^%S+%s*", "")
  local results = require("yggdrasil.voice.characters").complete(args)
  if not args:find("%s") then
    table.insert(results, "coverage")
  end
  return results
end

local function settle()
  M.stop()
  local player = package.loaded["yggdrasil.voice.motion.player"]
  if player then
    player.settle()
  end
end

--- Registers the preview and releases its animation on focus, region or geometry changes.
function M.setup()
  vim.api.nvim_create_user_command("CompanionOwl", preview_owl, {
    desc = "Preview two breaths and a blink in terminal cells",
  })
  vim.api.nvim_create_user_command("CompanionStudio", function(cmd)
    studio(cmd.args)
  end, { nargs = "*", desc = "Inspect expressions and motion", complete = complete })
  vim.api.nvim_create_user_command("CompanionMotion", function(cmd)
    if cmd.args ~= "" and not require("yggdrasil.voice.characters").get(cmd.args) then
      return studio(cmd.args)
    end
    M.preview(cmd.args ~= "" and cmd.args or nil)
  end, { nargs = "*", desc = "Preview companion motion", complete = complete })
  local group = vim.api.nvim_create_augroup("YggCompanionMotion", { clear = true })
  vim.api.nvim_create_autocmd(
    { "FocusLost", "VimResized", "VimLeavePre" },
    { group = group, callback = settle }
  )
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(ev)
      if active and tonumber(ev.match) == active.win then
        M.stop()
      end
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise", "YggdrasilMotion" },
    callback = settle,
  })
end

return M
