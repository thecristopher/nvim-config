---
name: ticket-verify
description: Compare a ticket and its approved plan against an implementation, linked PRs and optional staging evidence to decide QA readiness.
---

Read [the result contract](../RESULT.md). Verification is read-only. Record the ticket revision, later clarifications, exact code revisions and environment inspected. Use the scope requested, including `--staging` when supplied.

Map each criterion to observable behavior, code evidence and a test or observation. Use pass, fail or unverified per criterion. Distinguish tests merely present from tests actually run. Inspect related product variants, older callers and rollout dependencies. If staging was requested, compare the deployed version and configuration to the revision under review. An absent deployment is a gap in verification.

Give QA the setup, input, expected outcome and regression cases for other affected products. State ready only when required evidence passes. Use hold for confirmed blockers or incomplete for missing required evidence. Report the ticket and verdict for ticket-verify. Do not change Jira, merge or deploy.
