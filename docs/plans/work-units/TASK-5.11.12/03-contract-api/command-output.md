## Checkpoint 1 failing test

Command: pnpm --filter @template/api exec vitest run src/__tests__/env.test.ts


 RUN  v2.1.9 /workspace/projects/Wondermove-Inc/new-mobile-app/apps/api

 ❯ src/__tests__/env.test.ts (11 tests | 11 failed) 22ms
   × API env Inicis mobile boundary > keeps Inicis mobile disabled by default and preserves generic provider config 6ms
     → parseApiEnv is not a function
   × API env Inicis mobile boundary > parses only dedicated Inicis key names into a value-safe capability policy 1ms
     → parseApiEnv is not a function
   × API env Inicis mobile boundary > fails closed when generic payment provider keys and Inicis keys are combined 5ms
     → expected [Function] to throw error matching /PAYMENT_PROVIDER_ENV/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: not-json 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: [] 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["card","card"] 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["Card"] 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: [""] 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["toss"] 1ms
     → expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'
   × API env Inicis mobile boundary > scans only Inicis prefixes for unknown keys 1ms
     → expected [Function] to not throw an error but 'TypeError: pars…' was thrown
   × API env Inicis mobile boundary > lists key names without leaking env values in parser errors 1ms
     → expected TypeError: parseApi… to be an instance of ZodError

⎯⎯⎯⎯⎯⎯ Failed Tests 11 ⎯⎯⎯⎯⎯⎯⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > keeps Inicis mobile disabled by default and preserves generic provider config
TypeError: parseApiEnv is not a function
 ❯ parse src/__tests__/env.test.ts:11:10
      9| 
     10| function parse(overrides: Record<string, string | undefined> = {}) {
     11|   return parseApiEnv({ ...baseEnv, ...overrides });
       |          ^
     12| }
     13| 
 ❯ src/__tests__/env.test.ts:16:17

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[1/11]⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > parses only dedicated Inicis key names into a value-safe capability policy
TypeError: parseApiEnv is not a function
 ❯ parse src/__tests__/env.test.ts:11:10
      9| 
     10| function parse(overrides: Record<string, string | undefined> = {}) {
     11|   return parseApiEnv({ ...baseEnv, ...overrides });
       |          ^
     12| }
     13| 
 ❯ src/__tests__/env.test.ts:30:17

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[2/11]⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > fails closed when generic payment provider keys and Inicis keys are combined
AssertionError: expected [Function] to throw error matching /PAYMENT_PROVIDER_ENV/ but got 'parseApiEnv is …'

- Expected: 
/PAYMENT_PROVIDER_ENV/

+ Received: 
"__vite_ssr_import_2__.parseApiEnv is not a function"

 ❯ src/__tests__/env.test.ts:69:9
     67|       INICIS_MOBILE_ENABLED: 'true',
     68|       INICIS_MOBILE_ALLOWED_METHODS: '["card"]',
     69|     })).toThrowError(/PAYMENT_PROVIDER_ENV/);
       |         ^
     70|   });
     71| 

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[3/11]⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: not-json
 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: []
 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["card","card"]
 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["Card"]
 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: [""]
 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > rejects invalid case-sensitive method arrays: ["toss"]
AssertionError: expected [Function] to throw error matching /INICIS_MOBILE_ALLOWED_METHODS/ but got 'parseApiEnv is …'

- Expected: 
/INICIS_MOBILE_ALLOWED_METHODS/

+ Received: 
"__vite_ssr_import_2__.parseApiEnv is not a function"

 ❯ src/__tests__/env.test.ts:83:9
     81|       INICIS_MOBILE_ENABLED: 'true',
     82|       INICIS_MOBILE_ALLOWED_METHODS: methods,
     83|     })).toThrowError(/INICIS_MOBILE_ALLOWED_METHODS/);
       |         ^
     84|   });
     85| 

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[4/11]⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > scans only Inicis prefixes for unknown keys
AssertionError: expected [Function] to not throw an error but 'TypeError: pars…' was thrown

- Expected: 
undefined

+ Received: 
"TypeError: __vite_ssr_import_2__.parseApiEnv is not a function"

 ❯ src/__tests__/env.test.ts:87:63
     85| 
     86|   it('scans only Inicis prefixes for unknown keys', () => {
     87|     expect(() => parse({ OTHER_PREFIX_ENABLED: 'true' })).not.toThrow(…
       |                                                               ^
     88|     expect(() => parse({ INICIS_MOBILE_EXTRA: 'true' })).toThrowError(…
     89|     expect(() => parse({ INICIS_INIAPI_EXTRA: 'true' })).toThrowError(…

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[5/11]⎯

 FAIL  src/__tests__/env.test.ts > API env Inicis mobile boundary > lists key names without leaking env values in parser errors
AssertionError: expected TypeError: parseApi… to be an instance of ZodError
 ❯ src/__tests__/env.test.ts:103:21
    101|       });
    102|     } catch (error) {
    103|       expect(error).toBeInstanceOf(ZodError);
       |                     ^
    104|       expect(String(error)).toContain('INICIS_MOBILE_EXTRA');
    105|       expect(String(error)).not.toContain(secretMarker);

⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯⎯[6/11]⎯

 Test Files  1 failed (1)
      Tests  11 failed (11)
   Start at  13:36:01
   Duration  867ms (transform 62ms, setup 0ms, collect 159ms, tests 22ms, environment 0ms, prepare 100ms)

undefined
/workspace/projects/Wondermove-Inc/new-mobile-app/apps/api:
 ERR_PNPM_RECURSIVE_EXEC_FIRST_FAIL  Command failed with exit code 1: vitest run src/__tests__/env.test.ts

Exit status: 1

## Verification after implementation

Command: `pnpm --filter @template/api exec vitest run src/__tests__/env.test.ts`

Exit status: 0

Summary: `apps/api/src/__tests__/env.test.ts` passed with 11 tests.

Command: `pnpm --filter @template/api lint`

Exit status: 0

Summary: `tsc --noEmit` passed for `@template/api`.

Command: `pnpm --filter @template/api test`

Exit status: 1

Summary: failed before this task's env boundary on package resolution for `@template/contracts`; multiple API suites could not resolve the package entry because the local `packages/contracts/dist` output was absent.

Command: `pnpm --filter @template/contracts build`

Exit status: 0

Summary: built `@template/contracts` local `dist` output required by package exports.

Command: `pnpm --filter @template/api test`

Exit status: 0

Summary: all API tests passed after the contracts package build: 17 test files, 141 tests.

Command: `pnpm run test:runtime`

Exit status: 0

Summary: runtime validators, project-environment drift checks, evidence hygiene, and 47 hook fixture tests passed.

Command: `pnpm turbo run lint test`

Exit status: 1

Summary: API, contracts, and lint tasks passed, but `mobile#test` failed on two pre-existing/out-of-scope Jest snapshot mismatches in `apps/mobile/__tests__/pool-ko-participant-display.test.tsx`; received output includes `company-legal-footer`. No mobile snapshots were updated because mobile UI snapshot changes are outside Lane A3 scope.

Command: `pnpm run test:local-harness`

Exit status: 1

Summary: preflight and nested `test:runtime` passed, then the harness stopped at the same nested `pnpm turbo run lint test` failure in `mobile#test` due the two out-of-scope `pool-ko-participant-display` snapshot mismatches.

Command: `git diff -- apps/api/src/env.ts apps/api/src/__tests__/env.test.ts PROJECT_ENVIRONMENT.md docs/plans/work-units/TASK-5.11.12/03-contract-api`

Exit status: 0

Summary: diff inspected; code changes are scoped to `apps/api/src/env.ts`, `apps/api/src/__tests__/env.test.ts`, `PROJECT_ENVIRONMENT.md`, and durable `03-contract-api` evidence.

Command: `git status --short`

Exit status: 0

Summary:

```text
 M PROJECT_ENVIRONMENT.md
 M apps/api/src/env.ts
?? apps/api/src/__tests__/
?? docs/plans/work-units/TASK-5.11.12/
```

## Final read-only reviews

Command: `node scripts/codex-headless-review.mjs --json-envelope --agent wm-contract-reviewer --prompt docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract-prompt.md --out docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract.md`

Exit status: 1

Summary: first final contract review produced a substantive `NO_GO`, but JSON-envelope validation failed because the reviewer used non-enum owner label `QA/release`. The prompt was tightened to require exact owner enum labels.

Command: `node scripts/codex-headless-review.mjs --json-envelope --agent wm-contract-reviewer --prompt docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract-prompt.md --out docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract.md`

Exit status: 0

Summary: `wm-contract-reviewer` returned validated `NO_GO`. Finding: required broad readiness gates remain failing due out-of-scope mobile snapshot mismatches. Contract drift: none; Lane A3 parser criteria satisfied. Evidence files: `final-review-contract.md` and `final-review-contract.json`.

Command: `node scripts/codex-headless-review.mjs --json-envelope --agent wm-implementation-reviewer --prompt docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-implementation-prompt.md --out docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-implementation.md`

Exit status: 0

Summary: `wm-implementation-reviewer` returned validated `NO_GO`. Finding: required PR readiness gates remain failed because workspace lint/test and local harness both record exit 1 due out-of-scope mobile snapshot mismatches. Reviewer found no implementation-scope drift in the parser/test/doc changes. Evidence files: `final-review-implementation.md` and `final-review-implementation.json`.

Command: `node scripts/codex-headless-review.mjs --agent wm-gate-fix-advisor --prompt docs/plans/work-units/TASK-5.11.12/03-contract-api/gate-fix-advisor-prompt.md --out docs/plans/work-units/TASK-5.11.12/03-contract-api/gate-fix-advisor.md`

Exit status: 0

Summary: `wm-gate-fix-advisor` classified `pnpm turbo run lint test` and `pnpm run test:local-harness` as PR-blocking failures caused by the same out-of-scope mobile Jest snapshot mismatch in `apps/mobile/__tests__/pool-ko-participant-display.test.tsx`. Advisor identified Mobile App Dev as owner for the snapshot/code fix and QA/Release as owner for readiness disposition/rerun. It explicitly classified mobile snapshot updating as out of scope for this Backend/API Lane A3 agent.

Command: `node scripts/codex-headless-review.mjs --json-envelope --agent po-planning-reviewer --prompt docs/plans/work-units/TASK-5.11.12/03-contract-api/planning-completion-review-prompt.md --out docs/plans/work-units/TASK-5.11.12/03-contract-api/planning-completion-review.md`

Exit status: 0

Summary: `po-planning-reviewer` returned validated `NO_GO`. Findings: required PR readiness gates remain failed and final `wm-*` reviewers returned `NO_GO`; additional completion reviews for Mobile Architecture and QA/Release remain handoff requests rather than recorded completion decisions. Scope/non-goals are otherwise aligned and failed-gate risk was not bypassed.
