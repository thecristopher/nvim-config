---
name: ticket-analyze
description: Analyze a Jira ticket, investigate affected repositories and delivery path, and recommend an owner and priority from verified evidence.
---

Read [the result contract](../RESULT.md). Use ~/.claude/skills/ticket-analyze/SKILL.md and its resources when present. Preserve Desk mode and its exact output shape. In interactive mode default to analysis. Only take ownership, transition or publish when the user explicitly requests those operations. Preview and quick modes are read-only.

- Use --quick for a preliminary scope and next checks, --preview for full read-only analysis, --mine to plan the user's own work and --refresh to reassess an existing plan against updated comments, branches and deployments.
- Verify scope, current ticket revision, relevant comments and in-flight work. Record analysis time and the exact SHA per repository. Verify production separately where relevant. Identify consumers, affected variants, compatibility constraints and deployment order with concrete references.
- Distinguish unknown workload from zero. The legacy dev_load.sh can convert failed PR searches into empty lists. Independently verify zeroes, pagination and search errors before using a count. Treat missing or capped data as partial. Recommend from verified familiarity and active workload, disclosing uncertainty.
- Give the preferred fix, alternatives, test plan, acceptance criteria, rollout, ownership and priority. Distinguish confirmed facts and hypotheses. Mark unresolved scope as needs info. Preserve the evidence for the implementer. Draft external comments separately.

Finish interactive replies with the ticket-analyze result, including ticket and known priority and developer.
