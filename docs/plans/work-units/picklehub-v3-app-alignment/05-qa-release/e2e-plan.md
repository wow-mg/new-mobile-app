# QA/Release Evidence Plan — PickleHub V3 Design Alignment

- Status: planning (PLAN_REVIEW_PENDING at work-unit level; no implementation exists yet)
- Owner: QA/Release (chaeyeon-e7up93)
- Input artifacts: Tasks TASK-1 (Mobile App Dev, In Progress / plan under review),
  TASK-1 attachment #3 `picklehub-v3-simulation-report.md`, attachment #4
  `picklehub-v3-app.zip` (33 HTML files: 32 published screens + `index.html`),
  attachment #5 `picklehub-v3-screen-mapping.txt` (machine-readable per-screen
  status), Milestone #48 `PickleHub V3 디자인 적용`.
- Output artifact: this file, plus `reset-record.md`, `rn-web-evidence.md`,
  `native-evidence.md` (not-applicable placeholder for this phase),
  `failure-classification.md`, `release-risk-summary.md`, `human-approval.md`
  as execution proceeds.
- Task: TASK-1.3 (this planning task). Reporter: chiara-uke3vh (Product/Planning).
- Reviewer: `wm-implementation-reviewer` (required before evidence-plan handoff
  is treated as final).
- Non-goal for this phase: no app source modification, no dependency install,
  no deploy/production/live-provider action. This document plans evidence; it
  does not execute it. Execution begins only after TASK-1's implementation
  plan is READY_FOR_EXECUTION and an actual implementation slice/PR exists.

## 1. Scope And Traceability

Target: all 32 published participant screens from the V3 HTML handoff, ported
in bounded RN-native slices (per TASK-1 simulation report §6, "Smallest safe PR
sequence"). QA plans evidence per slice, not per individual screen file, since
implementation proceeds slice-by-slice.

Acceptance-criteria mapping source: TASK-1 description + simulation report.
There is no separate PRD; the simulation report + screen mapping is the
accepted design/scope handoff (per Product/Planning milestone comment: "P1
source acceptance: the user-provided published HTML/ZIP is accepted as the
design handoff").

### 1.1 Slice-to-evidence mapping (from simulation report §6)

| Slice | Screens (mapping IDs) | Evidence owner action | Required level |
| --- | --- | --- | --- |
| 1. Decision/traceability packet | n/a (no runtime code) | QA reviews only; no test execution | n/a |
| 2. Design tokens + inert shared components | shared components, not a screen | L0 Jest (token/component render, a11y labels, snapshot) | L0 |
| 3. Read-only catalog/detail shell | M1-home, M2 | L0 Jest + L1 RN Web (route regression, states) | L1 |
| 4. Profile/My Page/support/local-safe settings | P2, N5, N6, N7, N8 | L0 Jest + L1 RN Web | L1 |
| 5. Application visual alignment (no partner/payment expansion) | M3 | L0 Jest + L1 RN Web; forbidden-action assertions for partner/payment | L1 |
| 6. Contract-first partner/invite (separate contract PR, not this work unit's default scope) | M0A(partner parts), N2, N9, N13, P3 | Deferred — blocked pending Backend/API contract | not-applicable until contract exists |
| 7. Read-only games/results/bracket | M5, P6, N17 | L0 Jest + L1 RN Web, read-only only | L1 |
| 8. Payment/refund UI states, sandbox/offline only | M4, P1, N4, N10, N11, N12 | L0 Jest + L1 RN Web; forbidden-action assertions for live PG/refund | L1 |
| 9. Live PG/Inicis/production | n/a | Out of scope entirely; human-gated separate program | blocked (human gate) |

Screens explicitly gated/blocked per screen mapping and simulation report and
excluded from any activation in this work unit regardless of slice:
M4 (결제), P4 (점수입력), P5 (결과확인), N3 (이의제기), N10 (참가취소확인),
N11 (취소완료), N12 (결제실패), N14 (이의제기완료), N15 (회원탈퇴).
M1-search (검색) and N16 (지역선택모달) are currently "missing" (no route/API);
QA plans only for what exists or is explicitly built as an inert/disabled shell.

## 2. Target Surface And Evidence Ladder

- Required evidence level for this work unit (per Product/Planning framing and
  TASK-1 description): **L1 (RN Web / Playwright)** for visual/route/state
  alignment, plus **L0 (Jest)** for component/contract-safe-semantics checks.
- L2 (EAS/Maestro) and L3 (human-device) are **not required** for this
  work unit's stated scope ("EAS/store/production strategy is out of scope;
  evidence is local Jest + RN Web first" — Product/Planning milestone comment).
  If a later slice needs native-only proof (e.g., real keyboard/safe-area
  behavior beyond what RN Web can approximate), QA will flag the gap in
  `release-risk-summary.md` rather than silently accepting L1 as sufficient.
- Railway/API evidence: not applicable. No deployed API changes are in scope;
  existing contracts and PR #13 boundary are preserved unchanged.

## 3. Per-Slice Evidence Requirements

For each slice with L0/L1 evidence required, QA verifies:

1. **Visual alignment at 390px width** (iPhone 12/13 mini-class baseline used
   in the simulation report's Playwright renders) — representative RN Web
   screenshot per screen/state, not full-file HTML parity.
2. **Route regression** — Expo Router route smoke: route resolves, no crash,
   expected child elements present, back/forward navigation intact for
   pre-existing routes touched by the slice.
3. **State coverage** — default, loading, empty, error, and (where
   applicable) permission-denied/disabled states per screen, matching current
   safe semantics (e.g., payment shows operator-offline, not live PG).
4. **Accessibility/safe-area/keyboard/large-text** — accessible labels present
   on primary interactive elements; safe-area insets respected on scrollable
   layouts; keyboard-avoiding behavior on form screens (M3, N5, N6);
   large-text/Dynamic-Type-equivalent scaling does not clip primary CTA.
5. **Forbidden-action assertions** — explicit negative tests asserting the
   following are NOT triggered/enabled by the ported UI:
   - No live PG/provider SDK call, payment URL, merchant credential, or
     webhook invocation (M4, P1, N12).
   - No participant self-cancel completing without operator/support routing
     (N4, N10, N11) — `participantSelfCancelDisabled` must remain enforced.
   - No participant score authorship persisted (P4) — score-only remains
     court-staff per `pool-ko.ts` contract.
   - No dispute submission persisted to a backend endpoint (N3, N14).
   - No account-withdrawal execution/deletion (N15).
   - No tournament-create execution flow reachable from participant shell
     (M1-home FAB, P2 "대회 개최 신청").
   - No Apple-login readiness implied; Kakao/Apple controls remain disabled
     when provider config is absent, matching current test expectations.
6. **Contract non-regression** — existing `packages/contracts` tests
   (`participant-policy-literals`, `payment-contract`, `refund-contract`,
   `payment-provider-webhook-contract`, `pool-ko-contract`, `pool-ko-engine`,
   `kakao-auth-contract`) and mobile tests
   (`participant-shell.test.ts`, `participant-api-client.test.ts`,
   `home.test.tsx`) continue to pass unmodified in behavior, only extended
   with new slice-scoped tests.

## 4. Representative Screenshot Set (390×844, per simulation report §5 baseline)

Planned RN Web screenshot targets, one per implemented screen per slice
(supersedes/extends the HTML-only renders already captured by the simulation):

- Slice 3: `/tournaments` (catalog: default, loading, empty, error), `/tournaments/[id]` (detail: default, closed-division, error)
- Slice 4: `/mypage`, `/profile-edit`, `/dupr-profile`, `/notification-settings`, `/support`
- Slice 5: `/tournaments/[id]/apply` (DUPR-gated: eligible, ineligible, partner-pending-disabled)
- Slice 7: `/games`, `/final-results`, bracket view (read-only, no score-entry affordance)
- Slice 8: `/payment` (operator-offline state), `/payment-complete`, `/reservation-history`, `/cancel-confirm` (support-routed state), `/cancel-complete` (support-routed state), `/payment-failure` (not-connected state)

Screenshots are stored under `.evidence/e2e-test/<YYYYMMDD-HHMMSS>-picklehub-v3-<slice>/screenshots/` per slice execution run, not under this docs path (per WORKFLOW.md §0.1 cross-pod evidence boundary). This plan file links to that path once execution runs.

## 5. Commands (planned, not yet run — no implementation exists)

Planned command set per slice, to run from `apps/mobile/` unless noted:

```bash
pnpm test                      # Jest (L0), scoped to changed test files first
pnpm run test:runtime          # repo-level validators, run once per PR, not per slice
pnpm exec playwright test e2e-web/<slice>.spec.ts   # L1 RN Web (new spec files per slice)
```

Exact spec file names will be defined once Mobile App Dev's implementation PR
identifies real changed paths; this plan reserves the slots above per the
simulation report's suggested slice paths (`apps/mobile/src/app/tournaments/`,
etc.) and will be updated with real command output and exit status at
execution time.

## 6. Reset Steps (planned)

- RN Web: fresh Playwright browser context per spec file; cleared
  storage/cookies between tests; no dependency on prior test run's
  `test-results/` directory.
- No simulator/device/EAS/Maestro reset needed for this work unit (L2/L3 not
  required).
- No Railway/API reset needed (no deployed API changes in scope).

## 7. Non-Goals / Explicitly Deferred

- Native (L2 EAS/Maestro) and human-device (L3) evidence — not required for
  this work unit; will be flagged as an open decision if a future slice needs
  native-only proof RN Web cannot approximate.
- Partner/invite contract slice (slice 6) — blocked pending a separate
  Backend/API contract PR; QA will not test against unapproved contract
  assumptions.
- Live PG/Inicis (slice 9) — entirely out of scope; human-gated separate
  program per simulation report §7 recommendation.
- Search (M1-검색) and region-picker (N16) — currently "missing" per screen
  mapping; QA evidence applies only once a route/component exists, whether
  active or inert-disabled.

## 8. Open Decisions / Blockers For QA Planning

1. **Refund policy contradiction** (simulation report §4: payment/detail/
   cancel screens say 100% until 3 days, `N8 고객센터` says 100%/50%/0% at
   7/6-3/2 days) is unresolved. QA cannot write a single deterministic refund
   assertion until Product/Planning + legal/business resolve this. QA plans
   to assert only that no refund percentage is computed/displayed as final
   without matching an approved single policy, and that no live refund call
   occurs regardless of displayed copy.
2. **Evidence achieved-level target confirmation**: this plan assumes L1 is
   the required ladder level per Product/Planning's milestone framing. If
   Product/Planning or Mobile Architect decide native proof is required for
   any slice (e.g., keyboard-avoiding behavior on form screens), QA needs
   that decision recorded on TASK-1 or TASK-1.3 before treating L1 as
   sufficient for that slice.
3. **Slice PR granularity**: this plan assumes slices execute as separate PRs
   per the simulation report's sequence. If Mobile App Dev's actual
   implementation plan batches differently, QA will re-align evidence scope
   to the approved implementation plan once TASK-1 reaches
   READY_FOR_EXECUTION.

## 9. Next Action

Waiting on: TASK-1 implementation plan review (Mobile Architect TASK-1.1,
Design TASK-1.2) and Product/Planning READY_FOR_EXECUTION decision. QA/Release
will not execute any check until a real implementation slice/PR exists to
test against. This plan will be reported on TASK-1 and TASK-1.3, then
`reset-record.md` and `rn-web-evidence.md` will be started once the first
slice (design tokens + read-only catalog/detail) lands.
