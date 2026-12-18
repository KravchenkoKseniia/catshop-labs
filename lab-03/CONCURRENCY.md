# Concurrency

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
```

**Group on the ref:** a push to `lab-03` (`refs/heads/lab-03`) and the PR #3 check (`refs/pull/3/merge`) are in different groups, so they never cancel each other.

**`cancel-in-progress` only for PRs:** a PR check doesn't push (`push: false`) and skips `qa`, so cancelling a stale one loses nothing. A push run publishes to GHCR and then runs QA on that digest. If it were cancelled between those two steps, an untested image would stay in the registry, so push runs queue instead.

## Cancelled run

Two empty commits pushed 5s apart, so both PR checks landed in the `refs/pull/3/merge` group:

| | run | commit | result |
|---|---|---|---|
| cancelled | https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/49871945090 | `2c213cc` | `cancelled` (test, build) |
| cancelled it | https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/49871972322 | `07c03af` | `success` |

**Why it was safe:** the cancelled run was a PR check, so nothing was pushed to GHCR. The newer check tests a commit that already includes the old one.
