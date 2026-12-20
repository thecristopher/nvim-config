---
name: release-check
description: Assess readiness before a release across repositories, environments and dependencies. Produce a go or hold recommendation without deploying.
---

Read [the result contract](../RESULT.md). Pin target environment, current deployment and candidate revisions. Trace each ticket through required PRs, merge status, build artifact and checks for the exact revision. Separate branch state from deployed state.

Check configuration keys across affected variants without exposing values, migration ordering, backward compatibility during mixed versions, dependencies, approvals, freeze windows and QA evidence. For each missing dependency state the affected consumer and required action. Include canary or rollout order, owner if known, observable stop criteria, rollback target and any irreversible migration.

Return go only when all required gates have evidence. Otherwise return hold with blockers and unknowns separated. Include post-deploy checks with expected signals and observation windows. No release, tag, deployment or external update is performed. Finish with the verdict for release-check.
