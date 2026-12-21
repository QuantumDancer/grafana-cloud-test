# Kubernetes

Scores: F4 (memory leak, liveness restart). Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Curated cluster / namespace / workload / node / pod views | Kubernetes Monitoring app, with drill-down and recommended alerts ([research](../research/grafana-cloud-kubernetes-monitoring.md) section 1) | TODO(dash0-live) (MCP `getK8sPods`; Dash0 Kubernetes views need `k8s.pod.uid`, which Alloy-scraped data lacks, see [`dash0-mcp-check`](../research/dash0-mcp-check.md)) |
| Data source | k8s-monitoring chart 4.6.4 via Alloy: kube-state-metrics, cAdvisor, kubelet, node exporter, cluster events | Same Alloy fan-out (Prometheus converted to OTLP); optional Dash0 operator (#10) gives native `k8s.*` OTel metrics ([`dash0-operator`](../research/dash0-operator.md)) |
| Resource efficiency, cost (OpenCost), energy | Yes, in the app ([research](../research/grafana-cloud-opencost-cost-metrics.md)) | TODO(dash0-live), expected **no equivalent** for cost and energy |
| ML predictions / outlier pods | Yes, Cloud-only; needs history | TODO(dash0-live); likely **no equivalent** |
| Events | Loki events via the chart | TODO(dash0-live) (events arrive as logs) |

GC: jobs reporting for this cluster, `count by (job)(up{k8s_cluster_name="spyglass"})`: kube-state-metrics 1,
kubelet 2, cadvisor 2, resources 2, opencost 1, db-o11y 1. `count(kube_pod_info)` = 22 pods.

## 2. Planted faults

### F4 Memory leak and restart

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes. GC: `sum by (pod)(kube_pod_container_status_restarts_total{namespace="shop",container="backend"})` returned 1 restart on the current backend pod. | TODO(dash0-live) |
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

TODO(operator)
