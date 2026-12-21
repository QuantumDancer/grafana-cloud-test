# Dashboards

Scores: F1 to F4 (does a curated or hand-made dashboard show them). Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Prebuilt dashboards | Integration dashboards (PostgreSQL-KPI, JVM Overview, Pod KPI, Kubernetes / Kubelet, Alloy, ...) | TODO(dash0-live) (MCP `listDashboards`) |
| Authoring | Grafana dashboards, as code via `gcx dashboards` and the provider | Dash0 dashboards (`dash0_dashboard` provider resource, operator CRD; format UNVERIFIED); TODO(dash0-live) |
| Explore and ad-hoc | Explore, Metrics, Logs and Traces Drilldown | Dash0 query views, `sql` (D0QL), PromQL |
| AI assistance | Grafana Assistant | Agent0 (`runTask`) |

GC: `gcx dashboards list` returns 45 dashboards. Relevant here: PostgreSQL-KPI, JVM Overview, JVM Service KPI (Micrometer),
Pod KPI, Namespace KPI, Kubernetes / Kubelet, Alloy / OpenTelemetry. There is no Shop-specific dashboard in this repo.

## 2. Planted faults

| Fault | Grafana Cloud (dashboard) | Dash0 |
|---|---|---|
| F1 | PostgreSQL-KPI (statement time), TODO(operator): is it visible | TODO(dash0-live) |
| F2 | JVM / App Observability operation panel for `/api/customers/{id}/orders` | TODO(dash0-live) |
| F3 | App Observability error panel; no integration dashboard has HTTP status breakdown | TODO(dash0-live) |
| F4 | JVM Overview heap panel, Pod KPI memory panel | TODO(dash0-live) |

Each cell above needs: surfaced?, time to noticeable (TODO(operator)) and score (TODO(operator)). Fill them as one table when reviewing.

## 3. Gaps ("no equivalent")

TODO(dash0-live): dashboards-as-code parity, library panels, variables, and whether Dash0 ships anything like the integration dashboard catalog.

## 4. Onboarding effort

- Grafana Cloud: integration dashboards appear once the metrics arrive; nothing to install.
- Dash0: TODO(dash0-live), including whether the OTel-native metric names (`otel_metric_name` filter) make PromQL harder than Grafana's.

## 5. Operator findings

TODO(operator)
