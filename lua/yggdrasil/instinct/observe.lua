--- Recognizes a small set of editor gestures without remapping any key.
local M = {}
local api = vim.api
local actions = require("yggdrasil.instinct.actions")
local memory = require("yggdrasil.instinct.memory")
local context = require("yggdrasil.instinct.context")
local view = require("yggdrasil.instinct.view")
local single = { p = "p", P = "P", u = "u", K = "K" }
local shortcuts = {}
for name, key in pairs({
  F12 = "<F12>",
  F2 = "<F2>",
  ["⇧F12"] = "<S-F12>",
  ["␣ aos"] = "<leader>aos",
  ["␣ gd"] = "<leader>gd",
}) do
  shortcuts[vim.keycode(key:gsub("<leader>", vim.g.mapleader or "\\"))] = name
end
local selected = {}
for name, key in pairs({
  BS = "<BS>",
  ["Ctrl-C"] = "<C-c>",
  ["Ctrl-X"] = "<C-x>",
  ["Ctrl-V"] = "<C-v>",
}) do
  selected[vim.keycode(key)] = name
end

local direction, count, last = nil, 0, 0
local function movement(key, offer)
  local now = vim.uv.now()
  if now - last > 650 then
    count = 0
  end
  last = now
  if vim.v.count > 0 then
    if vim.v.count == 10 then
      memory.record("10" .. key)
    end
    count = 0
    return
  end
  local kind
  direction, count, kind = actions.steps(direction, count, key)
  if kind then
    vim.schedule(function()
      offer(kind)
    end)
  end
end

local function observe(typed, offer)
  local mode = vim.fn.mode()
  if actions.selection(mode) then
    local name = selected[typed]
    if name then
      memory.record(name)
    end
    return
  end
  if mode ~= "n" or not context.source() then
    return
  end
  if typed == "j" or typed == "k" then
    return movement(typed, offer)
  end
  count = 0
  local name = single[typed] or shortcuts[typed]
  if name then
    memory.record(name)
  end
end

local function yank(offer)
  if not context.source() then
    return
  end
  local operator = vim.v.event.operator
  if operator == "y" then
    memory.record("y")
    offer("copied")
  elseif operator == "d" and vim.v.event.regname ~= "_" then
    memory.record("d")
  elseif operator == "c" and not vim.v.event.visual and vim.v.event.regtype == "v" then
    local parts = vim.v.event.regcontents or {}
    if #parts == 1 and vim.fn.match(parts[1], [[^\k\+$]]) == 0 then
      memory.record("Esc ciw")
    end
  end
end

--- Installs passive observers and keeps Escape available to the editor.
---@param group integer
---@param offer fun(kind:string)
---@param dismiss fun()
---@param enabled fun():boolean
function M.setup(group, offer, dismiss, enabled)
  local ns = api.nvim_create_namespace("YggInstinctKeys")
  vim.on_key(function(_, typed)
    if not typed or typed == "" then
      return
    end
    view.on_input()
    if typed == "\27" and vim.fn.mode() == "n" then
      dismiss()
    end
    if typed == "j" or typed == "k" or single[typed] or selected[typed] or shortcuts[typed] then
      if enabled() and vim.fn.reg_executing() == "" then
        observe(typed, offer)
      end
    elseif count > 0 then
      count = 0
    end
  end, ns)
  api.nvim_create_autocmd("TextYankPost", {
    group = group,
    callback = function()
      if enabled() then
        yank(offer)
      end
    end,
  })
  api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function(ev)
      if enabled() and vim.bo[ev.buf].buftype == "" then
        memory.record("␣ w")
      end
    end,
  })
  api.nvim_create_autocmd({ "FocusLost", "VimLeavePre" }, {
    group = group,
    callback = function()
      memory.flush()
    end,
  })
end
return M
