-- A real Neovim UI receives mouse events and keystrokes. The agent is a raw local PTY.
assert(vim.env.YGG_SMOKE_HOME)
local job = vim.fn.jobstart(
  { vim.v.progpath, "--embed", "-u", "NONE", "-n", "-i", "NONE" },
  { rpc = true }
)
local function rpc(...)
  return vim.rpcrequest(job, ...)
end
local function run(code)
  return rpc("nvim_exec_lua", code, {})
end
local function input(keys)
  rpc("nvim_input", keys)
  vim.wait(35)
end
rpc("nvim_ui_attach", 100, 32, { rgb = true })
run([[
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.g.mapleader=" "
vim.o.mouse="a"
vim.o.timeoutlen=10
vim.o.ttimeoutlen=5
require("yggdrasil.keymaps")
require("yggdrasil.workbench.composer").install()
vim.api.nvim_set_current_line("abcdefghij")
vim.fn.setreg('"',"KEEP")
]])
for _, action in ipairs({ "press", "drag", "release" }) do
  rpc("nvim_input_mouse", "left", action, "", 0, 0, action == "press" and 1 or 4)
  vim.wait(30)
end
input("<BS>")
run(
  [[assert(vim.api.nvim_get_current_line()=="aefghij" and vim.fn.mode()=="i" and vim.fn.getreg('"')=="KEEP")]]
)
input("<S-Right><S-Right><Del>z<Esc>")
run([[assert(vim.api.nvim_get_current_line()=="azghij" and vim.o.selection=="inclusive")]])
input("0vl<BS>")
run([[assert(vim.api.nvim_get_current_line()=="ghij" and vim.fn.getreg('"')=="KEEP")]])
input("0i<S-Right>ñ<Esc>")
run([[assert(vim.api.nvim_get_current_line()=="ñhij")]])
input("$<S-Right><BS>z<Esc>")
run([[assert(vim.api.nvim_get_current_line()=="ñhiz" and vim.fn.mode()=="n")]])
run([[vim.api.nvim_buf_set_lines(0,0,-1,false,{"abcDEF","XYZghij"})]])
input("i")
for _, action in ipairs({ "press", "drag", "release" }) do
  rpc("nvim_input_mouse", "left", action, "", 0, action == "press" and 1 or 0, 3)
  vim.wait(30)
end
input("<BS><Esc>")
run([[assert(vim.api.nvim_get_current_line()=="abcghij" and vim.api.nvim_buf_line_count(0)==1)]])
input("<D-a><Del>nuevo<Esc>")
run([[assert(vim.api.nvim_get_current_line()=="nuevo")]])
run([[
vim.bo.readonly=true
require("yggdrasil.workbench.preview").install()
]])
input("0vl<BS>")
run([[
assert(vim.api.nvim_get_current_line()=="nuevo")
vim.bo.readonly=false
local dir=vim.env.YGG_SMOKE_HOME
local preview=require("yggdrasil.workbench.preview")
for _,file in ipairs({"a","b","c"}) do vim.fn.writefile({"saved"},dir.."/"..file) end
preview.open(dir.."/a")
local first=vim.api.nvim_get_current_buf()
preview.open(dir.."/b")
assert(not vim.api.nvim_buf_is_valid(first))
local edited=vim.api.nvim_get_current_buf()
vim.api.nvim_set_current_line("keep me")
preview.open(dir.."/c")
assert(vim.bo[edited].modified and vim.api.nvim_buf_get_lines(edited,0,1,false)[1]=="keep me")
]])
for _, agent in ipairs({ "Codex", "Claude" }) do
  local file = vim.env.YGG_SMOKE_HOME .. "/" .. agent
  run(([=[
 vim.cmd.enew({bang=true})
 local buf=vim.api.nvim_get_current_buf()
 vim.fn.jobstart({"sh","-c",[[stty raw -echo; exec cat > "$CAPTURE"]]}, {term=true,env={CAPTURE=%q}})
 if %q=="Codex" then vim.b.sidekick_cli={name="codex"}
 else package.loaded["claudecode.terminal"]={get_active_terminal_bufnr=function() return buf end} end
 vim.cmd.startinsert()
 ]=]):format(file, agent))
  vim.wait(120)
  input("<F6>")
  run(
    [[assert(vim.b.ygg_prompt and vim.fn.mode()=="i",vim.inspect({vim.fn.mode(),vim.bo.filetype,vim.v.errmsg}))]]
  )
  input("one<CR>two<S-Left><BS>o<C-s>")
  assert(
    vim.wait(1500, function()
      return vim.fn.getfsize(file) > 0
    end),
    agent .. " paste missing"
  )
  local text = table.concat(vim.fn.readfile(file, "b"), "\n")
  assert(text == "\27[200~one\ntwo\27[201~", vim.inspect(text))
  input([[<C-\><C-n>]])
end
vim.fn.jobstop(job)
print("Mouse, keyboard and agent draft checks passed")
