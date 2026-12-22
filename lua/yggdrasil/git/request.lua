-- Run a sequence of Git commands without blocking the editor. Each yield supplies argv and options.
return function(operation, arg, done)
  local co = coroutine.create(operation)
  local function advance(value)
    local ok, result, extra = coroutine.resume(co, value)
    if not ok then
      vim.notify(tostring(result), vim.log.levels.ERROR, { title = "Git" })
      return done(nil)
    end
    if coroutine.status(co) == "dead" then
      return done(result, extra)
    end
    local started = pcall(vim.system, result, extra, vim.schedule_wrap(advance))
    if not started then
      advance({ code = -1 })
    end
  end
  advance(arg)
end
