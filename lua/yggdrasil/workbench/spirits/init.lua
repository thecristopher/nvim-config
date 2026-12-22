-- Interactive CLI sessions, each rooted at a separate detached checkout.
local M = {}
local api = vim.api
local git = require("yggdrasil.workbench.spirits.git")
local results = require("yggdrasil.workbench.results")
local live = {}
local operations = require("yggdrasil.workbench.spirits.operations")
local panel = require("yggdrasil.ui.panel")
local boards = {}
local function warn(text)
  vim.notify(text, vim.log.levels.WARN, { title = "Spirit Summons" })
end
local function state(item)
  live[item.path] = live[item.path] or { item = item }
  local s = live[item.path]
  if item.project then
    s.item.project = item.project
  end
  return s
end
local function status(item)
  local s = state(item)
  return s.status or (s.buf and "terminal open" or "ready")
end
local function redraw()
  for _, board in pairs(boards) do
    local rows = {}
    for _, item in ipairs(board.items) do
      local s = state(item)
      table.insert(
        rows,
        (" %s %-6s  %-21s %-21s %s  %s"):format(
          s.buf and "●" or "○",
          item.provider,
          item.skill,
          status(item),
          item.base:sub(1, 8),
          item.id:sub(1, 6)
        )
      )
    end
    if #rows == 0 then
      rows[1] = "  No spirits in this repository. Press n to create a worktree from HEAD."
    end
    vim.bo[board.buf].modifiable = true
    api.nvim_buf_set_lines(board.buf, 0, -1, false, rows)
    vim.bo[board.buf].modifiable = false
  end
  operations.refresh()
  require("yggdrasil.engine").emit("TodayChanged", {})
end

-- Never open a late reply over another task.
local function guarded(fn)
  local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
  return function(value, err)
    if not value then
      return warn(err)
    end
    if api.nvim_get_current_win() == win and api.nvim_get_current_buf() == buf then
      fn(value)
    end
  end
end

local function terminal(item)
  local s = state(item)
  if s.buf and api.nvim_buf_is_loaded(s.buf) then
    local win = vim.fn.win_findbuf(s.buf)[1]
    if win then
      api.nvim_set_current_win(win)
    else
      vim.cmd.tabnew()
      vim.cmd.tcd(vim.fn.fnameescape(item.path))
      api.nvim_set_current_buf(s.buf)
    end
    return vim.cmd.startinsert()
  end
  local persona = require("yggdrasil.agent_persona")
  local argv = item.provider == "Codex" and persona.codex_command()
    or vim.list_extend({ "claude" }, persona.claude_args())
  if vim.fn.executable(argv[1]) ~= 1 then
    return warn("Cannot find " .. argv[1])
  end
  vim.cmd.tabnew()
  vim.cmd.tcd(vim.fn.fnameescape(item.path))
  local buf = api.nvim_get_current_buf()
  local ok, job = pcall(vim.fn.jobstart, argv, {
    term = true,
    cwd = item.path,
    on_exit = function(_, code)
      vim.schedule(function()
        if s.buf ~= buf then
          return
        end
        s.buf = nil
        if not s.status or s.status == "running" or s.status == "draft pasted" then
          s.status = "exited (" .. code .. ")"
        end
        redraw()
      end)
    end,
  })
  if not ok or job <= 0 then
    return warn("Could not start " .. item.provider)
  end
  vim.bo[buf].bufhidden = "hide"
  s.buf = buf
  if s.status and s.status:find("^exited") then
    s.status = nil
  end
  vim.keymap.set("t", "<C-g>p", function()
    if not s.prompt then
      return warn("Prepare a prompt with p in Spirit Summons first")
    end
    if s.buf ~= buf then
      return
    end
    api.nvim_chan_send(job, "\27[200~" .. s.prompt .. "\27[201~")
    s.prompt = nil
    s.status = "draft pasted"
    redraw()
  end, { buffer = buf, desc = "Paste prepared request without submitting" })
  results.watch(buf, item.path, item.provider)
  redraw()
  vim.cmd.startinsert()
end

function M.prompt(item, request, run)
  local skills = require("yggdrasil.utils").root() .. "/skills"
  return ('Work in %s only. Read %s/%s/SKILL.md and %s/RESULT.md. Leave edits in this worktree for review. Do not commit, push or publish. Request: %s\nInclude "run":"%s" in the final compact YGG_RESULT JSON.'):format(
    item.path,
    skills,
    item.skill,
    skills,
    request,
    run
  )
end
local function prepare(item, ticket)
  vim.ui.input({ prompt = item.skill .. " · scope: ", default = ticket or "" }, function(request)
    if not request or vim.trim(request) == "" then
      return
    end
    local s = state(item)
    s.result = nil
    s.ticket = ticket
    s.run = results.request(item.skill, item.provider, item.path)
    s.status = "draft ready"
    s.prompt = M.prompt(item, request, s.run):gsub("[%c]", " ")
    redraw()
    vim.notify(
      "Open the terminal and press Ctrl-G then p to paste the draft.",
      vim.log.levels.INFO,
      { title = "Spirits" }
    )
  end)
end

local function create(root, ticket)
  vim.ui.select(
    { "Codex", "Claude" },
    { prompt = "Provider for the new worktree" },
    function(provider)
      if not provider then
        return
      end
      vim.ui.select(
        require("yggdrasil.workbench").skills(),
        { prompt = "Choose a skill" },
        function(skill)
          if not skill then
            return
          end
          local message = "Create a detached worktree from HEAD? Local edits stay in " .. root
          if vim.fn.confirm(message, "&Create\n&Cancel", 2) ~= 1 then
            return
          end
          local task = require("yggdrasil.progress").start({
            id = "spirits:" .. root,
            title = "Spirit Summons",
            message = "Preparing " .. skill,
          })
          local reopen = guarded(function()
            M.open(root, ticket)
          end)
          git.create(root, provider, skill, function(item, err)
            if not item then
              return task:fail(err)
            end
            task:done("Ready · " .. item.path)
            state(item).ticket = ticket
            redraw()
            reopen(item)
          end)
        end
      )
    end
  )
end

local function review(item)
  local before = state(item)
  local completed = before.status == "completed" and before.run or nil
  git.review(
    item,
    guarded(function(lines)
      local _, buf = panel.open({
        title = item.provider .. " · " .. item.skill .. " · " .. item.id,
        lines = lines,
        width = 116,
        footer = "i integrate   q close",
        keys = {
          i = function(_, close)
            close()
            require("yggdrasil.workbench.spirits.transfer").open(item)
          end,
        },
      })
      vim.bo[buf].syntax = "diff"
      local s = state(item)
      if completed and completed == s.run and s.reviewed ~= s.run then
        s.reviewed = s.run
        redraw()
        if vim.g.yggdrasil_summon ~= false and package.loaded["yggdrasil.voice"] then
          require("yggdrasil.voice").say("spirit_review")
        end
      end
    end)
  )
end

local function dismiss(item, close, root, ticket)
  if state(item).buf then
    return warn("Exit the CLI before removing its checkout")
  end
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if
      api.nvim_buf_is_loaded(buf) and vim.startswith(api.nvim_buf_get_name(buf), item.path .. "/")
    then
      return warn("Close files from this worktree first")
    end
  end
  for _, win in ipairs(vim.fn.getwininfo()) do
    local dir = vim.fn.getcwd(win.winnr, win.tabnr)
    if vim.startswith(dir .. "/", item.path .. "/") then
      return warn("Leave this worktree before removing it")
    end
  end
  if
    vim.fn.confirm(
      "Remove this clean worktree? Close any other sessions using it first.\n" .. item.path,
      "&Remove\n&Cancel",
      2
    ) ~= 1
  then
    return
  end
  close()
  local reopen = guarded(function()
    M.open(root, ticket)
  end)
  git.remove(item, function(ok, err)
    if ok then
      for _, board in pairs(boards) do
        for index, row in ipairs(board.items) do
          if row.path == item.path then
            table.remove(board.items, index)
            break
          end
        end
      end
      live[item.path] = nil
      redraw()
    else
      warn(err)
    end
    reopen(true)
  end)
end

function M.open(root, ticket, focus)
  root = root or require("yggdrasil.git").repo()
  git.list(
    root,
    guarded(function(items)
      local function selected(fn)
        return function(row)
          local item = items[row]
          if item then
            git.verify(item, guarded(fn))
          end
        end
      end
      local win, buf = panel.open({
        title = "Spirit Summons · " .. vim.fs.basename(root),
        width = 105,
        height = math.max(3, #items),
        lines = { "" },
        footer = "n new  p prompt  Enter CLI  d diff  i integrate  o visit  y path  x remove  r refresh  q close",
        keys = {
          x = function(row, close)
            if items[row] then
              dismiss(items[row], close, root, ticket)
            end
          end,
          n = function(_, close)
            close()
            create(root, ticket)
          end,
          r = function(_, close)
            close()
            M.open(root, ticket)
          end,
          ["<CR>"] = selected(terminal),
          p = selected(function(item)
            prepare(item, ticket or state(item).ticket)
          end),
          i = function(row)
            if items[row] then
              require("yggdrasil.workbench.spirits.transfer").open(items[row])
            end
          end,
          d = function(row)
            if items[row] then
              review(items[row])
            end
          end,
          y = function(row)
            if items[row] then
              vim.fn.setreg('"', items[row].path)
            end
          end,
          o = selected(function(item)
            vim.cmd.tabnew()
            vim.cmd.tcd(vim.fn.fnameescape(item.path))
            vim.notify("Worktree · " .. item.path, vim.log.levels.INFO, { title = "Spirits" })
          end),
        },
      })
      boards[buf] = { win = win, buf = buf, items = items }
      redraw()
      if focus then
        local found = false
        for index, item in ipairs(items) do
          if item.path == focus then
            api.nvim_win_set_cursor(win, { index, 0 })
            found = true
            break
          end
        end
        if not found then
          warn("Worktree no longer available. Refresh Operations.")
        end
      end
      api.nvim_create_autocmd("BufWipeout", {
        buffer = buf,
        once = true,
        callback = function()
          boards[buf] = nil
        end,
      })
    end)
  )
end

function M.operations()
  local current = require("yggdrasil.git").repo()
  return operations.open(live, {
    focus = function(item)
      M.open(item.root, nil, item.path)
    end,
    current = function()
      M.open(current)
    end,
    review = review,
  })
end

function M.hub_item()
  if vim.g.yggdrasil_summon == false then
    return
  end
  local counts = operations.summary(live)
  return {
    icon = "󰚩",
    name = "Spirit Summons",
    slot = "Operations",
    count = counts.active,
    desc = ("%d attention · %d running · %d reported results awaiting review"):format(
      counts.attention,
      counts.running,
      counts.ready
    ),
    check = function()
      local details = { "Spirit Operations", "" }
      for _, s in ipairs(operations.tasks(live, "all")) do
        table.insert(
          details,
          ("%s · %s · %s · %s"):format(
            vim.fs.basename(s.item.root),
            s.item.provider,
            s.item.skill,
            operations.phase(s)
          )
        )
      end
      if #details == 2 then
        table.insert(details, "Open to discover worktrees across projects.")
      end
      return details
    end,
    use = M.operations,
  }
end
function M.setup()
  api.nvim_create_user_command("SpiritOps", function()
    M.operations()
  end, { desc = "Monitor and compare spirit worktrees" })
  api.nvim_create_user_command("SpiritSummons", function()
    M.open()
  end, { desc = "Isolated Claude and Codex worktrees" })
  api.nvim_create_autocmd("User", {
    group = api.nvim_create_augroup("yggdrasil_spirits", { clear = true }),
    pattern = "YggdrasilSkillResult",
    callback = function(ev)
      for _, s in pairs(live) do
        if
          ev.data
          and ev.data.run
          and s.run == ev.data.run
          and s.item.provider == ev.data.provider
          and s.item.skill == ev.data.skill
        then
          s.status = ev.data.status
          s.result = ev.data
          redraw()
          break
        end
      end
    end,
  })
end
return M
