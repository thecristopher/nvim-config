-- Only a decision verified against the authenticated GitHub viewer may reach Jira.
local M = {}
local campaign = require("yggdrasil.campaign.actions")
local jira = require("yggdrasil.jira")
local file = vim.fn.stdpath("state") .. "/yggdrasil_review_accounts.json"

local function description(item)
  local review = item.decision
  local parts = {}
  local function add(value)
    if type(value) == "string" and vim.trim(value) ~= "" then
      table.insert(parts, {
        type = "paragraph",
        content = {
          { type = "text", text = vim.fn.strcharpart(vim.trim(value), 0, 900) },
        },
      })
    end
  end
  local verdict = review.state == "APPROVED" and "Approved" or "Changes requested"
  add(verdict .. " by @" .. item.viewer .. " · " .. item.title)
  add(review.url)
  add(review.body)
  for _, note in ipairs(review.comments.nodes) do
    add(note.path .. " · " .. note.body)
  end
  return { type = "doc", version = 1, content = parts }
end

local function encode(value)
  return (value:gsub("[^%w._~-]", function(char)
    return ("%%%02X"):format(char:byte())
  end))
end

local function account(cfg, author, issue, call, done)
  local key = cfg.site .. "/" .. author:lower()
  local saved = require("yggdrasil.utils").read_json_state(file) or {}
  local id = (cfg.review_accounts or {})[author] or saved[key]
  if type(id) == "string" and id ~= "" then
    return done(id)
  end
  vim.ui.input(
    { prompt = "Jira developer for @" .. author .. ": ", default = author },
    function(query)
      if not query or vim.trim(query) == "" then
        return done(nil, "Developer selection cancelled")
      end
      local path = "user/assignable/search?issueKey=" .. issue .. "&query=" .. encode(query)
      call("GET", path, nil, function(users, err)
        if not users then
          return done(nil, err)
        end
        local options = vim.tbl_filter(function(u)
          return u.active and u.accountType == "atlassian" and type(u.accountId) == "string"
        end, users)
        if #options == 0 then
          return done(nil, "No assignable Jira developer matched @" .. author)
        end
        vim.ui.select(options, {
          prompt = "Remember Jira account for @" .. author,
          format_item = function(u)
            return u.displayName .. " (" .. u.accountId .. ")"
          end,
        }, function(user)
          if not user then
            return done(nil, "Developer selection cancelled")
          end
          require("yggdrasil.state").update(file, function(data)
            data[key] = user.accountId
            return data
          end, function(ok)
            if not ok then
              return done(nil, "Could not save Jira account")
            end
            done(user.accountId)
          end)
        end)
      end)
    end
  )
end

local function transition(ctx, status, done)
  if status.name:lower() == ctx.target:lower() then
    return done(false)
  end
  ctx.call("GET", ctx.path .. "/transitions", nil, function(data, err)
    if not data then
      return done(nil, err)
    end
    local selected = {}
    for _, t in ipairs(data.transitions or {}) do
      if t.to and t.to.name:lower() == ctx.target:lower() and t.isAvailable ~= false then
        table.insert(selected, t.id)
      end
    end
    if #selected ~= 1 then
      return done(nil, "No unique Jira transition to " .. ctx.target)
    end
    done(selected[1])
  end)
end

local function write(ctx, id, assigned)
  local review = ctx.item.decision
  local payload = {
    update = { comment = { { add = { body = description(ctx.item) } } } },
    properties = { { key = ctx.property, value = { review = review.id } } },
  }
  if id then
    payload.transition = { id = id }
  end
  ctx.call(
    id and "POST" or "PUT",
    ctx.path .. (id and "/transitions" or ""),
    payload,
    function(result, err)
      if not result then
        return ctx.done(nil, (assigned and "Assignee changed. " or "") .. err)
      end
      jira.refresh(true)
      ctx.done(ctx.issue .. " · " .. ctx.target)
    end
  )
end

local function apply(ctx, data, id)
  local current = data.fields.assignee
  if not ctx.account or (type(current) == "table" and current.accountId == ctx.account) then
    return write(ctx, id, false)
  end
  ctx.call("PUT", ctx.path .. "/assignee", { accountId = ctx.account }, function(result, err)
    if not result then
      return ctx.done(nil, err)
    end
    write(ctx, id, true)
  end)
end

local function inspect(ctx)
  ctx.call(
    "GET",
    ctx.path .. "?fields=status,assignee&properties=" .. ctx.property,
    nil,
    function(data, err)
      if not data then
        return ctx.done(nil, err)
      end
      local prior = (data.properties or {})[ctx.property]
      if prior and prior.review == ctx.item.decision.id then
        return ctx.done(ctx.issue .. " already synced")
      end
      local status = data.fields and data.fields.status
      if
        data.key ~= ctx.issue
        or not status
        or not status.name
        or (status.statusCategory or {}).key == "done"
      then
        return ctx.done(nil, "Check the Jira key and issue status before moving " .. ctx.issue)
      end
      transition(ctx, status, function(id, problem)
        if problem then
          return ctx.done(nil, problem)
        end
        require("yggdrasil.reviews.github").read(ctx.item.url, function(fresh, failure)
          if
            not fresh
            or fresh.viewer ~= ctx.item.viewer
            or not fresh.open
            or fresh.head ~= ctx.item.head
            or not fresh.decision
            or fresh.decision.id ~= ctx.item.decision.id
            or fresh.decision.state ~= ctx.item.decision.state
            or fresh.author ~= ctx.item.author
            or campaign.ticket(fresh.branch .. " " .. fresh.title) ~= ctx.issue
          then
            return ctx.done(nil, failure or "PR changed. Check GitHub before syncing again.")
          end
          ctx.item = fresh
          apply(ctx, data, id)
        end)
      end)
    end
  )
end

--- Synchronizes a verified review with one unambiguous ticket via Jira Cloud REST.
---@param item table
---@param done fun(message:string?,error:string?)
function M.sync(item, done)
  if
    not item.open
    or not item.decision
    or not vim.tbl_contains({ "APPROVED", "CHANGES_REQUESTED" }, item.decision.state)
  then
    return done(nil, "Expected an open PR with a published decision")
  end
  local cfg = jira.connection()
  if not cfg or cfg.review_sync == false then
    return done(nil, "Jira review sync is unavailable")
  end
  local issue = campaign.ticket(item.branch .. " " .. item.title)
  if not issue then
    return done(nil, "Expected one Jira key in the PR branch and title")
  end
  local rejected = item.decision.state == "CHANGES_REQUESTED"
  local ctx = {
    item = item,
    issue = issue,
    path = "issue/" .. issue,
    done = done,
    property = "ygg.review." .. vim.fn.sha256(item.url .. "/" .. item.viewer):sub(1, 24),
    target = rejected and "In Progress" or "Ready for Staging",
  }
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      return done(nil, err)
    end
    ctx.call = call
    if not rejected then
      return inspect(ctx)
    end
    if not item.author then
      return done(nil, "The PR author is unavailable")
    end
    account(cfg, item.author, issue, call, function(id, failure)
      if not id then
        return done(nil, failure)
      end
      ctx.account = id
      inspect(ctx)
    end)
  end)
end
return M
