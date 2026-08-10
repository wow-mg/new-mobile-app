# po-planning-reviewer Completion Prompt

Read-only completion/handoff review only. Do not edit files.

Review TASK-5.11.12 Lane A3 completion readiness using:

- `docs/plans/work-units/TASK-5.11.12/03-contract-api/implementation-plan.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/checkpoint-1.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/checkpoint-2.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/command-output.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/completion-review-handoff.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract.json`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-implementation.json`
- Current `git diff` and `git status --short`

Assess:

- whether scope and non-goals remain aligned with the Task and role routing;
- whether evidence is sufficient for Product/Planning handoff;
- whether QA/Release and Mobile Architecture handoffs are explicit;
- whether failed broad gates are handled correctly without bypass or self-approval;
- whether any human gate or supervising review decision is required before commit/PR/merge.

Use exact reviewer-envelope owner values only: `Product/Planning`, `Design`,
`Mobile Architect`, `Mobile App Dev`, `Backend/API Integrator`, `QA/Release`,
`human`.
