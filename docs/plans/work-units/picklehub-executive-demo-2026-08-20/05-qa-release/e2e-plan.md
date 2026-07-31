# QA/Release Evidence Plan — PickleHub Executive Demo (2026-08-20)

- Status: planning only (TASK-2.5). Due 2026-08-01. Plan submission, not execution.
- Owner: QA/Release (chaeyeon-e7up93)
- Reporter/parent: TASK-2 (Chiara, Product/Planning), Milestone #49
  `PickleHub 경영진 시연 준비 (2026-08-20)`, reporter CAIO.
- Input artifacts: TASK-2 description/plan (no attachments yet), Milestone #48
  `PickleHub V3 디자인 적용` prior QA plan
  (`docs/plans/work-units/picklehub-v3-app-alignment/05-qa-release/e2e-plan.md`)
  and its unresolved blockers (refund-policy contradiction, no-live-PG
  boundary, gated screens list).
- Non-goal for this task: this document plans the demo E2E/rehearsal/release
  evidence approach. It does not execute checks, does not approve demo
  go/no-go, does not approve payment/settlement sandbox scope, and does not
  perform any live provider, PII, external-messaging, or market-submission
  action. Those remain human-gated per WORKFLOW.md §6, §11.

## 1. Scope And Traceability

Demo scenario per TASK-2: role-based (operator/organizer/participant) live
walkthrough of create tournament → apply → pay → run event → enter results →
close → settle, over one week starting 2026-08-20. TASK-2's own
implementation notes already flag payment/settlement/PII/external
messaging/market submission as requiring a separate Human Gate and sandbox
evidence — QA plan below is written consistent with that constraint, not
assuming live PG approval.

Until Product/Planning's role/scenario matrix (TASK-2 step 1) and the
day-by-day Gantt (step 3) exist, this QA plan defines the evidence approach
and open decisions rather than a fully fixed schedule. It will be revised
once TASK-2's matrix and schedule land.

## 2. Target Evidence Ladder (proposed, pending confirmation)

| Scenario segment | Proposed level | Rationale |
| --- | --- | --- |
| Tournament creation (organizer) | L1 RN Web minimum; L2/L3 if native org console exists | Read/write flow, no payment |
| Application/DUPR gate (participant) | L1 RN Web, L0 Jest for gate logic | Matches Milestone #48 evidence ladder |
| Payment (participant→organizer) | Sandbox/mock only unless a Human Gate approves live PG; L1 RN Web against sandbox provider or mock endpoint | No-live-PG boundary from Milestone #48 remains in force; live PG needs separate approval + provider sandbox evidence + security review per Milestone #48 simulation report §6 step 9 |
| Event/match progress, score entry | Role-authorization-sensitive (court staff vs participant per `pool-ko.ts`); L1 RN Web + explicit forbidden-action assertions for any role exceeding its current authority | Reuse Milestone #48 forbidden-action pattern |
| Results, closing | L1 RN Web; L3/mobile-mcp only if native device demo is explicitly required | Confirm with Mobile Architect/Product Planning whether demo is native device or RN Web/simulator |
| Settlement (정산) | Sandbox/mock only; explicit no-live-money-movement assertion | Money movement is a Human Gate item per WORKFLOW.md §11 regardless of demo framing |

L2 (EAS/Maestro)/L3 (human-device) requirement is not yet confirmed. If the
executive demo is presented on a physical device or via EAS build rather than
RN Web/simulator, L2/L3 evidence and `eas-robot-auth-setup` readiness become
required — flagged as an open decision in §6.

## 3. Reset, Test Data, And Rehearsal Approach (proposed)

- **Test data reset**: define one reusable seed/reset script per scenario
  role (operator, organizer, participant) producing deterministic demo-ready
  state (tournament exists, application slot open, non-live payment state,
  etc.). Reset must be re-runnable before each rehearsal and before the live
  demo, and must not depend on manual production data edits.
- **Rehearsal cadence**: propose at least 2 full dry-runs before 2026-08-20 —
  one mid-cycle integration rehearsal once all role segments have at least L1
  evidence, and one final rehearsal within 48 hours of the demo start using
  the exact reset script and environment intended for the live session.
- **Environment**: propose Railway review/staging environment (same class
  used for Milestone #48 static review deploys) rather than local-only,
  so multi-role walkthrough is reachable by all reviewing roles; confirm with
  Product/Planning and Mobile Architect whether a dedicated demo environment
  is required instead of reusing the existing dev Railway service.
- **Fallback/contingency**: for each scenario segment, define a fallback
  presentation path (e.g., pre-recorded screen capture or a known-good static
  state) to use if a live dependency fails during the actual demo, consistent
  with "do not treat a failed gate as passed" (WORKFLOW.md §9). Contingency
  content itself still requires the same no-live-PG/no-real-money boundaries.

## 4. Daily Quality Gate Structure (proposed, pending Gantt from TASK-2 step 3)

For each day in the run-up (2026-07-31 through 2026-08-19), propose a gate of:

1. Which role/scenario segments are expected complete that day (from Mobile
   App Dev / Backend/API / Design schedule once available).
2. QA runs L0/L1 (and L2/L3 if confirmed required) evidence for segments
   newly complete or previously failed.
3. Failure classification recorded same-day per WORKFLOW.md §9 (owner-routed,
   not silently deferred).
4. A rolling release-risk summary updated at least every 2-3 days, escalating
   sooner if a Human Gate item (payment/PII/settlement/market) is at risk of
   remaining unresolved by demo date.

Exact daily gate dates cannot be finalized until TASK-2's day-by-day Gantt
exists; this section will be updated once that lands.

## 5. Failure Classification And Go/No-Go (proposed)

- Failures classified by owner per Milestone #48 QA_Release_WORKFLOW.md §9
  categories (Mobile App Dev, Backend/API, Mobile Architect, Design,
  Product/Planning, Human Owner, external platform).
- QA does not decide demo go/no-go. QA reports: required vs achieved evidence
  level per segment, open blockers, and residual risk, then Product/Planning
  and Human Owner decide go/no-go per WORKFLOW.md §0D/§11. A failed-gate-risk
  acceptance for the demo itself must be an explicit recorded human-gate
  decision, not an implicit "the demo happened" outcome.
- Any segment relying on unresolved Milestone #48 blockers (refund-policy
  contradiction, missing search/region contracts, partner-invite contract,
  score-entry authorization) is proposed to run in the demo using a
  pre-agreed simplified/sandbox presentation rather than the contradictory or
  unauthorized real behavior, unless Product/Planning + legal/business
  resolve the underlying decision before the demo.

## 6. Open Decisions / Blockers For This Plan

1. **Live vs sandbox payment/settlement**: TASK-2 implementation notes say
   this needs a separate Human Gate; this plan assumes sandbox/mock only
   until that gate is explicitly approved. Needs Product/Planning + Human
   Owner confirmation.
2. **Demo surface**: RN Web/simulator vs EAS build vs physical device —
   determines whether L2 (Maestro/EAS)/L3 (human-device/mobile-mcp) evidence
   and `eas-robot-auth-setup` readiness are required. Needs Mobile Architect +
   Product/Planning confirmation.
3. **Role/scenario matrix and Gantt** (TASK-2 steps 1 and 3) are not yet
   available; daily gate dates and per-segment evidence targets in §4 are
   placeholders pending that schedule.
4. **Refund-policy and score-authorization contradictions** carried over from
   Milestone #48 remain open; the demo cannot present contradictory or
   unauthorized behavior as if resolved.
5. **Settlement scope**: "정산" (settlement) implies real money movement or a
   simulated ledger; needs explicit confirmation this is simulated/sandbox
   for the demo, since real money movement is a Human Gate item regardless of
   demo framing (WORKFLOW.md §11).

## 7. Next Action

This plan will be reported on TASK-2.5 and TASK-2. QA/Release will revise
§2/§4/§6 once TASK-2's role/scenario matrix and Gantt exist, and once
Product/Planning confirms the sandbox-vs-live payment/settlement and demo
surface decisions. No QA execution begins until a real rehearsal-ready
implementation exists to test against, consistent with Milestone #48
practice.
