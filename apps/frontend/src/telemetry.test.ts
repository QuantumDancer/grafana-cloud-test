import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { RuntimeConfig } from './config';

vi.mock('./faro', () => ({ initFaro: vi.fn() }));

import { initFaro } from './faro';
import { initTelemetry } from './telemetry';

const baseConfig: RuntimeConfig = {
  browserSdk: 'faro',
  faroCollectorUrl: 'https://faro.example.net/collect/abc',
  faroAppKey: '',
  appEnvironment: 'test',
  faultsEnabled: true,
};

describe('initTelemetry', () => {
  beforeEach(() => {
    vi.mocked(initFaro).mockClear();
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

  it('starts nothing for the dash0 stub, even with a Faro URL present', () => {
    initTelemetry({ ...baseConfig, browserSdk: 'dash0' });
    expect(initFaro).not.toHaveBeenCalled();
  });
});
