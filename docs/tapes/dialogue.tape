# Local portrait previews with three dialogue presentations, no provider calls.
Output images/demo/dialogue.gif
Source docs/tapes/settings.tape
Hide
Type `cd "$DEMO_REPO" && clear && DEMO_FRANCHISE=elizabeth DEMO_REGION=moonrise_towers nvim --cmd "luafile $DEMO_LUA" lua/init.lua`
Enter
Sleep 4s
Show
Type ":YggDialogue compact"
Enter
Type ":Companion Triss happy"
Enter
Sleep 1200ms
Type ":YggDialogue immersive"
Enter
Type ":Companion Triss thinking"
Enter
Sleep 1200ms
Type ":YggDialogue cinematic"
Enter
Type ":Companion Triss proud"
Enter
Sleep 1800ms
