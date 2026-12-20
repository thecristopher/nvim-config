---
name: pr-review
description: Verify a GitHub PR at a pinned revision, assess ticket coverage and prepare findings or recheck previous findings after changes.
---

Read [the result contract](../RESULT.md). Apply the local review checklist and style in ~/.claude/skills/pr-review/SKILL.md and its adjacent PSL checks if available. Use these refinements for revision handling and publication.

Resolve owner, repository, PR number, base and head SHAs together. Inspect the merge-base diff and files at those revisions. Read through the GitHub API or git show on fetched objects. Avoid creating, checking out or deleting local branches. Use tests only when they can run on that head without disturbing the user's checkout. Disclose coverage gaps.

Review callers, failure handling, compatibility, rollout and linked ticket criteria individually. In --delta mode require the previous reviewed SHA, inspect its delta and revisit dependent paths. In --recheck mode map prior findings to resolved, partial, outstanding or unverified and identify new findings. Avoid repeating posted feedback.

Every finding needs path, line, scenario, impact and correction. Distinguish must fix, should fix and nit. Give checked-and-fine evidence and gaps. Recommend request_changes for must fix, comment for should fix or incomplete coverage, approve otherwise. Provide the report locally and draft concise English comments. Share externally only on explicit approval. Before posting, recheck the head, bind the review to the verified commit and refresh changed findings if it moved. Use only valid diff lines for inline comments.

Include pr, verdict and published in the pr-review result.
