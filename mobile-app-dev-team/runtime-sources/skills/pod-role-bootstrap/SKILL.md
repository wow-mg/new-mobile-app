---
name: "pod-role-bootstrap"
description: "Bootstrap WonderMove role pods with prompt-free Codex trust, pinned pnpm, install gates, and redacted readiness proof."
---

# Pod Role Bootstrap

Use this pod-native OpenClaw skill when an OpenClaw role pod must prepare a
WonderMove mobile app template checkout or Git worktree for Codex-driven repo
work. If the checkout is absent, acquire it only from an explicit non-secret
`REPO_CLONE_URL` pod configuration.

Runtime path:

```text
/workspace/skills/pod-role-bootstrap/SKILL.md
```

## Safety Rules

- Never print auth tokens, API keys, OAuth tokens, refresh tokens, passwords,
  secret values, or full secret-bearing config.
- Report auth, GitHub, EAS, MCP, Git identity, and config readiness as status
  only.
- Reject token-bearing clone URLs before checkout or package setup. Report only
  `token_bearing_or_rejected` and the blocker `token-bearing REPO_CLONE_URL rejected`.
- Never auto-trust a new or changed non-managed hook hash. The trust preflight
  must fail closed unless every review-required hash is in the reviewed hash
  manifest.
- Do not use `--dangerously-bypass-hook-trust` as persisted trust. Official
  Codex documentation defines it only as a dangerous one-invocation bypass for
  automation that already vets hook sources.
- Do not run live EAS, pod creation, image build/push, webhook, branch
  protection, provider, payment, deployment, or production commands.
- Do not claim native Android E2E readiness from this bootstrap.

## Role Resolution

Resolve the role in this order:

1. `WM_ROLE`
2. First line of `/workspace/IDENTITY`

Hard fail if neither exists. If `WM_EXPECTED_ROLE` is set and differs from the
resolved role, hard fail.

## Workflow

### 1. Select or create the checkout/worktree

```bash
export REPO_PATH="${REPO_PATH:-/workspace/projects/Wondermove-Inc/new-mobile-app}"
bash /workspace/skills/pod-role-bootstrap/scripts/pod-bootstrap.sh
```

For exact-base work, create or select the bounded worktree first, set
`REPO_PATH` to it, and optionally set `POD_ROLE_BOOTSTRAP_EXPECTED_HEAD` to the
required full commit SHA. The bootstrap verifies the current worktree is clean
before Codex trust registration.

Until prompt-free preflight is installed in a pod, reuse an already trusted
clean path when possible. A reused path satisfies clean-head evidence with
`HEAD`, `merge-base`, and `git status --short`; do not force a fresh worktree
solely for path novelty.

A linked worktree is managed when its Git common-directory repository root is
listed in `/workspace/CODEX_MANAGED_PATHS.md`. This does not authorize unrelated
worktrees or repositories.

### 2. Run mandatory Codex startup trust preflight

This step runs immediately after checkout/worktree and managed-path validation,
before Corepack, dependency installation, repo preflight, or Codex work.

```bash
python3 /workspace/skills/pod-role-bootstrap/scripts/codex-trust-preflight.py \
  --cwd "$REPO_PATH" \
  --allow-hook-hash-file /workspace/skills/pod-role-bootstrap/references/trusted-hook-hashes.txt
```

The procedure uses the installed Codex App Server protocol:

1. `initialize` the connection.
2. Call ephemeral `thread/start` with the worktree `cwd`, `sandbox` set to
   `workspace-write`, and no turn. Official Codex App Server documentation says
   this marks the underlying Git project trusted in user `config.toml`.
3. Call `hooks/list` for the worktree.
4. Fail closed on discovery warnings/errors, a non-project review-required hook,
   or a current hash absent from the reviewed manifest.
5. Persist only approved current hashes through `config/batchWrite` at
   `hooks.state` with `upsert`.
6. Call `hooks/list` again and require no `untrusted` or `modified` non-managed
   hooks.

Project trust is keyed to Codex's underlying Git project root. Linked worktrees
therefore resolve to the shared canonical repository trust key; do not guess or
append arbitrary worktree tables manually.

Sources:

- Codex App Server README, `thread/start` trust behavior:
  `https://github.com/openai/codex/blob/main/codex-rs/app-server/README.md`
- Codex Hooks documentation, hash-bound review and one-off bypass boundary:
  `https://developers.openai.com/codex/hooks/`
- Codex configuration basics, trusted-project loading:
  `https://developers.openai.com/codex/config-basic/`

If the hooks change, stop. Review the exact hook definitions and referenced
tracked scripts, update the reviewed hash manifest through the normal skill
review lifecycle, then rerun. Never derive approval from path similarity alone.

### 3. Align package manager and install only with approval

Use `package.json#packageManager` as the package-manager SoT. Activate the pinned
pnpm version before `pnpm install --frozen-lockfile`.

Before installation, report the exact install plan and wait for explicit
approval unless the user already approved it. Set
`POD_ROLE_BOOTSTRAP_INSTALL_APPROVED=true` only after approval. Without it, write
a blocked readiness report and exit before installation.

A mismatched active pnpm version or any frozen-lockfile failure blocks readiness.
Dependency additions, updates, or unexpected lockfile/manifest/tree diffs remain
forbidden unless separately authorized.

### 4. Run repo-local pod preflight

```bash
node scripts/codex-preflight.mjs --pod --json
```

Require status for role identity, Codex CLI candidate, Node 22, pnpm pin, Git
identity, GitHub auth, Chromium/RN Web, native local E2E=false, EAS cloud auth,
`.codex/config.toml`, and `codex mcp list`.

Codex CLI candidate validation accepts a matching native executable or an
executable Node wrapper when `codex --version`, `codex exec --help`, and the
read-only headless smoke command pass. An explicit opposite-architecture native
binary remains `arch-mismatch`.

Blocker handling:

- `git-identity-missing`: request one approved non-secret Git identity pair or
  an approved local handoff path. Do not invent customer identity.
- `github-auth-unavailable`: request an approved mounted/managed auth source or
  a human-present `gh auth login`. Never request or print tokens.
- `no-valid-codex-binary`: restore a valid Codex path and rerun.

### 5. Write redacted readiness proof

Write `/workspace/state/pod-role-bootstrap-report.json` by default. Include
checkout acquisition, managed-path resolution, Codex startup trust status,
package-manager status, repo preflight status, and status-only capabilities.

## Done When

- role resolution succeeds
- checkout/worktree exists and is clean
- exact expected HEAD matches when configured
- direct or Git-common-root managed path is verified
- Codex project trust is established noninteractively
- every enabled non-managed project hook is `trusted` at a reviewed current hash
- no repository-trust or hook-review prompt remains
- pnpm matches the repo pin
- frozen install was explicitly approved and exits 0
- repo-local Codex preflight exits 0
- redacted report is written under `/workspace/state/`

See `references/report-template.md` for the report shape.
