local actions = require("yggdrasil.pr.actions")
local M = {}

--- Keep the original milestone and its approval. Only its delivery changes.
function M.line(region, foe, url)
  local take = (region.pr_victories or {})[foe]
  local page = actions.pr_url(url)
  if take and page then
    return require("yggdrasil.voice.actions").fill(take, { number = page:match("/pull/(%d+)$") })
  end
end

-- The browser normally takes focus. Show the earned scene when the editor
-- is visible again, including when the URL opened in a background tab.
local function when_visible(announce)
  vim.defer_fn(function()
    if require("yggdrasil.motion").focused() then
      announce()
    else
      vim.api.nvim_create_autocmd("FocusGained", { once = true, callback = announce })
    end
  end, 500)
end

--- Give the last speaker time to finish. A dropped reaction cannot strand the PR.
function M.after(line, open)
  if not line then
    return
  end
  local opened, pending = false, {}
  local function after_dialogue(announce)
    if opened then
      when_visible(announce)
    else
      pending[#pending + 1] = announce
    end
  end
  local function once()
    if not opened then
      opened = true
      open()
      for _, announce in ipairs(pending) do
        when_visible(announce)
      end
    end
  end
  vim.defer_fn(once, 12000)
  return { line = line, on_over = once, after_dialogue = after_dialogue }
end

--- Let the foe finish before the companion speaks, including in text-only mode.
function M.say(plan, vars, foe, url, open)
  local voice = require("yggdrasil.voice")
  local line = vim.g.yggdrasil_voice ~= false
    and M.line(require("yggdrasil.themes").current(), foe, url)
  plan.opts = M.after(line, open)
  local spoke
  if foe and voice.can_say("boss_fell", foe) then
    spoke = voice.say("boss_fell", vars, {
      as = foe,
      next = plan,
      after_dialogue = plan.opts and plan.opts.after_dialogue,
    })
  else
    spoke = voice.say(plan.moment, plan.vars, plan.opts)
  end
  return spoke, plan.opts ~= nil
end

return M
