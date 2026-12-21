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
  require("yggdrasil.hud.portrait").close("expression_study")
  if vim.api.nvim_win_is_valid(study.win) then
    vim.api.nvim_win_close(study.win, true)
  end
end

--- Plays four existing expressions once; no video decoding or continuous process is used.
---@param hero? string defaults to Triss
function M.preview(hero)
  M.stop()
  hero = hero or "Triss"
  local avatar = require("yggdrasil.voice.avatar")
  local files = {}
  for _, face in ipairs(M.sequence) do
    local file = avatar.available(hero, face)
    if not file then
      return vim.notify(
        "Expression study needs installed portraits and an image renderer.",
        vim.log.levels.INFO
      )
    end
    files[#files + 1] = file
  end
  local width, height = 28, 14
  if vim.o.columns < 40 or vim.o.lines < 22 then
    return vim.notify("Expression study needs at least 40 columns and 22 rows.")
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
    interval = 100,
    on_tick = function(elapsed)
      if not draw(M.frame(elapsed)) then
        return false
      end
      return elapsed < #M.sequence * M.FRAME_MS
    end,
  })
end

--- Registers the preview and releases its animation on focus, region or geometry changes.
function M.setup()
  vim.api.nvim_create_user_command("CompanionMotion", function(cmd)
    M.preview(cmd.args ~= "" and cmd.args or nil)
  end, {
    nargs = "*",
    desc = "Preview a finite companion expression study",
    complete = function()
      return require("yggdrasil.voice.characters").names()
    end,
  })
  local group = vim.api.nvim_create_augroup("YggCompanionMotion", { clear = true })
  vim.api.nvim_create_autocmd(
    { "FocusLost", "VimResized", "VimLeavePre" },
    { group = group, callback = M.stop }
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
    callback = M.stop,
  })
end

return M
