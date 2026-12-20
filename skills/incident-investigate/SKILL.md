---
name: incident-investigate
description: Investigate a reported operational incident or OPS ticket using read-only telemetry, deployments and configuration. Produce a timeline and mitigation options.
---

Read [the result contract](../RESULT.md). Confirm affected service, environment, account, region and time window. Limit queries to the affected scope and existing authorized observability sources. Keep sensitive payloads, credentials and customer identifiers out of output.

- Establish the baseline and current symptom. Compare counts with denominators, time zones, retries, delivery lag and missing telemetry. Identify the first and last observed impact and gaps in collection.
- Correlate release revisions, config differences and dependency health against that interval. For each hypothesis give supporting evidence, disconfirming evidence and a discriminating read-only check. State explicitly when the cause is unknown.
- Return a UTC timeline, observed scope, current state and confidence. Separate proposed mitigation, rollback conditions and recovery checks from longer-term corrective work. Draft a short stakeholder update and evidence links without sending them.

Do not replay jobs, change infrastructure or publish. Finish with the result for incident-investigate.
