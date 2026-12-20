---
name: test-plan
description: Design regression scenarios and QA coverage for a ticket, feature or change before execution.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

Extract testable criteria, affected contracts, supported variants and known failure modes. Trace at least one adjacent consumer for shared paths. Map existing tests to those requirements and identify what remains uncovered.

For each high-impact gap give preconditions, synthetic fixture, steps, observable expected behavior, cleanup and appropriate layer. Include invalid input, retries, concurrency and mixed versions only where the change makes those relevant. Separate deterministic checks from staging-only checks.

Rank by risk and distinguish release gates from useful follow-up. Deliver a plan, explicitly marking unexecuted cases. Do not alter environments or report planned tests as passing.

Finish with the test-plan result. Mark incomplete investigations blocked when required evidence is missing.
