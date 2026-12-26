-- Local volume controls. Changing a fader only updates the player and the mix file.
local actions = require("yggdrasil.sound.actions.mixer")
local path = vim.fn.stdpath("state") .. "/yggdrasil_mix.json"
local saved = require("yggdrasil.utils").read_json_state(path) or {}
local levels = actions.levels(saved)
local scopes = { "global", "franchise", "character" }
local function profile(scope)
  if scope == "franchise" or scope == "character" then
    local key = require("yggdrasil.franchise").name()
    if scope == "character" then
      key = key .. "/" .. (require("yggdrasil.themes").current().character or "default")
    end
    return key
  end
end
local function resolve(data, key)
  return actions.levels(vim.tbl_extend("force", data, key and (data.profiles or {})[key] or {}))
end
local M = {}
local win, buf
local changed

function M.gain(event)
  return actions.gain(levels, event)
end

--- The gain saved for an event, with the scope in use, for a process that never sets the mixer up.
---@param event string
---@return number
function M.saved_gain(event)
  local mix = require("yggdrasil.utils").read_json_state(path) or {}
  return actions.gain(resolve(mix, profile(mix.scope)), event)
end

local function draw()
  if not win or not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then
    return
  end
  local lines = {}
  for _, name in ipairs(actions.ORDER) do
    table.insert(lines, actions.row(name, levels[name]))
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

local function refresh()
  local key = profile(saved.scope)
  levels = resolve(saved, key)
  if win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
    vim.api.nvim_win_set_config(win, { title = " Mixer · " .. (key or "global") .. " " })
  end
  changed()
  draw()
end

local function set(name, value, scope)
  local key = profile(saved.scope)
  require("yggdrasil.state").update(path, function(data)
    if scope then
      data.scope = scope
    elseif key then
      data.profiles = data.profiles or {}
      if name then
        local overrides = data.profiles[key] or {}
        overrides[name] = value
        data.profiles[key] = overrides
      else
        data.profiles[key] = nil
      end
    elseif name then
      data[name] = value
    else
      for _, channel in ipairs(actions.ORDER) do
        data[channel] = nil
      end
    end
    return data, data
  end, function(ok, data)
    if not ok then
      return vim.notify("Could not save the mix", vim.log.levels.WARN, { title = "Sound" })
    end
    saved = data
    refresh()
  end)
end

function M.open()
  if win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
    return vim.api.nvim_set_current_win(win)
  end
  local w, h = 38, #actions.ORDER
  if vim.o.columns < w + 2 or vim.o.lines < h + vim.o.cmdheight + 3 then
    return vim.notify(
      "Use :YggMixer <channel> <0-100> in this window",
      vim.log.levels.INFO,
      { title = "Sound" }
    )
  end
  win, buf = require("yggdrasil.ui.panel").open({
    title = "Mixer · " .. (profile(saved.scope) or "global"),
    width = w,
    height = h,
    lines = {},
    footer = "h/l ±5   0 mute   r reset   q close",
  })
  local function map(key, fn, desc)
    vim.keymap.set("n", key, fn, { buffer = buf, nowait = true, desc = desc })
  end
  local function adjust(step)
    local name = actions.ORDER[vim.api.nvim_win_get_cursor(win)[1]]
    set(name, math.max(0, math.min(100, levels[name] + step)))
  end
  map("h", function()
    adjust(-5)
  end, "Lower volume")
  map("l", function()
    adjust(5)
  end, "Raise volume")
  map("0", function()
    adjust(-100)
  end, "Mute channel")
  map("r", function()
    set()
  end, "Reset all faders")
  draw()
end

function M.setup(on_change)
  changed = on_change
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("YggMixer", { clear = true }),
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = function()
      if saved.scope and saved.scope ~= "global" then
        refresh()
      end
    end,
  })
  if saved.scope and saved.scope ~= "global" then
    vim.schedule(refresh)
  end
  vim.api.nvim_create_user_command("YggMixer", function(cmd)
    local name = cmd.fargs[1]
    if not name then
      return M.open()
    end
    if name == "reset" and #cmd.fargs == 1 then
      return set()
    end
    if name == "scope" and #cmd.fargs == 2 and vim.tbl_contains(scopes, cmd.fargs[2]) then
      return set(nil, nil, cmd.fargs[2])
    end
    local n = tonumber(cmd.fargs[2])
    if
      #cmd.fargs ~= 2
      or not vim.tbl_contains(actions.ORDER, name)
      or not n
      or n < 0
      or n > 100
      or n % 1 ~= 0
    then
      return vim.notify(
        "Use :YggMixer <channel> <0-100> or :YggMixer reset",
        vim.log.levels.WARN,
        { title = "Sound" }
      )
    end
    set(name, n)
  end, {
    nargs = "*",
    desc = "Mix effects and dialogue",
    complete = function(_, line)
      if line:match("scope%s") then
        return scopes
      end
      return vim.list_extend({ "reset", "scope" }, actions.ORDER)
    end,
  })
end
return M
