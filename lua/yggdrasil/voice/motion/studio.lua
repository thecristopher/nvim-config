--- Inspects registered expressions without changing the active character or wardrobe.
local M = {}
local api = vim.api
local characters = require("yggdrasil.voice.characters")
local assets = require("yggdrasil.voice.motion.assets")
local profiles = require("yggdrasil.voice.motion.profiles")
local transport = require("yggdrasil.voice.motion.transport")
local view = require("yggdrasil.voice.motion.studio_view")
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

local function selection(s)
  local folder = characters.directory(s.spec, s.outfit)
  if s.folder ~= folder then
    s.folder, s.sheets = folder, {}
    for _, face in ipairs(s.spec.faces) do
      s.sheets[face] = assets.inspect(assets.path(s.spec, face, s.outfit))
    end
  end
  local sheet = s.sheets[s.face]
  local target = sheet
  if s.timing and s.face ~= "neutral" then
    local neutral = s.sheets.neutral
    if neutral and neutral.ready and profiles.has(s.face) then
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
  s.label = label
  return target, drawable
end

local function draw(s)
  local target, drawable = selection(s)
  view.show(s, target, drawable)
  local enabled = require("yggdrasil.motion").enabled()
  local finish
  if s.event and enabled then
    finish = function()
      s.event, s.face = nil, "neutral"
      draw(s)
    end
  end
  transport.start(
    s.clock,
    s.face,
    s.spec.motion,
    drawable and enabled and target.ready or false,
    finish
  )
end

local function simulate(s, event)
  local face = require("yggdrasil.voice.editor_avatar").expressions[event]
  if not s.sheets[face] or not s.sheets.neutral then
    return
  end
  s.event, s.face, s.timing = event, face, false
  s.clock.paused = false
  draw(s)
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

local function navigate(s, key, delta)
  if key == "+" or key == "-" then
    s.speed = math.max(1, math.min(#speeds, s.speed + delta))
    return transport.toggle(s.clock, speeds[s.speed])
  end
  if key == "[" or key == "]" then
    return transport.step(s.clock, delta)
  end
  if key == "j" or key == "k" then
    s.face = cycle(s.spec.faces, s.face, delta)
  else
    select_cast(s, cycle(characters.names(), s.spec.name, delta))
  end
  s.timing, s.event = false, nil
  draw(s)
end

local function controls(s, stop)
  local keys = {
    q = stop,
    ["<Esc>"] = stop,
    c = function()
      vim.cmd("CompanionStudio coverage")
    end,
    i = function()
      inspect(s)
    end,
    ["<Space>"] = function()
      transport.toggle(s.clock)
    end,
    r = function()
      s.folder, s.clock.paused = nil, false
      draw(s)
    end,
    o = function()
      s.outfit = cycle(outfits(s.spec), s.outfit, 1)
      s.timing, s.event = false, nil
      draw(s)
    end,
    t = function()
      s.event = nil
      s.timing = s.face ~= "neutral" and not s.timing
      draw(s)
    end,
    v = function()
      if not s.wide then
        s.compact = not s.compact
        local target, drawable = selection(s)
        view.show(s, target, drawable)
        transport.toggle(s.clock, s.clock.speed)
      end
    end,
  }
  for key, event in pairs({ s = "save", f = "fail", p = "pass", m = "commit" }) do
    keys[key] = function()
      simulate(s, event)
    end
  end
  for key, delta in pairs({
    h = -1,
    l = 1,
    j = 1,
    k = -1,
    ["+"] = 1,
    ["-"] = -1,
    ["["] = -1,
    ["]"] = 1,
  }) do
    keys[key] = function()
      navigate(s, key, delta)
    end
  end
  for i = 1, 3 do
    keys[tostring(i)] = function()
      if vim.tbl_contains(s.spec.faces, profiles.order[i]) then
        s.timing, s.event = false, nil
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
  local s = view.layout(vim.o.columns, vim.o.lines)
  local height = s.height
  if height < 12 or vim.o.columns < 36 then
    vim.notify(
      "Companion Studio needs at least 36 columns and 21 rows.",
      vim.log.levels.INFO,
      { title = "Voice" }
    )
    return
  end
  s.face, s.speed = face, 2
  s.clock = {
    speed = speeds[s.speed],
    render = function(...)
      view.render(s, ...)
    end,
  }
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
  s.cleanup = function()
    transport.stop(s.clock)
    view.close()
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
