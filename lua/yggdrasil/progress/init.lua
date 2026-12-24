-- Progress for anything that takes a while: one notification that stays on screen with a moving
-- bar and the elapsed time until the work ends, so a long wait is never silent or cut short.
local actions = require("yggdrasil.progress.actions")

local M = {}

---@class YggProgress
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

---Starts a progress notification that redraws itself until done or fail is called.
---@param opts { id: string, title: string, message: string, fraction?: number }
---@return YggProgress
function M.start(opts)
  local task = {
    id = opts.id,
    title = opts.title,
    message = opts.message,
    fraction = opts.fraction,
    started = vim.uv.now(),
    bar = style(),
  }

  local function draw()
    local width = actions.text_width(vim.o.columns)
    local text =
      actions.text(task.message, task.fraction, vim.uv.now() - task.started, task.bar, width)
    vim.notify(text, vim.log.levels.INFO, { id = task.id, title = task.title, timeout = false })
  end

  local function finish(message, level, keep)
    stop(task.timer)
    task.timer = nil
    running[task.id] = nil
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
    self.message = message or self.message
    self.fraction = fraction or self.fraction
    if self.timer then
      draw()
      show_native_bar()
    end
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

function M.count()
  return vim.tbl_count(running)
end
return M
