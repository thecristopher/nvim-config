-- A write saves a local draft, including when :wall writes every modified buffer.
-- Only the buffer-local submit key may run a commit or publish a PR.
local M = {}
local api = vim.api
local active = {}
local paths = {}

local function dimensions(kind)
  local width = math.max(1, math.min(vim.o.columns - 2, 104, math.floor(vim.o.columns * 0.84)))
  local height = math.max(
    1,
    math.min(vim.o.lines - 4, kind == "commit" and 18 or 36, math.floor(vim.o.lines * 0.7))
  )
  return {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
  }
end

function M.finish(buf)
  if not api.nvim_buf_is_valid(buf) then
    return
  end
  if not paths[buf] then
    return
  end
  vim.fn.delete(paths[buf])
  -- Never close the user's current split if they left the draft during the operation.
  api.nvim_buf_delete(buf, { force = true })
end

local function bind_rewrite(buf, opts)
  local busy = false
  local history = {}
  local function replace(lines)
    table.insert(history, 1, api.nvim_buf_get_lines(buf, 0, -1, false))
    history[11] = nil
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  end
  vim.keymap.set("n", "<C-h>", function()
    if busy or not vim.bo[buf].modifiable then
      return
    end
    if #history == 0 then
      return vim.notify("No earlier drafts", vim.log.levels.INFO, { title = "Drafts" })
    end
    local tick = api.nvim_buf_get_changedtick(buf)
    vim.ui.select(history, {
      prompt = "Restore earlier draft",
      format_item = function(lines)
        return vim.fn.strcharpart(table.concat(lines, " "), 0, 160)
      end,
    }, function(lines)
      if
        lines
        and not busy
        and api.nvim_buf_is_valid(buf)
        and vim.bo[buf].modifiable
        and api.nvim_buf_get_changedtick(buf) == tick
      then
        replace(lines)
      end
    end)
  end, { buffer = buf, desc = "Restore draft" })
  vim.keymap.set("n", "<C-r>", function()
    if busy or not vim.bo[buf].modifiable then
      return
    end
    vim.ui.input({ prompt = "Rewrite instructions: " }, function(instructions)
      if
        not instructions
        or not api.nvim_buf_is_valid(buf)
        or not vim.bo[buf].modifiable
        or busy
      then
        return
      end
      busy = true
      local tick = api.nvim_buf_get_changedtick(buf)
      local text = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
      opts.rewrite(text, instructions, function(lines)
        busy = false
        if not lines or not api.nvim_buf_is_valid(buf) then
          return
        end
        if api.nvim_buf_get_changedtick(buf) ~= tick or not vim.bo[buf].modifiable then
          return vim.notify(
            "Draft changed. Kept your edits.",
            vim.log.levels.WARN,
            { title = "Drafts" }
          )
        end
        replace(lines)
      end)
    end)
  end, { buffer = buf, desc = "Rewrite draft" })
end

function M.open(opts)
  local skin = require("yggdrasil.skin")
  local folder = vim.fn.stdpath("state") .. "/yggdrasil/drafts"
  vim.fn.mkdir(vim.fs.dirname(folder), "p")
  if not vim.uv.fs_stat(folder) then
    assert(vim.uv.fs_mkdir(folder, 448))
  end
  local path = folder .. "/" .. opts.kind .. "-" .. vim.fn.sha256(opts.key) .. ".md"
  if active[path] then
    local win = vim.fn.bufwinid(active[path])
    if win ~= -1 then
      api.nvim_set_current_win(win)
    end
    return
  end
  local lines = opts.lines
  if vim.fn.filereadable(path) == 1 then
    local choice =
      vim.fn.confirm("Saved draft for " .. opts.label, "&Recover\n&Use new\n&Cancel", 1)
    if choice == 1 then
      lines = vim.fn.readfile(path)
    elseif choice ~= 2 then
      return
    end
  end
  local buf = api.nvim_create_buf(false, true)
  local bo = vim.bo[buf]
  bo.buftype = "acwrite"
  bo.bufhidden = "wipe"
  api.nvim_buf_set_name(buf, path)
  bo.filetype = opts.filetype
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  bo.modified = false
  local function save()
    local ok =
      require("yggdrasil.utils").write_state(path, api.nvim_buf_get_lines(buf, 0, -1, false))
    if not ok then
      error("Could not save draft at " .. path)
    end
    bo.modified = false
  end
  api.nvim_create_autocmd("BufWriteCmd", { buffer = buf, callback = save })
  local function footer()
    local subject = api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    local size = vim.fn.strchars(subject)
    return (" ^S submit · ^D diff · ^R rewrite · ^H history · :w save · %d%s "):format(
      size,
      opts.kind == "commit" and "/72" or " chars"
    )
  end
  local config = dimensions(opts.kind)
  config.border = skin.border()
  config.title = " "
    .. skin.title(opts.title)
    .. (opts.provider and " · " .. opts.provider or "")
    .. " · "
    .. opts.label
    .. " "
  config.title_pos = "center"
  config.footer = footer()
  config.footer_pos = "center"
  local win = api.nvim_open_win(buf, true, config)
  if require("yggdrasil.cinema").enabled() then
    require("yggdrasil.cinema.route").stop()
    require("yggdrasil.chrome.surface").focus(win)
  end
  paths[buf] = path
  active[path] = buf
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    buffer = buf,
    callback = function()
      if api.nvim_win_is_valid(win) then
        api.nvim_win_set_config(win, { footer = footer() })
      end
    end,
  })
  if opts.rewrite then
    bind_rewrite(buf, opts)
  end
  local resize = api.nvim_create_autocmd("VimResized", {
    callback = function()
      if api.nvim_win_is_valid(win) then
        api.nvim_win_set_config(win, dimensions(opts.kind))
      end
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      api.nvim_del_autocmd(resize)
      active[path] = nil
      paths[buf] = nil
      opts.cleanup(buf)
    end,
  })
  vim.keymap.set({ "n", "i" }, "<C-s>", function()
    if not bo.modifiable then
      return
    end
    save()
    opts.submit(buf)
  end, { buffer = buf, desc = "Submit " .. opts.kind })
  vim.keymap.set("n", "<C-d>", function()
    local _, preview = require("yggdrasil.ui.panel").open({
      title = opts.label,
      width = 104,
      lines = vim.split(opts.diff, "\n", { plain = true }),
    })
    vim.bo[preview].filetype = "diff"
  end, { buffer = buf, desc = "Inspect changes" })
  return buf
end
return M
