---
name: release-verify
description: Verify an actual deployment against the intended release, symptoms and telemetry after rollout.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

Identify the target environment, brands, rollout start, expected revisions, artifacts and acceptance criteria. Verify the deployed image or resource on each target and compare configuration without disclosing values. A merge or a green pipeline alone does not prove deployment.

Compare pre-release and post-release windows using the same denominator. Include exposure, telemetry delay, traffic, rollout percentage, regressions and the original symptom. If users have not exercised the path, leave recovery unverified. Distinguish partial rollout from a defect in the candidate.

Return verified, regression or incomplete with evidence per gate. For an active regression give containment options and the applicable rollback criteria. Provide an unsent Jira update and remaining checks. Avoid synthetic production writes, redeploys or rollbacks.

Finish with the release-verify result. Mark incomplete investigations blocked when required evidence is missing.
