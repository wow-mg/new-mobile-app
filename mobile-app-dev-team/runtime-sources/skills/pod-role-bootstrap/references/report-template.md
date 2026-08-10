# Pod Role Bootstrap Report Template

Use this redacted shape for `/workspace/state/pod-role-bootstrap-report.json`.

```json
{
  "schema": "pod-role-bootstrap/v2",
  "status": "ready | blocked",
  "role": "<resolved role>",
  "repo_path": "<checkout or worktree path>",
  "repo_acquisition": "existing | cloned | missing REPO_CLONE_URL",
  "managed_path": {
    "registry": "/workspace/CODEX_MANAGED_PATHS.md",
    "status": "present | present_via_git_common_root | missing registry | missing managed path entry"
  },
  "git_identity": {
    "status": "configured",
    "scope": "global_and_repository_effective",
    "agent": "<known agent display name>",
    "role": "<approved role label>",
    "email_policy": "agent-name-lowercase@wow-mg.com",
    "human_approval": "standing_room_986_2026-08-09_13:06_KST"
  },
  "codex_startup_trust": {
    "status": "ready",
    "canonical_project": "<shared Git project root>",
    "head": "<full commit>",
    "worktree_clean": true,
    "project_trust": "trusted",
    "hooks_discovered": 5,
    "hooks_trusted_this_run": 0,
    "hook_trust_statuses": ["trusted"],
    "ephemeral_thread": true
  },
  "github_auth": {
    "status": "ready | blocked",
    "remediation": "null | operator verifies the organization-managed GitHub credential injection for this pod and reruns pod-role-bootstrap | operator attaches the existing organization-managed GitHub credential to the new pod using the same mount/injection mechanism as existing pods, or a human runs gh auth login interactively in the new pod terminal"
  },
  "package_manager": {
    "expected": "pnpm@9.15.9",
    "status": "not_started | activated | install_completed"
  },
  "preflight": {
    "status": "available | blocked | skipped",
    "blockers": ["status-only blocker reason"],
    "result": {}
  }
}
```

Never include auth token values, API keys, OAuth tokens, refresh tokens,
passwords, `hosts.yml` contents, private account values, full auth JSON, or full
secret-bearing config contents. GitHub auth readiness does not establish or
report managed-mount versus interactive-login provenance. Environment-variable
presence may select remediation, but neither the variable name nor its value is
persisted in this report.
