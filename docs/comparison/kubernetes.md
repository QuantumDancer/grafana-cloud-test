# Kubernetes

Scores: F4 (memory leak, liveness restart). Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Curated cluster / namespace / workload / node / pod views | Kubernetes Monitoring app, with drill-down and recommended alerts ([research](../research/grafana-cloud-kubernetes-monitoring.md) section 1) | TODO(dash0-live) (MCP `getK8sPods`; Dash0 Kubernetes views need `k8s.pod.uid`, which Alloy-scraped data lacks, see [`dash0-mcp-check`](../research/dash0-mcp-check.md)) |
| Data source | k8s-monitoring chart 4.6.4 via Alloy: kube-state-metrics, cAdvisor, kubelet, node exporter, cluster events | Same Alloy fan-out (Prometheus converted to OTLP); optional Dash0 operator (#10) gives native `k8s.*` OTel metrics ([`dash0-operator`](../research/dash0-operator.md)). Measured 2026-12-21 with `count(count by (otel_metric_name)({otel_metric_name=~"k8s\\..*"}))`: Alloy only 0 `k8s.*` names (68 `kube_*`, 21 `container_*`); operator 67 `k8s.*` plus 10 `container.*` (kubeletstats), and Alloy's `kube_*` stop at 15:31 when the operator takes over |
| Resource efficiency, cost (OpenCost), energy | Yes, in the app ([research](../research/grafana-cloud-opencost-cost-metrics.md)) | TODO(dash0-live), expected **no equivalent** for cost and energy |
| ML predictions / outlier pods | Yes, Cloud-only; needs history | TODO(dash0-live); likely **no equivalent** |
| Events | Loki events via the chart | Logs. Alloy path: `log_attributes['job']='integrations/kubernetes/eventhandler'`, one record per event once `clusterEvents.clustering` is set (2026-12-21, 15:20–15:29 UTC: 10 bodies, each once; Grafana Cloud 10). Operator path: `event_name='k8s.event'` with structured `k8s.event.uid`, `k8s.event.reason`, `k8s.object.kind` (174 records in 15:31–15:47, 171 distinct uid+count; the rest are `FailedScheduling` series updates) |

GC: jobs reporting for this cluster, `count by (job)(up{k8s_cluster_name="spyglass"})`: kube-state-metrics 1,
kubelet 2, cadvisor 2, resources 2, opencost 1, db-o11y 1. `count(kube_pod_info)` = 22 pods.

## 2. Planted faults

### F4 Memory leak and restart

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes. GC: `sum by (pod)(kube_pod_container_status_restarts_total{namespace="shop",container="backend"})` returned 1 restart on the current backend pod. | Yes, with the operator: `max by (k8s_pod_name, k8s_container_name)({otel_metric_name="k8s.container.restarts", k8s_namespace_name="shop"})` = 1 for `backend` on `spyglass-backend-6fd7b4f66b-k6xl6` (liveness kill at 15:34 UTC, 2026-12-21). Alloy-only path not measured. |
| Where | Kubernetes Monitoring, workload `backend` (restarts, memory); restarts also in the raw metric | TODO(dash0-live) |
| Time to noticeable | TODO(operator) (the leak is 2 MiB/min, restart after the liveness probe fails) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

- Cost monitoring and energy views: Grafana Cloud only so far. TODO(dash0-live) to confirm.
- ML-based outlier pods and predictions: need history, probably inactive in the window (caveat in the index).

## 4. Onboarding effort

- Grafana Cloud: one `k8s-monitoring` Helm release from `infra/40-platform`, destinations from the `30-grafana-cloud` outputs. All IaC.
- Dash0: the same release gains a `dash0` OTLP destination (gated by `DASH0_ENABLED`). **Surprise:** metrics are not routed
  to an OTLP destination by default. Every feature needs an explicit `destinations` list (`[grafanaCloudPrometheus, dash0]`
  and so on), otherwise only application observability reaches Dash0 (#6, `gh issue view 6 --comments`).
- Alloy-scraped Prometheus metrics arrive without `k8s.pod.uid` unless the destination sets
  `processors.resourceAttributes.useDefaultRemoveList: false`, so Dash0's Kubernetes views may be sparse. TODO(dash0-live) to record what shows.

## 5. Operator findings

One session on 2026-12-21 (operator chart 0.166.0, `DASH0_OPERATOR_ENABLED=true`, #10), compared with the
Alloy-only baseline taken 15:20 UTC the same day. Dataset `spyglass`, Dash0 MCP.

- `getK8sPods` (last 10–15 min): Alloy only 20 pods; operator 36 pods. The operator adds pods Alloy's
  Dash0 data never named (cert-manager, cnpg-system, node-exporter, kube-state-metrics, dash0-system).
  Neither setup gets RED metrics or dependencies in that view; every row is `healthy`.
- Kubernetes metrics: see the data-source row above. The operator's names are OTel semantic
  (`k8s.pod.cpu.usage`, `k8s.container.restarts`, `k8s.volume.available`, ...) instead of Prometheus
  `kube_*` / `container_*`.
- The operator also scrapes `prometheus.io/scrape` pods by default (`prometheusScraping.enabled` in
  every auto-created `Dash0Monitoring`). That adds metrics Alloy does not send to Dash0: 494 names
  matching `certmanager_.*|envoy_.*|watch_.*|rest_client_.*`, against 1 before.
- Pod logs: the same lines through either collector. 15:40–15:46 UTC per container, Dash0
  `count()` = `uniqExact(body, timestamp)` and equal to Grafana Cloud's `count_over_time` (k6-browser
  2160, k6 1080, envoy 41, alloy 35, frontend 20, alloy-operator 18, postgres 18, external-dns 6). The
  backend's stdout stays dropped (ADR-0004 filter): its logs arrive only over OTLP.
- Backend spans: one set per request. 15:40–15:47 UTC, 1852 `SERVER` spans in 1852 traces, all from
  `grafana-opentelemetry-java`; no injector webhook exists (only the CR webhooks).
- Footprint: the agent DaemonSet's init container requests 100m CPU. On two full `c5a.large` nodes
  (97–100 % CPU requested) both agent pods stayed `Pending`; Karpenter does not add nodes for
  DaemonSet pods. They scheduled only after the browser loops were rescheduled onto new nodes.
  No host-port conflict (`collectors.disableHostPorts`).

