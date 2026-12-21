-- Shared by the main editor and the small editor launched by an AI terminal.
local M = {}
local api = vim.api
local function editable()
  return vim.bo.modifiable
    and not vim.bo.readonly
    and (vim.bo.buftype == "" or vim.bo.buftype == "acwrite" or vim.b.ygg_prompt == true)
end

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
  for _, mode in ipairs({ "s", "x" }) do
    local prefix = mode == "s" and "<C-g>" or ""
    for _, key in ipairs({ "<BS>", "<Del>", "<C-h>" }) do
      vim.keymap.set(mode, key, function()
        if not editable() then
          return "<Esc>"
        end
        -- Insert already resumes after an operator. A second change here
        -- would require pressing Escape twice. From Normal, change also
        -- places insertion after the preceding character at end of line.
        return prefix .. '"_' .. ((mode == "s" and not from_insert) and "c" or "d")
      end, { expr = true, silent = true, desc = "Erase selected text without cutting" })
    end
    for key, rhs in pairs({
      ["<D-c>"] = '"+y',
      ["<D-x>"] = '"+d',
      ["<D-v>"] = '"+P',
      ["<C-c>"] = '"+y',
      ["<C-x>"] = '"+d',
    }) do
      vim.keymap.set(mode, key, function()
        if not editable() and rhs ~= '"+y' then
          return "<Esc>"
        end
        return prefix .. rhs
      end, { expr = true, silent = true, desc = "Selection clipboard" })
    end
  end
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
