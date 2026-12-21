import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { RuntimeConfig } from './config';

vi.mock('@grafana/faro-react', () => ({
  initializeFaro: vi.fn(),
  getWebInstrumentations: vi.fn(() => []),
  createReactRouterV7DataOptions: vi.fn(() => ({})),
  ReactIntegration: vi.fn(),
}));
vi.mock('@grafana/faro-web-tracing', () => ({ TracingInstrumentation: vi.fn() }));

import { initializeFaro } from '@grafana/faro-react';
import { initFaro } from './faro';

const config: RuntimeConfig = {
  browserSdk: 'faro',
  faroCollectorUrl: '',
  faroAppKey: '',
  dash0Endpoint: '',
  dash0AuthToken: '',
  dash0Dataset: '',
  appEnvironment: 'test',
  faultsEnabled: true,
};

describe('initFaro', () => {
  beforeEach(() => {
    vi.mocked(initializeFaro).mockClear();
  });

  it('starts nothing when the collector URL is empty', () => {
    initFaro(config);
    expect(initializeFaro).not.toHaveBeenCalled();
  });

  it('starts Faro when a collector URL is set', () => {
    initFaro({ ...config, faroCollectorUrl: 'https://faro.example.net/collect/abc' });
    expect(initializeFaro).toHaveBeenCalledTimes(1);
  });
});
