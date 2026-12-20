---
name: ticket-implement
description: Implement an approved ticket plan in local clones, preserving shared callers and measuring regressions before handoff.
---

Read [the result contract](../RESULT.md). Apply the local clone, confirmation, testing and handoff workflow in ~/.claude/skills/ticket-implement/SKILL.md if present. Apply the following checks before adopting a plan.

1. Compare the Desk or Jira plan against the ticket key, updated timestamp, latest comments, PR feedback and repository base revisions. A stale plan, unresolved blocker or verdict other than fix requires reassessment. Explain material changes and resolve conflicting requirements before coding.
2. Confirm the intended repositories and branches. Preserve local changes. Create new branches without tracking the deployment base. For existing branches verify tracking and history without resetting them. Record the baseline tests, lint and relevant known failures.
3. Trace shared callers and variants. Pin unaffected behavior with tests before editing shared logic. Adapt to moved paths or equivalent helpers and document the adjustment. Consult the user for changes to public contracts, scope or architecture.
4. Implement the narrowest agreed change. Run regression checks and the full applicable suites. Compare failures to baseline and investigate the delta. Keep unrelated fixes separate. Review every changed hunk and new file for reach, scope and acceptance coverage.
5. Hand back paths, branches, before/after results, unmet criteria and staging checks. Leave commits, pushes and PR creation to the user's flow. Never call partially implemented work complete.

End with the ticket-implement result including ticket.
