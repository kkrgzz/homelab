[Homelab](../README.md) / Service notes

# Service name

<!-- Copy this template into a service directory, update the home link to ../../README.md and replace the prompts with observations from the deployment. -->

**Status** · Planned

## Why I run it

What does it do, who needs it and what can safely stop working if it fails?

## Deployment

Record the tested version, dependencies, storage requirements and sanitized configuration. Include a link to the upstream instructions. Publish placeholder values in `.env.example` and keep real credentials elsewhere.

## Access and data

| Resource | Who needs access? | Read or write? | What survives a rebuild? |
| --- | --- | --- | --- |
| Application | | | |
| Persistent data | | | |
| Backups | | | |

## Verification

What did I test after startup and after reboot? Record the expected result, actual result and test date.

## Recovery and removal

Which files and database exports must be restored together? How can I test that on a separate instance? What should I preserve before removing the service?

## Troubleshooting

Record the symptom, competing explanations, test, fix and evidence that the fix worked. Leave the cause open if it hasn’t been confirmed.
