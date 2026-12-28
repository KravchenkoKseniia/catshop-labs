# Promotion

**Image**

```
ghcr.io/kravchenkoksenia/catshop-lab-05@sha256:4cfe84eca33b628be3a69ccb25185710f7291f5d17e515c21ff4a37eb5641f09
```

Built once from commit `c1cfe60` and resolved by digest in the `resolve` job. Both environments got this exact digest.

**Deployments** (from the Environments page)

| environment | URL | deployment | `/version` digest |
|---|---|---|---|
| integration | https://grizik.tech/KravchenkoKseniia/integration/ | [8613237850](https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/49903310045/job/153797052295) | `sha256:4cfe84ec…5641f09` |
| prod | https://grizik.tech/KravchenkoKseniia/prod/ | [8613265743](https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/49903310045/job/153797877372) | `sha256:4cfe84ec…5641f09` |

**The run that put them there:** https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/49903310045

In that run `prod` waited for my approval, and both deploy jobs checked that `/version` reports the same digest.

Later runs rebuild the image, so the digest on the server can be newer than the one here. This file describes run 49903310045.
