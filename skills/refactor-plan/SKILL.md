---
name: refactor-plan
description: Plan a behavior-preserving refactor with checkpoints for compatibility, testing and rollback.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

State the maintainability problem and the observable behavior that must stay fixed. Inventory public callers, documented contracts, error behavior and variant-specific paths. Expose hidden dependencies such as startup order, caches or persisted state.

Propose characterization tests before structural changes. Sequence small steps with independently passing gates, old and new callers, compatibility shims only where needed, deletion criteria and a rollback route. Keep functional changes in a distinct proposal.

Deliver a file-level plan and signals that would make the work unjustified. Do not perform the refactor.

Finish with the refactor-plan result. Mark incomplete investigations blocked when required evidence is missing.
