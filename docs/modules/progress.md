# Progress

`lua/yggdrasil/progress/`: the one way to report a wait. `require("yggdrasil.progress").start({ id, title,
message })` keeps a notification on screen with a bar in the skin's `music.bar` style and the
elapsed time, redrawn until `task:done(message)` or `task:fail(message)`, and `task:update(message,
fraction)` changes the text or fills the bar. Anything slow (Claude, git over the network, gh, test
runs, back-to-basics) uses it and runs async, so the bar never freezes and no status message expires
halfway. `task:done(message, { keep = true })` leaves the final word on screen until dismissed
(`<leader>un`), for a word that carries something to click. The PR draft does not need it: a new
PR opens in the browser (`pr_url` in its actions) and an update's url stays in the history. A url never splits when the message wraps, and
every url in a notification is underlined and opens with Cmd+click (an OSC 8 link the terminal
opens) or Ctrl+click (`yggdrasil/links`), even over a buffer whose LSP owns Ctrl+click,
and the notification hides once its link opens.

The terminal shows the same waits on its own bar where it can (Ghostty, OSC 9;4 through
`yggdrasil.terminal.progress`): the average of every running wait when all of them know their end, a
pulse when any does not (`native_bar`), full for `LINGER_DONE_MS` or red for `LINGER_FAIL_MS` when the
last one ends, then clear. A wait of `DESKTOP_AFTER_MS` or more that ends while the terminal is not in
front posts a desktop notification (OSC 777, `worth_desktop`).
