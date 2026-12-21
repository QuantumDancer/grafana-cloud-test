# IaC / onboarding

Not fault driven; compares the effort of getting each observability backend running. Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Provider | `grafana/grafana` ~> 4.44 | `dash0hq/dash0` 1.31.0 ([`dash0-provider`](../research/dash0-provider.md)) |
| Account scope | One long-lived stack (ADR-0003), never created or destroyed by tofu | One long-lived dataset `spyglass`, same principle |
| Per-session credentials | Access-policy tokens (`30-grafana-cloud`) | One ingest token and a public Web SDK token via `dash0_auth_token` (`35-dash0`) |
| Ingest endpoints | Separate ones for metrics, logs, OTLP, Faro | One OTLP endpoint (gRPC or HTTP) per region, dataset header |
| Resources manageable as code | Frontend app, k6 project and test, SM checks, dashboards, alerts | Synthetic checks, dashboards, check rules, views, SLOs, tokens (provider resource list) |
| Agent access | `gcx` CLI, Grafana MCP | Dash0 MCP (read-only for telemetry) |

## 2. Planted faults

Not applicable.

## 3. Gaps ("no equivalent")

- Dash0 cannot create the dataset or the bootstrap admin token through the provider: both are manual.
- No Dash0 counterpart to the Faro app resource: the public token plays that role.

## 4. Onboarding effort

What the #6 work (Dash0 switch, component, Alloy fan-out) showed:

| Step | Manual or IaC | Notes |
|---|---|---|
| Create the `spyglass` dataset | Manual, once | In the Dash0 UI; never touched by teardown. |
| Create the bootstrap admin token | Manual, once | Needs all permissions (`*`), all datasets, no signal restriction, otherwise `dash0_auth_token` gets a 403. Goes into an untracked tfvars file (`infra/35-dash0/terraform.tfvars.example`). |
| Per-session ingest token | IaC | `dash0_auth_token.ingest`, scoped to the dataset; the secret is only returned on create and lands in local state. |
| Send each signal to Dash0 | IaC | **Surprise:** a Dash0 OTLP destination in k8s-monitoring 4.6.4 only receives application observability. Cluster metrics, cost metrics, events, pod logs and PostgreSQL need explicit per-feature `destinations` lists naming both the Grafana destination and `dash0`. With Dash0 off the render is byte-identical to before. |
| Per-signal on/off | IaC | Flags act on the destination, not the source: `dash0_logs_enabled=false` also drops the backend's OTLP logs. |
| Provider env vars | Gotcha | `DASH0_API_URL`, `DASH0_AUTH_TOKEN`, `DASH0_DATASET` exported in the shell silently override provider attributes. |
| Wrong dataset | Gotcha | Data for a dataset the token cannot write is rejected and lost, not misrouted. |
| Attribute limits | Gotcha | 16 attributes per log record or metric datapoint, 32 per span, 32 histogram buckets. Watch kube-state-metrics. |
| Frontend variant | IaC plus chart | Public token, second hostname, second browser loop, gated by `DASH0_ENABLED`. |
| Teardown | IaC | `stop.sh` destroys the component only if it was applied; the pre-flight covers it. |

Grafana Cloud comparison: stack and Faro app are long-lived or cheap to recreate; the token scopes are one policy per product.
TODO(dash0-live): add time-to-first-data for each observability backend (the Dash0 figure needs the first live session).

## 5. Operator findings

TODO(operator)
