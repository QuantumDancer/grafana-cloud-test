import { init } from '@dash0/sdk-web';
import type { RuntimeConfig } from './config';

// Same identity as the Faro variant: both are the one Shop frontend.
const SERVICE_NAME = 'spyglass-frontend';

/**
 * Starts Dash0's Web SDK. Incomplete config means no telemetry and a console
 * warning — never a fallback to Faro, which would hide a misconfigured variant.
 *
 * Trace context: the SDK adds `traceparent` to same-origin `/api` fetches on
 * its own (verified against 0.40.0's source), so nothing is configured here.
 */
export function initDash0(config: RuntimeConfig): void {
  if (!config.dash0Endpoint || !config.dash0AuthToken) {
    console.warn('[telemetry] browserSdk is "dash0" but the Dash0 endpoint or token is missing; browser telemetry is disabled.');
    return;
  }

  init({
    serviceName: SERVICE_NAME,
    serviceVersion: import.meta.env.VITE_APP_VERSION || undefined,
    environment: config.appEnvironment,
    endpoint: {
      url: config.dash0Endpoint,
      authToken: config.dash0AuthToken,
      dataset: config.dash0Dataset || undefined,
    },
  });
}
