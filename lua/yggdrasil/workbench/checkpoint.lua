-- Data only. Restore in a new tab without sourcing a session or replaying a command.
local M = {}
local api = vim.api
local function inside(root, file)
  local real = vim.uv.fs_realpath(file)
  return real and vim.startswith(vim.fs.normalize(real), root .. "/")
end

function M.capture(root)
  root = vim.fs.normalize(assert(vim.uv.fs_realpath(root)))
  local focus = api.nvim_get_current_win()
  local function visit(node)
    local kind, children = node[1], node[2]
    if kind == "leaf" then
      local buf = api.nvim_win_get_buf(children)
      local file = api.nvim_buf_get_name(buf)
      local pos = api.nvim_win_get_cursor(children)
      if vim.bo[buf].buftype == "terminal" then
        local cwd = vim.fn.getcwd(vim.fn.win_id2win(children))
        if vim.fs.normalize(cwd) == root or inside(root, cwd) then
          return { kind = "shell", cwd = cwd, focus = focus == children }
        end
      elseif
        vim.bo[buf].buftype == ""
        and vim.fn.filereadable(file) == 1
        and inside(root, file)
      then
        return { kind = "file", path = file, row = pos[1], col = pos[2], focus = focus == children }
      end
      return
    end
    local saved = {}
    for _, child in ipairs(children) do
      local entry = visit(child)
      if entry then
        table.insert(saved, entry)
      end
    end
    if #saved == 1 then
      return saved[1]
    end
    if #saved > 1 then
      return { kind = kind, children = saved }
    end
  end
  return visit(vim.fn.winlayout())
end

function M.restore(root, layout, shells)
  root = vim.fs.normalize(assert(vim.uv.fs_realpath(root)))
  local focus
  local function prepare(node)
    if node.kind == "file" then
      if vim.fn.filereadable(node.path) == 1 and inside(root, node.path) then
        return node
      end
    elseif node.kind == "shell" then
      if
        shells
        and vim.fn.isdirectory(node.cwd) == 1
        and (node.cwd == root or inside(root, node.cwd))
      then
        return node
      end
    elseif node.kind == "row" or node.kind == "col" then
      local keep = {}
      for _, child in ipairs(node.children) do
        local entry = prepare(child)
        if entry then
          table.insert(keep, entry)
        end
      end
      if #keep > 0 then
        return { kind = node.kind, children = keep }
      end
    end
  end
  local tree = prepare(layout)
  if not tree then
    return vim.notify(
      "No restorable windows in this checkout",
      vim.log.levels.INFO,
      { title = "Checkpoint" }
    )
  end
  local function build(node, win)
    api.nvim_set_current_win(win)
    if node.focus then
      focus = win
    end
    if node.kind == "file" then
      local buf = vim.fn.bufadd(node.path)
      vim.fn.bufload(buf)
      vim.bo[buf].buflisted = true
      api.nvim_win_set_buf(win, buf)
      api.nvim_win_set_cursor(win, { math.min(node.row, api.nvim_buf_line_count(buf)), node.col })
    elseif node.kind == "shell" then
      api.nvim_win_set_buf(win, api.nvim_create_buf(true, false))
      vim.fn.jobstart({ vim.o.shell }, { term = true, cwd = node.cwd })
    else
      local wins = { win }
      for i = 2, #node.children do
        vim.cmd(node.kind == "row" and "rightbelow vsplit" or "rightbelow split")
        wins[i] = api.nvim_get_current_win()
      end
      for i, child in ipairs(node.children) do
        build(child, wins[i])
      end
    end
  end
  vim.cmd.tabnew()
  vim.cmd.tcd(vim.fn.fnameescape(root))
  local win = api.nvim_get_current_win()
  build(tree, win)
  api.nvim_set_current_win(focus or win)
end
return M
