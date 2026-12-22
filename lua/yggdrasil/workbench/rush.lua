-- A live view of diagnostics already reported by the editor. Never run a second linter.
local api = vim.api
local enemies = require("yggdrasil.bestiary.actions")
local M = {}
local ns = api.nvim_create_namespace("yggdrasil_rush")

function M.collect(source, root, errors)
  local items = {}
  local buffers = root and api.nvim_list_bufs() or { source }
  for _, buf in ipairs(buffers) do
    if
      api.nvim_buf_is_loaded(buf)
      and (not root or vim.bo[buf].buftype == "" and vim.bo[buf].buflisted)
    then
      local list = vim.diagnostic.get(buf)
      if #list > 0 and (not root or vim.fs.root(buf, ".git") == root) then
        local name = api.nvim_buf_get_name(buf)
        for _, d in ipairs(list) do
          if
            (not root or d.severity <= vim.diagnostic.severity.WARN)
            and (not errors or d.severity == vim.diagnostic.severity.ERROR)
          then
            items[#items + 1] = { buf = buf, path = name, d = d }
          end
        end
      end
    end
  end
  table.sort(items, function(a, b)
    if a.d.severity ~= b.d.severity then
      return a.d.severity < b.d.severity
    end
    if a.path ~= b.path then
      return a.path < b.path
    end
    if a.d.lnum ~= b.d.lnum then
      return a.d.lnum < b.d.lnum
    end
    if a.d.col ~= b.d.col then
      return a.d.col < b.d.col
    end
    return a.d.message < b.d.message
  end)
  return items
end

local function same(a, b)
  return a
    and b
    and a.buf == b.buf
    and a.path == b.path
    and a.d.lnum == b.d.lnum
    and a.d.col == b.d.col
    and a.d.message == b.d.message
    and a.d.namespace == b.d.namespace
    and a.d.severity == b.d.severity
    and a.d.code == b.d.code
end

function M.open(project)
  local source = api.nvim_get_current_buf()
  local root = project and vim.fs.root(source, ".git") or nil
  if project and not root then
    return vim.notify(
      "Open a file in a Git project first",
      vim.log.levels.INFO,
      { title = "Diagnostics" }
    )
  end
  local errors = false
  local items = M.collect(source, root, errors)
  if #items == 0 then
    return vim.notify(
      project and "No errors or warnings in loaded project files" or "No diagnostics in this buffer",
      vim.log.levels.INFO,
      { title = "Diagnostics" }
    )
  end
  local cast = require("yggdrasil.franchise").current().bestiary.enemies
  local win, buf
  local function valid()
    return api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win) == buf
  end
  local function refresh(initial)
    if not valid() then
      return
    end
    local current = api.nvim_win_get_cursor(win)[1]
    local selected = items[current]
    if initial ~= true then
      items = M.collect(source, root, errors)
    end
    local lines = {}
    local count = 0
    for i, item in ipairs(items) do
      if same(selected, item) then
        current = i
      end
      local d = item.d
      local key = enemies.key(d) or "unknown"
      local place = root and item.path:sub(#root + 2) .. ":" or ""
      local enemy = root and enemies.enemy(key, cast) .. "  " or ""
      if d.severity == 1 then
        count = count + 1
      end
      lines[i] = ("%-5s  %s%s%d:%d  %s  %s")
        :format(
          vim.diagnostic.severity[d.severity],
          enemy,
          place,
          d.lnum + 1,
          d.col + 1,
          key,
          d.message
        )
        :gsub("[\r\n]", " ")
    end
    if #lines == 0 then
      lines[1] = errors and "No errors. Press e to show other diagnostics."
        or "No diagnostics remaining in view."
    end
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, item in ipairs(items) do
      api.nvim_buf_set_extmark(buf, ns, i - 1, 0, {
        end_col = 5,
        hl_group = ({ "DiagnosticError", "DiagnosticWarn", "DiagnosticInfo", "DiagnosticHint" })[item.d.severity],
      })
    end
    local name = root and "Boss Rush · " .. vim.fs.basename(root)
      or "Diagnostics · " .. vim.fs.basename(api.nvim_buf_get_name(source))
    local title = ("%s · %d errors · %d total"):format(name, count, #items)
    api.nvim_win_set_config(win, { title = " " .. require("yggdrasil.skin").title(title) .. " " })
    api.nvim_win_set_cursor(win, { math.min(current, #lines), 0 })
  end
  local function act(action)
    return function(row, close)
      local item = items[row]
      if not item then
        return
      end
      local fresh = M.collect(source, root, errors)
      if not same(item, fresh[row]) or item.d.lnum >= api.nvim_buf_line_count(item.buf) then
        refresh()
        return vim.notify(
          "Diagnostics changed. Select the updated row.",
          vim.log.levels.INFO,
          { title = "Diagnostics" }
        )
      end
      local d = item.d
      close()
      if action == "ai" then
        return require("yggdrasil.workbench").ask(
          ("Inspect this diagnostic at %s:%d:%d and suggest a fix.\n%s\n%s"):format(
            item.path,
            d.lnum + 1,
            d.col + 1,
            enemies.key(d) or "",
            d.message
          )
        )
      end
      if api.nvim_get_current_buf() ~= item.buf then
        local visible = vim.fn.bufwinid(item.buf)
        if visible ~= -1 then
          api.nvim_set_current_win(visible)
        else
          if vim.bo.modified and not vim.o.hidden then
            vim.cmd.split()
          end
          api.nvim_set_current_buf(item.buf)
        end
      end
      api.nvim_win_set_cursor(0, { d.lnum + 1, d.col })
      vim.cmd("normal! zv")
      if action == "fix" then
        vim.lsp.buf.code_action()
      end
    end
  end
  win, buf = require("yggdrasil.ui.panel").open({
    title = "Diagnostics",
    lines = { "" },
    height = math.max(5, math.min(22, #items)),
    width = 116,
    footer = "Enter jump   e errors/all   a action   i ask AI   r refresh   q close",
    keys = {
      ["<CR>"] = act("jump"),
      a = act("fix"),
      i = act("ai"),
      r = refresh,
      e = function()
        errors = not errors
        refresh()
      end,
    },
  })
  refresh(true)
  local queued = false
  local id = api.nvim_create_autocmd({ "DiagnosticChanged", "BufUnload" }, {
    callback = function(ev)
      if ev.buf == buf or queued or not (root or ev.buf == source) then
        return
      end
      queued = true
      vim.defer_fn(function()
        queued = false
        refresh()
      end, 100)
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      pcall(api.nvim_del_autocmd, id)
    end,
  })
  return win, buf
end
return M
