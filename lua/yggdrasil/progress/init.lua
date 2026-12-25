-- Progress for anything that takes a while: one notification that stays on screen with a moving
-- bar and the elapsed time until the work ends, so a long wait is never silent or cut short.
local actions = require("yggdrasil.progress.actions")

local M = {}
local history = require("yggdrasil.progress.history")
local stream = require("yggdrasil.progress.actions.stream")

---@class YggProgress
---@field stream table
---@field cancel? fun()
---@field update fun(self: YggProgress, message?: string, fraction?: number)
---@field done fun(self: YggProgress, message?: string, opts?: { keep?: boolean })
---@field fail fun(self: YggProgress, message: string, opts?: { keep?: boolean })

local function style()
  local ok, franchise = pcall(require, "yggdrasil.franchise")
  return actions.style(ok and franchise.current().skin or nil)
end

-- the waits running now, so the terminal's one bar can speak for all of them
local running = {}
local clear_timer

local function terminal()
  local ok, module = pcall(require, "yggdrasil.terminal")
  return ok and module or nil
end

local function show_native_bar()
  local term = terminal()
  if term then
    term.progress(actions.native_bar(running))
  end
end

-- the bar holds the end for a moment so the eye catches it, unless another wait started meanwhile
local function linger_native_bar(state, ms)
  local term = terminal()
  if not term or next(running) then
    return show_native_bar()
  end
  term.progress(state, 1)
  if clear_timer then
    clear_timer:stop()
  end
  clear_timer = vim.defer_fn(function()
    clear_timer = nil
    if not next(running) then
      term.progress("clear")
    end
  end, ms)
end

local function tell_desktop(task, text, elapsed)
  local term = terminal()
  if term and actions.worth_desktop(elapsed, term.focused()) then
    term.notify_desktop(task.title, text)
  end
end

local function stop(timer)
  if timer and not timer:is_closing() then
    timer:stop()
    timer:close()
  end
end

local function note(task, message)
  local elapsed = actions.elapsed(vim.uv.now() - task.started)
  table.insert(task.events, elapsed .. "  " .. message:sub(1, 512))
  if #task.events > 60 then
    table.remove(task.events, 1)
  end
end

local function display(task, now)
  local s = task.stream
  local lines = { task.message }
  if s.tool then
    table.insert(lines, s.tool .. " · " .. actions.elapsed(now - s.since))
  end
  if s.line then
    table.insert(lines, vim.fn.strcharpart(s.line, 0, 140))
  end
  if s.passed then
    local total = s.total and (" · " .. s.total .. " total") or ""
    table.insert(lines, ("%d passed · %d failed"):format(s.passed, s.failed) .. total)
  end
  if now - s.last >= 15000 then
    table.insert(lines, "No update for " .. actions.elapsed(now - s.last) .. " · :YggProgress")
  end
  return actions.text(
    table.concat(lines, "\n"),
    s.fraction or task.fraction,
    now - task.started,
    task.bar,
    actions.text_width(vim.o.columns)
  )
end

---Starts a progress notification that redraws itself until done or fail is called.
---@param opts { id: string, title: string, message: string, root?: string, fraction?: number }
---@return YggProgress
function M.start(opts)
  local task = {
    id = opts.id,
    title = opts.title,
    message = opts.message,
    fraction = opts.fraction,
    started = vim.uv.now(),
    bar = style(),
    stream = stream.new(),
    events = {},
    root = opts.root or vim.fn.getcwd(),
  }

  note(task, task.message)
  local function draw()
    if task.reported ~= task.stream.fraction then
      task.reported = task.stream.fraction
      show_native_bar()
    end
    if task.hidden then
      return
    end
    local text = display(task, vim.uv.now())
    vim.notify(text, vim.log.levels.INFO, { id = task.id, title = task.title, timeout = false })
  end

  local function finish(message, level, keep)
    stop(task.timer)
    task.timer = nil
    running[task.id] = nil
    note(task, message)
    history.finish(task, message:sub(1, 512))
    local elapsed = vim.uv.now() - task.started
    local took = actions.elapsed(elapsed)
    local text = actions.wrap(("%s (%s)"):format(message, took), actions.text_width(vim.o.columns))
    -- the final word replaces the bar under the same id and fades with the notifier's timeout,
    -- or stays until dismissed when it carries something to click, like a PR's url
    local shown = { id = task.id, title = task.title }
    if keep then
      shown.timeout = false
    end
    vim.notify(text, level, shown)
    local failed = level == vim.log.levels.ERROR
    linger_native_bar(
      failed and "error" or "value",
      failed and actions.LINGER_FAIL_MS or actions.LINGER_DONE_MS
    )
    tell_desktop(task, ("%s (%s)"):format(message, took), elapsed)
  end

  function task:update(message, fraction)
    if not self.timer then
      return
    end
    if message then
      note(self, message)
      stream.stage(self.stream, nil, vim.uv.now())
      self.stream.line, self.stream.fraction = nil, nil
    end
    self.stream.last = vim.uv.now()
    self.message = message or self.message
    self.fraction = fraction or self.fraction
    draw()
    show_native_bar()
  end

  function task:done(message, done_opts)
    if self.timer then
      finish(message or self.message, vim.log.levels.INFO, done_opts and done_opts.keep)
    end
  end

  function task:fail(message, fail_opts)
    if self.timer then
      finish(message, vim.log.levels.ERROR, fail_opts and fail_opts.keep)
    end
  end

  local previous = running[task.id]
  if previous then
    stop(previous.timer)
    previous.timer = nil
    history.finish(previous, "Superseded")
  end
  running[task.id] = task
  show_native_bar()
  task.timer = assert(vim.uv.new_timer())
  task.timer:start(
    0,
    actions.FRAME_MS,
    vim.schedule_wrap(function()
      if task.timer then
        draw()
      end
    end)
  )
  return task
end

---Inspect active and recently finished operations.
function M.open()
  history.open(running)
end

function M.count()
  return vim.tbl_count(running)
end
return M
