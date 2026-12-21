# Application / APM

Scores: F1, F2, F3, F4. Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Service inventory, RED metrics, service map | Application Observability ([research](../research/grafana-cloud-application-observability.md) section 1) | TODO(dash0-live) (MCP `getServiceCatalog`, `getServiceDetails`) |
| Trace search and trace view | Tempo via Explore and App Observability | TODO(dash0-live) (MCP `getSpans`, `getTraceDetails`) |
| Span metrics (RED from traces) | Tempo metrics generator, `traces_spanmetrics_*` | TODO(dash0-live) |
| JVM runtime metrics | OTel Java agent metrics (`jvm_memory_used_bytes`, ...) | TODO(dash0-live) |
| Logs to trace correlation | Yes (see [logs](logs.md)) | TODO(dash0-live) |
| Profiles | Pyroscope, not enabled in this stack | TODO(dash0-live), not enabled here |

GC: App Observability knows the service. `gcx appo11y services list` returns `spyglass-backend` (java, namespace `shop`,
version `0.0.1-SNAPSHOT`, env `test`) and the database node `shop-db`.

## 2. Planted faults

### F1 Slow search

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Barely. GC: p95 of `/api/products` over 30 min is 9.8 ms, the route mixes search and non-search calls, and the table is too small for a seq scan to hurt (`.scratch/grafana-cloud-stack/issues/21-slow-search-fault-not-slow.md`). Query: `histogram_quantile(0.95, sum by (le,http_route)(rate(http_server_request_duration_seconds_bucket{service_name="spyglass-backend"}[30m])))` | TODO(dash0-live) |
| Where | App Observability operations list, trace search for `GET /api/products` with `search=` | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) (expect 0 to 1 in both) | TODO(operator) |

### F2 N+1 order history

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes, as latency. GC: p95 of `/api/customers/{id}/orders` is 338 ms against 5 to 25 ms for every other route (same query as F1). | TODO(dash0-live) |
| Where | Slowest operation in App Observability; trace view shows 1 + N + M sibling DB spans | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F3 Checkout errors

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes. GC: `sum by (http_route,http_response_status_code)(rate(http_server_request_duration_seconds_count{service_name="spyglass-backend"}[15m]))` shows `/api/orders` 500 at 0.0013 req/s against 201 at 0.211 req/s (about 0.6 %, below the nominal 2 %, which counts 409s differently). Span metrics: `sum(rate(traces_spanmetrics_calls_total{service="spyglass-backend",status_code="STATUS_CODE_ERROR"}[30m]))` = 0.0012/s. | TODO(dash0-live) |
| Where | App Observability error rate for `POST /api/orders`, error traces | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F4 Memory leak

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes, in JVM metrics: GC: `jvm_memory_used_bytes{service_name="spyglass-backend",jvm_memory_type="heap"}` over time; one container restart recorded (see [kubernetes](kubernetes.md)). | TODO(dash0-live) |
| Where | JVM dashboards, App Observability runtime panel | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

TODO(dash0-live): record any App Observability feature without a Dash0 counterpart (service map layout, operation ranking, error insights).

## 4. Onboarding effort

- Both: nothing app-side. The backend exports OTLP to the in-cluster Alloy, which fans out to both observability backends (one path per signal, ADR-0004).
- Dash0: service identity (`spyglass-backend`) carried over unchanged. TODO(dash0-live) to confirm services line up one-to-one.
- **Surprise:** the backend emits both old and new DB attributes (`database/dup`), so Dash0 may show different names (index caveat).

## 5. Operator findings

TODO(operator)
