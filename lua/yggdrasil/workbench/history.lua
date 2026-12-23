-- Keep large Git patches out of the picker's synchronous diff renderer.
local M = {}
local MAX_BYTES, MAX_LINES = 192 * 1024, 1600

--- Bound both long lines and the number of rows before any highlighting.
---@return table
function M.collector()
  local chunks, bytes, lines = {}, 0, 0
  return {
    append = function(chunk)
      bytes = bytes + #chunk
      local _, count = chunk:gsub("\n", "")
      lines = lines + count
      if bytes > MAX_BYTES or lines >= MAX_LINES then
        return false
      end
      table.insert(chunks, chunk)
      return true
    end,
    text = function()
      return table.concat(chunks)
    end,
  }
end

local function stop(job)
  if job and not job:is_closing() then
    pcall(job.kill, job, 15)
  end
end

local function read(root, commit, summary, done)
  local args = { "git", "--no-pager", "show", "--no-color", "--no-ext-diff", "--no-textconv" }
  if summary then
    vim.list_extend(args, { "--format=%h %s", "--stat=42,26,14" })
  end
  vim.list_extend(args, { commit, "--" })
  local output = M.collector()
  local overflow, job = false, nil
  job = vim.system(
    args,
    {
      cwd = root,
      timeout = 8000,
      stderr = false,
      stdout = function(err, data)
        if err or not data or overflow then
          return
        end
        if not output.append(data) then
          overflow = true
          stop(job)
        end
      end,
    },
    vim.schedule_wrap(function(result)
      done(output.text(), overflow, result.code)
    end)
  )
  return job
end

local function valid(ctx)
  return not ctx.picker.closed and ctx.preview.item == ctx.item and ctx.preview.win:valid()
end

local function display(ctx, text, summary)
  local lines = vim.split(text:gsub("%z", " "), "\n", { plain = true })
  if summary then
    table.insert(lines, 1, "Large patch · Alt-D opens the full diff")
  end
  ctx.preview:reset()
  ctx.preview:set_lines(lines)
  require("yggdrasil.chrome.surface").focus(ctx.win)
  if not summary then
    ctx.preview:highlight({ ft = "git" })
  end
end

local function full(picker, item)
  if not item or not item.commit then
    return
  end
  if vim.fn.executable("less") == 0 then
    return vim.notify("Install less to page the full patch", vim.log.levels.WARN)
  end
  local root = picker:cwd()
  local commit = item.commit
  picker:close()
  vim.schedule(function()
    vim.cmd.tabnew()
    local buf = vim.api.nvim_get_current_buf()
    vim.bo.bufhidden = "wipe"
    vim.fn.jobstart(
      { "git", "--paginate", "show", "--no-ext-diff", "--no-textconv", commit, "--" },
      {
        cwd = root,
        term = true,
        env = { GIT_PAGER = "less -R", LESS = "" },
        on_exit = vim.schedule_wrap(function(_, code)
          -- Quitting less early can close the pipe while Git is still writing.
          if
            (code == 0 or code == 141)
            and vim.api.nvim_buf_is_valid(buf)
            and vim.bo[buf].buftype == "terminal"
          then
            vim.api.nvim_buf_delete(buf, { force = true })
          end
        end),
      }
    )
    vim.cmd.startinsert()
  end)
end

--- Each picker owns one preview request. A stale completion cannot replace a newer selection.
---@param root string
---@return table
function M.options(root)
  local active, job
  local function cancel()
    active = nil
    stop(job)
    job = nil
  end
  local function preview(ctx)
    cancel()
    active = ctx
    local function fetch(summary)
      job = read(root, ctx.item.commit, summary, function(text, overflow, code)
        if active ~= ctx or not valid(ctx) then
          return
        end
        job = nil
        if overflow and not summary then
          return fetch(true)
        end
        if overflow or code ~= 0 then
          return ctx.preview:notify("Preview unavailable · Alt-D opens the full diff", "warn")
        end
        display(ctx, text, summary)
      end)
    end
    local token = ctx
    vim.defer_fn(function()
      if active == token and job and valid(ctx) then
        ctx.preview:reset()
        ctx.preview:set_lines({ "Reading " .. ctx.item.commit .. "…" })
      end
    end, 100)
    fetch(false)
  end
  return {
    cwd = root,
    title = "History · " .. vim.fs.basename(root),
    preview = preview,
    on_close = cancel,
    actions = { full_patch = full },
    win = {
      input = { keys = { ["<M-d>"] = { "full_patch", mode = { "n", "i" } } } },
      list = { keys = { ["<M-d>"] = "full_patch" } },
    },
  }
end

return M
