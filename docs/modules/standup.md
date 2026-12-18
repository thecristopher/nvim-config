# Standup

`lua/yggdrasil/standup/`: `:Standup` / `<leader>gy` drafts the daily standup in a float, `y` copies
it to the clipboard (with any edit made in the float) and `q` closes it. It looks back to the last
workday (`since` in its actions: Monday and the weekend look back to Friday, any other day to the
day before) and reads:

- your commits in every repo `yggdrasil/repos` knows, ranked by visits and activity and capped at
  `MAX_REPOS`, one `git log --all --no-merges --author=<user.email>` per repo, all at once
- your PRs gh found touched in that window (`gh search prs --author=@me --updated`), and the ones
  merged in it (`--merged-at`), so the draft says Merged, Opened, Closed or Worked on (`pr_deed`)

The draft lists the PRs first, what shipped leading, then the commits per repo, the busiest first,
and leaves `Today` and `Blockers` for you to fill. Everything runs in the background and reports
through `yggdrasil.progress`. Jira is left out: tickets moved in that window are not read.

`WARM_MS` after startup it gathers once quietly, so `hub_item()` can offer the HUD the commit and PR
count without spawning anything when the HUD is built.
