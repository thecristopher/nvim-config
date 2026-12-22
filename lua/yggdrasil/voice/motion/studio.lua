--- Inspects registered expressions without changing the active character or wardrobe.
local M = {}
local api = vim.api
local characters = require("yggdrasil.voice.characters")
local assets = require("yggdrasil.voice.motion.assets")
local profiles = require("yggdrasil.voice.motion.profiles")
local player = require("yggdrasil.voice.motion.player")
local slot = "companion_studio"
local speeds = { 0.5, 1, 1.5 }

local function cycle(list, item, delta)
  local index = vim.fn.index(list, item)
  return list[(index + delta) % #list + 1]
end

local function outfits(spec)
  local list = { "classic" }
  for _, name in ipairs(vim.fn.sort(vim.tbl_keys(spec.outfits or {}))) do
    if spec.outfits[name].unlocked() then
      table.insert(list, name)
    end
  end
  return list
end

local function status(sheet, file, timing)
  if sheet.count == 0 then
    return "Missing · " .. sheet.missing[1], false
  end
  local terminal = require("yggdrasil.terminal")
  if terminal.awaiting_images() then
    return "Waiting for terminal", true
  end
  if not terminal.can_draw(file) and vim.fn.executable("chafa") == 0 then
    return "No image renderer", false
  end
  if not require("yggdrasil.motion").enabled() then
    return "Motion off", true
  end
  if timing then
    return "Timing on neutral", true
  end
  return sheet.ready and "Animated" or "Static", true
end

local function captions(s, sheet, label)
  local fit = require("yggdrasil.ui.text").fit
  local lines = vim.fn["repeat"]({ "" }, s.height)
  local function add(text)
    table.insert(lines, fit(text, s.width))
  end
  add((" %s · %s · %s"):format(s.spec.name, s.outfit, s.face))
  add((" %s · %d/7 · %gx"):format(label, sheet.count, speeds[s.speed]))
  add(" h/l face   j/k cast   o outfit")
  add(" t timing   +/- speed   r replay")
  vim.bo[s.buf].modifiable = true
  api.nvim_buf_set_lines(s.buf, 0, -1, false, lines)
  vim.bo[s.buf].modifiable = false
end

local function inspect(s)
  local sheet = assets.inspect(assets.path(s.spec, s.face, s.outfit))
  local stats = require("yggdrasil.hud.portrait").stats()
  local detail = #sheet.missing == 0 and "No missing frames"
    or "Missing or incompatible · " .. table.concat(sheet.missing, ", ")
  vim.notify(
    table.concat({
      s.spec.name .. " · " .. s.outfit .. " · " .. s.face,
      detail,
      ("Chafa cache · %d frames · %.1f KiB"):format(stats.count, stats.bytes / 1024),
      ("%d hits · %d misses · %d evictions"):format(stats.hits, stats.misses, stats.evictions),
    }, "\n"),
    vim.log.levels.INFO,
    { title = "Companion Studio" }
  )
end

local function draw(s)
  local sheet = assets.inspect(assets.path(s.spec, s.face, s.outfit))
  local target = sheet
  if s.timing and s.face ~= "neutral" then
    local neutral = assets.inspect(assets.path(s.spec, "neutral", s.outfit))
    if neutral.ready and profiles.has(s.face) then
      target = neutral
    else
      s.timing = false
      vim.notify(
        "Timing comparison requires a complete neutral sheet and a profile.",
        vim.log.levels.INFO,
        { title = "Voice" }
      )
    end
  end
  local label, drawable = status(target, target.file, target ~= sheet)
  if target ~= sheet and (not drawable or not require("yggdrasil.motion").enabled()) then
    target = sheet
    s.timing = false
    label, drawable = status(sheet, sheet.file, false)
  end
  captions(s, sheet, label)
  if not drawable then
    return player.close(slot)
  end
  player.show(s.win, target.file, s.anchor, slot, {
    hero = s.spec.name,
    profile = s.face,
    speed = speeds[s.speed],
    sheet = target,
    studio = true,
  })
end

local function select_cast(s, name)
  s.spec = characters.get(name)
  s.outfit = require("yggdrasil.voice.wardrobe").current(s.spec)
  if not vim.tbl_contains(outfits(s.spec), s.outfit) then
    s.outfit = "classic"
  end
  if not vim.tbl_contains(s.spec.faces, s.face) then
    s.face = s.spec.faces[1]
  end
  s.timing = false
end

local function controls(s, stop)
  local keys = {
    q = stop,
    c = function()
      vim.cmd("CompanionStudio coverage")
    end,
    i = function()
      inspect(s)
    end,
    ["<Esc>"] = stop,
    r = function()
      draw(s)
    end,
  }
  for key, delta in pairs({ h = -1, l = 1, j = 1, k = -1, ["+"] = 1, ["-"] = -1 }) do
    keys[key] = function()
      if key == "h" or key == "l" then
        s.face = cycle(s.spec.faces, s.face, delta)
        s.timing = false
      elseif key == "j" or key == "k" then
        select_cast(s, cycle(characters.names(), s.spec.name, delta))
      else
        s.speed = math.max(1, math.min(#speeds, s.speed + delta))
      end
      draw(s)
    end
  end
  keys.o = function()
    s.outfit = cycle(outfits(s.spec), s.outfit, 1)
    s.timing = false
    draw(s)
  end
  keys.t = function()
    s.timing = s.face ~= "neutral" and not s.timing
    draw(s)
  end
  for i = 1, 3 do
    keys[tostring(i)] = function()
      if vim.tbl_contains(s.spec.faces, profiles.order[i]) then
        s.timing = false
        s.face = profiles.order[i]
        draw(s)
      end
    end
  end
  return keys
end

--- Opens a single studio panel with the selected expression and current outfit.
---@param stop fun()
---@param args string
---@return table?
function M.open(stop, args)
  if vim.g.yggdrasil_avatars == false then
    vim.notify(
      "Enable portraits with :Yggdrasil avatars.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
    return
  end
  local default = require("yggdrasil.themes").current().character
  local name, face = characters.parse(args, characters.get(default) and default or "Aelith")
  local spec = name and characters.get(name)
  if not spec or not vim.tbl_contains(spec.faces, face) then
    vim.notify(
      "Unknown companion or expression. Use Tab to see available names.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
    return
  end
  local height = math.min(26, math.floor((vim.o.columns - 4) / 2), vim.o.lines - 9)
  if height < 12 or vim.o.columns < 36 then
    vim.notify(
      "Companion Studio needs at least 36 columns and 21 rows.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
    return
  end
  local s = { height = height, width = math.max(32, height * 2), face = face, speed = 2 }
  select_cast(s, name)
  s.win, s.buf = require("yggdrasil.ui.panel").open({
    title = "Companion Studio",
    width = s.width,
    height = height + 4,
    lines = vim.fn["repeat"]({ "" }, height + 4),
    footer = "c coverage · i info · q close",
    keys = controls(s, stop),
  })
  vim.wo[s.win].cursorline = false
  s.anchor = {
    row = 0,
    col = (s.width - height * 2) / 2,
    width = height * 2,
    height = height,
    zindex = (api.nvim_win_get_config(s.win).zindex or 120) + 2,
  }
  s.cleanup = function()
    player.close(slot)
  end
  if require("yggdrasil.terminal").awaiting_images() then
    api.nvim_create_autocmd("User", {
      group = "YggCompanionMotion",
      pattern = "YggdrasilImagesKnown",
      once = true,
      callback = function()
        if api.nvim_win_is_valid(s.win) then
          draw(s)
        end
      end,
    })
  end
  draw(s)
  return s
end

return M
