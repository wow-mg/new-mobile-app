# PickleHub P0 Backend/API Contract Kickoff

Status: kickoff contract, implementation-ready draft  
Scope source: PRD v0.5 decisions in Workboard card `cd4a10d3-3d09-4a21-8d6e-b12568f82486`.

## Decisions locked for P0

- Authentication is social login only. No email/password account path in P0.
- DUPR ID is required before a player can submit tournament registration.
- Refunds/cancellations are not self-service money movement. Organizer requests, platform operator executes/refunds manually or via later PG integration.
- 1:1 inquiry is included.
- Application error-state UX is deferred, API still returns machine-readable errors.
- Admin Web IA and privacy deletion flows are ignored for now.
- No live PG credentials, payment captures, refunds, or settlement execution without explicit human approval.

## RBAC

| Role | API authority |
| --- | --- |
| `guest` | Read published tournament list/detail only. |
| `player` | Manage own profile, DUPR ID, registrations, match result reports/confirmations where participant, and own inquiries. |
| `organizer` | Create/manage owned tournaments, review registrations, request cancellations/refunds, view settlement summaries for owned tournaments. |
| `platform_operator` | Cross-tournament oversight, execute refund/settlement state changes, answer/close inquiries, read audit logs. |

Ownership rule: every tournament has `ownerOrganizerId`; organizer-scoped mutation must match that owner. Platform operator bypass must be audit-logged.

## State models

### Tournament

`draft -> published -> registration_open -> registration_closed -> in_progress -> completed`

Side exits:
- any pre-completed state may become `cancelled` by owner organizer or platform operator.
- `published` and `registration_open` are separate so marketing pages can exist before registration starts.

### Registration and doubles

`draft -> submitted -> confirmed | waitlisted | rejected`

Cancellation path:
- `confirmed|waitlisted -> cancel_requested -> cancelled`
- organizer creates the cancellation/refund request; platform operator executes the refund state transition.

Doubles registration requires applicant user plus partner payload. Partner can reference an existing user or provide display name and DUPR ID for P0.

### Payment, refund, settlement

Payment states: `not_required`, `payment_pending`, `paid`, `refund_requested`, `refund_approved`, `refunded`, `payment_failed`.

Settlement states: `not_ready`, `ready_for_operator_review`, `settled`, `blocked`.

P0 contract records payment/refund/settlement intent and operator execution evidence only. It must not call live PG APIs until approved credentials and payment provider integration are explicitly authorized.

### Match result confirmation

`not_started -> reported -> confirmed`

Dispute path: `reported -> disputed -> reported|confirmed` after organizer/operator resolution.

Participants may report/confirm their own matches. Organizer/operator can resolve disputes and confirm official results. Confirmation must record `confirmedByUserId` and timestamp.

### 1:1 inquiry

`open -> answered -> closed`

Players create inquiries, platform operators answer/close. Tournament-linked inquiry is optional.

## API surface draft

Base path: `/api/picklehub/v1` behind bearer/session auth except public tournament read endpoints.

### Auth/profile

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| POST | `/auth/social/session` | guest | Exchange already-verified social identity for app session. Provider: `apple|google|kakao`. |
| GET | `/me` | player+ | Returns `UserProfile`. |
| PATCH | `/me` | player+ | Update `displayName`, `duprId`. DUPR ID required for registration submit. |

### Tournaments

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| GET | `/tournaments` | guest+ | List published/open tournaments, returns `TournamentSummary[]`. |
| GET | `/tournaments/:id` | guest+ | Tournament detail with owned/participant flags when authenticated. |
| POST | `/organizer/tournaments` | organizer | Create owned tournament. Initial status `draft`. |
| PATCH | `/organizer/tournaments/:id` | owner organizer | Update draft/published fields. |
| POST | `/organizer/tournaments/:id/status` | owner organizer | Allowed tournament state transition. |

### Registration/doubles

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| POST | `/registrations` | player | Body `CreateRegistrationRequest`; rejects missing user DUPR ID. |
| GET | `/me/registrations` | player | Own registrations. |
| GET | `/organizer/tournaments/:id/registrations` | owner organizer | Tournament registrations. |
| POST | `/organizer/registrations/:id/confirm` | owner organizer | Confirm/waitlist/reject registration. |
| POST | `/organizer/registrations/:id/cancel-request` | owner organizer | Create cancellation/refund request. |

### Payment/refund/settlement

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| GET | `/registrations/:id/payment` | participant/owner organizer/operator | Read payment/refund state. |
| POST | `/organizer/refund-requests` | owner organizer | Body `OrganizerRefundRequest`. Moves payment to `refund_requested`. |
| POST | `/operator/refunds/:id/approve` | platform_operator | Marks `refund_approved`. |
| POST | `/operator/refunds/:id/execute` | platform_operator | Body `OperatorRefundExecutionRequest`; marks `refunded` and records reference. |
| GET | `/organizer/tournaments/:id/settlement` | owner organizer/operator | Returns `SettlementSummary`. |
| POST | `/operator/tournaments/:id/settlement/execute` | platform_operator | Marks settlement `settled`; no money movement in P0 without approval. |

### Match results

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| GET | `/tournaments/:id/matches` | participant/owner organizer/operator | Read match list/results. |
| POST | `/matches/:id/result` | participant/owner organizer/operator | Body `ReportMatchResultRequest`; moves to `reported`. |
| POST | `/matches/:id/confirm` | participant/owner organizer/operator | Moves to `confirmed`. |
| POST | `/matches/:id/dispute` | participant | Moves to `disputed` with reason. |

### 1:1 inquiries

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| POST | `/inquiries` | player | Body `CreateInquiryRequest`. |
| GET | `/me/inquiries` | player | Own inquiries. |
| GET | `/operator/inquiries` | platform_operator | Inquiry queue. |
| POST | `/operator/inquiries/:id/answer` | platform_operator | Answer and set `answered`. |
| POST | `/operator/inquiries/:id/close` | platform_operator | Close inquiry. |

### Audit log

| Method | Path | Roles | Contract |
| --- | --- | --- | --- |
| GET | `/operator/audit-events` | platform_operator | Filter by actor/entity/date. |

Audit events are required for tournament status changes, organizer registration decisions, refund/settlement state changes, match result overrides/disputes, inquiry answers/closes, and platform operator bypasses.

## Error contract

All errors return:

```json
{
  "error": {
    "code": "DUPR_ID_REQUIRED",
    "message": "DUPR ID is required before tournament registration.",
    "field": "duprId"
  }
}
```

Initial P0 codes: `UNAUTHENTICATED`, `FORBIDDEN`, `NOT_FOUND`, `VALIDATION_FAILED`, `DUPR_ID_REQUIRED`, `INVALID_STATE_TRANSITION`, `TOURNAMENT_OWNERSHIP_REQUIRED`, `REGISTRATION_CLOSED`, `CAPACITY_FULL`, `REFUND_OPERATOR_REQUIRED`, `PG_ACTION_NOT_CONFIGURED`, `MATCH_RESULT_ALREADY_CONFIRMED`.

## Contract source files

Shared Zod schemas and TypeScript types live in `packages/contracts/src/picklehub.ts` and are exported from `@template/contracts`.
