# TASK-5.11.11 Lane A2 apps/console implementation plan

## Scope

- Work unit: `task-5-11-lane-a-console`
- Artifact path: `docs/plans/work-units/task-5-11-lane-a-console/04-mobile-app/`
- Task: `TASK-5.11.11`
- Base: `7e1d1644d5fba61fba63d566c8c6ee8c50b09ac6`
- Branch: `feat/lane-a-console-six-screens`

Create a new Expo Router runtime under `apps/console` with exactly six screens:

1. tournament information
2. tournament settings
3. events/divisions
4. approval
5. participants
6. payment/refund

## Design option

Use an isolated admin-dark semantic token scope in `apps/console` only. Do not write admin token values into `apps/mobile` or unscoped mobile roots.

## State matrix

| Screen | Default | Loading | Empty | Error | Permission denied |
| --- | --- | --- | --- | --- | --- |
| tournament information | mock records | local loading copy | no records copy | safe error copy | H1 fail-closed |
| settings | mock records | local loading copy | no records copy | safe error copy | H1 fail-closed |
| events/divisions | mock records | local loading copy | no records copy | safe error copy | H1 fail-closed |
| approval | mock records | local loading copy | no records copy | safe error copy | H1 fail-closed |
| participants | mock records | local loading copy | no records copy | safe error copy | H1 fail-closed |
| payment/refund | mock records only | local loading copy | no records copy | safe error copy | H1 fail-closed |

## API contract / mock status

- Lane A only uses local mock/dev records in `apps/console/src/admin/mockConsoleData.ts`.
- Provider calls, real payment/refund execution, callbacks, webhooks, and production credentials are explicitly not implemented.
- No `packages/contracts` changes are required for this A2 shell.

## First tests

- `apps/console/__tests__/console-shell.test.tsx`
  - exactly six route definitions
  - stable kebab-case `testID` selectors
  - each route component renders its screen testID
  - default/loading/empty/error/permission-denied states
  - H1 unauthorized fail-closed behavior
  - immutable audit panel visibility

## Selector impact

New selectors are all prefixed with `console-`, for example `console-nav-payment-refund`, `console-state-permission-denied`, and `console-immutable-audit-trail`.

## Reviewers

Required before Done: Design, Mobile Architect, QA/Release, and implementation reviewer.

## Non-goals / stop conditions

- No dashboard or settlement screen.
- No seventh route.
- No dependency installation or lockfile mutation.
- No provider, production, merge, deploy, or external payment/refund behavior.
