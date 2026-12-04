-- Runs yggdrasil.claude_ui.statusline for Claude Code: nvim -l <this repo>/claude/statusline.lua
-- nvim -l skips the user config, so the repo's lua folder is added to the path by hand.
-- absolute even when run as a relative path, the installer writes it into settings.json
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
package.path = ("%s/lua/?.lua;%s/lua/?/init.lua;"):format(root, root) .. package.path
-- the lores are found on the runtimepath, which -l leaves without this repo outside ~/.config/nvim
vim.opt.rtp:prepend(root)
-- the opt in franchises this machine plays, set where yggdrasil/options reads them
pcall(dofile, root .. "/lua/yggdrasil/options_local.lua")
require("yggdrasil.claude_ui.statusline").run(root, _G.arg)
