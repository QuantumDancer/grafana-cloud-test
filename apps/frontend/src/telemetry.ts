import type { RuntimeConfig } from './config';
import { initFaro } from './faro';

/**
 * The single telemetry entry point: starts the browser SDK that runtime
 * config explicitly selects. Credentials never pick the SDK — only
 * `browserSdk` does — so supplying a Dash0 endpoint without
 * `browserSdk: 'dash0'` cannot change which SDK runs.
 *
 * An absent value means `faro`, matching every deployment that predates the
 * selector. An unknown value throws rather than falling back, so a typo can
 * never silently start the wrong SDK (docker-entrypoint.sh rejects it first
 * in the container; this guards hand-written config.js files).
 */
export function initTelemetry(config: RuntimeConfig): void {
  const sdk: string = config.browserSdk ?? 'faro';
  switch (sdk) {
    case 'faro':
      initFaro(config);
      return;
    case 'dash0':
      // TODO(#7): STUB. Start the Dash0 Web SDK here. Deliberately starts
      // nothing until the Dash0 frontend variant ticket adds the dependency.
      return;
    default:
      throw new Error(`Unknown browserSdk "${sdk}" (expected "faro" or "dash0")`);
  }
}
