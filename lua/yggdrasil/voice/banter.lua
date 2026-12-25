-- Only ordinary success lines can give way to a joke. Story beats have first refusal.
local M = { threshold = 350 }
local successes = { committed = true, pushed = true, ci_passed = true, pr_opened = true }
local last = {}

function M.pool(region)
  local base = require("yggdrasil.franchise.lore.elizabeth.banter")[region.character]
  if not base then
    return
  end
  local role = require("yggdrasil.voice.studio").role(region)
  if not role then
    return base
  end
  local scene = require("yggdrasil.voice.studio.actions.scene")
  local library = require("yggdrasil.voice.studio.store").library()
  local pool = {}
  for _, line in ipairs((library[role.key] or {})[scene.key] or {}) do
    local pair = scene.decode(line)
    if
      pair
      and not vim.tbl_contains(role.banned, pair.setup)
      and not vim.tbl_contains(role.banned, "[clears throat] " .. pair.reply)
    then
      table.insert(pool, pair)
    end
  end
  return #pool > 0 and pool or base
end

function M.options(moment, region, pair)
  return {
    line = pair.setup,
    face = "daydreaming",
    next = {
      moment = moment,
      opts = {
        line = "[clears throat] " .. pair.reply,
        face = pair.knowing and "teasing" or "flustered",
        lead = "ahem",
        continuation = region.name,
      },
    },
  }
end

function M.pick(moment, region, opts, random)
  random = random or math.random
  if
    not successes[moment]
    or opts.line
    or opts.next
    or opts.quiet
    or opts.as
    or opts.on_over
    or opts.after_dialogue
    or vim.g.yggdrasil_banter == false
    or require("yggdrasil.franchise").name() ~= "elizabeth"
  then
    return
  end
  local previous = last[region.name]
  local now = vim.uv.now()
  if
    (previous and now - previous.at < 600000)
    or random() >= 0.08
    or require("yggdrasil.approval").affinity(region) < M.threshold
  then
    return
  end
  local pool = M.pool(region)
  if not pool then
    return
  end
  local choices = vim.tbl_filter(function(pair)
    return not previous or pair.setup ~= previous.setup
  end, pool)
  if #choices == 0 then
    choices = require("yggdrasil.franchise.lore.elizabeth.banter")[region.character]
  end
  local pair = choices[random(#choices)]
  last[region.name] = { at = now, setup = pair.setup }
  return M.options(moment, region, pair)
end

return M
