# Backend comparison: Dash0 against Grafana Cloud

Written record of the [Backend comparison](../../GLOSSARY.md) (spec #4, ticket #8): the same Shop, the
same telemetry and the same planted faults, fed to two observability backends at once, and how each one
surfaces them. Grafana Cloud is the primary observability backend; Dash0 is the one compared against it.

Window: 2026-12-21 to 2026-12-27. The Dash0 trial ends 2027-01-04.

## Status

This is the **scaffold**. Dash0 was not live when it was written (dataset `spyglass` empty), so every Dash0
cell is a `TODO(dash0-live)` placeholder for an agent with the Dash0 MCP, and every "time to noticeable" cell
is `TODO(operator)` because only a human watching the UI can judge it. Grafana Cloud cells were filled from
read-only `gcx` queries on 2026-12-21 against the running session, with the query noted next to each result.

| Marker | Meaning |
|---|---|
| `TODO(dash0-live)` | Fill from the Dash0 MCP (`sql`, `promql`, `getSpans`, ...) once Dash0 has data. Note the call. |
| `TODO(operator)` | Needs the visual review. See [visual-review-checklist.md](visual-review-checklist.md). |
| `GC:` | Result of a read-only `gcx` query. The query is in the cell or its footnote. |
| **no equivalent** | The product has no counterpart. Recorded as a finding, not a defect of the note. |

## Notes (one per feature area)

| Area | Note | Faults it scores |
|---|---|---|
| Kubernetes | [kubernetes.md](kubernetes.md) | F4 |
| Application / APM | [application-apm.md](application-apm.md) | F1, F2, F3, F4 |
| Logs | [logs.md](logs.md) | F3, F4 |
| Database | [database.md](database.md) | F1, F2 |
| Frontend / RUM | [frontend-rum.md](frontend-rum.md) | F5, F6 (and F3 as seen from the browser) |
| Synthetics | [synthetics.md](synthetics.md) | F4 (availability blips) |
| Alerting | [alerting.md](alerting.md) | F1, F3, F4 |
| Dashboards | [dashboards.md](dashboards.md) | F1 to F4 |
| IaC / onboarding | [iac-onboarding.md](iac-onboarding.md) | none (effort, not faults) |

Operator checklist: [visual-review-checklist.md](visual-review-checklist.md).

## Planted faults

Every fault defaults to on ([backend README](../../apps/backend/README.md#planted-faults), [chart values](../../charts/shop/values.yaml)).

| Id | Fault | Toggle | Where it is planted | What it should look like |
|---|---|---|---|---|
| F1 | Slow product search (unanchored `ILIKE '%term%'`, seq scan) | `FAULT_SLOW_SEARCH` | `ProductRepository.searchSlow` | Slow `GET /api/products?search=` and a slow query in the database. **Caveat:** 1000 rows make it ~0.5 ms, so it is barely visible (`.scratch/.../21-slow-search-fault-not-slow.md`). |
| F2 | N+1 order history (1 + N + M queries) | `FAULT_N_PLUS_ONE` | `CustomerOrderService.getOrderHistory` | Slow `GET /api/customers/{id}/orders`, many repeated DB spans per trace. |
| F3 | Checkout 500s (~2 %, after the DB commit) | `FAULT_CHECKOUT_ERRORS` | `OrderService.checkout` | Error spans and logs on `POST /api/orders` with an already-successful DB span inside. |
| F4 | Memory leak, then liveness restart | `FAULT_MEMORY_LEAK` | `MemoryLeakSimulator` | Heap sawtooth, pod restarts, JVM/memory alerts. |
| F5 | Lens-care guide render error | `faultsEnabled` (frontend runtime config) | `LensCareGuidePage.tsx` (`/lens-care`) | A JS exception after clicking "Load detailed coating chart". |
| F6 | Artificially slow page | `faultsEnabled` | `SlowPage.tsx` (`/slow-page`) | Poor web vitals and a long task for the route. |

The browser loop and the load generator exercise all of them continuously (`load/browser/shop-browser.js`,
`load/k6/`). The comparison scenario in the spec numbers F5 and F6 as "fault 4" and the memory leak as "fault 5";
this note set uses the code's own naming for F5 and F6 (`planted fault #1` and `#2` in the frontend source).

## Method

1. Both observability backends receive the same signals from the same Alloy (`DASH0_ENABLED=true scripts/start.sh`,
   then `scripts/deploy-shop.sh`). Grafana Cloud takes the Faro frontend variant, Dash0 takes the Dash0 Web SDK
   variant on its own hostname. Each variant has its own browser loop running the same script.
2. For each fault, in each observability backend, find where it shows up with the shortest path (a curated view first,
   then raw query). Record the place, the click path or the query, and how long after the fault started the
   signal was noticeable. The agent fills what a query can answer (is it surfaced, as which attribute or metric).
   The operator fills what only eyes can answer (is it *obvious*, how many clicks).
3. Score each cell with the scale below.

### Scoring scale

| Score | Meaning |
|---|---|
| 3 | Surfaced out of the box, in a curated view, without writing a query. |
| 2 | Surfaced, but needs a filter, a drill-down or a modest query. |
| 1 | Only reachable by raw data exploration, or only partly (one symptom of several). |
| 0 | Not surfaced. |
| n/a | The product has no counterpart. State it as **no equivalent**. |

"Time to noticeable" is wall-clock time from the start of the comparison until the operator would have spotted
the fault unprompted. For F4 it is the time to the first restart. Faults that depend on time (F4) or on ML
(anomaly baselines) are limited by the window, see the caveats.

## Known caveats

- **Geolocation is meaningless.** All browser traffic leaves through the cluster's NAT gateway, so every
  session geolocates to the AWS region in both products. Ignore map and country panels.
- **Semantic conventions can differ.** The backend sets `OTEL_SEMCONV_STABILITY_OPT_IN=database/dup`, so it emits both
  the old (`db.statement`, `db.system`) and the new (`db.query.text`, `db.system.name`) database attributes. Dash0 may
  upgrade or rename attributes on ingest and show different names than Grafana (see
  `.scratch/.../23-db-span-attributes-pre-stable.md`). Compare by meaning, not by attribute name.
- **The window is short.** 2026-12-21 to 2026-12-27 is well below a baseline run (see [GLOSSARY](../../GLOSSARY.md)). ML forecasts,
  outlier detection and anomaly baselines in either product may not activate. Record "not active in window", not "missing".
- **Dash0 receives DB Observability log lines.** k8s-monitoring has no per-integration signal split, so the
  `database_observability.postgres` log stream also goes to Dash0 (#6). It is noise on the Dash0 side, not a feature.
- **F1 is nearly invisible by design flaw**, in both products (1000-row table).
- **Deploy-time identity.** Service identity is `spyglass-backend` / `spyglass-frontend` in both observability backends, but the Dash0
  frontend variant runs on its own hostname, so URLs differ.

## Sources

- Grafana Cloud capabilities: [`docs/research/`](../research/).
- Dash0 capabilities and gaps: [`dash0-provider`](../research/dash0-provider.md), [`dash0-web-sdk`](../research/dash0-web-sdk.md),
  [`dash0-operator`](../research/dash0-operator.md), [`dash0-mcp-check`](../research/dash0-mcp-check.md).
- Decisions: [`docs/adr/`](../adr/).
