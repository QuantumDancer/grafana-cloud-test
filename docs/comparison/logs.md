# Logs

Scores: F3, F4. Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Storage and query | Loki, LogQL (Explore, Logs Drilldown) | TODO(dash0-live) (MCP `getLogRecords`, `sql` on `logs`) |
| Trace correlation | Trace id in log, jump to Tempo from the log line | TODO(dash0-live) (MCP `getLogCorrelations`) |
| Pattern detection, volume reduction | Query patterns, Adaptive Logs (`gcx logs adaptive`) | TODO(dash0-live) |
| Backend logs | OTLP only; the pod scrape drops the backend (ADR-0004) so each line exists once | Same single OTLP path (#6) |
| Other pod logs (Postgres, Alloy, cert-manager, load generator, browser loops) | Pod scrape via `podLogsViaLoki` | Same scrape, converted to OTLP by the chart |

Research: [logs dual ingestion](../research/logs-dual-ingestion-otlp-vs-pod-scrape.md), [ADR-0004](../adr/0004-one-ingestion-path-per-signal.md).

GC: a LogQL probe `{service_name="spyglass-backend"} |~ "payment|Payment"` over 1 hour returned 0 streams through
`gcx logs query -d grafanacloud-logs`. The message wording of the simulated payment failure is unverified, so this is
not evidence that F3 does not log. TODO(dash0-live) / agent: find the real message text in the backend source and re-run.

## 2. Planted faults

### F3 Checkout errors

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(agent): re-run the log query with the real message (see above) | TODO(dash0-live) |
| Where | Application Observability logs panel, or Loki `{service_name="spyglass-backend"} \| level="error"` | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F4 Memory leak and restart

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Indirectly: the restart shows as a pod log gap and a kubelet event, no application error is logged | TODO(dash0-live) |
| Where | Kubernetes cluster events (Loki), backend log stream gap | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

- Application Observability's logs panel leaks its own `line_format` template in the Grafana UI (Grafana-side defect,
  `.scratch/grafana-cloud-stack/issues/28-app-o11y-logs-line-format-leak.md`). TODO(dash0-live) to compare readability.
- Adaptive Logs (drop and sample by pattern): TODO(dash0-live) to confirm whether Dash0 has an equivalent (spam filters exist as a provider resource).

## 4. Onboarding effort

- Grafana Cloud: destination in the chart, nothing else.
- Dash0: same chart; pod logs and events need `dash0` in each feature's explicit `destinations` list.
  **Surprise:** `dash0_logs_enabled=false` is per destination, so it drops the backend's OTLP logs too, not only pod logs (#6).
  Dash0 also receives the `database_observability` log lines (no per-integration split).

## 5. Operator findings

TODO(operator)
