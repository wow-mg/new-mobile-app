# TASK-5.11.12 A3 Contract/API Implementation Plan

## Scope

- Work-unit ID: `TASK-5.11.12`
- Artifact path: `docs/plans/work-units/TASK-5.11.12/03-contract-api/`
- Owner role: Backend/API Integrator
- Consuming mobile flow: future mobile Inicis checkout capability gating; no mobile UI or provider runtime semantics in this lane.
- Endpoint method/path: not applicable. This lane is an API runtime environment parser boundary only.
- Request/response/error schema: not applicable. No public API contract or `packages/contracts` shape changes.
- Affected paths planned:
  - `apps/api/src/env.ts`
  - `apps/api/src/__tests__/env.test.ts`
  - `PROJECT_ENVIRONMENT.md`
  - `docs/plans/work-units/TASK-5.11.12/03-contract-api/*`

## Source Of Truth Inputs

- `AGENTS.md`: TDD required, no secrets, branch/PR workflow, contracts package SoT, verification expectations.
- `PROJECT_ENVIRONMENT.md`: current API runtime env vars, secret-injection rules, payment-provider sandbox boundary.
- `.agents/skills/wm/SKILL.md`: `$wm` tests-first, plan review, checkpoint/final review, evidence, and diff/status requirements.
- `.agents/skills/mobile-backend-api-integrator-workflow/SKILL.md`: Backend/API plan packet and reviewer requirements.
- `.agents/skills/mobile-backend-api-integrator-workflow/references/sot.md`: repo-local SoT map.
- `/workspace/state/codex-role-workflow-TASK-5.11.12.json`: READY_FOR_EXECUTION, exact base, scope includes/excludes, secret safety, external proof boundary.
- Task prompt: Lane A3 acceptance and forbidden scope.

Unknown or missing SoT: parent attachment #483 is not present as a local file, and the durable artifact directory did not exist before this run. I am using the routing artifact and prompt-provided Task SoT as the local execution packet.

## Planned Contract Boundary

- Add a dedicated, server-private Inicis mobile env parser/key-name boundary in `apps/api/src/env.ts`.
- Accept only these dedicated key names for the new parser boundary:
  - `INICIS_MOBILE_ENABLED`
  - `INICIS_MOBILE_ALLOWED_METHODS`
  - `INICIS_MOBILE_NEW_CHECKOUT_DISABLED`
  - `INICIS_MOBILE_IN_FLIGHT_DRAIN_SUPPORTED`
  - `INICIS_MOBILE_STATUS_RECONCILIATION_SUPPORTED`
  - `INICIS_MOBILE_MID`
  - `INICIS_MOBILE_HASH_KEY`
  - `INICIS_MOBILE_SIGN_KEY`
  - `INICIS_INIAPI_MID`
  - `INICIS_INIAPI_KEY`
  - `INICIS_INIAPI_CLIENT_IP`
  - `INICIS_INIAPI_FULL_REFUND_SUPPORTED`
- Keep values synthetic in tests and never report values.
- Keep `INICIS_MOBILE_SIGN_KEY` optional/unconfigured and unused. Do not inject, serialize, log, attach, or require SignKey.
- Fail closed when any generic `PAYMENT_PROVIDER_*` config is combined with dedicated Inicis config.
- Validate `INICIS_MOBILE_ALLOWED_METHODS` as a case-sensitive JSON array containing unique, non-empty values from exactly `card`, `kakaoPay`, `naverPay`, and `tossPay` when `INICIS_MOBILE_ENABLED` is true.
- Scan unknown keys only for `INICIS_MOBILE_` and `INICIS_INIAPI_` prefixes.
- Keep parser errors safe by listing key names and issue categories only; do not include env values.
- Model `INICIS_MOBILE_NEW_CHECKOUT_DISABLED` separately from future `INICIS_MOBILE_IN_FLIGHT_DRAIN_SUPPORTED`, `INICIS_MOBILE_STATUS_RECONCILIATION_SUPPORTED`, and `INICIS_INIAPI_FULL_REFUND_SUPPORTED` compatibility flags, without implementing provider/runtime semantics.
- Missing MID/provider metadata is not a Lane A3 blocker; MID/key/client-IP key names remain optional private configuration placeholders only.
- Preserve `operatorManagedOffline` behavior by avoiding contract or service changes that strengthen or replace it.

## Backend/API Packet Fields

- Auth/session behavior: not changed. Existing API bearer/session gates are untouched.
- Retry behavior: not changed. No endpoint, client retry policy, provider retry policy, or queue behavior is introduced.
- Error mapping: parser failures are local startup/configuration validation errors only; they must list key names and issue categories without env values. No public API error envelope changes.
- Mock/fixture compatibility: no mobile mock contract or `packages/contracts` fixture changes. Env tests use synthetic placeholder values only.
- Migration assessment: no database schema, migration, or data migration.
- Rollback assessment: revert `apps/api/src/env.ts`, `apps/api/src/__tests__/env.test.ts`, and the `PROJECT_ENVIRONMENT.md` env-var documentation update. No external state rollback.
- Runtime smoke/service evidence: no backend service behavior, route, provider transport, deployment, or live service change. Local verification gates are the runtime smoke evidence for this parser boundary.
- Reviewers: plan and final reviews use `wm-contract-reviewer` and `wm-implementation-reviewer`; additional completion-review handoff is recorded for Mobile Architecture, QA/Release, and Product/Planning.
- Completion diff/status: before reporting Done, run `git diff -- apps/api/src/env.ts apps/api/src/__tests__/env.test.ts PROJECT_ENVIRONMENT.md docs/plans/work-units/TASK-5.11.12/03-contract-api` and `git status --short`, and include material results in the completion report.

## Non-Goals

- No provider values, MID capability proof, notification semantics, client-IP semantics, provider protocol behavior, URL registration proof, live/sandbox provider access, transport wiring, payment/refund execution, partial refunds, PC payment, dependency additions/updates, unrelated refactors, commit, push, merge, deploy, production action, or external platform state changes.
- No changes to `packages/contracts`, API routes, provider adapters, payment/refund services, database schema, mobile code, or runtime deployment.
- `PROJECT_ENVIRONMENT.md` may be updated only to keep the API env-var SoT synchronized with the new key-name boundary and to restate that values remain private and do not prove provider readiness.

## Tests First Plan

1. Add `apps/api/src/__tests__/env.test.ts` with the first failing tests for:
   - dedicated Inicis keys parse as a separate capability-policy object using synthetic values;
   - generic `PAYMENT_PROVIDER_*` and Inicis keys are mutually exclusive;
   - method array grammar is JSON, case-sensitive, non-empty, unique, and restricted to allowed methods;
   - unknown-key scan is limited to `INICIS_MOBILE_` and `INICIS_INIAPI_`;
   - errors list key names but not synthetic values;
   - SignKey remains optional and absent from parsed output/reportable policy;
   - new-checkout disable is separate from future compatibility booleans;
   - default config preserves offline/operator-managed mode by leaving Inicis disabled.
2. Run the narrow failing test command and record exit status.
3. Implement the smallest `apps/api/src/env.ts` parser/export change to satisfy tests.

## Verification And Evidence

- Narrow contract/API test: `pnpm --filter @template/api exec vitest run src/__tests__/env.test.ts`
- Applicable typecheck: `pnpm --filter @template/api lint`
- API package regression: `pnpm --filter @template/api test`
- PR readiness gate: `pnpm run test:runtime`
- PR readiness gate: `pnpm turbo run lint test`
- Conditional local harness gate for the planned `PROJECT_ENVIRONMENT.md` change: `pnpm run test:local-harness`
- Evidence path: `docs/plans/work-units/TASK-5.11.12/03-contract-api/command-output.md`
- Review evidence:
  - plan review: `plan-review-contract.md/json`, `plan-review-implementation.md/json`
  - checkpoint review or source-backed skip record: `checkpoint-1.md`, `checkpoint-2.md`
  - final review: `final-review-contract.md/json`, `final-review-implementation.md/json`
- Additional completion-review handoff: record Mobile Architecture, QA/Release, and Product/Planning completion review readiness in `completion-review-handoff.md` after local implementation evidence exists. These are not self-approvals and do not replace the required `wm-*` final reviews.

## Checkpoints

- Checkpoint 1: after adding failing env tests, run the narrow test and record failure in `command-output.md`; record `checkpoint-1.md` with the approved plan, checkpoint diff, command output, evidence path, remaining plan impact, and either a bounded read-only checkpoint review or source-backed skip reason. Planned skip reason if applicable: this checkpoint contains tests/evidence only, no implementation behavior, and `$wm` permits a source-backed skip reason when no material risk changed.
- Checkpoint 2: after implementing `apps/api/src/env.ts` and updating `PROJECT_ENVIRONMENT.md`, run the narrow test, API typecheck, API package regression, `test:runtime`, `turbo lint test`, and `test:local-harness`; record `checkpoint-2.md` with the approved plan, checkpoint diff, command output, evidence path, remaining plan impact, and final `wm-contract-reviewer` plus `wm-implementation-reviewer` verdicts.

## Human Gates And External Proof Boundary

No human gate is required for this local schema/key-name parser work. Human gates remain binding for production, live provider/payment/refund, secrets, privileged access, irreversible migration, and failed-gate risk.

Local tests and reviews do not prove KG Inicis capability/protocol, registered URLs/client IP, sandbox/live money movement, deployment, release, or production readiness.
