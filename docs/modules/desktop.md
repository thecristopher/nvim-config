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

A PR Claude opened skips the note: the hook reads its address from Claude Code's `gitOperation`
(`yggdrasil/claude_ui/actions/bridge`) and opens it in the browser (`page_for`), even with a
terminal in front, since you will want to read it anyway. Only an `https` address opens, the switch
and an expedition still keep it quiet, and a PR whose address never came gets the note as before.

When Claude Code's hooks do not run (an organization's `allowManagedHooksOnly` keeps every user
hook out), Claude inside nvim's terminal still asks the terminal for a notification (OSC 777, about
a minute after a turn ends or when a permission waits). `yggdrasil/desktop/terminal.lua` catches it
on `TermRequest` and hands it to `desktop.moment` (`terminal_note`, `claude_moment` in its actions),
so it gets the same character, portrait and rules. She says it out loud too, with a take that
already has audio (`cached_line`, never a fresh one), through `sound.speak` with `force` since nvim
is out of focus by then, keeping the hook's calm between words (`moments.speaks`), and the note
shows the words she said. Only notes titled `Claude Code` count, and while
a hook event reached the editor in the last `HOOK_FRESH_S` the hooks call you back instead, so
nothing posts twice.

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
`:checkhealth yggdrasil` asks `terminal-notifier -diagnose` without posting and warns when macOS
turned them off or hides their alerts (`diagnosis`, `verdict` in its actions).
