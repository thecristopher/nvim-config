-- Project-local responsibility, separate from Jira ownership and agent claims.
local M = {}
local api = vim.api
local store = require("yggdrasil.campaign.store")
local actions = require("yggdrasil.campaign.actions")
local states, claims = {}, {}
local foreground
local completed = {}
local function root()
  return require("yggdrasil.git").repo()
end
local function branch(dir)
  return require("yggdrasil.repos").branch(dir) or ""
end
local function warn(text)
  vim.notify(text, vim.log.levels.WARN, { title = "Campaign" })
end
local function revision(dir, cb)
  vim.system(
    { "git", "-C", dir, "rev-parse", "--verify", "HEAD" },
    { text = true, timeout = 4000 },
    vim.schedule_wrap(function(r)
      cb(r.code == 0 and vim.trim(r.stdout) or "")
    end)
  )
end

local function hint(dir, q)
  api.nvim_exec_autocmds("User", {
    pattern = "YggdrasilQuestHint",
    modeline = false,
    data = { root = dir, branch = q.branch, id = q.id, rev = q.rev },
  })
end

local function update(dir, data)
  local previous = states[dir]
  if
    previous
    and previous.current
    and data.current
    and previous.current.id == data.current.id
    and previous.current.rev == data.current.rev
  then
    data.report = previous.report
  end
  if
    previous
    and previous.current
    and data.current
    and previous.current.id == data.current.id
    and previous.current.branch == data.current.branch
  then
    data.references = previous.references
  end
  data.bound = actions.matches(data.current, branch(dir))
  if data.current then
    completed[dir] = nil
  end
  states[dir] = data
  if dir == root() then
    foreground = dir
    require("yggdrasil.utils").refresh_statusline()
    require("yggdrasil.engine").emit("TodayChanged", {})
  end
end

function M.refresh(dir, cb)
  dir = dir or root()
  store.request(dir, { op = "current" }, function(data)
    update(dir, data)
    if cb and root() == dir then
      cb(data.current)
    end
  end)
end

function M.active(dir, ref)
  local q = states[dir] and states[dir].current
  if q and actions.matches(q, ref or branch(dir)) then
    return q
  end
end

function M.label(dir)
  local state = dir and states[dir]
  if state and state.current and state.bound then
    return state.current.ticket
  end
end
function M.statusline(compact)
  local q = foreground and states[foreground] and states[foreground].current
  if not q then
    return ""
  end
  if compact then
    return q.ticket .. (states[foreground].bound and "" or " ?")
  end
  return q.ticket .. " · " .. (states[foreground].bound and actions.position(q) or "switch branch")
end

function M.capture(dir, ref)
  local q = M.active(dir, ref)
  if not q or q.role ~= "implementation" or q.stage == "blocked" then
    return nil
  end
  return q
end

function M.matches(dir, quest)
  local active = M.active(dir)
  return active and active.id == quest.id and active.rev == quest.rev
end

function M.draft(ctx, kind, callback)
  local q = ctx.quest
  if q and (ctx.branch ~= q.branch or not M.matches(ctx.root, q)) then
    q = nil
  end
  ctx.quest = q
  local function send(vibe)
    if vibe ~= nil then
      callback(vibe, actions.context(q))
    end
  end
  local styles = vim.g.yggdrasil_draft_style or {}
  local style = styles[ctx.root] or {}
  if vim.g.yggdrasil_ask_vibe then
    vim.ui.input({ prompt = "Vibe (optional): ", default = style[kind] or "" }, send)
  else
    send(style[kind] or "")
  end
end

local function hero()
  return require("yggdrasil.themes").current().character
end

-- Commit and publish already have their own editor events.
local expressions = { analyzed = "thinking", implemented = "happy" }

local function react(dir, q, current, kind)
  local face = expressions[kind]
  if not face or not current or current.id ~= q.id or current.stage == q.stage then
    return
  end
  if dir == root() and q.role == "implementation" and actions.matches(q, branch(dir)) then
    require("yggdrasil.voice.editor_avatar").react(face, dir)
  end
end

local function event(dir, q, kind, detail, cb)
  if not q then
    return
  end
  local who = hero()
  local function apply(head)
    store.request(dir, {
      op = "event",
      id = q.id,
      rev = q.rev,
      kind = kind,
      detail = detail,
      hero = who,
      head = head,
      branch = branch(dir),
    }, function(data)
      update(dir, data)
      react(dir, q, data.current, kind)
      if data.current and data.current.stage ~= q.stage and kind ~= "committed" then
        hint(dir, data.current)
      end
      if data.xp > 0 and not data.current then
        completed[dir] = true
      end
      if data.xp > 0 and dir == root() then
        vim.notify(
          ("%s · %s   +%d XP%s"):format(
            q.ticket,
            kind == "published" and require("yggdrasil.franchise.universe").current().victory
              or kind,
            data.xp,
            completed[dir]
                and require("yggdrasil.hud.world").layout() == "atlas"
                and "   ·   <leader>pn  Projects"
              or ""
          ),
          vim.log.levels.INFO,
          { title = "Campaign", id = "quest_progress" }
        )
        if (kind == "delegated" or kind == "reviewed" or kind == "resolved") and who == hero() then
          if kind == "delegated" then
            require("yggdrasil.voice.editor_avatar").react("proud", dir)
          end
          require("yggdrasil.voice").say("quest_" .. kind)
        end
      end
      if cb and dir == root() then
        cb(data.current)
      end
    end, function()
      M.refresh(dir)
    end)
  end
  if kind == "bind" or kind == "analyzed" or kind == "committed" or kind == "tested" then
    revision(dir, apply)
  else
    apply(nil)
  end
end

function M.git_event(ctx, kind, detail)
  local q = ctx.quest
  if not q or q.branch ~= ctx.branch then
    return
  end
  if kind == "published" and q.stage ~= "publish" then
    return
  end
  if
    kind == "committed"
    and not vim.tbl_contains({ "implement", "verify", "commit", "publish" }, q.stage)
  then
    return
  end
  event(ctx.root, q, kind, detail)
end

function M.result(dir, q, run)
  if not q then
    return
  end
  for key, token in pairs(claims) do
    if os.time() - token.at > 7200 then
      claims[key] = nil
    end
  end
  claims[run] = { dir = dir, id = q.id, rev = q.rev, at = os.time() }
end

-- Keep paths out of public engine events and history.
function M.remember(data, files)
  local token = claims[data.run]
  if
    not token
    or os.time() - token.at > 7200
    or data.status ~= "completed"
    or (data.skill ~= "ticket-analyze" and data.skill ~= "ticket-implement")
  then
    return
  end
  local q = M.active(token.dir)
  if q and q.id == token.id and q.rev == token.rev and data.ticket == q.ticket then
    states[token.dir].references = require("yggdrasil.workbench.context").references(files)
    require("yggdrasil.tree").redraw()
  end
end
--- Checks cached references without reading Git during a tree render.
---@param dir string
---@param path string
---@return boolean
function M.mentions(dir, path)
  local state = states[dir]
  return state ~= nil and state.bound == true and vim.tbl_contains(state.references or {}, path)
end

function M.references(dir)
  return M.active(dir) and states[dir].references or {}
end
local function result(data)
  local token = claims[data.run]
  if not token or os.time() - token.at > 7200 then
    return
  end
  local s = states[token.dir]
  local q = s and s.current
  if
    q
    and q.id == token.id
    and q.rev == token.rev
    and (not data.ticket or data.ticket == q.ticket)
  then
    s.report = data.skill .. " · " .. data.status .. " (reported)"
    if data.status == "completed" then
      hint(token.dir, q)
    end
    require("yggdrasil.utils").refresh_statusline()
  end
  if data.status ~= "running" and data.status ~= "waiting_confirmation" then
    claims[data.run] = nil
  end
end

local function label(q)
  return table.concat({ q.ticket, q.role, q.stage, q.ref or "" }, "  ·  "):gsub("%s+·%s+$", "")
end

local function create(dir, ticket, role, ref, summary)
  local function start(reference)
    if not reference or root() ~= dir then
      return
    end
    local br = branch(dir)
    revision(dir, function(head)
      if dir ~= root() or br ~= branch(dir) then
        return warn("Project changed. Select the ticket again.")
      end
      store.request(dir, {
        op = "create",
        ticket = ticket,
        role = role,
        branch = br,
        head = head,
        ref = reference,
        summary = summary,
      }, function(data)
        update(dir, data)
        if dir == root() then
          M.advance(dir, data.current)
        end
      end)
    end)
  end
  local function choose(name)
    if not name then
      return
    end
    role = name
    if role == "review" and not ref then
      return vim.ui.input({ prompt = "PR number or URL: " }, function(value)
        if value and vim.trim(value) ~= "" then
          start(vim.trim(value))
        end
      end)
    end
    start(ref or "")
  end
  if role then
    return choose(role)
  end
  vim.ui.select(
    { "implementation", "triage", "investigation", "review", "support" },
    { prompt = ticket .. " · your role" },
    choose
  )
end

-- the steps between a new quest and its implementation, each taken once
local CATCH_UP = { analyze = "analyzed", plan = "implement" }

--- Keeps a ticket's local progress in step with its quest: an implementation whose analysis was
--- already accepted.
---@param dir string
---@param ticket string
---@param summary string
function M.track(dir, ticket, summary)
  local function catch_up(q)
    local kind = q and q.ticket == ticket and CATCH_UP[q.stage]
    if kind then
      event(dir, q, kind, summary, catch_up)
    end
  end
  store.request(dir, { op = "implementation", ticket = ticket }, function(saved)
    if dir ~= root() or saved.stage == "delivered" then
      return
    end
    revision(dir, function(head)
      store.request(dir, {
        op = "create",
        ticket = ticket,
        role = "implementation",
        branch = branch(dir),
        head = head,
        ref = "",
        summary = summary,
      }, function(data)
        update(dir, data)
        catch_up(data.current)
      end)
    end)
  end)
end

--- Closes the local progress of an implementation whose ticket moved on without it.
---@param dir string
---@param ticket string
function M.settle(dir, ticket)
  local q = states[dir] and states[dir].current
  if q and q.ticket == ticket and q.role == "implementation" then
    event(dir, q, "handed", "The ticket moved on in Jira")
  end
end

--- The implementation a project is on, whatever branch is checked out.
---@param dir string
---@return string|nil ticket
function M.building(dir)
  local q = states[dir] and states[dir].current
  return q and q.role == "implementation" and q.ticket or nil
end

local binding = false

-- an implementation follows you to the branch created for its ticket
local function follow_branch(dir)
  local q = states[dir] and states[dir].current
  local here = branch(dir)
  if binding or not actions.follows(q, here) then
    return
  end
  binding = true
  event(dir, q, "bind", here)
  vim.defer_fn(function()
    binding = false
  end, 2000)
end

local function input(dir, default)
  vim.ui.input(
    { prompt = "Ticket key: ", default = default or actions.ticket(branch(dir)) or "" },
    function(value)
      if not value then
        return
      end
      local key = actions.ticket(value)
      if not key then
        return warn("Enter one ticket key, e.g. DEV-1842")
      end
      create(dir, key)
    end
  )
end

local function link(dir, item)
  vim.ui.input({ prompt = "Link Git project: ", completion = "dir" }, function(input_path)
    if not input_path or input_path == "" or dir ~= root() then
      return
    end
    local path = vim.uv.fs_realpath(vim.fn.expand(input_path))
    local target = path and vim.fs.root(path, ".git")
    if not target or target == dir then
      return warn("Choose another Git project")
    end
    local prompt = "Activate " .. item.ticket .. " in " .. target .. " and copy the summary?"
    if vim.fn.confirm(prompt, "&Cancel\n&Link", 1) ~= 2 then
      return
    end
    revision(target, function(head)
      store.request(target, {
        op = "create",
        link = item.id,
        ticket = item.ticket,
        role = "implementation",
        branch = branch(target),
        head = head,
        summary = item.summary,
      }, function(data)
        update(target, data)
        vim.notify(
          item.ticket .. " linked to " .. target,
          vim.log.levels.INFO,
          { title = "Quests" }
        )
      end)
    end)
  end)
end

local function review(dir, item)
  local choices = { "Enter PR number or URL" }
  for _, pr in ipairs(require("yggdrasil.reviews").list() or {}) do
    if actions.ticket(pr.title) == item.ticket and pr.url ~= "" then
      table.insert(choices, 1, pr.url)
    end
  end
  local function choose(choice)
    if choice and dir == root() then
      local ref = choice ~= choices[#choices] and choice or nil
      create(dir, item.ticket, "review", ref, item.summary)
    end
  end
  if #choices == 1 then
    return choose(choices[1])
  end
  vim.ui.select(choices, { prompt = "Possible matches · verify repository and PR" }, choose)
end

local function detail(dir, q)
  store.request(dir, { op = "detail", id = q.id }, function(item)
    if dir ~= root() then
      return
    end
    local lines = { label(item), item.branch .. "  " .. item.head:sub(1, 10), item.summary }
    if item.owner ~= "" then
      table.insert(lines, "Handed to " .. item.owner .. " · confirmed locally")
    end
    for _, other in ipairs(item.linked) do
      table.insert(
        lines,
        ("↳ %s · %s  %s  %s"):format(
          (other.project == item.project and "" or other.project:sub(1, 7) .. " · ") .. other.role,
          other.stage,
          other.ref,
          other.summary
        )
      )
    end
    table.insert(lines, "")
    for _, e in ipairs(item.history) do
      table.insert(lines, os.date("%m-%d %H:%M", e.at) .. "  " .. e.kind .. "  " .. e.detail)
    end
    local function after(fn)
      return function(_, close)
        close()
        if dir == root() then
          fn()
        end
      end
    end
    local keys = {
      p = after(function()
        event(dir, item, "pin", "", function()
          detail(dir, item)
        end)
      end),
      r = after(function()
        review(dir, item)
      end),
      l = after(function()
        link(dir, item)
      end),
      f = after(function()
        create(dir, item.ticket, "support", "follow-up " .. item.id, item.summary)
      end),
    }
    if item.closed == vim.NIL then
      keys["<CR>"] = after(function()
        store.request(dir, { op = "select", id = item.id }, function(s)
          update(dir, s)
          if dir == root() then
            M.advance(dir, s.current)
          end
        end)
      end)
    end
    local win = require("yggdrasil.ui.panel").open({
      title = item.ticket,
      lines = lines,
      width = 90,
      height = math.min(24, #lines + 4),
      footer = (keys["<CR>"] and "Enter resume   " or "")
        .. (item.pinned == 1 and "p unpin" or "p pin")
        .. "   r review   l link   f follow-up   q close",
      keys = keys,
    })
    vim.wo[win].wrap = true
    vim.wo[win].linebreak = true
  end)
end

function M.profile()
  store.request(root(), { op = "profile" }, function(data)
    local xp = 0
    local points = {}
    for _, reward in ipairs(data.rewards) do
      xp = xp + reward.xp
      points[reward.kind] = reward.xp
    end
    local lines = {
      ("Level %d   ·   %d XP   ·   %d to next level"):format(
        1 + math.floor(xp / 100),
        xp,
        100 - xp % 100
      ),
      "",
    }
    local attributes = {
      { "Insight", "analyzed", "resolved" },
      { "Craft", "implemented", "committed" },
      { "Precision", "tested" },
      { "Leadership", "delegated", "reviewed" },
      { "Delivery", "published" },
    }
    for _, attr in ipairs(attributes) do
      table.insert(
        lines,
        ("%-16s %d XP"):format(attr[1], (points[attr[2]] or 0) + (points[attr[3]] or 0))
      )
    end
    table.insert(lines, "")
    for _, role in ipairs(data.roles) do
      table.insert(lines, role.role .. " · " .. role.n .. " completed")
    end
    for _, companion in ipairs(data.companions) do
      table.insert(lines, companion.hero .. " · " .. companion.xp .. " XP together")
    end
    if points.delegated then
      table.insert(lines, "✧ First handoff")
    end
    if data.returns > 0 then
      table.insert(lines, "✧ Full circle · reviewed after handoff × " .. data.returns)
    end
    if data.first > 0 then
      table.insert(lines, os.date("Campaign started %Y-%m-%d", data.first))
    end
    require("yggdrasil.ui.panel").open({
      title = "Campaign · all projects",
      lines = lines,
      width = 64,
    })
  end)
end

function M.list(query)
  local dir = root()
  store.request(dir, { op = "list", query = query }, function(rows)
    if dir ~= root() then
      return
    end
    local options =
      { "New quest", "Search", "Review inbox", "Progress", "Task history", "All skills" }
    for _, q in ipairs(rows) do
      table.insert(options, q)
    end
    vim.ui.select(options, {
      prompt = "Quests · " .. vim.fs.basename(dir),
      format_item = function(row)
        return type(row) == "table" and label(row) or row
      end,
    }, function(row)
      if not row or root() ~= dir then
        return
      end
      if type(row) == "table" then
        return detail(dir, row)
      end
      if row == "Progress" then
        return M.profile()
      end
      if row == "Search" then
        return vim.ui.input({ prompt = "Ticket or summary: " }, function(s)
          if s and dir == root() then
            M.list(s)
          end
        end)
      end
      if row == "Review inbox" then
        return require("yggdrasil.reviews").pick()
      end
      if row == "Task history" then
        return require("yggdrasil.campaign.storage").tasks(dir)
      end
      if row == "All skills" then
        return require("yggdrasil.workbench").skill()
      end
      input(dir)
    end)
  end)
end

local function skill(dir, q, name, extra)
  local request = q.ticket .. " " .. q.ref .. " " .. (extra or "")
  require("yggdrasil.workbench").skill(name, request, q, dir)
end

function M.advance(dir, q)
  if not q then
    return M.list()
  end
  if not actions.matches(q, branch(dir)) then
    local key, ambiguous = actions.ticket(branch(dir))
    local options = { "Other quest", "History" }
    if
      branch(dir) ~= ""
      and (q.role ~= "implementation" or (not ambiguous and (not key or key == q.ticket)))
    then
      table.insert(options, 1, "Bind current branch")
    end
    return vim.ui.select(options, { prompt = q.ticket .. " · different branch" }, function(choice)
      if root() ~= dir then
        return
      end
      if choice == "Other quest" then
        M.list()
      elseif choice == "History" then
        detail(dir, q)
      elseif choice == "Bind current branch" then
        event(dir, q, "bind", branch(dir), function(nextq)
          M.advance(dir, nextq)
        end)
      end
    end)
  end
  local report = states[dir] and states[dir].report
  local function next_step(nextq)
    if nextq then
      M.advance(dir, nextq)
    end
  end
  local function note(kind, prompt)
    vim.ui.input(
      { prompt = prompt, default = kind == "summary" and q.summary or "" },
      function(text)
        if text and vim.trim(text) ~= "" and root() == dir then
          event(dir, q, kind, vim.trim(text), next_step)
        end
      end
    )
  end
  local steps = {
    ["Analyze ticket"] = function()
      skill(dir, q, "ticket-analyze", q.role == "implementation" and "--mine" or "--preview")
    end,
    ["Refresh analysis"] = function()
      skill(dir, q, "ticket-analyze", "--refresh --preview")
    end,
    ["Record analysis"] = function()
      note("analyzed", "Confirmed findings and acceptance criteria: ")
    end,
    ["Implement"] = function()
      if
        not actions.matches(
          { ticket = q.ticket, branch = q.branch, role = "implementation" },
          branch(dir)
        )
      then
        return warn("Switch to a branch for " .. q.ticket .. " before implementing.")
      end
      local function run()
        if q.stage == "implement" then
          return skill(dir, q, "ticket-implement")
        end
        event(dir, q, "implement", "", function(active)
          if active and active.id == q.id then
            skill(dir, active, "ticket-implement")
          end
        end)
      end
      revision(dir, function(head)
        if root() ~= dir or not actions.matches(q, branch(dir)) then
          return
        end
        if head ~= q.head then
          if
            vim.fn.confirm("HEAD changed. Refresh the analysis first?", "&Refresh\n&Cancel", 1) == 1
          then
            skill(dir, q, "ticket-analyze", "--refresh --preview")
          end
          return
        end
        run()
      end)
    end,
    ["Record implementation"] = function()
      note("implemented", "Confirmed changes and remaining risks: ")
    end,
    ["Verify against plan"] = function()
      skill(dir, q, "ticket-verify")
    end,
    ["Inspect changes"] = function()
      require("yggdrasil.workbench").status()
    end,
    ["Run tests"] = function()
      require("yggdrasil.trial").run()
    end,
    Commit = function()
      require("yggdrasil.commit").open()
    end,
    ["Prepare PR"] = function()
      require("yggdrasil.pr").open()
    end,
    ["Review PR"] = function()
      skill(dir, q, "pr-review", "Review only. Do not publish.")
    end,
    ["Record review"] = function()
      note("reviewed", "Confirmed review outcome: ")
    end,
    ["Address feedback"] = function()
      skill(dir, q, "pr-fix")
    end,
    ["Finish investigation"] = function()
      event(dir, q, "resolved", "Investigation complete")
    end,
    ["Finish support"] = function()
      note("resolved", "Resolution: ")
    end,
    Delegate = function()
      vim.ui.select(
        { "Draft handoff", "Record confirmed assignment" },
        { prompt = "Handoff · no automatic Jira writes" },
        function(choice)
          if root() ~= dir then
            return
          end
          if choice == "Draft handoff" then
            skill(
              dir,
              q,
              "ticket-analyze",
              "--preview Draft a short handoff with evidence, risks and checks. Do not publish or assign."
            )
          elseif choice then
            note("delegated", "Already assigned in Jira · owner: ")
          end
        end
      )
    end,
    ["Quest files"] = function()
      require("yggdrasil.workbench.context").open()
    end,
    Workspace = function()
      require("yggdrasil.workbench.workspace").open(q.ticket)
    end,
    ["Edit summary"] = function()
      note("summary", "Context for skills and drafts: ")
    end,
    ["Add note"] = function()
      note("note", "Private note: ")
    end,
    Block = function()
      note("block", "Waiting for: ")
    end,
    Resume = function()
      event(dir, q, "resume", "", next_step)
    end,
    Rework = function()
      event(dir, q, "implement", "Rework", next_step)
    end,
    History = function()
      detail(dir, q)
    end,
    Pause = function()
      store.request(dir, { op = "pause", id = q.id }, function(s)
        update(dir, s)
      end)
    end,
    ["Other quest"] = function()
      M.list()
    end,
  }
  local options = actions.steps(q, report)
  local prompt = label(q) .. (report and (" · " .. report) or "")
  if q.role == "implementation" then
    prompt = q.ticket .. " · " .. actions.position(q) .. " · Next: " .. actions.guide(options[1])
  end
  vim.ui.select(options, { prompt = prompt }, function(choice)
    if choice and root() == dir and actions.matches(q, branch(dir)) then
      steps[choice]()
    end
  end)
end

function M.next()
  local dir = root()
  M.refresh(dir, function(q)
    if q then
      M.advance(dir, q)
    elseif completed[dir] and require("yggdrasil.hud.world").layout() == "atlas" then
      completed[dir] = nil
      require("yggdrasil.hud").open(true)
    else
      M.list()
    end
  end)
end

--- Returns the same first step shown in the menu for this branch.
---@param dir string
---@param ref? string
---@return table|nil
function M.hint(dir, ref)
  local state = states[dir]
  if not state then
    return
  end
  local q = M.active(dir, ref)
  if not q then
    return
  end
  return {
    id = q.id,
    rev = q.rev,
    ticket = q.ticket,
    role = q.role,
    stage = q.stage,
    step = actions.steps(q, state.report)[1],
  }
end

function M.next_item()
  local q = M.active(root())
  return {
    icon = "◆",
    name = q and q.ticket or "Next",
    slot = "Campaign",
    desc = q and (q.role .. " · " .. q.stage) or "Continue or select a ticket",
    use = M.next,
  }
end

function M.items()
  local dir = root()
  local s = states[dir] or {}
  local list = {
    {
      icon = "◆",
      name = "Next",
      slot = "Campaign",
      desc = "Continue or select a ticket",
      use = M.next,
    },
    {
      icon = "＋",
      name = "New quest",
      slot = "Campaign",
      desc = "Choose your responsibility",
      use = function()
        input(dir)
      end,
    },
    {
      icon = "󰈙",
      name = "History",
      slot = "Campaign",
      desc = "Search tickets and summaries, inspect linked reviews",
      use = function()
        M.list()
      end,
    },
  }
  for i, q in ipairs(s.pending or {}) do
    table.insert(list, i, {
      icon = "◆",
      name = q.ticket,
      slot = q.role,
      desc = q.stage .. " · " .. q.branch,
      use = function()
        detail(dir, q)
      end,
    })
  end
  return list
end

function M.setup()
  api.nvim_create_user_command("Quest", function(cmd)
    if #cmd.fargs == 0 then
      return M.list()
    end
    create(root(), cmd.fargs[1]:upper(), cmd.fargs[2], cmd.fargs[3])
  end, { nargs = "*", desc = "Ticket, role and optional reference" })
  api.nvim_create_user_command("QuestNext", M.next, { desc = "Continue active responsibility" })
  api.nvim_create_user_command("YggStorage", function()
    require("yggdrasil.campaign.storage").show()
  end, { desc = "Campaign retention and backups" })
  local group = api.nvim_create_augroup("YggCampaign", { clear = true })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilSkillResult",
    callback = function(ev)
      result(ev.data)
    end,
  })
  local scheduled
  local function follow(ev)
    if scheduled or not store.exists() then
      return
    end
    scheduled = true
    vim.schedule(function()
      scheduled = false
      local dir = root()
      if foreground ~= dir or ev.event == "FocusGained" then
        foreground = dir
        if
          vim.bo.filetype ~= "yggdrasil_hud"
          or require("yggdrasil.repos").root(dir)
          or states[dir]
        then
          M.refresh(dir)
        end
      elseif states[dir] and states[dir].current then
        states[dir].bound = actions.matches(states[dir].current, branch(dir))
        follow_branch(dir)
      end
    end)
  end
  api.nvim_create_autocmd(
    { "VimEnter", "DirChanged", "BufEnter", "FocusGained" },
    { group = group, callback = follow }
  )
  follow({ event = "setup" })
  local last_idle = 0
  api.nvim_create_autocmd("CursorHold", {
    group = group,
    callback = function()
      if os.time() - last_idle >= 86400 and store.exists() then
        last_idle = os.time()
        store.request(nil, { op = "idle" })
      end
    end,
  })
  api.nvim_create_autocmd("VimLeavePre", { group = group, callback = store.drain })
end
return M
