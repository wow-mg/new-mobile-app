Review the TASK-5.11.12 A3 Backend/API plan for contract/schema/env-boundary correctness.

Inputs:
- Plan: docs/plans/work-units/TASK-5.11.12/03-contract-api/implementation-plan.md
- Routing artifact: /workspace/state/codex-role-workflow-TASK-5.11.12.json
- SoT: AGENTS.md, PROJECT_ENVIRONMENT.md, .agents/skills/wm/SKILL.md, .agents/skills/mobile-backend-api-integrator-workflow/SKILL.md, .agents/skills/mobile-backend-api-integrator-workflow/references/sot.md

Review for:
- Lane A3 scope containment.
- Dedicated `INICIS_MOBILE_` and `INICIS_INIAPI_` key-name schema only, no real values.
- Exact keys are enumerated in the plan and `PROJECT_ENVIRONMENT.md` is included only for env SoT synchronization.
- Fail-closed generic-provider/Inicis mutual exclusion.
- Case-sensitive JSON method-array grammar for `card`, `kakaoPay`, `naverPay`, `tossPay`.
- Narrow unknown-key scan for only `INICIS_MOBILE_` and `INICIS_INIAPI_`.
- Safe errors with key names only.
- Optional/unconfigured SignKey with no injection/serialization/logging/reporting.
- No provider/runtime semantics, contract drift, secrets, dependency changes, or production proof claims.

Return the required reviewer JSON envelope.
