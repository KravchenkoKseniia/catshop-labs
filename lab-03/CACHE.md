# Cache — cold vs warm

Same workflow (`catshop-lab-03.yml`), same commit, same jobs (test, build, report, qa), both started
by `workflow_dispatch` on `lab-03`. All repository caches were deleted (`gh cache delete --all`)
right before the cold run.

| | cold | warm |
|---|---|---|
| run | https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/46932877092 | https://github.com/KravchenkoKseniia/catshop-labs/actions/runs/46933020930 |
| pip cache | `Cache not found` | `Cache restored from key: pip-Linux-py3.13-3fe842f2…` |
| Docker layers | 0 `CACHED` | 7 `CACHED` |
| `build-and-test / test` | 12s | 8s |
| `build-and-test / build` | 41s | 29s |
| `qa / qa` | 40s | 33s |
| **whole run** | **105s** | **80s** |

**Saved: 25s per run (−24%).** Most of it is the layer cache: `build` went from 41s to 29s
because `pip install` inside the image was `CACHED` instead of downloading and installing again.
The pip cache saved ~4s on `test`.
