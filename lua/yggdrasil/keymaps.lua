-- Keys that are not leader keys, plus the two leader edits that also make sense inside VS Code.
-- Every other leader key lives in yggdrasil/leader, so the whole map reads from one list.
local map = vim.keymap.set
local editing = require("yggdrasil.editing.actions")

-- ── Motion ──────────────────────────────────────────────────────────────────
map("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Centered scrolling
map("n", "<C-d>", "<C-d>zz", { desc = "Scroll down (centered)" })
map("n", "<C-u>", "<C-u>zz", { desc = "Scroll up (centered)" })
map("n", "n", "nzzzv", { desc = "Next match (centered)" })
map("n", "N", "Nzzzv", { desc = "Prev match (centered)" })

-- Puts the search matches out. Floats, pickers and extra cursors bind their own <Esc> over this one
map("n", "<Esc>", "<Cmd>nohlsearch<CR><Esc>", { silent = true, desc = "Clear search matches" })

-- Join without moving the cursor, and without spending a mark on it
map("n", "J", function()
  local cursor = vim.api.nvim_win_get_cursor(0)
  vim.cmd("normal! " .. vim.v.count1 .. "J")
  vim.api.nvim_win_set_cursor(0, cursor)
end, { desc = "Join lines" })

-- Yank to end of line (consistent with D, C)
map("n", "Y", "y$", { desc = "Yank to EOL" })

-- ── Windows ──────────────────────────────────────────────────────────────────
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })

map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase width" })

-- ── Buffers ──────────────────────────────────────────────────────────────────
for key, move in pairs({ H = "Prev", L = "Next" }) do
  map("n", key, function()
    if vim.fn.exists(":BufferLineCycle" .. move) == 2 then
      vim.cmd("BufferLineCycle" .. move)
    else
      vim.cmd(move == "Prev" and "bprevious" or "bnext")
    end
  end, { desc = move .. " visible buffer" })
end
if not vim.g.vscode then
  require("yggdrasil.editing").enable()
  map("n", "<C-p>", function()
    Snacks.picker.smart({ title = "Files", filter = { cwd = true } })
  end, { desc = "Quick open project files" })
end

-- ── Editing ──────────────────────────────────────────────────────────────────
-- no jk or kj escape: rolling fast across the home row lands j and k inside timeoutlen and drops insert
map("x", "<", "<gv", { desc = "Indent left" })
map("x", ">", ">gv", { desc = "Indent right" })

-- moving lines and selections with Alt+hjkl is mini.move's, in plugins/editor.lua

-- the clipboard is the system's, so only a real cut lands in it: x and c throw away what they
-- remove, d still cuts, and a paste over a selection keeps the register (yanky's p in plugins/editor)
-- a register named first ("ax, "aciw) still receives the text
for key, desc in pairs({
  x = "Delete a character",
  X = "Delete back",
  c = "Change",
  C = "Change to the end",
}) do
  map({ "n", "x" }, key, function()
    return editing.throw_away(key, vim.v.register, vim.o.clipboard)
  end, { expr = true, desc = desc .. " (keep clipboard)" })
end
map({ "n", "x" }, "<leader>d", '"_d', { desc = "Delete (no yank)" })

-- Disable Ex mode
map("n", "Q", "<nop>")

-- ── Diagnostics ──────────────────────────────────────────────────────────────
-- no float on the jump: tiny-inline-diagnostic already writes the message beside the line, a
-- float would say it twice. <leader>xd opens the full float when the message runs long
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1 })
end, { desc = "Prev diagnostic" })
map("n", "]d", function()
  vim.diagnostic.jump({ count = 1 })
end, { desc = "Next diagnostic" })
-- <leader>e reveals the file in the tree, so the float lives with the other diagnostics
map("n", "<leader>xd", vim.diagnostic.open_float, { desc = "Diagnostic float" })

-- LSP keys (F12 and friends) bind per buffer in yggdrasil/dive
