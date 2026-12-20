---
name: code-review
description: Inspect local changes before a commit or review a local branch, including regressions and acceptance criteria. For a GitHub PR use pr-review.
---

Read [the result contract](../RESULT.md). Keep this review read-only. Identify the repository, HEAD and requested comparison before collecting evidence.

- Default to the combined working tree against HEAD, including relevant nonignored new files. Also inspect staged and unstaged deltas separately so an unstaged correction cannot hide a broken staged commit.
- For `--staged`, inspect index contents and indexed callers. For `--branch`, compare committed changes against the verified merge base and list uncommitted files separately. On an unborn branch use the empty tree for tracked additions.
- For `--ticket KEY`, tie findings to each available criterion. Inspect callers, failure paths, old data, config variants and tests. Check project conventions and local style instructions. Do not include secret values.
- For each actionable regression give severity, path and line, triggering case, impact and a minimal fix. Keep unverified suspicions as questions. State the test scope and missing evidence. A clean review says what was checked and any residual risk.

Report a verdict of ready, revise or incomplete. Return the result line for code-review.
