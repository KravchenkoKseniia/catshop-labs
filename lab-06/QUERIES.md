# Queries

Run in https://grizik.tech/obs/vmui/ on 2026-12-17 at 20:55 UTC, after about 6 minutes of test traffic I sent with `curl`. Integration got `/cats`, `/visits`, `/whoami` and `/ready`, plus a `/boom` (500) and a typo (404) every third round. Prod got `/cats`, `/whoami` and `/health`, plus `/boom` and a typo every tenth round.

Every query uses `sum by (env)`, so the two copies are added together. Without that you get one answer per copy, and neither of them is the environment.

## 1. Error rate by environment

What share of requests ended in a 5xx?

```promql
sum by (env) (rate(app_errors_total{student="KravchenkoKseniia"}[5m])) / sum by (env) (rate(app_requests_total{student="KravchenkoKseniia"}[5m]))
```

```
{env="integration"} = 0.0444   → 4.4 %
{env="prod"}        = 0.0196   → 2.0 %
```

Only the `/boom` calls count. The typos answered 404 and did not move `app_errors_total`.

## 2. p95 latency

How slow is the slowest 5 % of requests?

```promql
histogram_quantile(0.95, sum by (le, env) (rate(app_request_seconds_bucket{student="KravchenkoKseniia"}[5m])))
```

```
{env="integration"} = 0.0728   → 72.8 ms
{env="prod"}        = 0.0017   → 1.7 ms
```

## 3. My own question: how much of the traffic has to wait for the database?

`/visits` and `/ready` are the only routes that talk to Postgres.

```promql
sum by (env) (rate(app_requests_total{student="KravchenkoKseniia", route=~"/visits|/ready"}[5m])) / sum by (env) (rate(app_requests_total{student="KravchenkoKseniia"}[5m]))
```

```
{env="integration"} = 0.407   → 40.7 %
{env="prod"}        = 0       → 0 %
```

This also explains query 2. Per route, integration's p95 is `/cats` ≈ 1.0 ms, `/ready` ≈ 95 ms and `/visits` ≈ 127 ms. Integration is "slow" because 40 % of its requests go to the database, not because the same code runs slower there.

## Check: is everything scraped?

```promql
scrape_samples_scraped{student="KravchenkoKseniia"}
```

```
{env="integration", copy="0"} = 144
{env="integration", copy="1"} = 142
{env="prod",        copy="0"} = 144
{env="prod",        copy="1"} = 106
```
