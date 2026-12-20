-- Faders describe events, independently of which playback channel owns the current clip.
local M = {}

M.ORDER = { "master", "voice", "hud", "combat", "ambient", "effects" }
local groups = {
  voice = "voice",
  boss = "combat",
  died = "combat",
  felled = "combat",
  great = "combat",
  weapon = "combat",
  cleansed = "combat",
  rest = "ambient",
  title = "ambient",
  grace = "ambient",
  region = "ambient",
  zone = "ambient",
  fog = "ambient",
  curtain = "ambient",
  shutter = "ambient",
  door = "ambient",
  expedition = "ambient",
}

function M.group(event)
  return event:match("^hud_") and "hud" or groups[event] or "effects"
end

function M.levels(saved)
  local levels = {}
  for _, name in ipairs(M.ORDER) do
    local n = tonumber(saved and saved[name])
    levels[name] = n and math.min(100, math.max(0, math.floor(n)))
      or (name == "master" and 60 or 100)
  end
  return levels
end

function M.gain(levels, event)
  return levels.master * levels[M.group(event)] / 10000
end

function M.row(name, volume)
  local bars = math.floor(volume / 5 + 0.5)
  return (" %-8s %s%s %3d%%"):format(name, ("━"):rep(bars), ("·"):rep(20 - bars), volume)
end
return M
