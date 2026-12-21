# Isolated character surfaces, actual editor renderers and fictional source.
Output images/demo/character-ui.gif
Set Shell zsh
Set FontFamily "JetBrainsMono Nerd Font"
Set FontSize 16
Set Width 1280
Set Height 720
Set Padding 0
Set Framerate 24
Set TypingSpeed 20ms
Hide
Type `nvim -n -i NONE -u "$YGG_DEMO_UI"`
Enter
Sleep 2s
Show
Type ":YggUiPreview"
Enter
Sleep 1800ms
Screenshot "/tmp/ygg-ui-jill.png"
Sleep 800ms
Type "q"
Type ":YggDemoRole haligtree"
Enter
Sleep 800ms
Type ":YggUiPreview"
Enter
Sleep 1800ms
Screenshot "/tmp/ygg-ui-malenia.png"
Sleep 800ms
Type "q"
Type ":YggDemoRole danger_room"
Enter
Sleep 800ms
Type ":YggUiPreview"
Enter
Sleep 1500ms
Screenshot "/tmp/ygg-ui-psylocke.png"
Sleep 800ms
Type "q"
Type ":YggDemoPicker"
Enter
Sleep 1s
Screenshot "/tmp/ygg-ui-picker.png"
Escape
Sleep 300ms
Type ":YggDemoRole haligtree"
Enter
Sleep 800ms
Type ":lua "
Sleep 1s
Screenshot "/tmp/ygg-ui-command.png"
Escape
Sleep 500ms
