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
require("yggdrasil.instinct").setup()
vim.g.instinct_source=vim.api.nvim_get_current_win()
function hint_text()
  for _,win in ipairs(vim.api.nvim_list_wins()) do
    local buf=vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].filetype=="ygg_instinct" then
      assert(not vim.api.nvim_win_get_config(win).focusable)
      return vim.api.nvim_buf_get_lines(buf,0,1,false)[1]
    end
  end
  return ""
end
vim.api.nvim_set_current_line("abcdefghij")
vim.fn.setreg('"',"KEEP")
]])
for _, action in ipairs({ "press", "drag", "release" }) do
  rpc("nvim_input_mouse", "left", action, "", 0, 0, action == "press" and 1 or 4)
  vim.wait(30)
end
assert(vim.wait(1200, function()
  return run([[return hint_text():find("Ctrl-C",1,true)~=nil]])
end))
run([[assert(vim.fn.mode()=="s" and vim.api.nvim_get_current_win()==vim.g.instinct_source)]])
input("<BS>")
run(
  [[assert(vim.api.nvim_get_current_line()=="aefghij" and vim.fn.mode()=="i" and vim.fn.getreg('"')=="KEEP")]]
)
input("<S-Right><S-Right><Del>z<Esc>")
run([[assert(vim.api.nvim_get_current_line()=="azghij" and vim.o.selection=="inclusive")]])
run([[assert(hint_text()=="");vim.cmd("Instinct off")]])
input("0vl")
vim.wait(420)
run([[assert(hint_text()=="")]])
input("<F4>")
run([[assert(hint_text():find("y Copiar",1,true) and vim.fn.mode()=="v")]])
input("<BS>")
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
  input("<F4>")
  run(
    [[assert(vim.fn.mode()=="t" and hint_text():find("F6",1,true),vim.inspect({vim.fn.mode(),hint_text(),vim.v.errmsg}))]]
  )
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
run([[
vim.cmd.enew({bang=true})
vim.g.yggdrasil_opt_in={"elizabeth"}
vim.g.yggdrasil_franchise="elizabeth"
vim.g.yggdrasil_region="haligtree"
local group=vim.api.nvim_create_augroup("CheckFeedback",{clear=true})
require("yggdrasil.chrome.art").setup(group)
require("yggdrasil.chrome.pulse").setup(group)
vim.g.pulse_ns=vim.api.nvim_create_namespace("YggEditorPulse")
vim.api.nvim_buf_set_lines(0,0,-1,false,vim.fn["repeat"]({"Anniversary playlist"},50))
]])
input("gg")
input("20G")
run([[assert(#vim.api.nvim_buf_get_extmarks(0,vim.g.pulse_ns,0,-1,{})==2)]])
vim.wait(320)
input("dd")
input("u")
run([[
assert(vim.api.nvim_buf_line_count(0)==50)
assert(#vim.api.nvim_buf_get_extmarks(0,vim.g.pulse_ns,0,-1,{})==1)
vim.g.yggdrasil_motion=false
]])
vim.wait(380)
input("gg")
run([[
assert(#vim.api.nvim_buf_get_extmarks(0,vim.g.pulse_ns,0,-1,{})==0)
vim.cmd.enew({bang=true})
local buf=vim.api.nvim_get_current_buf()
vim.g.output=vim.api.nvim_open_term(buf,{})
require("yggdrasil.workbench.signals").attach(buf,"Codex")
vim.api.nvim_chan_send(vim.g.output,string.rep("Song\r\n",100))
]])
vim.wait(220)
input("gg")
run([[vim.api.nvim_chan_send(vim.g.output,"Encore\r\n")]])
assert(vim.wait(1500, function()
  return run([[return vim.b.ygg_unread==true]])
end))
input("G")
run([[assert(not vim.b.ygg_unread)]])
run([[
vim.g.yggdrasil_summon=false
vim.o.mousetime=1 -- consecutive agent checks must not become a double click
require("yggdrasil.claude_panel").setup()
vim.cmd.enew()
vim.g.link_editor=vim.api.nvim_get_current_win()
]])
for _, agent in ipairs({ "Codex", "Claude" }) do
  run(([[
vim.cmd("botright 42vnew")
local buf=vim.api.nvim_get_current_buf()
vim.g.link_panel=vim.api.nvim_get_current_win()
vim.g.link_terminal=buf
local chan=vim.api.nvim_open_term(buf,{})
require("yggdrasil.links").attach(buf)
if %q=="Codex" then vim.b.sidekick_cli={name="codex"}
else package.loaded["claudecode.terminal"]={get_active_terminal_bufnr=function() return buf end} end
vim.cmd("%sFullscreen")
vim.api.nvim_chan_send(chan,"docs/guide.md#instinct")
]]):format(agent, agent))
  vim.wait(150)
  run([[assert(require("yggdrasil.claude_panel").is_fullscreen() and vim.fn.mode()=="t")]])
  rpc("nvim_input_mouse", "left", "press", "C", 0, 0, 17)
  rpc("nvim_input_mouse", "left", "release", "C", 0, 0, 17)
  vim.wait(180)
  run([[
local api=vim.api
assert(api.nvim_get_current_win()==vim.g.link_editor,"File did not receive focus")
assert(not require("yggdrasil.claude_panel").is_fullscreen() and api.nvim_win_get_width(0)>20)
assert(api.nvim_win_get_buf(vim.g.link_panel)==vim.g.link_terminal and api.nvim_win_get_width(vim.g.link_panel)>10)
assert(vim.fn.mode()=="n" and api.nvim_get_current_line()=="## Instinct",api.nvim_get_current_line())
api.nvim_win_close(vim.g.link_panel,true)
vim.cmd.enew()
]])
end
vim.fn.jobstop(job)
print("Mouse, keyboard, motion and agent terminal checks passed")
