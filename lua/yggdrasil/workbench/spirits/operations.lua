-- Live state belongs to Spirit Summons. This view only discovers worktrees on open or r.
local api = vim.api
local git = require("yggdrasil.workbench.spirits.git")
local panel = require("yggdrasil.ui.panel")
local fit = require("yggdrasil.ui.text").fit
local M = {}
local ns = api.nvim_create_namespace("yggdrasil_spirit_ops")
local views = {}
local modes = { "all", "attention", "running", "review" }
local stages = {
  ["draft ready"] = { "◆···", "draft", "Comment" },
  ["draft pasted"] = { "◆···", "pasted", "Special" },
  running = { "◆◆··", "running", "DiagnosticInfo" },
  waiting_confirmation = { "◆◆··", "confirm", "DiagnosticWarn" },
  blocked = { "◆◆··", "blocked", "DiagnosticWarn" },
  failed = { "◆◆··", "failed", "DiagnosticError" },
  cancelled = { "◆◆··", "cancelled", "Comment" },
  completed = { "◆◆◆·", "review", "DiagnosticOk" },
  viewed = { "◆◆◆◆", "viewed", "Comment" },
}
function M.phase(s)
  if s.status == "completed" and s.run and s.reviewed == s.run then
    return "viewed"
  end
  return s.status or (s.buf and "CLI open" or "ready")
end
function M.attention(s)
  local status = M.phase(s)
  return status == "blocked" or status == "failed" or status == "waiting_confirmation"
end
function M.summary(live)
  local counts = { active = 0, ready = 0, attention = 0, running = 0 }
  for _, s in pairs(live) do
    if s.buf then
      counts.active = counts.active + 1
    end
    if M.phase(s) == "completed" then
      counts.ready = counts.ready + 1
    end
    if M.attention(s) then
      counts.attention = counts.attention + 1
    end
    if s.status == "running" then
      counts.running = counts.running + 1
    end
  end
  return counts
end

function M.tasks(live, mode)
  local tasks = {}
  for _, s in pairs(live) do
    local phase = M.phase(s)
    if
      mode == "all"
      or (mode == "attention" and M.attention(s))
      or (mode == "running" and phase == "running")
      or (mode == "review" and phase == "completed")
    then
      table.insert(tasks, s)
    end
  end
  table.sort(tasks, function(a, b)
    if a.item.root ~= b.item.root then
      return a.item.root < b.item.root
    end
    return a.item.path < b.item.path
  end)
  return tasks
end

local function column(text, width)
  local value = fit(vim.fn.strtrans(text), width)
  return value .. string.rep(" ", math.max(0, width - vim.fn.strdisplaywidth(value)))
end
function M.result(s)
  local r = s.result or {}
  local values = {}
  for _, v in ipairs({
    s.ticket or r.ticket or "",
    r.pr and "#" .. r.pr or "",
    r.verdict or "",
    r.priority or "",
  }) do
    if v ~= "" then
      table.insert(values, v)
    end
  end
  return table.concat(values, " · ")
end

local function draw(v)
  if not api.nvim_win_is_valid(v.win) or api.nvim_win_get_buf(v.win) ~= v.buf then
    return
  end
  local row = api.nvim_win_get_cursor(v.win)[1]
  local prior = v.rows[row]
  local mode = modes[v.filter]
  local tasks = M.tasks(v.live, mode)
  local counts = M.summary(v.live)
  local lines, marks = {}, {}
  v.rows = {}
  local width = api.nvim_win_get_width(v.win)
  local narrow = width < 94
  local function add(text, hl)
    lines[#lines + 1] = text
    marks[#lines] = hl
  end
  add(
    ("  %d attention   %d running   %d review   %d open terminals"):format(
      counts.attention,
      counts.running,
      counts.ready,
      counts.active
    ),
    "Title"
  )
  local pinned = v.pin and v.live[v.pin]
  local pin = pinned and ("A · " .. pinned.item.provider .. " " .. pinned.item.id:sub(1, 6))
    or "Space pin A"
  add(
    "  " .. pin .. "   c compare    f filter    r refresh    ? help" .. (v.notice or ""),
    "Comment"
  )
  local root, first, keep
  for _, s in ipairs(tasks) do
    local item = s.item
    if root ~= item.root then
      root = item.root
      add("  " .. vim.fn.strtrans(vim.fn.fnamemodify(root, ":~")), "Directory")
    end
    local phase = M.phase(s)
    local look = stages[phase] or { "····", phase, "Normal" }
    local prefix = v.pin == item.path and " A " or s.buf and " ● " or "   "
    local text = prefix
      .. look[1]
      .. "  "
      .. column(look[2], 11)
      .. "  "
      .. column(item.provider, 6)
      .. "  "
      .. column(item.skill, narrow and 16 or 23)
      .. "  "
      .. item.id:sub(1, 6)
    local summary = M.result(s)
    if summary ~= "" then
      text = text .. "  " .. vim.fn.strtrans(summary)
    end
    add(text, look[3])
    v.rows[#lines] = s
    first = first or #lines
    if prior and prior.item.path == item.path then
      keep = #lines
    end
  end
  if not first then
    add(
      mode == "all" and "  No worktrees found. Press n for the current repository."
        or "  No matching tasks. Press f to change filters.",
      "Comment"
    )
  end
  vim.bo[v.buf].modifiable = true
  api.nvim_buf_set_lines(v.buf, 0, -1, false, lines)
  vim.bo[v.buf].modifiable = false
  api.nvim_buf_clear_namespace(v.buf, ns, 0, -1)
  for i, hl in ipairs(marks) do
    api.nvim_buf_set_extmark(v.buf, ns, i - 1, 0, { end_col = #lines[i], hl_group = hl })
  end
  api.nvim_win_set_config(
    v.win,
    { title = " " .. require("yggdrasil.skin").title("Spirit Operations · " .. mode) .. " " }
  )
  api.nvim_win_set_cursor(v.win, { keep or first or 1, 0 })
end

function M.refresh()
  for _, v in pairs(views) do
    draw(v)
  end
end

local function discover(v)
  v.serial = v.serial + 1
  local serial = v.serial
  local function current()
    return views[v.buf] == v and v.serial == serial
  end
  v.notice = "   scanning…"
  draw(v)
  git.discover(function(items, failed)
    if not current() then
      return
    end
    v.notice = failed > 0 and ("   %d unavailable"):format(failed) or ""
    for _, item in ipairs(items) do
      local known = v.live[item.path]
      if not known then
        v.live[item.path] = { item = item }
      else
        known.item.project = item.project
        if vim.startswith(known.item.root .. "/", git.directory .. "/") then
          known.item.root = item.root
        end
      end
    end
    for path, s in pairs(v.live) do
      if not s.buf and not vim.uv.fs_stat(path .. "/.git") then
        v.live[path] = nil
      end
    end
    M.refresh()
  end, current)
end

local function help()
  panel.open({
    title = "Spirit Operations",
    width = 86,
    lines = {
      "  ●     Open terminal       A     Pinned for comparison",
      "  ◆···  Draft ready or pasted into a CLI",
      "  ◆◆··  Agent reported progress, a pause or a problem",
      "  ◆◆◆·  Agent reported completion. Review the changes.",
      "  ◆◆◆◆  Diff viewed. Integration remains a separate action.",
      "",
      "  Enter   Open the selected worktree in its repository panel",
      "  n       Open Spirit Summons for the current project",
      "  d       Review changes from the pinned base commit",
      "  Space   Pin or unpin the first result",
      "  c       Compare the pinned result with the current row",
      "  f       Cycle all / attention / running / review",
      "  r       Rediscover worktrees on disk",
    },
  })
end

function M.open(live, actions)
  local v = { live = live, filter = 1, rows = {}, serial = 0 }
  local function selected(fn)
    return function(row)
      local s = v.rows[row]
      if s then
        fn(s)
      end
    end
  end
  v.win, v.buf = panel.open({
    title = "Spirit Operations",
    width = 119,
    height = 20,
    lines = { "" },
    footer = "Enter project   d diff   Space pin   c compare   n current   q close",
    keys = {
      ["<CR>"] = selected(function(s)
        actions.focus(s.item)
      end),
      n = actions.current,
      d = selected(function(s)
        actions.review(s.item)
      end),
      ["<Space>"] = selected(function(s)
        if v.pin == s.item.path then
          v.pin = nil
        else
          v.pin = s.item.path
        end
        draw(v)
      end),
      c = selected(function(s)
        local a = v.pin and v.live[v.pin]
        if not a then
          return vim.notify(
            "Pin a first result with Space",
            vim.log.levels.INFO,
            { title = "Spirits" }
          )
        end
        require("yggdrasil.workbench.spirits.compare").open(a, s, actions.review)
      end),
      f = function()
        v.filter = v.filter % #modes + 1
        draw(v)
      end,
      r = function()
        discover(v)
      end,
      ["?"] = help,
    },
  })
  views[v.buf] = v
  local resize = api.nvim_create_autocmd("VimResized", {
    callback = function()
      draw(v)
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    buffer = v.buf,
    once = true,
    callback = function()
      views[v.buf] = nil
      pcall(api.nvim_del_autocmd, resize)
    end,
  })
  discover(v)
  return v
end
return M
