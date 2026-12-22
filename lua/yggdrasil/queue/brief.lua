-- The page a row of the queue opens on: what is asked of you and its context, before any step is taken.
-- It shows at once with what the queue knows and fills in as Jira and GitHub answer.
local actions = require("yggdrasil.queue.actions.brief")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_queue_brief")
local FIELDS = "summary,status,priority,assignee,reporter,duedate,description,comment"

local function pull_url(row)
  for _, move in ipairs(row.moves) do
    if move.url and move.url:find("/pull/%d+$") then
      return move.url
    end
  end
end

local function read_ticket(key, done)
  local jira = require("yggdrasil.jira")
  local cfg = jira.connection()
  if not cfg then
    return done(nil, "Jira is not set up, so the ticket stays closed")
  end
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      return done(nil, err)
    end
    call("GET", ("issue/%s?fields=%s"):format(key, FIELDS), nil, function(data, problem)
      local desk = require("yggdrasil.desk").config() or {}
      local ticket = actions.ticket(data, vim.tbl_get(desk, "owner", "account_id"))
      done(ticket, not ticket and (problem or "Jira did not answer for the ticket") or nil)
    end)
  end)
end

local function read_pull(url, done)
  if vim.fn.executable("gh") == 0 then
    return done(nil, "The PR needs the GitHub CLI")
  end
  vim.system(
    { "gh", "pr", "view", url, "--json", actions.PULL_FIELDS },
    { text = true, timeout = 20000 },
    vim.schedule_wrap(function(result)
      local pull = result.code == 0 and actions.pull(result.stdout) or nil
      done(pull, not pull and "GitHub did not answer for the PR" or nil)
    end)
  )
end

local function draw(view)
  if not vim.api.nvim_buf_is_valid(view.buf) then
    return
  end
  local names = vim.tbl_map(function(step)
    return step.name
  end, view.steps)
  view.known.loading = view.waiting > 0
  view.page = actions.page(view.row, names, view.known, os.time())
  vim.bo[view.buf].modifiable = true
  vim.api.nvim_buf_set_lines(view.buf, 0, -1, false, view.page.lines)
  vim.bo[view.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(view.buf, ns, 0, -1)
  for _, line in ipairs(view.page.heads) do
    vim.api.nvim_buf_set_extmark(view.buf, ns, line - 1, 0, { line_hl_group = "YggHudKey" })
  end
end

local function load(view)
  local url = pull_url(view.row)
  local reads = {}
  if view.row.key then
    table.insert(reads, { "ticket", read_ticket, view.row.key })
  end
  if url then
    table.insert(reads, { "pull", read_pull, url })
  end
  view.waiting = #reads
  for _, read in ipairs(reads) do
    read[2](read[3], function(value, problem)
      view.waiting = view.waiting - 1
      view.known[read[1]] = value
      table.insert(view.known.problems, problem)
      draw(view)
    end)
  end
end

-- the terminal paints the HUD's portrait over every window, so it steps aside for the brief
local function clear_the_room(win)
  local hud = require("yggdrasil.hud")
  hud.hide_portrait(true)
  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(win),
    once = true,
    callback = vim.schedule_wrap(function()
      hud.hide_portrait(false)
    end),
  })
end

--- Opens a row's brief.
---@param row QueueRow
---@param steps { name: string, run: fun() }[] what can be done about it, the next step first
---@return integer win
function M.open(row, steps)
  local view = { row = row, steps = steps, waiting = 0, known = { problems = {} } }
  local function take(index, close)
    if steps[index] then
      close()
      steps[index].run()
    end
  end
  local function pick(line, close)
    take(view.page.steps[line] or 1, close)
  end
  local keys = { ["<CR>"] = pick }
  keys["<2-LeftMouse>"] = function(line, close)
    -- a stray double click on the text starts nothing
    if view.page.steps[line] then
      pick(line, close)
    end
  end
  for index = 2, math.min(9, #steps) do
    keys[tostring(index)] = function(_, close)
      take(index, close)
    end
  end
  local win, buf = require("yggdrasil.ui.panel").open({
    title = row.label,
    lines = { "" },
    width = actions.WIDTH,
    height = math.floor(vim.o.lines * 0.8),
    footer = "Enter " .. steps[1].name:gsub(",.*", ""):lower() .. " · j k scroll · q back",
    keys = keys,
  })
  view.buf = buf
  clear_the_room(win)
  load(view)
  draw(view)
  return win
end

return M
