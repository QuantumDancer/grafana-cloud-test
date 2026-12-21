# Dash0 MCP: auth check and verification recipes (#6, #7, #9, #10)

Checked 2026-12-21 from this Claude Code session. The MCP server is `dash0` (`.mcp.json`:
`https://api.eu-west-1.aws.dash0.com/mcp`, HTTP, OAuth in the client, no token in the repo). Tools are deferred.
Load them with `ToolSearch` `select:mcp__dash0__listDatasets,…` before calling.

## Status

- **Authenticated: yes.** `listDatasets` answered, and deep links carry org `e8354017-d5ea-4b29-8d79-5c5eb0cc758f`.
- **Dataset `spyglass` exists:** `listDatasets` → `Default` (`default`), `spyglass` (`spyglass`). The technical id is
  `spyglass`, which is the slug for `Dash0-Dataset` and the provider.
- **`spyglass` is empty** (as expected before #6): `getServiceCatalog` (24 h) → 0 services; `sql` on `logs` (24 h) →
  no rows; `promql count({otel_metric_name=~".+"})` (1 h) → no series; `getSyntheticChecks` (1 h) → none.
- The MCP is read-only for telemetry. It can't create tokens, checks, or datasets. Use tofu/UI for those.

## Useful calls for live verification

All of these take `dataset: "spyglass"` and a `timeRange` like `{"from":"now-30m","to":"now"}`.

### #6: Alloy fan-out

| Check | Call |
|---|---|
| Backend traces + RED | `getServiceCatalog` → expect `spyglass-backend` (and `external` rows for postgres). `getSpans` with filter `{key:"service.name", value:"spyglass-backend"}` |
| Backend app metrics | `getMetricCatalog` with filter `service.name is spyglass-backend`. `promql` e.g. `{otel_metric_name="http.server.request.duration", service_name="spyglass-backend"}` (exact names: check the catalog) |
| Backend OTLP logs + trace correlation | `sql`: `SELECT count() AS n, countIf(trace_id != '') AS with_trace FROM logs WHERE resource_attributes['service.name'] = 'spyglass-backend' LIMIT 1`. Then `getLogCorrelations` / `getSpanCorrelations` on one record |
| Scraped pod logs | `sql`: `SELECT resource_attributes['service.name'] AS svc, resource_attributes['k8s.namespace.name'] AS ns, count() AS n FROM logs GROUP BY svc, ns ORDER BY n DESC LIMIT 20`. Expect postgres/CNPG, alloy, load generator (k6), browser loop |
| Duplicate log lines | Same query grouped by `resource_attributes['k8s.pod.name']`, plus a sample of identical `body` for one pod: `SELECT body, count() AS c FROM logs WHERE resource_attributes['k8s.container.name']='backend' GROUP BY body HAVING c > 1 ORDER BY c DESC LIMIT 10`. The backend container should have **no scraped logs at all** (ADR-0004 dedup) |
| Cluster metrics | `getMetricCatalog` with no filter, then look for `kube_*`, `container_*`, `node_*`. `promql` `count(kube_pod_info)` (bare Prometheus names should work for scraped metrics; if not, use `{otel_metric_name="kube_pod_info"}`) |
| Cluster events | `sql` on `logs` with `resource_attributes['service.name']` or the `job` attribute = `integrations/kubernetes/eventhandler` (check `getAttributeKeys scope:"logs"` first, because the exact attribute is UNVERIFIED) |
| PostgreSQL metrics | `promql` `count({__name__=~"pg_.+"})` or the catalog filtered on `pg_` |
| k8s views | `getK8sPods`. Expect sparse results from Alloy (no `k8s.pod.uid` on scraped data; see the k8s-monitoring note). Record what shows |
| Attribute discovery | `getAttributeKeys` with `scope: "resources" | "logs" | "metrics" | "spans"` |

### #7: Dash0 frontend variant

| Check | Call |
|---|---|
| Website present | `listWebsites` → expect `spyglass-frontend` with sessions/page views/LCP… |
| Browser events | `getWebEvents` with `serviceName: "spyglass-frontend"` (add the `sessionId` from one event to see the session) |
| FE→BE trace link | Take a `traceId` from a web event's request → `getTraceDetails`. Expect a `spyglass-backend` server span in the same trace |
| Planted FE faults | `getWebEvents` with `eventNames` for errors, or `sql` on `web_events` |

### #9: synthetic check

`getSyntheticChecks` → status of `shop-health`. `getSyntheticCheck` / `getFailedChecks` / `getFailedCheckDetails` for
failures. Synthetic metrics are `dash0.synthetic_check.*` (docs), so `promql` works too.

### #10: operator session

`getK8sPods` (compare to the Alloy-only baseline), `getMetricCatalog` for `k8s.*` OTel metric names (kubeletstats/
k8s_cluster), and the duplicate-log query above, grouped by `resource_attributes['k8s.pod.name']`, before and after.

### General

- `generateDash0Url` builds a deep link for the operator's visual checklist (#8).
- `runTask` (Agent0) does open-ended "why" investigations. It's slow (up to 45 s, then `waitForTask`). Use it for #8 fault
  scoring ("did Dash0 surface X"), not for presence checks.
- `searchKnowledgeBase` searches Dash0 docs. It's the quickest primary source for Dash0 facts during implementation.
- `sql` is D0QL (a ClickHouse subset). Tables `logs`, `spans`, `web_events`. Always add `LIMIT`, because it forces 1000 otherwise.
