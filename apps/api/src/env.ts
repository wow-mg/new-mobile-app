import { z } from 'zod';

const baseSchema = z.object({
  DATABASE_URL: z.url(),
  API_PORT: z.coerce.number().int().default(3000),
  API_BEARER_TOKEN: z.string().min(1),
  PARTICIPANT_PREVIEW_BEARER_TOKEN: z.string().min(1).optional(),
  OPERATOR_BEARER_TOKEN: z.string().min(1).optional(),
  PUBLIC_AUTH_BASE_URL: z.url().optional(),
  SERVICE_REST_API_KEY: z.string().min(1).optional(),
  KAKAO_CLIENT_SECRET: z.string().min(1).optional(),
  EXPO_PUBLIC_APP_SCHEME: z.string().regex(/^[a-z][a-z0-9+.-]*$/i).optional(),
  PAYMENT_PROVIDER_ENV: z.enum(['sandbox', 'dev-staging']).optional(),
  PAYMENT_PROVIDER_BASE_URL: z.url().optional(),
  PAYMENT_PROVIDER_MERCHANT_ID: z.string().min(1).optional(),
  PAYMENT_PROVIDER_SECRET: z.string().min(1).optional(),
});

const inicisMobileAllowedMethods = ['card', 'kakaoPay', 'naverPay', 'tossPay'] as const;
const inicisKnownKeys = new Set([
  'INICIS_MOBILE_ENABLED',
  'INICIS_MOBILE_ALLOWED_METHODS',
  'INICIS_MOBILE_NEW_CHECKOUT_DISABLED',
  'INICIS_MOBILE_IN_FLIGHT_DRAIN_SUPPORTED',
  'INICIS_MOBILE_STATUS_RECONCILIATION_SUPPORTED',
  'INICIS_MOBILE_MID',
  'INICIS_MOBILE_HASH_KEY',
  'INICIS_MOBILE_SIGN_KEY',
  'INICIS_INIAPI_MID',
  'INICIS_INIAPI_KEY',
  'INICIS_INIAPI_CLIENT_IP',
  'INICIS_INIAPI_FULL_REFUND_SUPPORTED',
]);
const inicisReportableConfiguredKeys = [
  'INICIS_INIAPI_CLIENT_IP',
  'INICIS_INIAPI_KEY',
  'INICIS_INIAPI_MID',
  'INICIS_MOBILE_HASH_KEY',
  'INICIS_MOBILE_MID',
] as const;
const genericProviderKeys = [
  'PAYMENT_PROVIDER_ENV',
  'PAYMENT_PROVIDER_BASE_URL',
  'PAYMENT_PROVIDER_MERCHANT_ID',
  'PAYMENT_PROVIDER_SECRET',
] as const;

type EnvSource = Record<string, string | undefined>;
type InicisMobileAllowedMethod = (typeof inicisMobileAllowedMethods)[number];

type InicisMobilePolicy = {
  enabled: boolean;
  allowedMethods: InicisMobileAllowedMethod[];
  newCheckoutDisabled: boolean;
  inFlightDrainSupported: boolean;
  statusReconciliationSupported: boolean;
  iniapiFullRefundSupported: boolean;
  configuredKeyNames: string[];
};

type SafeIssue = {
  key: string;
  message: string;
};

function hasConfiguredValue(source: EnvSource, key: string) {
  return source[key] !== undefined && source[key] !== '';
}

function readBoolean(source: EnvSource, key: string, issues: SafeIssue[]) {
  const value = source[key];
  if (value === undefined || value === '') return false;
  if (value === 'true') return true;
  if (value === 'false') return false;
  issues.push({ key, message: `${key} must be true or false` });
  return false;
}

function readAllowedMethods(
  source: EnvSource,
  enabled: boolean,
  issues: SafeIssue[],
): InicisMobileAllowedMethod[] {
  const value = source.INICIS_MOBILE_ALLOWED_METHODS;
  if (value === undefined || value === '') {
    if (enabled) {
      issues.push({
        key: 'INICIS_MOBILE_ALLOWED_METHODS',
        message: 'INICIS_MOBILE_ALLOWED_METHODS must be a non-empty JSON array when INICIS_MOBILE_ENABLED is true',
      });
    }
    return [];
  }

  let parsed: unknown;
  try {
    parsed = JSON.parse(value);
  } catch {
    issues.push({
      key: 'INICIS_MOBILE_ALLOWED_METHODS',
      message: 'INICIS_MOBILE_ALLOWED_METHODS must be valid JSON',
    });
    return [];
  }

  const allowed = new Set<string>(inicisMobileAllowedMethods);
  if (
    !Array.isArray(parsed)
    || parsed.length === 0
    || parsed.some((method) => typeof method !== 'string' || !allowed.has(method))
    || new Set(parsed).size !== parsed.length
  ) {
    issues.push({
      key: 'INICIS_MOBILE_ALLOWED_METHODS',
      message: 'INICIS_MOBILE_ALLOWED_METHODS must contain unique case-sensitive supported method names',
    });
    return [];
  }

  return parsed as InicisMobileAllowedMethod[];
}

function throwSafeIssues(issues: SafeIssue[]) {
  if (issues.length === 0) return;

  z.object({}).superRefine((_, context) => {
    for (const issue of issues) {
      context.addIssue({
        code: 'custom',
        path: [issue.key],
        message: issue.message,
      });
    }
  }).parse({});
}

function parseInicisMobilePolicy(source: EnvSource): InicisMobilePolicy {
  const issues: SafeIssue[] = [];

  for (const key of Object.keys(source)) {
    if ((key.startsWith('INICIS_MOBILE_') || key.startsWith('INICIS_INIAPI_')) && !inicisKnownKeys.has(key)) {
      issues.push({ key, message: `Unknown Inicis environment key: ${key}` });
    }
  }

  const hasInicisKeys = [...inicisKnownKeys].some((key) => hasConfiguredValue(source, key));
  const conflictingGenericKey = genericProviderKeys.find((key) => hasConfiguredValue(source, key));
  if (hasInicisKeys && conflictingGenericKey) {
    issues.push({
      key: conflictingGenericKey,
      message: `${conflictingGenericKey} cannot be combined with dedicated Inicis mobile environment keys`,
    });
  }

  const enabled = readBoolean(source, 'INICIS_MOBILE_ENABLED', issues);
  const allowedMethods = readAllowedMethods(source, enabled, issues);
  const policy = {
    enabled,
    allowedMethods,
    newCheckoutDisabled: readBoolean(source, 'INICIS_MOBILE_NEW_CHECKOUT_DISABLED', issues),
    inFlightDrainSupported: readBoolean(source, 'INICIS_MOBILE_IN_FLIGHT_DRAIN_SUPPORTED', issues),
    statusReconciliationSupported: readBoolean(source, 'INICIS_MOBILE_STATUS_RECONCILIATION_SUPPORTED', issues),
    iniapiFullRefundSupported: readBoolean(source, 'INICIS_INIAPI_FULL_REFUND_SUPPORTED', issues),
    configuredKeyNames: inicisReportableConfiguredKeys.filter((key) => hasConfiguredValue(source, key)),
  };

  throwSafeIssues(issues);

  return policy;
}

export function parseApiEnv(source: EnvSource) {
  const baseEnv = baseSchema.parse({
    DATABASE_URL: source.DATABASE_URL,
    API_PORT: source.API_PORT,
    API_BEARER_TOKEN: source.API_BEARER_TOKEN,
    PARTICIPANT_PREVIEW_BEARER_TOKEN: source.PARTICIPANT_PREVIEW_BEARER_TOKEN,
    OPERATOR_BEARER_TOKEN: source.OPERATOR_BEARER_TOKEN,
    PUBLIC_AUTH_BASE_URL: source.PUBLIC_AUTH_BASE_URL,
    SERVICE_REST_API_KEY: source.SERVICE_REST_API_KEY,
    KAKAO_CLIENT_SECRET: source.KAKAO_CLIENT_SECRET,
    EXPO_PUBLIC_APP_SCHEME: source.EXPO_PUBLIC_APP_SCHEME,
    PAYMENT_PROVIDER_ENV: source.PAYMENT_PROVIDER_ENV,
    PAYMENT_PROVIDER_BASE_URL: source.PAYMENT_PROVIDER_BASE_URL,
    PAYMENT_PROVIDER_MERCHANT_ID: source.PAYMENT_PROVIDER_MERCHANT_ID,
    PAYMENT_PROVIDER_SECRET: source.PAYMENT_PROVIDER_SECRET,
  });

  return {
    ...baseEnv,
    INICIS_MOBILE: parseInicisMobilePolicy(source),
  };
}

export const Env = parseApiEnv(process.env);
