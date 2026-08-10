---
name: pod-role-bootstrap
description: Bootstrap WonderMove pods with deterministic Git identity, prompt-free Codex trust, pinned pnpm, and redacted readiness proof.
---

# Pod Role Bootstrap

Use this pod-native OpenClaw skill when an OpenClaw role pod must prepare a
WonderMove mobile app checkout or Git worktree for Codex-driven repo work. If
the checkout is absent, acquire it only from an explicit non-secret
`REPO_CLONE_URL` pod configuration.

Runtime path:

```text
/workspace/skills/pod-role-bootstrap/SKILL.md
```

## Safety Rules

- Never print auth tokens, API keys, OAuth tokens, refresh tokens, passwords,
  secret values, or full secret-bearing config.
- Report auth, GitHub, EAS, MCP, Git identity, and config readiness as status only.
- Do not print auth token values.
- The approved WowMG Git identity is non-secret attribution metadata. Configure
  it deterministically; do not request per-pod Human approval and do not invent
  another customer identity.
- Reject token-bearing clone URLs before checkout or package setup. Report only
  `token_bearing_or_rejected` and `token-bearing REPO_CLONE_URL rejected`.
- Never auto-trust a new or changed non-managed hook hash. Fail closed unless
  every review-required hash is in the reviewed manifest.
- Do not use `--dangerously-bypass-hook-trust` as persisted trust.
- Do not run live EAS, pod creation, image build/push, webhook, branch
  protection, provider, payment, deployment, or production commands.
- Do not claim native Android E2E readiness from this bootstrap.

## Role Resolution

Resolve the operating role in this order:

1. `WM_ROLE`
2. Known `AGENT_ID` slug mapping
3. `/workspace/IDENTITY.md` metadata when available

Hard fail if no current role can be resolved. If `WM_EXPECTED_ROLE` is set and
differs from the resolved role, hard fail.

## Workflow

### 1. Select or create the checkout/worktree

```bash
export REPO_PATH="${REPO_PATH:-/workspace/projects/Wondermove-Inc/new-mobile-app}"
bash /workspace/skills/pod-role-bootstrap/scripts/pod-bootstrap.sh
```

For exact-base work, create or select the bounded worktree first, set
`REPO_PATH`, and optionally set `POD_ROLE_BOOTSTRAP_EXPECTED_HEAD` to the full
required SHA. Bootstrap requires a clean worktree before trust registration.

Until this preflight is installed in a pod, reuse an already trusted clean path
when possible. A reused path satisfies clean-head evidence with `HEAD`,
`merge-base`, and `git status --short`; do not force a fresh path solely for
novelty.

A linked worktree is managed when its Git common-directory repository root is
listed in `/workspace/CODEX_MANAGED_PATHS.md`.

### 2. Run mandatory identity, Codex trust, and GitHub auth preflight

Run immediately after checkout/worktree and managed-path validation, before
Corepack, dependency installation, repo preflight, or Codex work.

```bash
REPO_PATH="$REPO_PATH" \
  bash /workspace/skills/pod-role-bootstrap/scripts/configure-git-identity.sh

python3 /workspace/skills/pod-role-bootstrap/scripts/codex-trust-preflight.py \
  --cwd "$REPO_PATH" \
  --allow-hook-hash-file /workspace/skills/pod-role-bootstrap/references/trusted-hook-hashes.txt
```

#### Deterministic Git identity

Human Room 986 approved one standing formula for every role pod; no individual
approval is needed:

```text
user.name  = {AgentName} (WowMG {RoleLabel} Agent)
user.email = {agent-name-lowercase}@wow-mg.com
```

Current role labels are:

- Chiara: `Product Planning`
- Ana: `Design`
- Anong: `Mobile App Dev`
- Mobile App Dev #2: `Mobile App Dev`
- Zara: `Mobile Architecture`
- Pierre: `Backend`
- Chaeyeon: `QA Release`

Set both pod-global and repository-effective identity, then verify exact values.
The email is attribution metadata and need not be a receiving mailbox. Unknown
agent or role mappings fail closed rather than guessing.

#### Codex project and hook trust

1. `initialize` Codex App Server.
2. Call ephemeral `thread/start` with worktree `cwd`, `workspace-write`, and no
   turn. Official Codex docs state this marks the underlying Git project trusted
   in user config.
3. Call `hooks/list`.
4. Fail closed on warnings/errors, non-project review-required hooks, or hashes
   absent from the reviewed manifest.
5. Persist approved current hashes through `config/batchWrite` at `hooks.state`
   with `upsert`.
6. Call `hooks/list` again and require no untrusted/modified non-managed hooks.

Project trust is keyed to the underlying Git project root, so linked worktrees
resolve to the shared canonical repository trust key.

#### GitHub auth readiness

After identity and Codex trust, require `gh auth status` to exit successfully
before package setup or later work that may require push. Discard its stdout and
stderr: report only `ready` or `blocked`, never tokens, `hosts.yml` contents,
private account values, hosts, or secret-bearing config. Readiness does not
establish managed-mount versus interactive-login provenance.

The common pod template or platform owns credential injection. When the
operator supplies a secret-only runtime variable, GitHub CLI consumes it from
the existing process environment without bootstrap reading, echoing, copying,
or persisting its value. Prefer `GH_TOKEN`; accept `GITHUB_TOKEN` for GitHub CLI
compatibility. Detect only whether either variable is set, checking `GH_TOKEN`
first, and never log the environment or pass a credential as a command
argument. Bootstrap does not fetch from Secret Store, copy `hosts.yml`, write
plaintext credentials, or implement Kubernetes/platform mounting.

If an injected variable is present but readiness fails, report exactly:

```text
operator verifies the organization-managed GitHub credential injection for this pod and reruns pod-role-bootstrap
```

When no injected variable is present, missing `gh` or unsuccessful status fails
closed with exactly this managed-injection-first, human-login-fallback
remediation:

```text
operator attaches the existing organization-managed GitHub credential to the new pod using the same mount/injection mechanism as existing pods, or a human runs gh auth login interactively in the new pod terminal
```

Injected auth remains non-interactive. Never ask for a token value in chat and
never copy credentials. Human device login is fallback only when managed secret
injection is absent.

Sources:

- `https://github.com/openai/codex/blob/main/codex-rs/app-server/README.md`
- `https://developers.openai.com/codex/hooks/`
- `https://developers.openai.com/codex/config-basic/`

If hooks change, stop, review exact definitions and referenced tracked scripts,
update the reviewed hash manifest through the skill lifecycle, then rerun.

### 3. Align package manager and install only with approval

Use `package.json#packageManager` as SoT. Activate its pinned pnpm before
`pnpm install --frozen-lockfile`.

The agent must report the exact dependency install plan and wait for explicit
approval unless already approved. Set `POD_ROLE_BOOTSTRAP_INSTALL_APPROVED=true`
only after that approval. Without it, write a blocked report and exit before
installation. Never treat a prior stage as approval for explicit approval of
the dependency installation.

A mismatched pnpm version, frozen install failure, or unexpected
lockfile/manifest/resolved-tree diff blocks readiness. Dependency additions or
updates remain separately gated.

### 4. Run repo-local pod preflight

```bash
node scripts/codex-preflight.mjs --pod --json
```

Require status for role, Codex CLI, Node 22, pnpm pin, deterministic Git
identity, GitHub auth, Chromium/RN Web, native local E2E=false, EAS cloud auth,
`.codex/config.toml`, and `codex mcp list`.

A valid Codex candidate may be a matching native binary or executable Node
wrapper when `codex --version`, `codex exec --help`, and the read-only smoke pass.
Opposite-architecture native binaries remain blocked.

Remaining blocker handling:

- `git-identity-missing` or mismatch after deterministic setup: bootstrap defect;
  stop and report, do not request another Human identity approval.
- `github-auth-unavailable`: when injection is detected, request operator
  verification of that managed injection; otherwise request approved
  mounted/managed auth with human-present `gh auth login` only as fallback.
  Never request or print tokens.
- `no-valid-codex-binary`: restore a valid Codex path and rerun.

### 5. Write redacted readiness proof

Write `/workspace/state/pod-role-bootstrap-report.json` by default. Include
checkout acquisition, managed path, deterministic Git identity status, Codex
startup trust, package-manager status, repo preflight, and status-only
capabilities.

## Done When

- role and known agent resolve
- checkout/worktree exists and is clean
- expected HEAD matches when configured
- direct or Git-common-root managed path is verified
- global and repository-effective Git identity exactly match the standing formula
- Codex project trust is established noninteractively
- enabled non-managed project hooks are trusted at reviewed hashes
- repository-trust and hook-review prompts are absent
- GitHub auth readiness is `ready`; otherwise the exact injection-aware
  status-only remediation is reported
- pnpm matches the repo pin
- approved frozen install exits 0
- repo-local Codex preflight exits 0
- redacted report is written

See `references/report-template.md`.
