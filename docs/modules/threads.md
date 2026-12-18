# Review threads

`lua/yggdrasil/threads/`: the PR's open review threads through `gh api graphql`, as virtual text at the
end of their lines, asked once per repo on the first file read (`vim.g.yggdrasil_threads = false`
turns that off). `<leader>mc` / `:Threads` refetches and lists, `<leader>mo` opens the conversation,
`<leader>mr` resolves after asking. Threads that arrive between two answers (`arrived` in its
actions, the session's first answer brings no news) make the week's character say `review_arrived`
with their `{count}`. Words in `threads` in the lore. Refreshed after 5 minutes on
FocusGained, after a push and after the PR helper publishes. `:Threads` on a branch without a PR
says `threads.no_pr`, `require("yggdrasil.threads").statusline()` (in lualine beside CI) and `.count()`
(in the HUD's quest) give the open count, `]r`/`[r` jump between threads.
