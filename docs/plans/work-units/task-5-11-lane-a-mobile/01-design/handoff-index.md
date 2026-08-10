# TASK-5.11.10.1 A1 Canonical Figma V3 Handoff Index

- Work unit: `task-5-11-lane-a-mobile`
- Task: `TASK-5.11.10.1`
- Stage: `01-design`
- Status: `READY_FOR_REVIEW`
- Recovery author: Mobile Architect, under explicit Human/Product recovery assignment.
- Design quality owner: `design-reviewer`.
- Implementation owner after Design GO: Mobile App Dev.
- Canonical source: app Figma V3 32-screen cohort in file `vKxjIXGkiL3KNYPSorlV8j`.
- Matrix: `a1-figma-v3-32-screen-node-state-matrix.md`.

## Source Priority

Human/Product exception for this task: app Figma V3 32 screens are canonical. This is a canonical-source handoff, not new design exploration.

- Figma V3 app: `CANONICAL_VISUAL_SOT`.
- Figma V2 app: `HISTORICAL_RETAINED_REFERENCE_NO_DELETION`.
- Stitch/TASK-1 HTML: `LEGACY_REFERENCE_COMPARISON_ONLY`.
- Exactly two new Stitch options: not applicable for this handoff because no new Stitch generation or exploration is in scope.
- Stitch HTML extraction and dated publication: not applicable for this handoff because no Stitch extraction/publication is in scope.

The Figma evidence confirms 32/32 app V3 frames exist and render. It does not prove complete implementation readiness: separate loading, empty, error, permission, responsive variants, and complete prototype flow coverage are absent in the verified V3 cohort.

## Objective UI/UX Framing

The A1 participant mobile handoff covers the app V3 visual and interaction baseline for authentication/onboarding, tournament discovery, tournament detail/application, payment mock UI, games, partner invite flows, notifications, profile, support, and legal shell routing.

Implementation must preserve the verified Figma V3 default visual hierarchy and copy priority unless a Product/Legal/Implementation owner records an explicit exception. Missing non-default states are not visual design approvals; they are implementation constraints or blockers that must be addressed by the next owner with reviewer evidence.

## Required Non-Goals And Forbidden Actions

This handoff explicitly does not authorize:

- Figma write, comment, sharing change, component mutation, token injection, or live Figma publication.
- Stitch generation, Stitch comparison beyond read-only source disposition, HTML extraction, SDK `getHtml`, `htmlCode.downloadUrl`, ZIP `code.html` persistence, or `design-pub-html` publication.
- App implementation, API/backend/contracts changes, dependency install, lockfile mutation, config edits, merge, deploy, provider activation, production action, live payment/refund, Lane B, admin implementation, or external platform mutation.

## Accessibility Notes

- Preserve readable text hierarchy, touch target spacing, focus order, and scroll behavior from the 390px-wide V3 frames.
- For long screens, implementation must provide accessible scroll containers and avoid fixed controls obscuring content.
- Form screens must expose labels, validation text, disabled/submitting affordances, keyboard avoidance, and screen-reader-friendly error announcements even when Figma only verifies default state.
- Modal screen `N16_지역선택모달` must preserve modal semantics: focus containment, dismiss behavior, backdrop handling, and return-to-search context.
- Payment and destructive/permission-sensitive screens require clear state text and disabled/confirm affordances before any real provider or account action is introduced.

## Implementation Constraints

- React Native implementation remains NativeWind + React Native primitives + semantic tokens.
- Stable kebab-case `testID` values are required for long-lived automated checks; prefer Maestro `id` selectors over visible text.
- App Figma V3 has 0 component definitions and 0 component instances. Shared RN components must be derived from repeated visual/function patterns, not from Figma components.
- Do not duplicate API request/response types outside `packages/contracts`.
- Do not introduce provider/native-wallet/live payment/refund behavior. A1 payment remains deterministic fixture/mock-only.
- Maintain current route contracts unless Mobile Architect and Product/Planning approve route changes.

## M1 Search And N16 Region Selection

- `M1_홈` default frame is verified as canonical, but its Figma prototype search edge points to legacy V2 node `122:1846`. Treat that edge as a blocker for Figma prototype fidelity and an implementation constraint: Mobile App Dev may implement local fixture search only if Design/Product accept local-state behavior and reviewer evidence records the mismatch.
- `M1_검색` default frame is verified as canonical. It has Back interaction metadata only and no route in the TASK-5.9 mapping. Treat it as local UI state under `/tournaments` unless Product/Planning approves a route.
- `N16_지역선택모달` default modal frame is verified as canonical. It has no complete state/prototype set and no route. Treat it as local modal state under discovery/search; preserve backdrop/context semantics from V3 and do not infer absent loading/empty/error/permission variants.

## API, Backend, And Payment Disposition

- Contract reviewer: not required for this handoff because no API, backend, contract, auth/session, or schema files are changed.
- Backend/API dependency state: screens marked blocked by backend or Product decision in TASK-5.9 remain blocked for implementation readiness until the owning role records disposition.
- Payment: A1 allows mock-only/deterministic UI limits. No live provider transport, callback/webhook verification, wallet handoff, refund completion, production merchant config, or money movement is authorized.

## UX Acceptance For Mobile App Dev Entry

Mobile App Dev can use this handoff only after `design-reviewer` and `wm-implementation-reviewer` return GO for this task. Entry acceptance:

- Every implemented screen maps to the matrix row, Figma node link, route/local-state disposition, and verified default frame.
- Missing non-default states are implemented only as explicitly marked constraints or after owner evidence supplies missing design/state coverage.
- Figma V3 wins over legacy Stitch/TASK-1 HTML where direct-source audit recorded M1/M2 visual differences or 12 content deltas, unless Product/Legal records a specific exception.
- Provider, backend, privacy/legal, account deletion, payment/refund, and production risks remain mock/local/human-gated as applicable.

## Reviewer Paths

- Plan/evidence: `.evidence/task-5.11.10.1/wm-invocation-and-plan.md`
- Final Design review: `.evidence/task-5.11.10.1/final-design-review.json`
- Final implementation-boundary review: `.evidence/task-5.11.10.1/final-wm-implementation-review.json`

## Next Role

Next role is `design-reviewer` for binding quality review. If Design returns GO and `wm-implementation-reviewer` also returns GO, Mobile App Dev may resume tests-first Lane A1 implementation from the exact-base branch/worktree constraints. A negative reviewer verdict is binding.
