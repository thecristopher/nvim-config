-- A pair lives under its own library key, outside all ordinary voice pools.
local check = require("yggdrasil.voice.studio.actions.check")
local M = { key = "affinity_banter" }

function M.decode(line)
  if type(line) ~= "string" or line:find("[{}%c<>]") then
    return
  end
  local cue, setup, reply = line:match("^%[(%a+)%]%s*([^%[%]]-)%s*%[break%]%s*([^%[%]]+)$")
  if cue ~= "teasing" and cue ~= "flustered" then
    return
  end
  if check.usable(setup, M.key, {}) and check.usable(reply, M.key, {}) then
    return { setup = vim.trim(setup), reply = vim.trim(reply), knowing = cue == "teasing" }
  end
end

function M.brief(pairs)
  local lines = {
    "For affinity_banter alone, write playful non-explicit double meanings for a success.",
    "Format exactly: [flustered] dreamy setup… [break] innocent correction and reaction.",
    "Use [teasing] instead if she meant it. No other markup or placeholders.",
    "Keep each pair under 25 words. Other moments stay free of innuendo.",
    "Examples for tone only:",
  }
  for _, pair in ipairs(pairs) do
    table.insert(lines, pair.setup .. " [break] " .. pair.reply)
  end
  return table.concat(lines, "\n")
end

return M
