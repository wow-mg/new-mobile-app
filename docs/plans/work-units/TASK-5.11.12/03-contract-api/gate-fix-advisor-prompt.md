# wm-gate-fix-advisor Prompt

Read-only advisory triage only. Do not edit files.

Review the failed gates for TASK-5.11.12 Lane A3 using:

- `docs/plans/work-units/TASK-5.11.12/03-contract-api/command-output.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/checkpoint-2.md`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-contract.json`
- `docs/plans/work-units/TASK-5.11.12/03-contract-api/final-review-implementation.json`
- `AGENTS.md`
- Current `git status --short`

Classify:

- failing command and exit status;
- relevant output excerpt;
- failure class;
- root cause;
- owner;
- whether the failure is PR-blocking or advisory-only under repo policy;
- smallest safe next action and exact rerun commands.

Constraints:

- Lane A3 excludes mobile UI/runtime changes, provider/runtime semantics, merge, deploy, production action, and external proof.
- Do not recommend accepting failed-gate risk without supervising/human review.
- Do not recommend updating mobile snapshots as part of this Backend/API Lane A3 work unless you explicitly classify that action as out of scope for this agent.
