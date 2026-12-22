--- Offers contextual shortcuts after the user pauses, without executing them.
local M = {}
local api = vim.api
local actions = require("yggdrasil.instinct.actions")
local memory = require("yggdrasil.instinct.memory")
local context = require("yggdrasil.instinct.context")
local view = require("yggdrasil.instinct.view")
local workflow = require("yggdrasil.instinct.workflow")
local pending, recent
local last, remark = -math.huge, -math.huge
local words = 0
local quiet = {}
local function enabled()
  return vim.g.yggdrasil_instinct ~= false and memory.profile ~= "off"
end

local function dismiss()
  pending = nil
  view.close()
end

local function title(kind, quest)
  if quest then
    return quest.ticket
  end
  if kind ~= "down" and kind ~= "up" then
    return
  end
  local now = vim.uv.now()
  if now - remark < 900000 or vim.g.yggdrasil_director == false then
    return
  end
  local region = require("yggdrasil.themes").current()
  if region.instinct then
    remark = now
    return region.character .. " · " .. region.instinct
  end
end

local function present(kind, quest, manual, milestone)
  local rows = actions.choose(kind, {
    quest = quest,
    manual = manual,
    milestone = milestone,
    counts = memory.counts,
    profile = memory.profile,
    available = context.available,
  })
  if #rows == 0 then
    if manual then
      api.nvim_echo({ { "Instinct · No hay atajos para este contexto" } }, false, {})
    end
    return false
  end
  return view.show(rows, title(kind, quest), manual)
end

local function ready(kind)
  if
    not enabled()
    or memory.profile == "master"
    or not context.source()
    or vim.fn.reg_executing() ~= ""
  then
    return false
  end
  local now = vim.uv.now()
  local frequent = memory.profile == "apprentice"
  return (kind == "copied" or now - last >= (frequent and 1800 or 6000))
    and now - (quiet[kind] or -math.huge) >= (frequent and 6000 or 45000)
end

local function selection(kind)
  if not context.word() then
    return kind
  end
  words = words + 1
  if words < 3 then
    return kind
  end
  words = 0
  return "word"
end

local function display(request)
  if pending ~= request then
    return
  end
  local remaining = request.due - vim.uv.now()
  if remaining > 0 then
    vim.defer_fn(function()
      display(request)
    end, remaining)
    return
  end
  pending = nil
  local kind = request.kind
  if api.nvim_get_current_buf() ~= request.buf or not ready(kind) then
    return
  end
  local mode = vim.fn.mode()
  if kind == "select" or kind == "visual" then
    if actions.selection(mode) ~= kind then
      return
    end
    kind = selection(kind)
  elseif mode ~= "n" or (kind == "modified" and not vim.bo.modified) then
    return
  end
  if present(kind) then
    last = vim.uv.now()
    quiet[request.kind] = last
  end
end

local function offer(kind)
  if not ready(kind) then
    return
  end
  local delay = kind == "modified" and 620 or 360
  local request = { kind = kind, buf = api.nvim_get_current_buf(), due = vim.uv.now() + delay }
  pending = request
  vim.defer_fn(function()
    display(request)
  end, delay)
end

local function idle()
  workflow.resume()
  if ready("symbol") and context.symbol() then
    offer("symbol")
  end
end

local function moved()
  view.close()
  if not pending then
    return
  end
  if actions.selection(vim.fn.mode()) then
    pending.due = vim.uv.now() + 360
  elseif pending.kind == "symbol" then
    pending = nil
  end
end

local function entered(ev)
  dismiss()
  recent = nil
  if ev.event == "BufEnter" then
    vim.schedule(workflow.resume)
  end
end

local function mode_changed()
  view.close()
  if pending and pending.kind ~= "copied" and pending.kind ~= "modified" then
    pending = nil
  end
  local kind = actions.selection(vim.fn.mode())
  if kind then
    offer(kind)
  end
end

local function gesture(kind)
  if kind == "copied" then
    recent = { buf = api.nvim_get_current_buf(), at = vim.uv.now() }
  end
  offer(kind)
end

local function manual()
  dismiss()
  local copied = recent
    and recent.buf == api.nvim_get_current_buf()
    and vim.uv.now() - recent.at < 5000
  local kind, quest = context.manual(copied and "copied" or nil)
  present(kind, quest, true)
end

local function command(cmd)
  local choice = cmd.args
  if choice == "" then
    return manual()
  end
  if choice ~= "reset" and not vim.tbl_contains(actions.profiles, choice) then
    return vim.notify(
      "Instinct · apprentice, experienced, master, off, reset",
      vim.log.levels.WARN,
      { title = "Shortcuts" }
    )
  end
  dismiss()
  workflow.clear()
  memory.flush(choice)
  vim.notify("Instinct · " .. memory.profile, vim.log.levels.INFO, { title = "Shortcuts" })
end

--- Binds the manual helper and passive editor events.
function M.setup()
  local group = api.nvim_create_augroup("YggInstinct", { clear = true })
  local function on(names, callback, pattern)
    api.nvim_create_autocmd(names, { group = group, callback = callback, pattern = pattern })
  end
  api.nvim_create_user_command("Instinct", command, {
    nargs = "?",
    desc = "Contextual hints",
    complete = function()
      return vim.list_extend(vim.deepcopy(actions.profiles), { "reset" })
    end,
  })
  vim.keymap.set({ "n", "x", "s", "i" }, "<F4>", manual, { desc = "Contextual hints" })
  on("ModeChanged", mode_changed)
  on("CursorMoved", moved)
  on({ "CursorMovedI", "TextChangedI" }, view.close)
  on({
    "BufEnter",
    "BufLeave",
    "WinLeave",
    "InsertEnter",
    "FocusLost",
    "VimResized",
    "WinScrolled",
    "CmdlineEnter",
  }, entered)
  on("CursorHold", idle)
  on({ "InsertLeave", "TextChanged" }, function()
    if vim.bo.modified then
      offer("modified")
    end
  end)
  workflow.setup(group, enabled, function(kind, quest)
    if not present(kind, quest, false, true) then
      return false
    end
    pending = nil
    last = vim.uv.now()
    return true
  end)
  on("User", function()
    dismiss()
    workflow.clear()
  end, { "YggdrasilSettingsChanged", "YggdrasilRegionSettled" })
  require("yggdrasil.instinct.observe").setup(group, gesture, function()
    vim.schedule(dismiss)
  end, enabled)
end
return M
