# Command Center

Use `:YggHUD command` or the Command Center entry in the palette to switch to a
workspace-first HUD. The five tabs put Today, Git, Tools, Recent and Messages
next to the project list. The existing quest, selection, avatar and navigation
are shared with Atlas rather than maintained by a second renderer.

The choice is per franchise for the current session. `:YggHUD atlas` and
`:YggHUD classic` restore the original views. Below 76 columns or 22 rows the
franchise's usual compact view takes over; enlarging the window restores the
Command Center and resets selection to the first tab.

The operational layout reads the existing HUD items. It does not start tasks,
grant agent permissions or make network requests of its own.
