# Checkpoint 2

Status: implementation and verification complete for supervising review, with failed broad gates recorded.

Implemented scope:

- `apps/api/src/env.ts` now exports `parseApiEnv` and derives a value-safe `INICIS_MOBILE` policy from dedicated key names only.
- `INICIS_MOBILE_SIGN_KEY` is accepted as an optional key name but is not required, serialized, logged, attached, injected, or reported in the parsed policy.
- Generic `PAYMENT_PROVIDER_*` keys and dedicated Inicis keys are mutually exclusive.
- `INICIS_MOBILE_ALLOWED_METHODS` is parsed as a case-sensitive non-empty unique JSON array when enabled, limited to `card`, `kakaoPay`, `naverPay`, and `tossPay`.
- Unknown-key scanning is limited to `INICIS_MOBILE_` and `INICIS_INIAPI_` prefixes.
- New checkout disable is separate from future in-flight drain, status reconciliation, and full-refund compatibility flags.
- `PROJECT_ENVIRONMENT.md` documents the key-name boundary and secret-safety constraints.

Passing local evidence:

- `pnpm --filter @template/api exec vitest run src/__tests__/env.test.ts`: exit 0
- `pnpm --filter @template/api lint`: exit 0
- `pnpm --filter @template/contracts build`: exit 0
- `pnpm --filter @template/api test`: exit 0 after building contracts
- `pnpm run test:runtime`: exit 0

Failed gates requiring supervising review:

- `pnpm --filter @template/api test`: first attempt exit 1 because local `@template/contracts` package exports required absent `dist` output. It passed after `pnpm --filter @template/contracts build`.
- `pnpm turbo run lint test`: exit 1 because `mobile#test` has two out-of-scope snapshot mismatches in `apps/mobile/__tests__/pool-ko-participant-display.test.tsx`.
- `pnpm run test:local-harness`: exit 1 because it stopped at the same nested `mobile#test` snapshot mismatches.

External proof boundaries:

- Local tests do not prove KG Inicis capability/protocol, registered URLs/client IP, sandbox/live money movement, deployment, release, or production readiness.
- Human gates remain binding for production, live provider/payment/refund, secrets, privileged access, irreversible migration, and failed-gate risk.
