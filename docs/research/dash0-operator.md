# Dash0 Kubernetes operator (for ticket #10, Could tier)

Researched 2026-12-21 from the pulled chart (incl.
its `docs/`), a local `helm template` render (rendered from
a minimal values file), and operator Go source at tag `0.166.0`
(the operator repo).

## Chart and version

| | |
|---|---|
| Helm repo | `https://dash0hq.github.io/dash0-operator` (`helm repo add dash0-operator …`) |
| chart | `dash0-operator/dash0-operator` |
| latest | **chart `0.166.0`, appVersion `0.166.0`** (`helm search repo dash0-operator --versions`; 0.165.0, 0.164.0 before it) |
| requires | Kubernetes ≥ 1.25.16, Helm ≥ 3.14 |
| namespace (docs convention) | `dash0-system` |
| CRDs installed by chart | 13, incl. `Dash0OperatorConfiguration` (`operator.dash0.com/v1alpha1`), `Dash0Monitoring` (`operator.dash0.com/v1beta1`), plus IaC CRDs (dashboards, check rules, synthetic checks, …) |

Token kind: must be a **secret** token (`dash0_sk_…` or legacy `auth_…`), never public. Per the
2026-12-15 changelog, older operator releases reject `dash0_sk_` tokens — 0.166.0 is current, fine.
The per-session ingest token from #6 should do for export-only; `apiEndpoint`/`dash0Api` (for
operator-managed dashboards etc.) is not needed and would require API permissions — leave it unset.
Self-monitoring (default on) sends the operator's own telemetry to the first export — same token.
UNVERIFIED: whether an ingest-only token (no API scope) is sufficient for everything the operator
does at startup; docs say `apiEndpoint` is optional when an `endpoint` is set.

## Minimal install values (rendered successfully with `helm template`)

```yaml
# operator values (minimal)
operator:
  dash0Export:
    enabled: true
    endpoint: ingress.eu-west-1.aws.dash0.com:4317   # OTLP/gRPC; "starts with ingress., ends in dash0.com:4317"
    dataset: spyglass                                # dataset *identifier*, sent as Dash0-Dataset
    secretRef:
      name: dash0-authorization-secret
      key: token
  clusterName: spyglass          # optional → k8s.cluster.name; set to the real local.cluster_name (from 20-cluster output)
  instrumentation:
    enabled: false               # cluster-wide: no injector webhook at all (see below)
```

```sh
kubectl create namespace dash0-system
kubectl create secret generic dash0-authorization-secret -n dash0-system --from-literal=token="$DASH0_INGEST_TOKEN"
helm upgrade --install dash0-operator dash0-operator/dash0-operator \
  --version 0.166.0 -n dash0-system -f values.yaml --wait
```

(In this repo it would more naturally be a gated `helm_release` in 40-platform with a
`kubernetes_secret_v1`, fed from the Dash0 component's ingest-token output. The eu-west-1 gRPC host
above should be cross-checked against the parent's `dash0-ingestion.md`.)

Render evidence (manager container args, local `helm template` render):
```
--operator-configuration-endpoint=ingress.eu-west-1.aws.dash0.com:4317
--operator-configuration-secret-ref-name=dash0-authorization-secret
--operator-configuration-secret-ref-key=token
--operator-configuration-dataset=spyglass
--operator-configuration-cluster-name=spyglass
--operator-configuration-kubernetes-infrastructure-metrics-collection-enabled=true
--dash0-instrumentation-enabled=false
--dash0-otel-collector-otlp-grpc-host-port=40317
--dash0-otel-collector-otlp-http-host-port=40318
```
The chart-created config resource is named `dash0-operator-configuration-auto-resource` and is
overwritten from Helm values on every manager restart.

Equivalent manual CR (if not using `dash0Export` Helm values):
```yaml
apiVersion: operator.dash0.com/v1alpha1
kind: Dash0OperatorConfiguration
metadata:
  name: dash0-operator-configuration
spec:
  exports:
    - dash0:
        endpoint: ingress.eu-west-1.aws.dash0.com:4317
        dataset: spyglass
        authorization:
          secretRef:            # or `token: dash0_sk_…` (rendered verbatim into a ConfigMap — avoid)
            name: dash0-authorization-secret
            key: token
  clusterName: spyglass
```

## Enabling collection per namespace: `Dash0Monitoring`

Nothing namespace-scoped is collected until a `Dash0Monitoring` resource exists in the namespace
(`operator.autoMonitorNamespaces.enabled` defaults to `false`). Node-level infrastructure metrics are
collected as soon as an export exists, even with no monitoring resource.

```yaml
apiVersion: operator.dash0.com/v1beta1
kind: Dash0Monitoring
metadata:
  name: dash0-monitoring-resource
  namespace: shop
spec:
  instrumentWorkloads:
    mode: none                 # forced to none anyway when operator.instrumentation.enabled=false
  logCollection:
    enabled: true              # default true — filelog of every pod in the namespace
  eventCollection:
    enabled: true              # default true (src: Spec.EventCollection.Enabled default true)
  prometheusScraping:
    enabled: true              # default true — pods with prometheus.io/scrape annotations
  filter:
    logs:
      log_record:
        # ADR-0004: the backend ships its logs via OTLP (Alloy fan-out already delivers them to Dash0).
        # The operator copies pod annotations to k8s.pod.annotation.<key> (verbatim key, see
        # daemonset.config.yaml.template L714), so this drops the duplicate stdout copy:
        - 'resource.attributes["k8s.pod.annotation.telemetry.rottlr.de/logs"] == "otlp"'
```
Apply one per namespace to observe (`shop`, and maybe `monitoring`, `cert-manager`, …).
The OTTL filter above is UNVERIFIED live (the attribute key form is verified from source; the
resource-vs-log context path in a `log_record` condition follows the filter-processor syntax).

## Disabling auto-instrumentation (three levels)

1. **Global (recommended here):** Helm `operator.instrumentation.enabled=false`. Verified by render:
   the `MutatingWebhookConfiguration/dash0-operator-injector` disappears (only
   `…-operator-configuration-mutating` and `…-monitoring-mutating` remain); with `true` it is present.
   All monitoring resources then default to `instrumentWorkloads.mode: none`; any other mode is rejected.
2. **Per namespace:** `Dash0Monitoring.spec.instrumentWorkloads.mode: none`
   (modes: `all` (default when instrumentation is enabled; **restarts existing pods**),
   `created-and-updated`, `pods`, `none`).
3. **Per workload:** label `dash0.com/enable: "false"` on the workload's **top-level metadata**
   (Deployment `metadata.labels`, not the pod template — except in `mode: pods`). Disables all
   workload modifications incl. resource-attribute improvements. Does **not** stop log collection
   for that workload. Per-runtime alternative: container env `OTEL_INJECTOR_AUTO_INSTRUMENTATION_DISABLED=jvm`.

The Shop backend carries the Grafana OTel Java agent → it must not be instrumented again
(spec story 40). Global off is simplest and needs no Shop-chart change.

## Signals collected and their switches

| signal | receiver (source: collector templates) | where | switch |
|---|---|---|---|
| pod logs | `filelog` on `/var/log/pods/` (hostPath) | DaemonSet | `Dash0Monitoring.spec.logCollection.enabled` (per ns) |
| kubelet/container/pod metrics | `kubeletstats` | DaemonSet | `operator.kubernetesInfrastructureMetricsCollectionEnabled` (global) |
| host metrics | `hostmetrics` (mounts host `/` as `/hostfs`) | DaemonSet | same global flag (off on Docker runtimes) |
| cluster metrics (k8s_cluster: deployments, pods phase, container status…) | `k8s_cluster` | Deployment (leader-elected if >1 replica) | same global flag |
| Kubernetes events | `k8s_events` (namespaces with a monitoring resource) | Deployment | `Dash0Monitoring.spec.eventCollection.enabled` (per ns) |
| Prometheus scrape | `prometheus` receiver, pods annotated `prometheus.io/scrape: "true"` | DaemonSet | `Dash0Monitoring.spec.prometheusScraping.enabled`; CRDs (ServiceMonitor/PodMonitor) need `operator.prometheusCrdSupportEnabled: true` |
| OTLP from apps | `otlp` receiver, host ports 40317/40318 | DaemonSet | always on |
| k8s object manifests | `k8s_objects` | Deployment | opt-in, off by default |

All telemetry is enriched by `k8sattributes` → OTel `k8s.*` resource attributes (`k8s.pod.uid`,
`k8s.pod.name`, …) plus `k8s.pod.label.*`/`k8s.pod.annotation.*` — this is what should make Dash0's
Kubernetes views richer than Alloy's Prometheus-style metrics (the question #10 tests).

Service naming for scraped logs: derived from `app.kubernetes.io/name` (+ `/version`, `/part-of`)
labels; the collector templates do **not** use k8sattributes `otel_annotations`, so the repo's
`resource.opentelemetry.io/service.name` pod annotation is **not** honoured for operator-collected
logs (grep of both templates finds no reference). Expect different service names in Dash0 for
operator-scraped logs than for Alloy-scraped ones.

## ADR-0004 addendum for the operator session

The operator takes over in Dash0: **pod logs** and **Kubernetes metrics/events**. Turn those off in
Alloy's Dash0 destination for the session using #6's per-signal switches:
- Dash0 destination `logs.enabled = false` → but that also drops the backend's **OTLP** logs to
  Dash0, which the operator does not collect (it would only collect its stdout, filtered out above).
  Trade-off to decide at implementation: either (a) keep Alloy→Dash0 logs on and set
  `logCollection.enabled: false` in monitoring resources (operator then gives only metrics/events),
  or (b) turn Alloy→Dash0 logs off and drop the backend filter so the operator ships the backend's
  stdout (loses OTLP log structure/trace correlation in Dash0). (a) is the cleaner "one path" choice.
  Note: per-signal flags in k8s-monitoring are per destination, not per source, so "pod logs off but
  OTLP logs on" for Dash0 is not expressible with them alone — see parent's
  `k8s-monitoring-dash0-destination.md` for what routes where.
- Dash0 destination `metrics.enabled = false` likewise also drops the backend's OTLP app metrics.
  Same trade-off; option: keep Alloy metrics on and accept that cluster metrics arrive twice in
  *different shapes* (Prometheus-style from Alloy vs `k8s.*` OTel from the operator), or turn
  `kubernetesInfrastructureMetricsCollectionEnabled` off (defeats #10's purpose). Record the choice.
- Traces: operator auto-instrumentation off → no second trace path; Alloy keeps sending traces.

## Coexistence with Alloy on the same nodes

| | Dash0 operator collector DaemonSet | k8s-monitoring 4.6.4 (rendered) |
|---|---|---|
| hostNetwork | `false` (src `desired_state.go` L1014) | Alloy CRs: none set; only **node-exporter** uses `hostNetwork: true` (port 9100) |
| hostPort | **40317 (gRPC), 40318 (HTTP)**, configurable via `operator.collectors.otlpGrpcHostPort`/`otlpHttpHostPort`, or `operator.collectors.disableHostPorts: true` | none; alloy-metrics OTLP 4317/4318 are Service/container ports, not host ports |
| hostPath | `/var/log/pods/`, `/var/lib/docker/containers`, `/` (hostfs, for hostmetrics), filelog offsets emptyDir by default | alloy-logs mounts `/var/log` (`varlog: true`) |

→ No port collision: 40317/40318 vs node-exporter's 9100; Alloy uses no host ports. Both tail the
same log files read-only — harmless (independent offsets). Verdict: coexistence is clean by
configuration. UNVERIFIED live: EKS VPC CNI hostPort support (portmap plugin, on by default in
`aws-node`), and node resource headroom for one more DaemonSet + Deployment (default collector
memory limit 500Mi per the values comments). With instrumentation disabled nothing sends OTLP to the
host ports anyway, so `disableHostPorts: true` is a safe simplification.

Note for EKS: `platform-specific.md` says missing `cloud.*` attributes mean IMDS isn't reachable from
pods (resource detection processor).

## Teardown

`helm uninstall` leaves CRDs/config in place per `docs/upgrading.md` (UNVERIFIED in detail — read
the "uninstallation" section there before implementing; the cluster is destroyed per session anyway).
The operator should be uninstalled **before** the Dash0 ingest token is destroyed to avoid
export-failure noise.

## Sources

- Chart: https://github.com/dash0hq/dash0-operator/tree/0.166.0/helm-chart/dash0-operator
  (`values.yaml`, `docs/configuration.md`, `docs/auto-instrumentation.md`,
  `docs/metrics-and-scraping.md`, `docs/platform-specific.md`)
- Source: https://github.com/dash0hq/dash0-operator/blob/0.166.0/internal/collectors/otelcolresources/desired_state.go,
  `.../daemonset.config.yaml.template`, `.../deployment.config.yaml.template`, `.../otelcol_resources.go`
- https://dash0.com/changelog/public-tokens-for-websites-secret-tokens-for-everything-else
- Local: `helm template dash0-operator dash0-operator/dash0-operator -n dash0-system -f values.yaml`
