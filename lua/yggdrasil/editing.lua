-- Shared by the main editor and the small editor launched by an AI terminal.
local M = {}
local api = vim.api
local function editable()
  return vim.bo.modifiable
    and not vim.bo.readonly
    and (vim.bo.buftype == "" or vim.bo.buftype == "acwrite" or vim.b.ygg_prompt == true)
end

local CMD_KEYS = { ["<D-c>"] = '"+y', ["<D-x>"] = '"+d', ["<D-v>"] = '"+P' }
local CTRL_KEYS = { ["<C-c>"] = '"+y', ["<C-x>"] = '"+d' }

-- an operator typed in Select mode would replace the text, <C-g> turns it into Visual first
local function prefix(mode)
  return mode == "s" and "<C-g>" or ""
end

local function map_erase(mode, key, from_normal)
  vim.keymap.set(mode, key, function()
    if not editable() then
      return "<Esc>"
    end
    -- Insert already resumes after an operator. A second change here
    -- would require pressing Escape twice. From Normal, change also
    -- places insertion after the preceding character at end of line.
    return prefix(mode) .. '"_' .. ((mode == "s" and from_normal()) and "c" or "d")
  end, { expr = true, silent = true, desc = "Erase selected text without cutting" })
end

local function map_clipboard(mode, keys)
  for key, rhs in pairs(keys) do
    vim.keymap.set(mode, key, function()
      if not editable() and rhs ~= '"+y' then
        return "<Esc>"
      end
      return prefix(mode) .. rhs
    end, { expr = true, silent = true, desc = "Selection clipboard" })
  end
end

--- Lets <C-Space> select the syntax node under the cursor and grow it, and <BS> shrink it back.
--- <BS> keeps what it did before over any selection <C-Space> did not start.
---@param grow function selects the parent node
---@param shrink function selects the child node
function M.select_nodes(grow, shrink)
  local growing = false
  local erase = vim.fn.maparg("<BS>", "x", false, true).callback
  api.nvim_create_autocmd("ModeChanged", {
    group = api.nvim_create_augroup("YggNodes", { clear = true }),
    pattern = "[vV\22]*:[^vV\22]*",
    callback = function()
      growing = false
    end,
  })
  vim.keymap.set("n", "<C-Space>", function()
    vim.cmd("normal! v")
    growing = true
    grow()
  end, { desc = "Start node selection" })
  vim.keymap.set("x", "<C-Space>", function()
    growing = true
    grow()
  end, { desc = "Grow node selection" })
  vim.keymap.set("x", "<BS>", function()
    if growing then
      return "<Cmd>lua require('yggdrasil.editing').shrink()<CR>"
    end
    return erase and erase() or "<BS>"
  end, { expr = true, silent = true, desc = "Shrink the node selection or erase the text" })
  M.shrink = shrink
end

--- Turns on the selection and clipboard keys of a desktop editor.
function M.enable()
  if vim.g.yggdrasil_desktop_editing == false then
    return
  end
  local group = api.nvim_create_augroup("YggEditing", { clear = true })
  local function focus()
    -- A drag in a log or terminal is a selection for copying only.
    local on = editable()
    local selectmode = on and "mouse,key" or ""
    local keymodel = on and "startsel,stopsel" or ""
    if vim.o.selectmode ~= selectmode then
      vim.o.selectmode = selectmode
    end
    if vim.o.keymodel ~= keymodel then
      vim.o.keymodel = keymodel
    end
  end
  -- FileType can run in a plugin's temporary buffer. Reconcile global options
  -- once Neovim has restored the actual window.
  local queued = false
  local function follow()
    focus()
    if queued then
      return
    end
    queued = true
    vim.schedule(function()
      queued = false
      focus()
    end)
  end
  api.nvim_create_autocmd(
    { "BufEnter", "WinEnter", "TermEnter", "FileType", "VimEnter", "InsertEnter" },
    { group = group, callback = follow }
  )
  focus()
  local original, from_insert
  local function from_normal()
    return not from_insert
  end
  api.nvim_create_autocmd("ModeChanged", {
    group = group,
    callback = function(ev)
      local mode = vim.fn.mode()
      if mode == "s" and not original and editable() then
        from_insert = ev.match:sub(1, 1) == "i"
        original = vim.o.selection
        vim.o.selection = "exclusive"
      elseif original and mode ~= "v" and mode ~= "s" then
        vim.o.selection = original
        original, from_insert = nil, nil
      end
    end,
  })
  -- Visual keeps Vim's own <C-h>, <C-c> and <C-x>, only a desktop selection trades them
  for _, key in ipairs({ "<BS>", "<Del>" }) do
    map_erase("x", key, from_normal)
  end
  for _, key in ipairs({ "<BS>", "<Del>", "<C-h>" }) do
    map_erase("s", key, from_normal)
  end
  map_clipboard("x", CMD_KEYS)
  map_clipboard("s", CMD_KEYS)
  map_clipboard("s", CTRL_KEYS)
  vim.keymap.set("s", "<C-v>", '<C-g>"+P', { desc = "Paste over selection" })
  vim.keymap.set({ "n", "i" }, "<D-a>", "<Esc>ggVG<C-g>", { desc = "Select all text" })
  vim.keymap.set("i", "<D-z>", "<C-o>u", { desc = "Undo" })
  vim.keymap.set("n", "<D-z>", "u", { desc = "Undo" })
  vim.keymap.set("i", "<D-v>", "<C-r><C-o>+", { desc = "Paste clipboard" })
  vim.keymap.set("n", "<D-v>", '"+p', { desc = "Paste clipboard" })
end

function M.environment()
  if vim.g.yggdrasil_prompt_editor == false or vim.fn.has("win32") == 1 then
    return {}
  end
  local path = require("yggdrasil.utils").root() .. "/scripts/prompt-editor.lua"
  if vim.fn.filereadable(path) == 0 then
    return {}
  end
  local function quote(s)
    return s:find("[^%w%._/-]") and vim.fn.shellescape(s) or s
  end
  local editor = quote(vim.v.progpath) .. " -n -i NONE -u " .. quote(path)
  return { EDITOR = editor, VISUAL = editor }
end
return M
