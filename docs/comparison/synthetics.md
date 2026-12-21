# Synthetics

Scores: F4 (availability blips only). Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| HTTP checks from multiple locations | Synthetic Monitoring HTTP check | Dash0 synthetic check (`dash0_synthetic_check`, [`dash0-provider`](../research/dash0-provider.md)), TODO(dash0-live) |
| Browser checks | Synthetic Monitoring browser check (k6 browser) | **no equivalent** |
| Scripted (k6) checks | Synthetic Monitoring scripted check | **no equivalent** |
| Load testing | Cloud k6 (`grafana_k6_load_test`) plus the in-cluster k6 load generator | **no equivalent** (the in-cluster generator is backend neutral and feeds both) |
| Check failure investigation | SM dashboards, alerts | MCP `getFailedChecks`, `getFailedCheckDetails`; TODO(dash0-live) |

GC: `gcx synthetic-monitoring checks list` returns two checks. `shop-health`: HTTP GET `https://shop.rottlr.de/api/health`,
every 5 min from Frankfurt and Paris, timeout 3 s, alerting sensitivity none. `shop-homepage-browser`: browser check,
every 15 min from Frankfurt.

## 2. Planted faults

### F4 Memory leak and restart

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Only if a restart coincides with a probe. TODO(operator) (look for failed `shop-health` runs around the restart; health does no DB work) | TODO(dash0-live) |
| Where | SM check dashboard, probe success over time | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

No other fault is visible to synthetics: health does no DB work, so F1 and F2 cannot trip it.

## 3. Gaps ("no equivalent")

- Browser, scripted and k6 checks have no Dash0 counterpart (finding). Only HTTP checks can be compared.
- Dash0 check locations: `de-frankfurt` and `be-brussels` (Dash0 has no Paris; ids from `/api/synthetic-checks/locations`, see #9). The check also matches Grafana's plain GET (no trace headers) and 2xx assertion.

## 4. Onboarding effort

- Grafana Cloud: `infra/30-grafana-cloud/synthetic-monitoring.tf` (installation, two checks, publish token). All IaC. The browser check runs async (`.scratch/.../26-sm-browser-check-async.md`).
- Dash0: optional `dash0_synthetic_check` in `infra/35-dash0` (#9, Could tier). TODO(dash0-live) whether it exists in this window.

## 5. Operator findings

TODO(operator)
