# Visual-review checklist (operator)

Walk this list in both products with the comparison running (`DASH0_ENABLED=true`). For each row, open the
place, look for the fault, and write the result into the area note's tables (surfaced? where? time to noticeable, score
0 to 3, see the [scoring scale](README.md#scoring-scale)). Tick the box when done.

Before starting: confirm the Faro variant (`shop.rottlr.de`) and the Dash0 variant are both receiving traffic, and note the time
the stack came up, so "time to noticeable" is measured from the same start.

Deep links for Dash0: the Dash0 MCP `generateDash0Url` builds them. Grafana: <https://benshomelab.grafana.net>.

## F1 Slow search (`GET /api/products?search=`)

Expect little. Record that it is nearly invisible, and whether either product makes that obvious.

- [ ] Grafana Cloud, Application Observability, service `spyglass-backend`, operations: is `GET /api/products` slow? Note p95. Note: [application-apm.md](application-apm.md)
- [ ] Grafana Cloud, Database Observability, `shop-db`, Query Performance: find the `ILIKE` statements and their rank. Note: [database.md](database.md)
- [ ] Grafana Cloud, Explore, Tempo: search spans for `search=` and read the DB span duration. Note: [application-apm.md](application-apm.md)
- [ ] Dash0, Services, `spyglass-backend`: the same operation latency. Note: [application-apm.md](application-apm.md)
- [ ] Dash0, Tracing: a `GET /api/products` span with `db.statement` or `db.query.text`. Note: [database.md](database.md)
- [ ] Both: does any built-in alert or insight flag it? Note: [alerting.md](alerting.md)

## F2 N+1 order history (`GET /api/customers/{id}/orders`)

- [ ] Grafana Cloud, Application Observability, operations: the slowest operation (about 340 ms p95 on 2026-12-21). Note: [application-apm.md](application-apm.md)
- [ ] Grafana Cloud, a trace for that route: count the sibling DB spans (1 + N + M). Note: [application-apm.md](application-apm.md)
- [ ] Grafana Cloud, Database Observability: repeated order-item and product selects by call count. Note: [database.md](database.md)
- [ ] Dash0, Services and Tracing: the same operation latency and the repeated DB spans in one trace. Note: [application-apm.md](application-apm.md)
- [ ] Dash0, anything that groups or names the N+1 pattern? (probably not) Note: [database.md](database.md)
- [ ] PostgreSQL dashboard in each product: query-rate panels. Note: [dashboards.md](dashboards.md)

## F3 Checkout errors (`POST /api/orders`, 500 after commit)

- [ ] Grafana Cloud, Application Observability, error rate for `POST /api/orders`. Note: [application-apm.md](application-apm.md)
- [ ] Grafana Cloud, an error trace: a successful DB span followed by an application error. Note: [application-apm.md](application-apm.md)
- [ ] Grafana Cloud, logs panel or Loki: the error log line with trace id, jump to the trace. Note: [logs.md](logs.md)
- [ ] Dash0, Services error rate, an error trace, and the log with its trace correlation. Note: [application-apm.md](application-apm.md), [logs.md](logs.md)
- [ ] Frontend: the failed checkout request in the session timeline, linked to the backend trace, in each variant. Note: [frontend-rum.md](frontend-rum.md)
- [ ] Alerting: does an error-rate alert or SLO fire in either product? Note: [alerting.md](alerting.md)

## F4 Memory leak and restart

Allow time: the leak is 2 MiB/min and the pod restarts only after the liveness probe fails. Record the time of the first restart.

- [ ] Grafana Cloud, Kubernetes Monitoring, workload `backend`: memory sawtooth and the restart count. Note: [kubernetes.md](kubernetes.md)
- [ ] Grafana Cloud, JVM Overview or the App Observability runtime panel: heap growth. Note: [application-apm.md](application-apm.md)
- [ ] Dash0, Kubernetes views (`getK8sPods` equivalent) for the backend pod: restart and memory, and note how sparse the view is without `k8s.pod.uid`. Note: [kubernetes.md](kubernetes.md)
- [ ] Dash0, metrics explorer for JVM heap. Note: [application-apm.md](application-apm.md)
- [ ] Logs around the restart in each product: gap and kubelet events. Note: [logs.md](logs.md)
- [ ] Synthetics: any failed `shop-health` run around the restart (Grafana SM, Dash0 check if enabled). Note: [synthetics.md](synthetics.md)
- [ ] Alerting: memory or crash-loop alerts firing, and the time they fired. Note: [alerting.md](alerting.md)

## F5 Lens-care render error (`/lens-care`, "Load detailed coating chart")

- [ ] Grafana Cloud, Frontend Observability, Errors: the exception with a readable (deobfuscated) stack. Note: [frontend-rum.md](frontend-rum.md)
- [ ] Grafana Cloud, the session of a browser-loop run: the error in the timeline. Note: [frontend-rum.md](frontend-rum.md)
- [ ] Dash0, Websites, `spyglass-frontend`: is the error visible as an error event, or only as a console event? Note: [frontend-rum.md](frontend-rum.md)
- [ ] Dash0, the session containing the error. Note: [frontend-rum.md](frontend-rum.md)

## F6 Slow page (`/slow-page`)

- [ ] Grafana Cloud, Frontend Observability, Performance by page: `/slow-page` web vitals (LCP, INP, long tasks). Note: [frontend-rum.md](frontend-rum.md)
- [ ] Dash0, Websites, per page or route: the same vitals for `/slow-page`. Note: [frontend-rum.md](frontend-rum.md)
- [ ] Both: ignore the geolocation panels (NAT gateway, see caveats).

## Cross-cutting (not tied to one fault)

- [ ] Dashboards: browse the prebuilt dashboards in each product, note what exists out of the box. Note: [dashboards.md](dashboards.md)
- [ ] Database: Grafana Database Observability against whatever Dash0 offers for PostgreSQL (expected **no equivalent**). Note: [database.md](database.md)
- [ ] Synthetics: Grafana HTTP and browser checks against the Dash0 HTTP check (browser, scripted and k6 are **no equivalent** in Dash0). Note: [synthetics.md](synthetics.md)
- [ ] ML and anomaly features: are any active after a few days? Record "not active in window" if not. Note: the relevant area note.
- [ ] Attribute names: compare DB attribute names in a Dash0 span and a Grafana span (the `database/dup` caveat). Note: [database.md](database.md)
- [ ] Duplicate log lines: confirm neither product shows the backend's logs twice. Note: [logs.md](logs.md)
