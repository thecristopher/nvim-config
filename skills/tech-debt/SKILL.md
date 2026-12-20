---
name: tech-debt
description: Prioritize maintainability work using recurring defects, repeated changes and operational evidence.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

Choose the repository, component and history window. Connect concrete incidents, recurring workarounds, flaky tests or repeated cross-file edits to the code path causing friction. Verify whether existing abstractions or planned work already address it. Treat churn, size and complexity as leads only.

For each supported item give evidence, affected consumers, consequence of waiting, confidence, approximate effort and a small reversible first change. Rank by user impact, recurrence and cost to remediate. Explain tradeoffs without a synthetic precision score.

Return a short backlog proposal with measurable completion criteria and a reason for deferring weaker candidates. Do not file tickets or edit the repository.

Finish with the tech-debt result. Mark incomplete investigations blocked when required evidence is missing.
