# Alerting

Scores: F1, F3, F4. Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Rule engine | Grafana-managed alerting (Prometheus and Loki rules), IRM routing | Dash0 check rules and notification channels (`dash0_notification_channel`; operator CRDs, [`dash0-provider`](../research/dash0-provider.md)); TODO(dash0-live) |
| Prebuilt rules | Kubernetes Monitoring alerts, Asserts base rules, Frontend and SM alert presets | TODO(dash0-live) |
| SLOs | Grafana SLO | Dash0 SLOs (MCP `listSlos`, `getSlo`); TODO(dash0-live) |
| Anomaly and forecast alerts | ML plugin, needs history | TODO(dash0-live); likely inactive in window |
| Failed-check view | n/a | MCP `getFailedChecks` |

GC: `gcx alert rules list` returns 297 rules. Their names are the Asserts base rules (`AssertsBaseError`, `AssertsBaseLatency`,
`AssertsBaseSaturationMemory`, ...) and unrelated homelab rules; none mentions `spyglass` or `shop`. **This repo defines no custom alert
rules for the Shop** (no alert resources in `infra/30-grafana-cloud`), and the shop health check has alert sensitivity none.
So alerting here means: do the built-in rules fire for the faults, not "did our rule fire".

## 2. Planted faults

### F1 Slow search

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) (expected no: nothing is slow) | TODO(dash0-live) |
| Where | Asserts latency insights | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F3 Checkout errors

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) (error ratio about 0.6 % may stay below Asserts error thresholds) | TODO(dash0-live) |
| Where | Asserts `AssertsBaseError*` instances (`gcx alert instances`) | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F4 Memory leak and restart

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) (`AssertsBaseSaturationMemory`, KubePodCrashLooping-style rules if enabled) | TODO(dash0-live) |
| Where | Kubernetes Monitoring alerts tab, alert list | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

TODO(dash0-live): list any Grafana alerting feature (IRM on-call, silences, grouping) that Dash0 lacks, and anything Dash0 has on top.

## 4. Onboarding effort

- Grafana Cloud: nothing to do for built-in rules; custom rules are not IaC-managed here.
- Dash0: TODO(dash0-live) whether any rule is on by default; creating a rule by hand versus provider resource.

## 5. Operator findings

TODO(operator)
