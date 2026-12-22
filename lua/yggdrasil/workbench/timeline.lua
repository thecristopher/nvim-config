-- Pin HEAD before looking up a range. Local edits outside the range shift its line numbers.
local api = vim.api
local M = {}
local functions = {
  function_definition = true,
  function_declaration = true,
  method_definition = true,
  method_declaration = true,
  function_item = true,
  arrow_function = true,
  function_expression = true,
  lambda = true,
  closure_expression = true,
  local_function = true,
  generator_function = true,
  generator_function_declaration = true,
  ["function"] = true,
  method = true,
  singleton_method = true,
  anonymous_function = true,
  func_literal = true,
}
local function enclosing()
  local parser = vim.treesitter.get_parser(0)
  if not parser then
    return
  end
  parser:parse()
  local node = vim.treesitter.get_node()
  while node do
    if functions[node:type()] and node:named() then
      local first, _, last, col = node:range()
      return first + 1, math.max(first + 1, last + (col > 0 and 1 or 0))
    end
    node = node:parent()
  end
end

function M.range(old, current, first, last)
  if old == current then
    return first, last
  end
  local shift = 0
  -- Neovim 0.11 exposes this directly on vim.
  ---@diagnostic disable-next-line: deprecated
  local diff = vim.text and vim.text.diff or vim.diff
  local changes = diff(old, current, { result_type = "indices", algorithm = "histogram" })
  if type(changes) ~= "table" then
    return nil
  end
  for _, change in ipairs(changes) do
    local _, before, start, after = unpack(change)
    if after == 0 then
      if start < first then
        shift = shift + before
      elseif start < last then
        return nil
      end
    elseif start + after <= first then
      shift = shift + before - after
    elseif start <= last then
      return nil
    end
  end
  return first + shift, last + shift
end

function M.entries(output)
  local entries = {}
  for block in output:gmatch("[^%z]+") do
    local title, patch = block:match("^([^\n]+)\n(.*)$")
    if title then
      table.insert(
        entries,
        { title = title, patch = vim.split(patch, "\n", { plain = true, trimempty = true }) }
      )
    end
  end
  return entries
end

local function show(title, entries)
  if #entries == 0 then
    return vim.notify(
      "No committed changes found for this range",
      vim.log.levels.INFO,
      { title = "Timeline" }
    )
  end
  local labels = {}
  for i, entry in ipairs(entries) do
    labels[i] = entry.title
  end
  local function inspect(row)
    local _, buf = require("yggdrasil.ui.panel").open({
      title = labels[row],
      lines = entries[row].patch,
      width = 118,
      footer = "q back",
    })
    vim.bo[buf].syntax = "diff"
  end
  require("yggdrasil.ui.panel").open({
    title = title,
    lines = labels,
    width = 110,
    footer = "Enter patch   y copy revision   q close",
    keys = {
      ["<CR>"] = inspect,
      y = function(row)
        vim.fn.setreg('"', labels[row]:match("^%x+"))
      end,
    },
  })
end

function M.open(first, last)
  local buf, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
  local file = api.nvim_buf_get_name(buf)
  local root = vim.fs.root(buf, ".git")
  if not root or vim.bo[buf].buftype ~= "" or file == "" then
    return vim.notify("Open a Git file first", vim.log.levels.INFO, { title = "Timeline" })
  end
  if
    vim.bo[buf].filetype == "bigfile"
    or api.nvim_buf_get_offset(buf, api.nvim_buf_line_count(buf)) > 2 * 1024 * 1024
  then
    return vim.notify(
      "Time Travel skips buffers larger than 2 MiB and bigfile buffers",
      vim.log.levels.INFO,
      { title = "Timeline" }
    )
  end
  if not first then
    local ok, a, b = pcall(enclosing)
    if ok and a then
      first, last = a, b
    else
      first = api.nvim_win_get_cursor(win)[1]
      last = first
    end
  end
  local tick = api.nvim_buf_get_changedtick(buf)
  local path = file:sub(#root + 2)
  local function git(args, done)
    vim.system(
      vim.list_extend({ "git", "--no-pager", "--no-optional-locks" }, args),
      { cwd = root, text = true, timeout = 15000 },
      vim.schedule_wrap(function(res)
        if
          api.nvim_get_current_win() ~= win
          or api.nvim_get_current_buf() ~= buf
          or api.nvim_buf_get_changedtick(buf) ~= tick
          or api.nvim_buf_get_name(buf) ~= file
        then
          return
        end
        if res.code ~= 0 then
          return vim.notify(
            vim.trim(res.stderr or "") ~= "" and vim.trim(res.stderr) or "Git history unavailable",
            vim.log.levels.WARN,
            { title = "Timeline" }
          )
        end
        done(res.stdout or "")
      end)
    )
  end
  git({ "rev-parse", "--verify", "HEAD" }, function(out)
    local head = vim.trim(out)
    git({ "show", head .. ":" .. path }, function(old)
      if #old > 2 * 1024 * 1024 then
        return vim.notify(
          "The committed file exceeds 2 MiB",
          vim.log.levels.INFO,
          { title = "Timeline" }
        )
      end
      local current = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
      local a, b = M.range(old:gsub("\n?$", "\n", 1), current, first, last)
      if not a or not b then
        return vim.notify(
          "This range contains local edits. Select unchanged lines to trace their history.",
          vim.log.levels.INFO,
          { title = "Timeline" }
        )
      end
      local range = ("%d,%d:%s"):format(a, b, path)
      git({
        "log",
        "-n",
        "40",
        "--no-color",
        "--no-ext-diff",
        "--no-textconv",
        "--format=%x00%h  %as  %s",
        "-L",
        range,
        head,
      }, function(log)
        show(
          ("Time Travel · %s · %d–%d"):format(vim.fs.basename(path), first, last),
          M.entries(log)
        )
      end)
    end)
  end)
end
function M.selection()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  vim.cmd("normal! " .. vim.keycode("<Esc>"))
  M.open(math.min(a, b), math.max(a, b))
end
return M
