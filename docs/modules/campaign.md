# Campaign

Campaign tracks your part of a ticket across sessions. Open the project first. Each Git root or worktree gets one active quest and can keep several paused ones. The editor uses the working directory outside Git. Python 3.9+ with SQLite is required for Campaign. Set `vim.g.yggdrasil_python` to a Python executable if needed.

## A normal day

| Shortcut | Action |
| --- | --- |
| Space pa | Start a quest, search history, open the review inbox or view progress. |
| Space pn | Continue the active ticket and choose an action for its current stage. |
| Space pc / Space pp | Prepare an editable commit or PR. Review it before submitting with Ctrl-S. |
| Space js | Open the full skill catalogue independently. |
| Space jh | Open Atlas in Elizabeth. Home shows the next step, Quests includes pending work and Memories shows campaign progress, the gallery and affinity. |

Start with `:Quest DEV-42 implementation`. Choose **Analyze ticket**, check the prepared request in Claude or Codex and submit it there. After checking the result, use **Record analysis** to save the criteria you trust. Choose **Implement** to prepare ticket-implement. If HEAD changed, refresh the analysis and record it again. When changing branches use **Bind current branch** on the intended branch.

**Record implementation** adds your confirmed changes to the shared summary. Use **Verify against plan** for ticket-verify and **Run tests** for Trial. A passing Trial records a historical run. Review the actual diff before submitting. A successful commit during implementation advances to PR preparation even when you skipped Trial. A successful create or update closes this responsibility as delivered. Neither proves CI passed, the PR merged or the change reached production.

A terminal result can suggest the next action. Only your confirmations and local operation outcomes advance the quest. Actions performed entirely outside this editor are not synchronized. Use **Block** to remember a dependency and **Resume** to recover the previous stage. **Pause** clears the active selection and keeps the quest open.

## Shared work

- For `:Quest DEV-42 triage`, record the analysis and choose **Delegate**. Prepare a handoff if needed. Assign in Jira yourself. Choose **Record confirmed assignment** and enter Hakim. Your work closes locally and the evidence stays available.
- Search DEV-42 in `:Quest`. In the detail panel use `r` to start a review with the original summary. The existing review inbox supplies possible matches by ticket in the title. Verify the repository. You can also supply a PR number or URL. Use **Record review** after checking the outcome. A linked review after delegation earns Full circle.
- Use `f` for support, `p` to pin history and Enter to resume open work. Use `l` to activate an implementation in another local Git project. Confirm the destination before copying the summary. Each checkout keeps its own stage, branch and HEAD. Existing work retains its summary.
- For research only use `:Quest DEV-42 investigation` and **Finish investigation**. For separate work on a completed ticket give a new reference, for example `:Quest DEV-42 support rollout`. A role and reference identify a responsibility within a project and ticket.
- The list shows up to 60 matches per project. Detail shows the latest 30 events and up to eight linked responsibilities. Progress totals include every project and follow you across companions. Each rewarded step pays once per quest. Each 100 XP adds a level. Companion affinity remains separate.

## Context and privacy

Ticket, reference, role, revision and the user-written summary can go to your chosen provider when preparing a quest skill or a matching implementation draft. Keep secrets out of those fields. Private notes, owner and terminal output stay out of this context. Skill prompts are editable before submission. Git drafts use the configured provider and existing Git context. The local database and backups contain plaintext, including your notes. Root paths are hashed. Moving a checkout changes its project key.

```lua
vim.g.yggdrasil_draft_style = {
  ["/path/to/project"] = { commit = "Short imperative subject", pr = "Include rollout risks" },
}
vim.g.yggdrasil_ask_vibe = true -- optional prompt, off by default
vim.g.yggdrasil_task_history = true -- optional, last 200 outcomes across projects
```

## Storage

Open `:YggStorage` for the database, reusable space, snapshots, voice cache and eligible records. Press `p` for a fresh preview, `b` for a verified backup or `c` to confirm one cleanup batch. Manual cleanup takes a backup first. Voice cache pruning stays in `:Voice prune`.

Once a day during idle time, the worker removes up to 500 expired task records and 500 transient events. Notes and test attempts on unpinned quests become eligible 30 days after closure and at least 30 days after the event. Open and pinned quests retain all events. Summaries, handoffs, decisions and XP persist. SQLite reclaims pages incrementally each week. On the first maintenance run and every 30 days the worker checks the database and makes a verified snapshot. The latest three snapshots share one rotation.

The file is `stdpath("state")/yggdrasil/campaign.db`. Use `:echo stdpath('state')` to locate it. Keep an independent copy of a verified snapshot before moving machines. For recovery close every editor, move the existing database and any matching WAL and SHM files together to a safe folder, then copy a verified snapshot into place as `campaign.db` and reopen Neovim.

```lua
vim.g.yggdrasil_event_days = 30
vim.g.yggdrasil_task_days = 30
vim.g.yggdrasil_campaign_mb = 500
vim.g.yggdrasil_audio_mb = 1024
```

These size thresholds trigger warnings in Storage. They never force deletion of permanent history, recorded clips or live voice lines. Snapshot space is reported separately.
