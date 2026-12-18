# Reviews

`lua/yggdrasil/reviews/`: the open PRs waiting on your review, asked to
`gh search prs user-review-requested:@me --state=open` (only requests made to you, `--review-requested` would also count every team you are on) in the background every `POLL_MS` (5 minutes),
never while nvim is unfocused, and again when the focus comes back if the last answer is older than
`FOCUS_AFTER_MS`. The statusline shows the count beside the CI run (`label` in its actions, empty when
nothing waits), a click or `:Reviews` / `<leader>gr` lists them in a picker: Enter opens the PR in
the browser and `<C-r>` hands its url to `:Review`, so Claude analyzes its diff.

A request that was not in the last answer (`fresh`) makes the week's character speak
`review_requested` (`{count}`), a companion moment in yggdrasil/voice: only the characters with
words for it speak, and the studio writes fresh takes for the cast ones. The first answer after
startup brings nothing new, those requests were already waiting. `vim.g.yggdrasil_reviews = false`
turns it off. `hub_item()` gives the HUD the count from the cached list.
