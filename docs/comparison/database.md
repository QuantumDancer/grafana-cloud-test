# Database

Scores: F1, F2. Back to the [index](README.md).

## 1. What each observability backend offers

| Capability | Grafana Cloud | Dash0 |
|---|---|---|
| Query performance insights (top queries, explain plans, wait events, schema) | **Database Observability** (PostgreSQL GA, [research](../research/grafana-cloud-database-observability.md)) | **no equivalent** |
| PostgreSQL metrics | `postgresql` integration, `pg_*` and `pg_stat_statements_*` series, PostgreSQL-KPI dashboard | Same exporter metrics via Alloy fan-out; TODO(dash0-live) (MCP `getMetricCatalog` filtered on `pg_`) |
| Database spans in traces | Yes, DB node in the service map | TODO(dash0-live) |
| Database as service-map node | `shop-db` | TODO(dash0-live) |

GC: `gcx dbo11y instances list` returns `shop-db`, engine postgres 18.4. `count by (__name__)({__name__=~"pg_stat_statements.*"})`
returns the `pg_stat_statements_*` series (for example `pg_stat_statements_block_read_seconds_total`).

## 2. Planted faults

### F1 Slow search

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Weakly: the three `ILIKE` statements are in Query Performance but rank near the bottom at 0.5 ms mean (`.scratch/.../21-slow-search-fault-not-slow.md`) | TODO(dash0-live) (only a trace span with `db.statement` / `db.query.text`, no query insight view) |
| Where | Database Observability, Query Performance | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F2 N+1 order history

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | Yes as a query-count pattern. TODO(agent): add the `pg_stat_statements` calls delta for the order-items and products selects (the `topk` query tried on 2026-12-21 returned nothing under the label name `query`; find the right label first). | TODO(dash0-live) (repeated DB spans in one trace) |
| Where | Database Observability query list plus the trace view | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

- **Dash0 has no Database Observability equivalent**: no query list with timings, no explain plans, no schema browser, no wait events.
  What remains is spans (if the SQL text is captured) and exporter metrics. Finding, not a defect.
- Grafana Cloud's explain plans need extra database privileges (`.scratch/.../20-explain-plans-permission-denied.md`); record the state in the operator review.

## 4. Onboarding effort

- Grafana Cloud: `integrations.postgresql` with `databaseObservability.enabled`, plus a monitoring role and `pg_stat_statements` on the database (CloudNativePG).
- Dash0: nothing to onboard, the exporter metrics ride the same fan-out. TODO(dash0-live) to record whether the Dash0 UI recognizes PostgreSQL as an entity.
- **Surprise:** the `database_observability` log stream is forwarded to Dash0 as plain logs.

## 5. Operator findings

TODO(operator)
