import { describe, expect, it } from 'vitest';
import { ZodError } from 'zod';
import { parseApiEnv } from '../env.js';

const baseEnv = {
  DATABASE_URL: 'postgres://test:test@example.invalid:5432/test',
  API_BEARER_TOKEN: 'test-api-bearer',
};

function parse(overrides: Record<string, string | undefined> = {}) {
  return parseApiEnv({ ...baseEnv, ...overrides });
}

describe('API env Inicis mobile boundary', () => {
  it('keeps Inicis mobile disabled by default and preserves generic provider config', () => {
    const env = parse();

    expect(env.INICIS_MOBILE).toEqual({
      enabled: false,
      allowedMethods: [],
      newCheckoutDisabled: false,
      inFlightDrainSupported: false,
      statusReconciliationSupported: false,
      iniapiFullRefundSupported: false,
      configuredKeyNames: [],
    });
  });

  it('parses only dedicated Inicis key names into a value-safe capability policy', () => {
    const env = parse({
      INICIS_MOBILE_ENABLED: 'true',
      INICIS_MOBILE_ALLOWED_METHODS: '["card","kakaoPay","naverPay","tossPay"]',
      INICIS_MOBILE_NEW_CHECKOUT_DISABLED: 'true',
      INICIS_MOBILE_IN_FLIGHT_DRAIN_SUPPORTED: 'true',
      INICIS_MOBILE_STATUS_RECONCILIATION_SUPPORTED: 'true',
      INICIS_MOBILE_MID: 'synthetic-mobile-mid',
      INICIS_MOBILE_HASH_KEY: 'synthetic-hash-key',
      INICIS_MOBILE_SIGN_KEY: 'synthetic-sign-key',
      INICIS_INIAPI_MID: 'synthetic-iniapi-mid',
      INICIS_INIAPI_KEY: 'synthetic-iniapi-key',
      INICIS_INIAPI_CLIENT_IP: '192.0.2.10',
      INICIS_INIAPI_FULL_REFUND_SUPPORTED: 'true',
    });

    expect(env.INICIS_MOBILE).toEqual({
      enabled: true,
      allowedMethods: ['card', 'kakaoPay', 'naverPay', 'tossPay'],
      newCheckoutDisabled: true,
      inFlightDrainSupported: true,
      statusReconciliationSupported: true,
      iniapiFullRefundSupported: true,
      configuredKeyNames: [
        'INICIS_INIAPI_CLIENT_IP',
        'INICIS_INIAPI_KEY',
        'INICIS_INIAPI_MID',
        'INICIS_MOBILE_HASH_KEY',
        'INICIS_MOBILE_MID',
      ],
    });
    expect(JSON.stringify(env.INICIS_MOBILE)).not.toContain('synthetic');
    expect(JSON.stringify(env.INICIS_MOBILE)).not.toContain('SIGN_KEY');
  });

  it('fails closed when generic payment provider keys and Inicis keys are combined', () => {
    expect(() => parse({
      PAYMENT_PROVIDER_ENV: 'sandbox',
      INICIS_MOBILE_ENABLED: 'true',
      INICIS_MOBILE_ALLOWED_METHODS: '["card"]',
    })).toThrowError(/PAYMENT_PROVIDER_ENV/);
  });

  it.each([
    ['not-json'],
    ['[]'],
    ['["card","card"]'],
    ['["Card"]'],
    ['[""]'],
    ['["toss"]'],
  ])('rejects invalid case-sensitive method arrays: %s', (methods) => {
    expect(() => parse({
      INICIS_MOBILE_ENABLED: 'true',
      INICIS_MOBILE_ALLOWED_METHODS: methods,
    })).toThrowError(/INICIS_MOBILE_ALLOWED_METHODS/);
  });

  it('scans only Inicis prefixes for unknown keys', () => {
    expect(() => parse({ OTHER_PREFIX_ENABLED: 'true' })).not.toThrow();
    expect(() => parse({ INICIS_MOBILE_EXTRA: 'true' })).toThrowError(/INICIS_MOBILE_EXTRA/);
    expect(() => parse({ INICIS_INIAPI_EXTRA: 'true' })).toThrowError(/INICIS_INIAPI_EXTRA/);
  });

  it('lists key names without leaking env values in parser errors', () => {
    const secretMarker = 'synthetic-secret-marker';

    try {
      parse({
        INICIS_MOBILE_ENABLED: 'true',
        INICIS_MOBILE_ALLOWED_METHODS: '["card"]',
        INICIS_MOBILE_HASH_KEY: secretMarker,
        INICIS_MOBILE_EXTRA: secretMarker,
      });
    } catch (error) {
      expect(error).toBeInstanceOf(ZodError);
      expect(String(error)).toContain('INICIS_MOBILE_EXTRA');
      expect(String(error)).not.toContain(secretMarker);
      return;
    }

    throw new Error('Expected parser to reject unknown Inicis key');
  });
});
