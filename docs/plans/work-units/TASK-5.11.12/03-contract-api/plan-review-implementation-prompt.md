Review the TASK-5.11.12 A3 `$wm` implementation plan for implementation workflow, TDD, evidence, and gate readiness.

Inputs:
- Plan: docs/plans/work-units/TASK-5.11.12/03-contract-api/implementation-plan.md
- Routing artifact: /workspace/state/codex-role-workflow-TASK-5.11.12.json
- SoT: AGENTS.md, PROJECT_ENVIRONMENT.md, .agents/skills/wm/SKILL.md, .agents/skills/mobile-backend-api-integrator-workflow/SKILL.md, .agents/skills/mobile-backend-api-integrator-workflow/references/sot.md

Review for:
- Tests-first path and narrow checkpoint boundaries.
- Evidence command/output recording under the durable `03-contract-api` path.
- Read-only reviewer routing through `wm-contract-reviewer` and `wm-implementation-reviewer`.
- No Mobile UI/runtime work, no dependency changes, no external platform state, no commit/push.
- Human-gate and external-proof boundaries are not bypassed.

Return the required reviewer JSON envelope.
