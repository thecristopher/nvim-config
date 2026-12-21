# Repository checks

Apply checks only where the PR touches the behavior. Verify repository conventions before making a finding. Do not print environment values, cookies, tokens or credentials.

## Phoenix UI repositories

- Environment variables: compare the affected brands across production, staging and staging2. Confirm intentional differences against the deployment flow before calling an omission a defect.
- Cookie domains: check which hosts can read, update and remove the cookie, including cookies left by the previous release.
- Release versions: inspect how `shared-config/<environment>/<brand>.json` triggers rebuilds. Confirm which changes belong in this PR and which belong to the release step.
- Sagas: follow early returns through success and failure dispatches. Check newly connected saga imports for cycles.
- Authentication: trace token refresh, anonymous fallback and Redux authentication state together. Verify signed in and anonymous paths and behavior with existing cookies or cached bundles.

## All repositories

- Check coordinated releases and code freezes when the PR or ticket mentions them. Report the dependency without treating it as permission to merge.
- For a credential exposure, identify the location and required removal and rotation without reproducing the value.
- Check changed API contracts against actual callers, migrations against old data, and configuration against the environments that consume it.
