-- One disposable file per tab. Borrowed, edited and shared buffers are never discarded.
local M = {}
local api = vim.api
function M.keep(buf)
  buf = buf or api.nvim_get_current_buf()
  if vim.b[buf].ygg_preview then
    vim.b[buf].ygg_preview = nil
    if vim.t.ygg_preview == buf then
      vim.t.ygg_preview = nil
    end
    vim.cmd.redrawtabline()
  end
end
local function target()
  local wins = api.nvim_tabpage_list_wins(0)
  table.insert(wins, 1, api.nvim_get_current_win())
  for _, win in ipairs(wins) do
    local buf = api.nvim_win_get_buf(win)
    if
      api.nvim_win_get_config(win).relative == ""
      and vim.bo[buf].buftype == ""
      and not vim.wo[win].diff
      and not vim.wo[win].winfixbuf
    then
      return win
    end
  end
  vim.cmd("botright vnew")
  return api.nvim_get_current_win()
end

function M.open(path, pos, stay)
  if not path or vim.fn.filereadable(path) ~= 1 then
    return
  end
  local old = vim.t.ygg_preview
  local before = api.nvim_list_bufs()
  local win = target()
  local buf = vim.fn.bufadd(path)
  if not stay then
    api.nvim_set_current_win(win)
  end
  vim.bo[buf].buflisted = true
  api.nvim_win_set_buf(win, buf)
  if pos then
    pcall(api.nvim_win_set_cursor, win, { pos[1], pos[2] or 0 })
  end
  if old == buf then
    return
  end
  if
    not vim.tbl_contains(before, buf)
    and not vim.bo[buf].modified
    and vim.bo[buf].buftype == ""
  then
    vim.b[buf].ygg_preview = true
    vim.t.ygg_preview = buf
    vim.cmd.redrawtabline()
  end
  if old and api.nvim_buf_is_valid(old) and vim.b[old].ygg_preview then
    M.keep(old)
    local groups = package.loaded["bufferline.groups"]
    if
      not vim.bo[old].modified
      and #vim.fn.win_findbuf(old) == 0
      and not (groups and groups._is_pinned and groups._is_pinned({ id = old }))
    then
      pcall(api.nvim_buf_delete, old, { force = false })
    end
  end
end
function M.install()
  api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufWritePost" }, {
    group = api.nvim_create_augroup("YggPreview", { clear = true }),
    callback = function(ev)
      if vim.b[ev.buf].ygg_preview and (ev.event == "BufWritePost" or vim.bo[ev.buf].modified) then
        M.keep(ev.buf)
      end
    end,
  })
  api.nvim_create_user_command("YggKeep", function()
    M.keep()
  end, { desc = "Keep preview" })
  api.nvim_create_user_command("YggPreview", function(cmd)
    if cmd.args ~= "" then
      return M.open(cmd.args)
    end
    Snacks.picker.files({
      confirm = function(picker, item)
        if not item then
          return
        end
        local path = require("snacks.picker.util").path(item)
        picker:close()
        vim.schedule(function()
          M.open(path, item.pos)
        end)
      end,
    })
  end, { nargs = "?", complete = "file", desc = "Preview a file" })
end
return M
