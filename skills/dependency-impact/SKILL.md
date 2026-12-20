---
name: dependency-impact
description: Assess upgrading or replacing a package across repositories and identify breaking changes and rollout requirements.
---

Read [the result contract](../RESULT.md). Use authorized read-only evidence and disclose unavailable sources.

Resolve the exact installed and target versions from manifests and lockfiles. Distinguish direct, transitive and peer dependencies. Check the supported runtime, build tool, platform and package manager constraints in CI. Consult primary release notes for the full version range when available.

Trace affected imports, public exports, config, generated artifacts and runtime assumptions to specific consumers. Separate documented breaking changes that apply from changes irrelevant to actual usage. Flag uncertain compatibility when the source or consumer is inaccessible.

Return a per-consumer compatibility table, upgrade order, pin or rollback strategy and required validation. Leave versions and lockfiles untouched.

Finish with the dependency-impact result. Mark incomplete investigations blocked when required evidence is missing.
