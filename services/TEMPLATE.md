[Homelab](../README.md) / Service notes

# Service name

<!-- Copy to services/<name>/README.md, update the home link to ../../README.md and replace the prompts. Keep secrets, live URLs and backup contents outside Git. -->

**Status** · Planned / installed / running / retired. Record the last verification date and any important untested assumption.

## Purpose and access

Who needs this service? How do they reach it and sign in? Which accounts may administer it? Link to the shared access guide and document only the service-specific choices.

## Deployment

- **Version** · Record the tested image or package, source and update policy.
- **Prerequisites** · List dependencies, storage, ports and prerequisites for safe startup.
- **Install** · Give the order, working directory and expected outcome. Link sanitized configuration and upstream instructions. Use placeholders in `.env.example`.

## Data and recovery

| Data | Location and owner | Backup method | Restore order |
| --- | --- | --- | --- |
| Configuration and secrets | | | |
| Application files | | | |
| Database, if present | | | |

Describe how to restore into an isolated copy, verify a known record and return to the last working setup. Record which files are safe to regenerate.

## Verification

| Check | Expected result | Observed result and date |
| --- | --- | --- |
| First login and core action | | Pending |
| Unattended boot | | Pending |
| Restore from another device | | Pending |

## Troubleshooting and removal

Record the symptom, test, fix and evidence. Mark unconfirmed causes as open. Explain how to stop the service, remove its route and retain recoverable data.
