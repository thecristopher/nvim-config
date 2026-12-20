---
name: architecture-review
description: Compare architecture options before a design decision, including migration cost, operational ownership and an ADR draft.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

Start with a concrete decision and verified constraints. Trace the present request or event path, ownership, persisted data and update boundaries through actual repositories. Identify clients that release independently. Separate current dependencies from inferred ones.

Compare the smallest viable change, continued operation as-is and any credible alternative against the same drivers. Include contract compatibility, failure isolation, migration cost, observability and operating ownership. Use measured numbers where available and flag assumptions that could change the recommendation.

Draft an ADR with context, options, choice, consequences and revisit triggers. Break the migration into independently verifiable steps, including mixed-version behavior, consumer signoff and a rollback point. Leave ticket creation and implementation out of this assessment.

Finish with the architecture-review result. Mark incomplete investigations blocked when required evidence is missing.
