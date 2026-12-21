--- Resolves the active editor surface and checks its effective mappings.
local M = {}
local api = vim.api
local actions = require("yggdrasil.instinct.actions")
local bindings = {
  ["BS"] = "<BS>",
  ["Ctrl-C"] = "<C-c>",
  ["Ctrl-X"] = "<C-x>",
  ["Ctrl-V"] = "<C-v>",
  ["F2"] = "<F2>",
  ["F12"] = "<F12>",
  ["⇧F12"] = "<S-F12>",
  ["F6"] = "<F6>",
}
local methods = {
  ["F2"] = "textDocument/rename",
  ["F12"] = "textDocument/definition",
  ["⇧F12"] = "textDocument/references",
  K = "textDocument/hover",
}

--- Checks the current mode and LSP capabilities before advertising a key.
---@param key string
---@return boolean
function M.available(key)
  local mode = vim.fn.mode()
  local selection = actions.selection(mode)
  local mapmode = selection == "visual" and "x" or selection == "select" and "s" or mode
  local lhs = bindings[key]
  if vim.startswith(key, "␣ ") then
    lhs = key:gsub("␣ ", "<leader>"):gsub("␣", "<leader>")
  end
  if lhs and vim.fn.maparg(lhs, mapmode) == "" then
    return false
  end
  if methods[key] then
    return #vim.lsp.get_clients({ buf = 0, method = methods[key] }) > 0
  end
  return true
end

--- Limits automatic hints to ordinary editable source buffers.
---@return boolean
function M.source()
  return vim.bo.buftype == ""
    and vim.bo.modifiable
    and not vim.bo.readonly
    and not vim.b.bigfile
    and vim.bo.filetype ~= "bigfile"
    and api.nvim_win_get_config(0).relative == ""
end

--- Uses captures from an existing parser only when the cursor is idle.
---@return boolean
function M.symbol()
  if not M.source() or vim.fn.maparg("<F12>", "n") == "" then
    return false
  end
  local ok, captures = pcall(vim.treesitter.get_captures_at_cursor, 0)
  if not ok then
    return false
  end
  for _, capture in ipairs(captures) do
    if capture:match("^function") or capture:match("^method") then
      return true
    end
  end
  return false
end

--- Checks whether the selection covers exactly one word.
---@return boolean
function M.word()
  local mode = vim.fn.mode()
  if mode ~= "s" and mode ~= "v" then
    return false
  end
  local a, b = vim.fn.getpos("v"), vim.fn.getpos(".")
  if a[2] ~= b[2] then
    return false
  end
  local left = math.min(a[3], b[3]) - 1
  local right = math.max(a[3], b[3]) - 1
  local line = api.nvim_get_current_line()
  if #line > 2000 then
    return false
  end
  if vim.o.selection ~= "exclusive" then
    right = right + #vim.fn.strcharpart(line:sub(right + 1), 0, 1)
  end
  if left > 0 and vim.fn.match(line:sub(1, left), [[\k$]]) >= 0 then
    return false
  end
  local start = vim.fn.match(line, [[\<\k\+\>]], left)
  return start == left and vim.fn.matchend(line, [[\<\k\+\>]], left) == right
end

--- Returns the next step for the current project and branch.
---@param dir string
---@param branch? string
---@return table|nil
function M.quest(dir, branch)
  local campaign = package.loaded["yggdrasil.campaign"]
  if campaign then
    return campaign.hint(dir, branch)
  end
end

--- Picks a manual hint without leaving the user's current mode.
---@param recent? string
---@return string,table|nil
function M.manual(recent)
  local mode = vim.fn.mode()
  local selection = actions.selection(mode)
  if selection then
    return selection, nil
  end
  if vim.b.ygg_draft_agent then
    return "draft", nil
  end
  if vim.b.ygg_agent then
    return mode == "t" and "terminal" or "agent", nil
  end
  if mode == "i" then
    return "insert", nil
  end
  if vim.bo.filetype == "neo-tree" then
    return "tree", nil
  end
  if not M.source() then
    return "default", nil
  end
  if recent then
    return recent, nil
  end
  if M.symbol() then
    return "symbol", nil
  end
  if vim.bo.modified then
    return "modified", nil
  end
  local q = M.quest(require("yggdrasil.git").repo())
  return q and "quest" or "default", q
end
return M
