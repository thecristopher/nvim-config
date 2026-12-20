# Portable workflows

The [skills directory](../../skills) belongs to this checkout. Use the files from Claude or Codex without replacing any personal skill. For example, in an AI panel with access to the config, ask it to read and follow `~/.config/nvim/skills/code-review/SKILL.md` with `--staged`. Keep [RESULT.md](../../skills/RESULT.md) alongside the skill folders when moving the bundle.

| Workflow | Scope |
| --- | --- |
| [ticket-analyze](../../skills/ticket-analyze/SKILL.md) | Investigate scope, priority, delivery and workload. Use `--preview` for read-only planning. |
| [ticket-implement](../../skills/ticket-implement/SKILL.md) | Revalidate the plan and compare test results against a baseline. |
| [code-review](../../skills/code-review/SKILL.md) | Inspect local work, the index or committed branch changes. |
| [pr-review](../../skills/pr-review/SKILL.md) | Review pinned revisions or recheck earlier findings. |
| [pr-fix](../../skills/pr-fix/SKILL.md) | Address agreed review threads locally and prepare replies. |
| [ticket-verify](../../skills/ticket-verify/SKILL.md) | Check acceptance criteria and QA readiness. |
| [release-check](../../skills/release-check/SKILL.md) | Check delivery order, required gates and rollback before release. |
| [incident-investigate](../../skills/incident-investigate/SKILL.md) | Assess operational impact, timeline and mitigations from read-only sources. |
| [release-verify](../../skills/release-verify/SKILL.md) | Verify an actual deployment against the intended release, symptoms and telemetry after rollout. |
| [architecture-review](../../skills/architecture-review/SKILL.md) | Compare architecture options before a design decision, including migration cost, operational ownership and an ADR draft. |
| [team-health](../../skills/team-health/SKILL.md) | Identify team delivery blockers, review bottlenecks and coordination risks across tickets, pull requests and releases. |
| [standup](../../skills/standup/SKILL.md) | Draft a daily or weekly update from verified engineering work, optionally covering the team with --team or a week with --weekly. |
| [tech-debt](../../skills/tech-debt/SKILL.md) | Prioritize maintainability work using recurring defects, repeated changes and operational evidence. |
| [repo-onboard](../../skills/repo-onboard/SKILL.md) | Map a repository for a new contributor and identify how to make and verify a first change. |
| [test-plan](../../skills/test-plan/SKILL.md) | Design regression scenarios and QA coverage for a ticket, feature or change before execution. |
| [refactor-plan](../../skills/refactor-plan/SKILL.md) | Plan a behavior-preserving refactor with checkpoints for compatibility, testing and rollback. |
| [dependency-impact](../../skills/dependency-impact/SKILL.md) | Assess upgrading or replacing a package across repositories and identify breaking changes and rollout requirements. |
| [postmortem](../../skills/postmortem/SKILL.md) | Draft a blameless incident review after stabilization from verified evidence and outstanding questions. |
| [sprint-plan](../../skills/sprint-plan/SKILL.md) | Propose a sprint scope against available capacity, priorities, dependencies and release constraints. |
| [knowledge-gap](../../skills/knowledge-gap/SKILL.md) | Find fragile ownership, missing runbooks and cross-training opportunities for an engineering service. |

The three ticket analysis, implementation and PR review instructions complement the corresponding personal Claude skills when installed. Calling an existing slash command directly still runs the installed copy. The portable files do not grant access to any service or change provider settings.

## Results

The Lua reader accepts a final `YGG_RESULT` line from any of these workflows. Summon reacts to the three existing named Claude skill events. A standalone text prompt or Codex reply needs its own provider event to trigger the same voice. A review verdict describes the recommendation and never posts it.

A malformed, blocked, cancelled, mismatched or failed result stays quiet. The Claude bridge preserves the result line on long reports. Legacy named skills can still use explicit review verdict lines, English or Spanish priority sections and implementation handoffs after edits. Older hooks with no transcript retain the edit-based fallback. Use the structured format when a turn may include both edits and questions.
