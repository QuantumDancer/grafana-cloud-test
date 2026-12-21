import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { RuntimeConfig } from './config';

vi.mock('./faro', () => ({ initFaro: vi.fn() }));
vi.mock('@dash0/sdk-web', () => ({ init: vi.fn() }));

import { init as dash0Init } from '@dash0/sdk-web';
import { initFaro } from './faro';
import { initTelemetry } from './telemetry';

const baseConfig: RuntimeConfig = {
  browserSdk: 'faro',
  faroCollectorUrl: 'https://faro.example.net/collect/abc',
  faroAppKey: '',
  dash0Endpoint: '',
  dash0AuthToken: '',
  dash0Dataset: '',
  appEnvironment: 'test',
  faultsEnabled: true,
};

describe('initTelemetry', () => {
  beforeEach(() => {
    vi.mocked(initFaro).mockClear();
    vi.mocked(dash0Init).mockClear();
    vi.restoreAllMocks();
  });

  it('starts Faro when no browserSdk is configured', () => {
    const withoutSdk: Partial<RuntimeConfig> = { ...baseConfig };
    delete withoutSdk.browserSdk;
    initTelemetry(withoutSdk as RuntimeConfig);
    expect(initFaro).toHaveBeenCalledTimes(1);
  });

  it('starts Faro when browserSdk is faro', () => {
    initTelemetry(baseConfig);
    expect(initFaro).toHaveBeenCalledWith(baseConfig);
  });

  it('rejects an unknown browserSdk and starts nothing', () => {
    const config = { ...baseConfig, browserSdk: 'bogus' } as unknown as RuntimeConfig;
    expect(() => initTelemetry(config)).toThrow(/bogus/);
    expect(initFaro).not.toHaveBeenCalled();
  });

  describe('with browserSdk dash0', () => {
    const dash0Config: RuntimeConfig = {
      ...baseConfig,
      browserSdk: 'dash0',
      dash0Endpoint: 'https://ingress.example.net',
      dash0AuthToken: 'dash0_pk_test',
      dash0Dataset: 'spyglass',
    };

    it('starts Dash0 as spyglass-frontend and not Faro, even with a Faro URL present', () => {
      initTelemetry(dash0Config);
      expect(dash0Init).toHaveBeenCalledTimes(1);
      expect(dash0Init).toHaveBeenCalledWith(
        expect.objectContaining({
          serviceName: 'spyglass-frontend',
          environment: 'test',
          endpoint: { url: 'https://ingress.example.net', authToken: 'dash0_pk_test', dataset: 'spyglass' },
        }),
      );
      expect(initFaro).not.toHaveBeenCalled();
    });

    it.each([
      ['endpoint', { dash0Endpoint: '' }],
      ['token', { dash0AuthToken: '' }],
    ])('starts nothing and warns when the %s is missing', (_name, missing) => {
      const warn = vi.spyOn(console, 'warn').mockImplementation(() => {});
      initTelemetry({ ...dash0Config, ...missing });
      expect(dash0Init).not.toHaveBeenCalled();
      expect(initFaro).not.toHaveBeenCalled();
      expect(warn).toHaveBeenCalledTimes(1);
    });
  });
});
