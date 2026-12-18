# Desktop

`lua/yggdrasil/desktop/`: calls you back when Claude's work needs your eyes while you look at
another app. Claude Code's hook (`yggdrasil/claude_ui/hook`) reads each event for its moment
(`moments.outside`) and hands it to `desktop.moment`, inside nvim or in a loose terminal alike, so
one place posts and nothing posts twice.

Only the moments in `WORTH` call you back: a long turn that ended (`claude_wrapped`, the same 20 s
rule as the sound), a failed one, a permission waiting, tests that passed or failed, and a PR
opened. Before posting it asks macOS which app is in front (`lsappinfo`, under 100 ms, only when a
moment is worth it) and stays quiet while a terminal is (`TERMINALS`), during an expedition and with
the switch off.

The note goes out through `terminal-notifier` (Homebrew, macOS only):

- title: the region's character
- subtitle: what happened and the repo (`subtitle`), like `Claude finished · nvim-config`
- message: the line she just said out loud through the hook, so the words match her voice, else
  her written line for the moment (`voice.line`), else what happened
- image: the region's portrait of the day (`hud/photos.portrait_file`)
- a click brings back the terminal Claude runs in (`APPS` by `$TERM_PROGRAM`, Ghostty otherwise)
- one group per session (`group`), so a new note replaces the last one

The note itself is silent, the hook already plays her voice or the franchise's sound.
`vim.g.yggdrasil_desktop = false`, or the switch in `:Yggdrasil`, turns it off. macOS asks once to
allow terminal-notifier's notifications, and while they stay off in System Settings nothing shows.
