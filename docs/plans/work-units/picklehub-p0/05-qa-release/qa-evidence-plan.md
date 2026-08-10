# PickleHub P0 QA Evidence Plan Kickoff

## Scope baseline

Source decisions from Workboard parent `ddfa22b3-02ce-45d8-b773-2748b3573cff` and prior PRD/design comparison artifact:

- Participant app core flows are the first QA focus.
- Social login only is the current auth assumption.
- DUPR is required for validation gates, while automated DUPR verification is not assumed unless Backend/API explicitly provides it.
- Doubles registration uses partner invite plus representative payment.
- Refund/cancel execution routes through organizer/operator ownership, not direct participant self-refund.
- Customer center is 1:1 inquiry, but live customer support/external messaging remains a scope and approval gate.
- Result confirmation and dispute flows must preserve auditability and organizer resolution.
- RBAC/API contracts must distinguish participant, organizer, and platform operator capabilities.
- No EAS, Maestro, release, production, payment-provider, or external-account execution is approved by this kickoff.

## Evidence levels

| Level | When used | Evidence expected | Approval boundary |
| --- | --- | --- | --- |
| L0 static review | Before implementation or while contracts are draft | PRD/design/API matrix, route list, state-machine expectations, negative-case checklist | Allowed now |
| L1 local/unit/contract | After code/contract artifacts exist | Test command output, API schema validation, mocked state transition checks | Allowed only within repo/local test scope |
| L2 RN Web/manual local | After participant app screens exist | Screenshots, manual run notes, deterministic reset data, console/network observations | Requires normal dev/test readiness, no live services |
| L3 device/native/Maestro/EAS | Release-candidate validation | EAS/Maestro/device evidence, app build identifiers, native screenshots/videos | Human approval required before execution |
| L4 live payment/auth/notification/release | Production-like external systems | Provider logs, live callback proof, rollback/retry evidence | Explicit human approval required; out of scope now |

## P0 participant-app evidence matrix

| Area | P0 QA assertions | Evidence to collect | Contract/RBAC expectations | Current gate/risk |
| --- | --- | --- | --- | --- |
| Social login onboarding | Only approved social login entry points are exposed. First-login flow collects required terms/profile before tournament entry. | Auth screen screenshots, route guard checks, mocked social auth success/failure tests. | Participant identity is created in pending/complete states; profile completion gates registration APIs. | Need API decision for profile completeness and provider identity mapping. |
| DUPR validation | DUPR is required before registration validation, missing/invalid DUPR blocks or warns per final product rule. | Profile form validation tests, registration attempt with missing DUPR, DUPR display in entry review. | Registration API must return deterministic DUPR validation errors. No external DUPR verification assumed unless contracted. | Product wording must settle required vs optional display if designs still say optional. |
| Tournament discovery/detail | Search/filter/status display works, closed/full events cannot be registered, detail exposes fee/date/location/policy snapshot. | Screen screenshots, disabled CTA proof, API fixtures for open/full/closed/cancelled states. | Participant read access only; organizer/operator-only fields hidden. | Need final API state enum and policy snapshot fields. |
| Doubles invite | Representative creates invite, partner receives/accepts within 72h, resend max 3, expired/rejected states prevent payment. | State transition table, mocked API checks, screenshots for pending/accepted/expired/resend-limit. | Only inviter/partner/authorized organizer can view or mutate invite state. | Need API idempotency and invite token/phone masking contract. |
| Representative payment | Accepted team proceeds to representative 2-person payment, idempotency prevents duplicate registration/payment. | Mocked payment initiation result, duplicate-submit test, post-payment confirmed state screenshot. | Payment create/confirm APIs require participant ownership, idempotency key, amount snapshot, team membership check. | Live PG not approved; use mock/contract evidence only. |
| Cancel/refund routing | Participant cannot directly execute refund after payment; allowed path is request/inquiry/status display, organizer/operator executes. | UI proof that direct self-refund is absent or labeled request-only, API negative test for participant refund execution. | Organizer can request/route; platform operator can execute/refund; audit log required. | Design conflict previously identified, must be resolved before pass. |
| Customer center / 1:1 inquiry | 1:1 inquiry creates/updates a support request if in P0; external Kakao/email support is not treated as in-app live messaging unless approved. | Inquiry create/list/detail screenshots/tests, or static support link proof if deferred. | Participant owns own inquiries; organizer/operator support roles scoped separately. | External messaging/live support requires approval and operations owner. |
| My matches / schedule / notifications | Participant sees own schedule, court call/status, announcements, invite/payment alerts. | Fixtures for scheduled/called/completed states, notification center screenshots, unread/read state tests. | Participant can read own relevant event data only. Operator/organizer controls calls/announcements. | Need API fields for call status and manual recall provenance. |
| Result entry/confirmation | Player submits result, opponent confirms, final result updates standings/bracket. | Happy-path screenshots/tests, API transition proof from submitted to confirmed/final. | Only match participants can submit/confirm before organizer finalization; audit trail captures actor/time. | Need conflict handling and finalization state contract. |
| Result dispute | Dispute blocks auto-final confirmation, routes to organizer resolution, participant sees pending/resolved status. | Dispute submit proof, organizer-resolution mock contract, post-resolution participant screen. | Participant can dispute own match; organizer resolves; platform/operator audit readable by authorized roles. | Design mentions 24h SLA, treat as copy only unless Product approves SLA. |
| RBAC/API negative cases | Participant cannot access organizer/operator endpoints, other participants' PII, refund execution, audit mutation, or admin state changes. | Contract negative tests, 401/403 snapshots, fixture-level PII masking assertions. | Roles: participant, organizer, platform operator, unauthenticated. Audit logs immutable. | Backend/API must publish endpoint/role matrix before QA can certify. |

## Reset and fixture plan

QA needs deterministic non-production fixtures for:

1. Participant profiles: incomplete profile, complete with DUPR, missing DUPR, invalid DUPR format.
2. Tournaments: open, closed, full, in-progress, completed, cancelled.
3. Doubles teams: no partner, invite pending, accepted, expired, rejected, resend-limit reached.
4. Payment states: none, initiated, confirmed, failed, duplicate idempotency replay, refund pending, refunded by operator.
5. Matches: scheduled, called, score submitted, confirmation pending, confirmed, disputed, organizer-resolved.
6. Support/inquiry: new inquiry, reply present, closed inquiry, unauthorized access attempt.

Fixture reset evidence should include the exact command, exit status, fixture ids, and redacted seed summary once commands exist.

## Human gates and non-goals

- Do not run EAS, Maestro, native device, release, live PG, live social auth, live notification, or production/Railway mutation without explicit approval.
- Do not certify Admin Web readiness from participant-app evidence.
- Do not accept direct participant refund execution unless Product/Planning changes the approved owner routing.
- Do not treat 24-hour dispute response copy as a tested SLA unless operations/Product explicitly approve it.
- Do not expose secrets, live tokens, phone numbers, or payment identifiers in evidence artifacts.

## Required upstream handoffs before executable QA

1. Product/Planning: final P0 wording for DUPR required behavior, customer center/1:1 scope, dispute SLA copy, and participant cancel/refund UX.
2. Backend/API: endpoint matrix with role permissions, state enums, idempotency rules, audit events, PII masking fields, fixture/reset strategy.
3. Mobile App: route/screen inventory and test IDs/selectors for participant app flows.
4. Design: resolved participant refund/cancel copy, DUPR required copy, 1:1 inquiry screens or explicit static-support fallback.
5. Gatekeeper/Product: approval if L3/L4 evidence is requested.

## Kickoff deliverables

- This plan is kickoff-only and intentionally performs no release execution.
- Next QA artifact after implementation/contracts land should be a traceability matrix linking PRD/design/API routes to concrete test cases and evidence paths.
