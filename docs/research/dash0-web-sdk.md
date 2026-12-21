# Dash0 Web SDK (for ticket #7, seam from #5)

Researched 2026-12-21 from the npm tarball (`npm pack @dash0/sdk-web`, unpacked from
the registry, including `src/` and `dist/types/`), the repo docs
(`docs/sdk/{setup,configuration,api}.md`) and the
Dash0 knowledge base.

## Package and version

| | |
|---|---|
| npm package | `@dash0/sdk-web` |
| latest (dist-tag `latest`) | **`0.40.0`**, published 2026-12-21T09:38Z (today) |
| previous | 0.39.0 (2026-12-17), 0.38.0 (2026-12-15) — releases every few days, pre-1.0 |
| repo | https://github.com/dash0hq/dash0-sdk-web |
| module | ESM `dist/dash0.js`, types `dist/types/entrypoint/npm-package.d.ts`; separate `@dash0/sdk-web/session-recording` entry (rrweb replay, opt-in) |

Pin exactly, matching the spec: `"@dash0/sdk-web": "0.40.0"` (`pnpm add -E @dash0/sdk-web@0.40.0`).
Note the repo's other deps use `^`; the spec explicitly asks for an exact pin for this one.

## Init API (verified against `dist/types/types/options.d.ts` + `vars.d.ts`)

```ts
import { init } from '@dash0/sdk-web';
export declare function init(opts: InitOptions): void;
```

Relevant `InitOptions` fields:

| option | type | notes |
|---|---|---|
| `serviceName` | `string` (required) | → `service.name`. Empty → falls back to `location.hostname`. Rejects "suspicious" chars unless `rejectSuspiciousServiceName: false`; `spyglass-frontend` is fine. |
| `serviceNamespace` | `string?` | → `service.namespace` |
| `serviceVersion` | `string?` | → `service.version` (use `import.meta.env.VITE_APP_VERSION`, like Faro's `app.version`) |
| `environment` | `string?` | → **`deployment.environment.name`** (src `semantic-conventions.ts`) |
| `deploymentName` / `deploymentId` | `string?` | → `deployment.name` / `deployment.id` |
| `endpoint` | `Endpoint \| Endpoint[]` (required) | see below |
| `additionalSignalAttributes` | `Record<string, …>?` | extra attrs on every signal |
| `propagators` | `PropagatorConfig[]?` | cross-origin only; see propagation |
| `propagateTraceHeadersCorsURLs` | `MatchPattern[]?` | **deprecated**, use `propagators` |
| `enabledInstrumentations` | `InstrumentationName[]?` | default = all except opt-ins `@dash0/profiling`, `@dash0/resource-timing`. List *replaces* default. |
| `consoleLogs` | `{ levels?, ignoreMessages? }` | `@dash0/console` default captures `warn` + `error` as `browser.console` events |
| `pageViewInstrumentation` | `{ trackVirtualPageViews?: boolean (default true), includeParts?: ('HASH'\|'SEARCH')[], generateMetadata? }` | |
| `sessionSamplingRate` | `number` 0–100, default 100 | |
| `sessionInactivityTimeoutMillis` / `sessionTerminationTimeoutMillis` | `number?` | default inactivity 30 min |
| `ignoreUrls`, `ignoreErrorMessages`, `headersToCapture`, `urlAttributeScrubber`, `enableTransportCompression`, … | | not needed here |

`Endpoint`:

```ts
type Endpoint = {
  url: string;        // "OTLP HTTP URL excluding the /v1/* prefix" — SDK appends /v1/traces, /v1/logs
  authToken: string;  // sent as `Authorization: Bearer <token>`; should be dash0_pk_…
  dataset?: string;   // sent as `Dash0-Dataset: <dataset>` header (src/transport/fetch.ts)
};
```

- `url`: the region's **OTLP via HTTP** ingress base URL, e.g. `https://ingress.eu-west-1.aws.dash0.com`
  (no `/v1/...`; the transport does `url.pathname + "/v1/traces"`). One KB page's script-tag example
  shows `.../v1/traces` in `url`; the type doc and transport source say base URL only — trust the
  source. (The exact eu-west-1 HTTP host: see the parent's `dash0-ingestion.md`.)
- `dataset`: optional; if omitted Dash0 uses the token's default ingestion dataset. Setting
  `dataset: 'spyglass'` is harmless and explicit — recommended, so the runtime config carries a
  `dash0Dataset` field (the spec says "dataset if the SDK needs it": it does not *need* it if the
  public token is restricted to `spyglass`).
- `init` is idempotent: a second call logs a debug line and returns (`hasBeenInitialised` guard).
  It also no-ops outside a browser (`isClient()`) or on unsupported browsers.

### Token rules (enforced in `src/api/auth-token.ts`)

- `dash0_pk_…` (public): SDK starts.
- `dash0_sk_…` (secret): `init` logs a console **error** and does **not** start.
- anything else (e.g. legacy `auth_…`): starts with a console warning; v1.0 will refuse.

Public token facts (KB "Auth Tokens" glossary, changelog 2026-12-15
"Public tokens for websites, secret tokens for everything else"):
- fixed scope `ingest:logs`, `ingest:spans`, `ingest:profiles`, browser data only; every Dash0 API
  rejects it with 401; the TF provider/CLI/operator refuse it.
- create via the auth-tokens API with `spec.kind: public` (and optional `spec.allowedDomains`, up to
  100, exact host / `*.example.com` / `*`). → whether the **TF provider** exposes `kind`/`allowed_domains`
  is the parent's `dash0-provider.md` question.
- Allowed domains check the browser's `Origin` header. Recommend `allowedDomains: ["shop-dash0.rottlr.de"]`.
  With a non-empty list, requests without `Origin` are rejected (fine: only browsers send).

## Recommended init for the Dash0 frontend variant

```ts
// src/dash0.ts
import { init } from '@dash0/sdk-web';
import type { RuntimeConfig } from './config';

const SERVICE_NAME = 'spyglass-frontend'; // same identity as the Faro variant (spec story 34)

export function initDash0(config: RuntimeConfig): void {
  if (!config.dash0Endpoint || !config.dash0AuthToken) {
    console.warn('[telemetry] BROWSER_SDK=dash0 but Dash0 endpoint or token is missing; telemetry disabled.');
    return; // never fall back to Faro (spec story 29)
  }
  init({
    serviceName: SERVICE_NAME,
    serviceVersion: import.meta.env.VITE_APP_VERSION || undefined,
    environment: config.appEnvironment,
    endpoint: {
      url: config.dash0Endpoint,          // e.g. https://ingress.eu-west-1.aws.dash0.com
      authToken: config.dash0AuthToken,   // dash0_pk_…
      dataset: config.dash0Dataset || undefined, // 'spyglass'
    },
    // /api is same-origin: traceparent is injected automatically, no propagators needed.
  });
}
```

Runtime config / entrypoint additions (mirrors the Faro fields): `DASH0_ENDPOINT`, `DASH0_AUTH_TOKEN`,
`DASH0_DATASET` env → `dash0Endpoint`, `dash0AuthToken`, `dash0Dataset` in `window.__SPYGLASS_CONFIG__`.

CSP: `apps/frontend/docker/nginx.conf` sets no `Content-Security-Policy` today, so no `connect-src`
change is needed (setup.md has a CSP section if one is added later).

## Trace-context propagation to same-origin `/api`

Verified in `src/instrumentations/http/utils.ts` (`determinePropagatorTypes`) and `src/api/init.ts`:

- **Same-origin requests always get `traceparent`** (plus any other configured propagator types),
  regardless of config. `/api/...` on `shop-dash0.rottlr.de` is same-origin → covered with zero config.
- Cross-origin URLs only get headers if they match a `propagators[].match` entry
  (`{ type: 'traceparent' | 'xray', match: (string|RegExp)[] }`).
- Header format: W3C `traceparent: 00-<32 hex traceId>-<16 hex spanId>-01` (`src/utils/otel/trace-context.ts`).
  Always sampled flag `01`. No `tracestate`/`baggage` observed.
- Both `fetch` and `XMLHttpRequest` are instrumented (`@dash0/fetch`, `@dash0/xhr`).
- The backend's Java agent accepts W3C tracecontext by default → backend spans become children of the
  browser span, so Dash0 can link sessions to `spyglass-backend` traces (as long as the backend's
  traces also reach Dash0, i.e. #6's fan-out).

## React / router integration

- **No React package and no router integration exist.** `npm view` 404s for `@dash0/sdk-react`,
  `@dash0/sdk-web-react`, `@dash0/react`; `npm search @dash0` lists only `@dash0/sdk-web` for browsers.
  The SDK docs mention React only for `reportError`'s `componentStack` option.
- Route changes are tracked generically: `pageViewInstrumentation.trackVirtualPageViews` (default
  **true**) instruments the History API (`pushState`/`replaceState`/`popstate`), which is what React
  Router v7's `createBrowserRouter` uses → virtual page views come for free. Optional manual
  `startView(name, { url?, attributes? })` exists for route-name titles (not needed).
- Errors: `@dash0/error` captures `window.onerror` / unhandled rejections. **Errors caught by React
  Router's `errorElement` (`RouteErrorBoundary`) never reach `window.onerror`** — today that boundary
  calls `faro.api.pushError(...)`, which is a no-op in the Dash0 variant. Consequence: planted fault #1
  (lens care guide crash) would surface in Dash0 only as a `browser.console` event (React logs the
  caught error via `console.error`, captured by default), not as an error. If parity is wanted, the
  boundary can call `reportError(error, { componentStack })` from `@dash0/sdk-web` when Dash0 is the
  selected SDK. That's an implementer/operator decision (the spec says "route-change tracking is nice
  to have"; it's silent on error parity) — record either way in the frontend/RUM comparison note.
- `reportError` / other API calls before `init` are safe no-ops? UNVERIFIED (not checked in source);
  guard calls on "Dash0 selected" anyway.

## Vitest mocking

The spec wants tests on the public entry point ("init the selected browser SDK") with both SDK
modules mocked. Two workable seams; package-level mocks match the spec wording best:

```ts
// src/telemetry.test.ts
import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('@dash0/sdk-web', () => ({ init: vi.fn() }));
vi.mock('@grafana/faro-react', async (importOriginal) => {
  const actual = await importOriginal<typeof import('@grafana/faro-react')>();
  return { ...actual, initializeFaro: vi.fn() };
});
vi.mock('@grafana/faro-web-tracing', () => ({
  TracingInstrumentation: vi.fn(), // constructed with `new` in faro.ts
}));

import { init as dash0Init } from '@dash0/sdk-web';
import { initializeFaro } from '@grafana/faro-react';
import { initTelemetry } from './telemetry';
import type { RuntimeConfig } from './config';

const base: RuntimeConfig = {
  browserSdk: 'faro',
  faroCollectorUrl: 'https://faro.example/collect',
  faroAppKey: 'k',
  dash0Endpoint: '',
  dash0AuthToken: '',
  dash0Dataset: '',
  appEnvironment: 'test',
  faultsEnabled: true,
};

beforeEach(() => vi.clearAllMocks());

describe('initTelemetry', () => {
  it('dash0 with complete config starts Dash0 with the shared identity, not Faro', () => {
    initTelemetry({
      ...base,
      browserSdk: 'dash0',
      dash0Endpoint: 'https://ingress.eu-west-1.aws.dash0.com',
      dash0AuthToken: 'dash0_pk_test',
    });
    expect(dash0Init).toHaveBeenCalledWith(expect.objectContaining({ serviceName: 'spyglass-frontend' }));
    expect(initializeFaro).not.toHaveBeenCalled();
  });

  it('dash0 with a missing token starts nothing and warns', () => {
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => {});
    initTelemetry({ ...base, browserSdk: 'dash0', dash0Endpoint: 'https://x', dash0AuthToken: '' });
    expect(dash0Init).not.toHaveBeenCalled();
    expect(initializeFaro).not.toHaveBeenCalled();
    expect(warn).toHaveBeenCalled();
  });
});
```

Notes:
- Mock the package even in Faro-only tests: the real `init` would actually start in jsdom if
  `isClient()`/`isSupported()` pass, and its `hasBeenInitialised` module flag leaks between tests.
- `vi.mock` is hoisted; with `vi.clearAllMocks()` per test the call assertions stay independent.
- If `faro.ts`'s `ReactIntegration`/`getWebInstrumentations`/`createReactRouterV7DataOptions` cause
  trouble when `initializeFaro` is mocked, the spread of `importOriginal` keeps them real (they just
  construct objects). Alternative seam: mock the local modules `./faro` and `./dash0`
  (`vi.mock('./dash0', () => ({ initDash0: vi.fn() }))`) — simpler, but then the "missing config →
  warning" logic must live in `telemetry.ts`, not in `dash0.ts`, to stay observable.
- Existing prior art: `src/components/RouteErrorBoundary.test.tsx` uses the same
  `vi.mock('@grafana/faro-react', async (importOriginal) => …)` pattern.

## Sources

- npm: https://www.npmjs.com/package/@dash0/sdk-web (`npm view @dash0/sdk-web` → 0.40.0)
- Source/types: https://github.com/dash0hq/dash0-sdk-web (tag 0.40.0) — `src/api/init.ts`,
  `src/api/auth-token.ts`, `src/instrumentations/http/utils.ts`, `src/transport/fetch.ts`,
  `src/vars.ts`, `src/types/options.ts`
- Docs: https://github.com/dash0hq/dash0-sdk-web/blob/main/docs/sdk/configuration.md,
  `.../docs/sdk/api.md`, `.../docs/sdk/setup.md`
- https://dash0.com/docs/dash0/monitoring/websites/getting-started-website-monitoring
- https://dash0.com/docs/dash0/miscellaneous/glossary/auth-tokens (public tokens, allowed domains)
- https://dash0.com/changelog/public-tokens-for-websites-secret-tokens-for-everything-else
