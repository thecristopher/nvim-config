-- A fresh model can share almost every line of the previous frame. Keep the marks on
-- unchanged rows, including during text reveal, and never touch another layer's namespace.
local M = {}
local ns = vim.api.nvim_create_namespace("yggdrasil_hud")

local function same(a, b)
  if a == b then
    return true
  end
  if not a or not b or #a ~= #b then
    return false
  end
  for index, mark in ipairs(a) do
    local other = b[index]
    if mark[2] ~= other[2] or mark[3] ~= other[3] or mark[4] ~= other[4] or mark[5] ~= other[5] then
      return false
    end
  end
  return true
end

local function index_marks(marks)
  local rows = {}
  for _, mark in ipairs(marks) do
    local i = mark[1] + 1
    rows[i] = rows[i] or {}
    table.insert(rows[i], mark)
  end
  return rows
end

local function repaint(buf, row, marks)
  for _, mark in ipairs(marks or {}) do
    vim.api.nvim_buf_set_extmark(buf, ns, row, mark[2], {
      end_col = mark[3],
      hl_group = mark[4],
      priority = mark[5] or 200,
    })
  end
end

--- Keep the previous frame only for the lifetime of this HUD buffer.
function M.draw(state, lines, marks)
  local start = vim.uv.hrtime()
  local buf, previous = state.buf, state.painted
  local rows = index_marks(marks)
  local reset = not previous
    or #previous.lines ~= #lines
    or previous.tick ~= vim.api.nvim_buf_get_changedtick(buf)
  local writing = false
  if reset then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    writing = true
  end
  for i, line in ipairs(lines) do
    local changed = not reset and previous.lines[i] ~= line
    if reset or changed or not same(previous.rows[i], rows[i]) then
      if not reset then
        vim.api.nvim_buf_clear_namespace(buf, ns, i - 1, i)
      end
      if changed then
        if not writing then
          vim.bo[buf].modifiable = true
          writing = true
        end
        vim.api.nvim_buf_set_lines(buf, i - 1, i, false, { line })
      end
      repaint(buf, i - 1, rows[i])
    end
  end
  if writing then
    vim.bo[buf].modifiable = false
  end
  state.painted = { lines = lines, rows = rows, tick = vim.api.nvim_buf_get_changedtick(buf) }
  require("yggdrasil.engine").duration("HUD paint", start)
end
return M
