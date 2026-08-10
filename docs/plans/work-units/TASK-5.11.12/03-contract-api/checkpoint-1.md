# Checkpoint 1

Status: first failing test recorded before implementation.

Scope: Lane A3 dedicated mobile Inicis env schema/key-name boundary only.

Evidence:

- `command-output.md` records the first failing command:
  `pnpm --filter @template/api exec vitest run src/__tests__/env.test.ts`
- Exit status: 1
- Failure reason: `parseApiEnv is not a function`, proving the new env-boundary tests failed before implementation.

Checkpoint review handling:

- Plan reviews from `wm-contract-reviewer` and `wm-implementation-reviewer` were obtained before implementation.
- Both current plan reviews are `GO` in `plan-review-contract.json` and `plan-review-implementation.json`.

Out-of-scope controls:

- No provider values, provider protocol behavior, transport wiring, payment/refund execution, partial refunds, PC payment, dependency additions, deployment, merge, or external platform state changes were implemented.
- Synthetic fixtures and key names only.
