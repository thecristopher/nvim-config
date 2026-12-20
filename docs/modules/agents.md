# Agent activity

`:YggAgents` and the Today tab show the latest observations from the shared agent
gateway. The view stays in memory for the current editor and keeps at most 40
entries. Refresh the panel with `r`. The existing provider integrations and Spirit
Operations remain responsible for their own workflows.

- Claude hook events record lifecycle observations, including when a turn ends.
- A watched terminal opening or closing is an editor observation, not a task outcome.
- Correlated `YGG_RESULT` markers are labeled reported. They do not grant permission,
  approve a review, confirm a code change or award affinity.
- A Workbench draft only records preparation, never submission.

The terminal observer captures bounded batches of changed rows before repaint and
retains run and worktree matching. Results are still best effort: a marker may be
missing, split across a redraw or overwritten before it is observed. No persistent
process, prompt text, transcript or extra provider request is created.

Use `:YggAgents claude`, `:YggAgents codex`, `:YggAgents reported` or
`:YggAgents attention` to filter the latest observations, or press `f` in
the panel. Attention includes reported blocks and failures and observed
confirmation requests or failed hooks. It is a last-known cue, not a
live approval queue or an assertion that a task still needs intervention.
