-- Review: the PR is open and the ticket moves to Code Review. Over once every PR is merged.
local actions = require("yggdrasil.quest.actions")
local common = require("yggdrasil.quest.common")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

-- coming back from the browser asks GitHub again, but not on every focus
local CHECK_SECONDS = 30

local checked = {}

-- a PR opened while GitHub answered about the others changes what they mean together
local function still_about(record, prs)
  return record ~= nil and record.stage == "review" and vim.deep_equal(record.prs, prs)
end

-- every nvim watches the PRs, the first one to claim a merged quest is the one that hands it over
local function claim(key, base, prs)
  store.update(key, function(record)
    if not still_about(record, prs) then
      return false
    end
    record.stage, record.at = "qa", os.time()
    record.base, record.pid = base, vim.uv.os_getpid()
    return record
  end, function(record)
    if not record then
      return
    end
    common.tell(key .. " is merged, preparing its test cases for QA")
    local function hand_off()
      require("yggdrasil.quest.stages.qa").open(key, record, true)
    end
    local run = talk.get(key)
    if not run then
      return hand_off()
    end
    talk.close(run, 0, hand_off)
  end)
end

local function reopen(key, prs)
  store.update(key, function(record)
    if not still_about(record, prs) then
      return false
    end
    record.stage, record.at, record.prs = "implement", os.time(), nil
    return record
  end, function(record)
    if record then
      common.warn(("The PR of %s was closed without merging, it is back on Implement"):format(key))
    end
  end)
end

local function check_pulls(key, prs)
  require("yggdrasil.quest.pulls").read(prs, function(state, base)
    if state == "merged" then
      claim(key, base, prs)
    elseif state == "closed" then
      reopen(key, prs)
    end
  end)
end

-- a refused move that Jira now says was never yours leaves nothing to follow
local function forget_refused(key)
  local record = store.get(key)
  if record and record.unmoved then
    store.remove(key)
  end
end

--- Follows a published PR and moves its ticket to Code Review.
---@param key string
---@param url string
---@param dir string|nil
function M.enter(key, url, dir)
  require("yggdrasil.quest.jira").to_review(key, function(result, problem)
    if result == "skipped" then
      return forget_refused(key)
    end
    if problem then
      common.warn(("%s did not move to %s: %s"):format(key, actions.CODE_REVIEW, problem))
    end
    store.update(key, function(record)
      record = store.enter(record or { origin = dir }, "review")
      record.dir, record.prs = dir or record.dir, actions.with_pull(record.prs, url)
      record.unmoved = result == nil or nil
      return record
    end)
    if result == "moved" then
      common.tell(key .. " is in " .. actions.CODE_REVIEW)
      require("yggdrasil.jira").refresh(true)
    end
    local run = talk.get(key)
    if run and run.stage == "implement" and run.idle then
      require("yggdrasil.claude_panel.tab").finish(key)
    end
  end)
end

--- Asks GitHub about the PRs under review, and Jira again for a move it refused.
function M.watch()
  if vim.fn.executable("gh") == 0 then
    return
  end
  for key, record in pairs(store.all()) do
    local due = os.time() - (checked[key] or 0) >= CHECK_SECONDS
    if record.stage == "review" and due and #(record.prs or {}) > 0 then
      checked[key] = os.time()
      if record.unmoved then
        M.enter(key, record.prs[#record.prs], record.dir)
      end
      check_pulls(key, record.prs)
    end
  end
end

--- Asks about a PR right now and opens it.
---@param key string
---@param record QuestRecord
function M.resume(key, record)
  checked[key] = nil
  require("yggdrasil.quest").watch()
  vim.ui.open(record.prs[#record.prs])
end

return M
