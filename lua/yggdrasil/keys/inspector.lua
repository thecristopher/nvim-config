-- Inspect effective global and buffer mappings. Replaced historical mappings cannot be recovered.
local M = {}
local windows = {}

local function canonical(lhs)
  return vim.api.nvim_replace_termcodes(lhs, true, true, true)
end

--- Builds rows and identifies global mappings shadowed by local mappings.
---@param global table[]
---@param local_maps table[]
---@return table[]
function M.rows(global, local_maps)
  local local_keys = {}
  local rows = {}
  for _, map in ipairs(local_maps) do
    local_keys[canonical(map.lhs)] = true
    table.insert(rows, { key = map.lhs, scope = "buffer", map = map })
  end
  for _, map in ipairs(global) do
    table.insert(rows, {
      key = map.lhs,
      scope = local_keys[canonical(map.lhs)] and "shadowed" or "global",
      map = map,
    })
  end
  table.sort(rows, function(a, b)
    if a.key == b.key then
      return a.scope < b.scope
    end
    return a.key < b.key
  end)
  return rows
end

local function label(row)
  local map = row.map
  local meaning = map.desc or map.rhs
  if not meaning or meaning == "" then
    meaning = map.callback and "(Lua callback without description)" or "(no description)"
  end
  local fit = require("yggdrasil.ui.text").fit
  local key = fit(row.key, 18)
  local padding = string.rep(" ", math.max(0, 18 - vim.fn.strdisplaywidth(key)))
  return ("  %s%s  %-8s  %s"):format(key, padding, row.scope, vim.fn.strtrans(meaning))
end

--- Renders the effective mappings for a mode and an original source buffer.
---@param buf integer
---@param mode string
---@param shadows boolean
function M.open(buf, mode, shadows)
  if not vim.api.nvim_buf_is_valid(buf) then
    return vim.notify("The source buffer is gone", vim.log.levels.WARN, { title = "Keys" })
  end
  local rows = M.rows(vim.api.nvim_get_keymap(mode), vim.api.nvim_buf_get_keymap(buf, mode))
  local lines = { "  Key                 Scope     Description", "" }
  for _, row in ipairs(rows) do
    if not shadows or row.scope == "shadowed" then
      table.insert(lines, label(row))
    end
  end
  if #lines == 2 then
    table.insert(lines, "  No matching mappings")
  end
  local win = require("yggdrasil.ui.panel").open({
    title = "Keymaps · " .. mode,
    lines = lines,
    width = 110,
    footer = "s shadowed/all   r refresh   q close",
    keys = {
      s = function(_, close)
        close()
        M.open(buf, mode, not shadows)
      end,
      r = function(_, close)
        close()
        M.open(buf, mode, shadows)
      end,
    },
  })
  for existing in pairs(windows) do
    if not vim.api.nvim_win_is_valid(existing) then
      windows[existing] = nil
    end
  end
  windows[win] = true
end

function M.close()
  for win in pairs(windows) do
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  windows = {}
end

return M
