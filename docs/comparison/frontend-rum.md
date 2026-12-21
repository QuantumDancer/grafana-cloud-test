# Frontend / RUM

Scores: F5, F6, and F3 as seen from the browser. Back to the [index](README.md).

**Completes only after the Dash0 frontend variant has run** (#7). Every Dash0 cell here is TODO(dash0-live) until then.

## 1. What each observability backend offers

| Capability | Grafana Cloud (Faro, `shop.rottlr.de`) | Dash0 (Web SDK, own hostname) |
|---|---|---|
| SDK | `@grafana/faro-react` + web tracing ([research](../research/grafana-cloud-frontend-observability.md)) | `@dash0/sdk-web` 0.40.0, no React or router package ([`dash0-web-sdk`](../research/dash0-web-sdk.md)) |
| Sessions, page views, web vitals | Frontend Observability app | TODO(dash0-live) (MCP `listWebsites`, `getWebEvents`) |
| JS errors with stack deobfuscation | Yes, with source maps uploaded in CI | TODO(dash0-live); source-map handling unverified |
| React error boundary | `FaroErrorBoundary`, route errors reported through `pushError` | **no equivalent** package; `RouteErrorBoundary` only calls Faro, so F5 reaches Dash0 only as a console event unless it also calls the SDK's `reportError` ([`dash0-web-sdk`](../research/dash0-web-sdk.md)) |
| Frontend to backend trace link | W3C `traceparent`, same-origin `/api` | Same-origin `traceparent` injected automatically |
| Session replay | none | opt-in `@dash0/sdk-web/session-recording` (rrweb); not enabled here |
| Geolocation | yes, but meaningless here (NAT gateway) | same |

GC: Frontend Observability app `spyglass` (id 8662) exists with CORS origin `https://shop.rottlr.de`
(`gcx frontend apps list`). Four Faro-named series exist in Prometheus
(`count({__name__=~"faro.*|browser.*|.*web_vital.*"})` = 4), so web-vital data is flowing. TODO(agent): list the metric names.

## 2. Planted faults

### F5 Lens-care render error

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) (known: stack trace deobfuscation was fixed in `.scratch/.../22-faro-exceptions-unmappable.md`) | TODO(dash0-live) (expected console event only, see gap above) |
| Where | Frontend Observability, Errors; session for the browser loop | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F6 Slow page

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) | TODO(dash0-live) |
| Where | Frontend Observability, Performance by route (`/slow-page`), web vitals | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

### F3 Checkout errors, browser side

| | Grafana Cloud | Dash0 |
|---|---|---|
| Surfaced? | TODO(operator) (failed `POST /api/orders` fetch in the session, linked to the backend trace) | TODO(dash0-live) |
| Where | Session timeline, trace link | TODO(dash0-live) |
| Time to noticeable | TODO(operator) | TODO(operator) |
| Score | TODO(operator) | TODO(operator) |

## 3. Gaps ("no equivalent")

- No React error-boundary or router integration for Dash0 (virtual page views from the History API only).
- Grafana's source-map upload service: TODO(dash0-live) to check whether Dash0 deobfuscates at all.
- Neither observability backend gives usable geolocation (index caveat).

## 4. Onboarding effort

- Grafana Cloud: Faro app, CORS origins and collector URL from `infra/30-grafana-cloud`, source maps uploaded by CI (the upload token
  expired once and had to be recreated).
- Dash0: a **public** `dash0_pk_` token with allowed domains for the variant hostname, minted by the OpenTofu component (UNVERIFIED live whether
  the provider yields it cleanly); a separate frontend variant and browser loop on a second hostname (`DASH0_ENABLED`).
- **Surprise:** the Web SDK refuses the secret `dash0_sk_` token.

## 5. Operator findings

TODO(operator)
