-- Invoked by the CLI's own external editor command. Only the CLI owns submission.
vim.o.loadplugins = false
vim.o.modeline = false
vim.o.shadafile = "NONE"
vim.o.undofile = false
vim.o.swapfile = false
vim.o.backup = false
vim.o.writebackup = false
vim.o.mouse = "a"
vim.o.clipboard = "unnamedplus"
vim.o.wrap = true
vim.o.linebreak = true
vim.o.laststatus = 2
vim.o.statusline = "  Prompt    Ctrl-S  keep edits    Esc then :q!  discard    %= %l:%c  "
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
dofile(root .. "/lua/yggdrasil/editing.lua").enable()
vim.keymap.set({ "n", "i" }, "<C-s>", "<Esc><cmd>wq<cr>")
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.cmd("normal! G$")
    vim.cmd.startinsert({ bang = true })
  end,
})
