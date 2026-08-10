#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_ROOT="${ROOT_DIR}/mobile-app-dev-team/runtime-sources/skills/pod-role-bootstrap"
IDENTITY_SCRIPT="${SKILL_ROOT}/scripts/configure-git-identity.sh"
TRUST_SCRIPT="${SKILL_ROOT}/scripts/codex-trust-preflight.py"
BOOTSTRAP_SCRIPT="${SKILL_ROOT}/scripts/pod-bootstrap.sh"
MANIFEST="${SKILL_ROOT}/references/trusted-hook-hashes.txt"

fail() { echo "pod-role-bootstrap trust smoke failed: $*" >&2; exit 1; }
assert_contains() { grep -F -- "$2" "$1" >/dev/null || fail "$1 missing: $2"; }
assert_not_contains() { ! grep -F -- "$2" "$1" >/dev/null || fail "$1 exposed forbidden material: $2"; }

tmpdir="$(mktemp -d)"
trap 'find "${tmpdir}" -type f -delete 2>/dev/null || true; find "${tmpdir}" -depth -type d -empty -delete 2>/dev/null || true' EXIT
repo="${tmpdir}/repo"
mkdir -p "${repo}/.codex/hooks" "${tmpdir}/bin"
git -C "${tmpdir}" init -q repo
git -C "${repo}" config user.name Test
git -C "${repo}" config user.email test@example.invalid
printf '%s\n' '{"hooks":{}}' >"${repo}/.codex/hooks.json"
for name in one two three four five; do printf '%s\n' "// ${name}" >"${repo}/.codex/hooks/${name}.mjs"; done
git -C "${repo}" add .codex
git -C "${repo}" commit -qm fixture
head_sha="$(git -C "${repo}" rev-parse HEAD)"

# The pod-native skill must carry the five validator-bound contract literals.
assert_contains "${SKILL_ROOT}/SKILL.md" "name: pod-role-bootstrap"
assert_contains "${SKILL_ROOT}/SKILL.md" "status only"
assert_contains "${SKILL_ROOT}/SKILL.md" "auth token values"
assert_contains "${SKILL_ROOT}/SKILL.md" "agent must report the exact dependency install plan"
assert_contains "${SKILL_ROOT}/SKILL.md" "for explicit approval"
assert_not_contains "${BOOTSTRAP_SCRIPT}" 'gh auth status >/dev/null 2> >(redact >&2)'

# The second Mobile App Dev pod has a distinct deterministic identity and role.
assert_contains "${SKILL_ROOT}/SKILL.md" '- Mobile App Dev #2: `Mobile App Dev`'
assert_contains "${BOOTSTRAP_SCRIPT}" 'mobile2) printf '\''%s\n'\'' "Mobile App Dev" ;;'
GIT_CONFIG_GLOBAL="${tmpdir}/mobile2.gitconfig" AGENT_ID=mobile2-pod WM_ROLE='Mobile App Dev' REPO_PATH="${repo}" bash "${IDENTITY_SCRIPT}" >"${tmpdir}/mobile2.out" 2>"${tmpdir}/mobile2.err"
node - "${tmpdir}/mobile2.out" <<'NODE'
const fs = require('node:fs');
const identity = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
if (identity.agent !== 'Mobile App Dev #2') throw new Error(`unexpected mobile2 agent ${identity.agent}`);
if (identity.role !== 'Mobile App Dev') throw new Error(`unexpected mobile2 role ${identity.role}`);
NODE
[[ "$(GIT_CONFIG_GLOBAL="${tmpdir}/mobile2.gitconfig" git config --global --get user.name)" == 'Mobile App Dev #2 (WowMG Mobile App Dev Agent)' ]] || fail "mobile2 global user.name mismatch"
[[ "$(GIT_CONFIG_GLOBAL="${tmpdir}/mobile2.gitconfig" git config --global --get user.email)" == 'mobile2@wow-mg.com' ]] || fail "mobile2 global user.email mismatch"
[[ "$(git -C "${repo}" config --get user.name)" == 'Mobile App Dev #2 (WowMG Mobile App Dev Agent)' ]] || fail "mobile2 repository user.name mismatch"
[[ "$(git -C "${repo}" config --get user.email)" == 'mobile2@wow-mg.com' ]] || fail "mobile2 repository user.email mismatch"

# Identity must fail closed for unknown agents and known-agent/role mismatches.
if GIT_CONFIG_GLOBAL="${tmpdir}/unknown.gitconfig" AGENT_ID=unknown-pod WM_ROLE=Design REPO_PATH="${repo}" bash "${IDENTITY_SCRIPT}" >"${tmpdir}/unknown.out" 2>"${tmpdir}/unknown.err"; then
  fail "unknown agent was accepted"
fi
assert_contains "${tmpdir}/unknown.err" "unknown agent/role mapping"
if GIT_CONFIG_GLOBAL="${tmpdir}/mismatch.gitconfig" AGENT_ID=chiara-pod WM_ROLE=Design REPO_PATH="${repo}" bash "${IDENTITY_SCRIPT}" >"${tmpdir}/mismatch.out" 2>"${tmpdir}/mismatch.err"; then
  fail "known-agent/WM_ROLE mismatch was accepted"
fi
assert_contains "${tmpdir}/mismatch.err" "agent/role mismatch"

# The reviewed manifest must bind exactly five key/source/source-path/hash tuples.
manifest_rows="$(grep -Ev '^[[:space:]]*(#|$)' "${MANIFEST}" | wc -l | tr -d ' ')"
[[ "${manifest_rows}" == 5 ]] || fail "reviewed hook manifest cardinality must be exactly 5"
while IFS=$'\t' read -r key source source_path hash extra; do
  [[ -z "${extra:-}" && -n "${key}" && "${source}" == project && "${source_path}" == .codex/hooks.json && "${hash}" =~ ^sha256:[0-9a-f]{64}$ ]] || fail "invalid exact hook manifest row"
done < <(grep -Ev '^[[:space:]]*(#|$)' "${MANIFEST}")

cat >"${tmpdir}/bin/fake-codex" <<'PY'
#!/usr/bin/env python3
import json, os, sys
scenario = os.environ.get("HOOK_SCENARIO", "ready")
hooks = []
with open(os.environ["HOOK_MANIFEST"], encoding="utf-8") as stream:
    for line in stream:
        if not line.strip() or line.lstrip().startswith("#"): continue
        key, source, source_path, current_hash = line.rstrip("\n").split("\t")
        absolute_source_path = os.path.join(os.environ["HOOK_PROJECT"], source_path)
        hooks.append({"key": absolute_source_path + ":" + key, "source": source, "sourcePath": absolute_source_path, "currentHash": current_hash, "isManaged": False, "trustStatus": "untrusted"})
calls = 0
for line in sys.stdin:
    request = json.loads(line)
    if "id" not in request: continue
    method = request["method"]
    result = {}
    if method == "thread/start": result = {"thread": {"ephemeral": True}}
    elif method == "hooks/list":
        calls += 1
        current = [dict(item) for item in hooks]
        if calls == 2:
            for item in current: item["trustStatus"] = "trusted"
        entry = {"hooks": current, "errors": [], "warnings": []}
        if scenario == "second-cardinality" and calls == 2: result = {"data": [entry, entry]}
        else:
            if scenario == "second-errors" and calls == 2: entry["errors"] = ["fixture error"]
            if scenario == "second-warnings" and calls == 2: entry["warnings"] = ["fixture warning"]
            if scenario == "second-nontrusted" and calls == 2: entry["hooks"][0]["trustStatus"] = "reviewed"
            if scenario == "unexpected-hook" and calls == 1:
                extra = dict(current[0]); extra["key"] = "unexpected"; entry["hooks"].append(extra)
            if scenario == "wrong-source" and calls == 1: entry["hooks"][0]["source"] = "user"
            result = {"data": [entry]}
    sys.stdout.write(json.dumps({"id": request["id"], "result": result}) + "\n"); sys.stdout.flush()
PY
chmod +x "${tmpdir}/bin/fake-codex"

run_trust_failure() {
  local scenario="$1" expected="$2"
  if CODEX_BIN="${tmpdir}/bin/fake-codex" HOOK_SCENARIO="${scenario}" HOOK_MANIFEST="${MANIFEST}" HOOK_PROJECT="${repo}" python3 -B "${TRUST_SCRIPT}" --cwd "${repo}" --expected-head "${head_sha}" --allow-hook-hash-file "${MANIFEST}" >"${tmpdir}/${scenario}.out" 2>"${tmpdir}/${scenario}.err"; then
    fail "trust scenario ${scenario} unexpectedly passed"
  fi
  assert_contains "${tmpdir}/${scenario}.err" "${expected}"
}
run_trust_failure second-cardinality "hooks/list returned 2 entries"
run_trust_failure second-errors "hook discovery diagnostics"
run_trust_failure second-warnings "hook discovery diagnostics"
run_trust_failure second-nontrusted "hook trust did not persist"
run_trust_failure unexpected-hook "exact reviewed hook manifest"
run_trust_failure wrong-source "exact reviewed hook manifest"

# Bootstrap stderr redacts JSON values, Bearer material, and URL userinfo; the
# blocked pre-install report must not claim install/preflight stages ran.
cat >"${tmpdir}/identity-ok.sh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' '{"status":"configured"}'
SH
cat >"${tmpdir}/identity-mobile2-role.sh" <<'SH'
#!/usr/bin/env bash
[[ "${WM_ROLE:-}" == 'Mobile App Dev' ]] || exit 9
printf '%s\n' '{"status":"configured"}'
SH
cat >"${tmpdir}/trust-fail.py" <<'PY'
import sys
sys.stderr.write('failure {"token":"fixture-json-value","access_token":"fixture-access-value","refresh_token":"fixture-refresh-value","api_key":"fixture-api-key-value","client_secret":"fixture-client-secret-value"} Authorization: Bearer fixture-bearer-value https://fixture-user:fixture-pass@example.invalid/path\n')
raise SystemExit(1)
PY
chmod +x "${tmpdir}/identity-ok.sh" "${tmpdir}/identity-mobile2-role.sh"
printf '%s\n' "- ${repo}/" >"${tmpdir}/managed-paths.md"
if env -u WM_ROLE AGENT_ID=mobile2-pod REPO_PATH="${repo}" REPORT_PATH="${tmpdir}/mobile2-role-report.json" CODEX_MANAGED_PATHS="${tmpdir}/managed-paths.md" POD_ROLE_BOOTSTRAP_IDENTITY_SCRIPT="${tmpdir}/identity-mobile2-role.sh" POD_ROLE_BOOTSTRAP_TRUST_SCRIPT="${tmpdir}/trust-fail.py" POD_ROLE_BOOTSTRAP_TRUSTED_HOOK_HASHES="${MANIFEST}" bash "${BOOTSTRAP_SCRIPT}" >"${tmpdir}/mobile2-role.out" 2>"${tmpdir}/mobile2-role.err"; then
  fail "mobile2 role-resolution fixture unexpectedly passed trust preflight"
fi
node - "${tmpdir}/mobile2-role-report.json" <<'NODE'
const fs = require('node:fs');
const report = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
if (report.role !== 'Mobile App Dev') throw new Error(`unexpected mobile2 resolved role ${report.role}`);
NODE
if AGENT_ID=chiara-pod WM_ROLE='Product/Planning' REPO_PATH="${repo}" REPORT_PATH="${tmpdir}/report.json" CODEX_MANAGED_PATHS="${tmpdir}/managed-paths.md" POD_ROLE_BOOTSTRAP_IDENTITY_SCRIPT="${tmpdir}/identity-ok.sh" POD_ROLE_BOOTSTRAP_TRUST_SCRIPT="${tmpdir}/trust-fail.py" POD_ROLE_BOOTSTRAP_TRUSTED_HOOK_HASHES="${MANIFEST}" bash "${BOOTSTRAP_SCRIPT}" >"${tmpdir}/bootstrap.out" 2>"${tmpdir}/bootstrap.err"; then
  fail "failing trust preflight unexpectedly passed"
fi
for forbidden in fixture-json-value fixture-access-value fixture-refresh-value fixture-api-key-value fixture-client-secret-value fixture-bearer-value fixture-user fixture-pass; do assert_not_contains "${tmpdir}/bootstrap.err" "${forbidden}"; done
python3 -B - "${TRUST_SCRIPT}" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("trust_preflight", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
source = '{"access_token":"fixture-access-value","refresh_token":"fixture-refresh-value","api_key":"fixture-api-key-value","client_secret":"fixture-client-secret-value"}'
redacted = module.redact(source)
for forbidden in ("fixture-access-value", "fixture-refresh-value", "fixture-api-key-value", "fixture-client-secret-value"):
    if forbidden in redacted:
        raise SystemExit(f"python redactor exposed forbidden material: {forbidden}")
PY
node - "${tmpdir}/report.json" <<'NODE'
const fs = require('node:fs');
const report = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
if (report.package_manager?.status !== 'not_started') throw new Error('package manager reported checked before it ran');
if (report.preflight?.status !== 'skipped') throw new Error('repo preflight status must remain skipped');
NODE

# GitHub auth readiness is mandatory after identity/trust and before package
# setup. Only readiness is retained; command output and account data are dropped.
cat >"${tmpdir}/trust-ok.py" <<'PY'
print('{"status":"ready"}')
PY
cat >"${tmpdir}/gh-ready" <<'SH'
#!/usr/bin/env bash
[[ "$#" == 2 && "$1" == auth && "$2" == status ]] || exit 8
case "${EXPECTED_AUTH_VAR:-none}" in
  GH_TOKEN) [[ -n "${GH_TOKEN:-}" ]] || exit 9 ;;
  BOTH_EXPECT_GH) [[ -n "${GH_TOKEN:-}" && -n "${GITHUB_TOKEN:-}" ]] || exit 9 ;;
  GITHUB_TOKEN) [[ -z "${GH_TOKEN:-}" && -n "${GITHUB_TOKEN:-}" ]] || exit 9 ;;
  none) ;;
  *) exit 9 ;;
esac
printf '%s\n' 'private-account-value' 'token=fixture-gh-token'
printf '%s\n' 'private-host-value' 'Bearer fixture-gh-bearer' >&2
exit 0
SH
cat >"${tmpdir}/gh-blocked" <<'SH'
#!/usr/bin/env bash
[[ "$#" == 2 && "$1" == auth && "$2" == status ]] || exit 8
case "${EXPECTED_AUTH_VAR:-none}" in
  GH_TOKEN) [[ -n "${GH_TOKEN:-}" ]] || exit 9 ;;
  BOTH_EXPECT_GH) [[ -n "${GH_TOKEN:-}" && -n "${GITHUB_TOKEN:-}" ]] || exit 9 ;;
  GITHUB_TOKEN) [[ -z "${GH_TOKEN:-}" && -n "${GITHUB_TOKEN:-}" ]] || exit 9 ;;
  none) ;;
  *) exit 9 ;;
esac
printf '%s\n' 'private-account-value' 'token=fixture-gh-token'
printf '%s\n' 'private-host-value' 'Bearer fixture-gh-bearer' >&2
exit 1
SH
cat >"${tmpdir}/bin/corepack" <<'SH'
#!/usr/bin/env bash
exit 0
SH
cat >"${tmpdir}/bin/gh" <<'SH'
#!/usr/bin/env bash
printf '%s\n' 'private-acquisition-account' 'token=fixture-acquisition-token'
printf '%s\n' 'private-acquisition-host' 'Bearer fixture-acquisition-bearer' >&2
exit 0
SH
cat >"${tmpdir}/bin/git" <<'SH'
#!/usr/bin/env bash
if [[ "${1:-}" == clone ]]; then
  target="${@: -1}"
  mkdir -p "${target}"
  exit 0
fi
exit 1
SH
chmod +x "${tmpdir}/gh-ready" "${tmpdir}/gh-blocked" "${tmpdir}/bin/corepack" "${tmpdir}/bin/gh" "${tmpdir}/bin/git"

auth_remediation='operator attaches the existing organization-managed GitHub credential to the new pod using the same mount/injection mechanism as existing pods, or a human runs gh auth login interactively in the new pod terminal'
injected_auth_remediation='operator verifies the organization-managed GitHub credential injection for this pod and reruns pod-role-bootstrap'
run_auth_case() {
  local name="$1" gh_bin="$2" expected_exit="$3" expected_status="$4" injection_var="${5:-}" expected_remediation="${6:-${auth_remediation}}"
  local report="${tmpdir}/${name}-report.json" out="${tmpdir}/${name}.out" err="${tmpdir}/${name}.err"
  local -a auth_env=(EXPECTED_AUTH_VAR=none)
  if [[ "${injection_var}" == BOTH_EXPECT_GH ]]; then
    auth_env=("EXPECTED_AUTH_VAR=${injection_var}" "GH_TOKEN=$(date +%s)-$$-${RANDOM}" "GITHUB_TOKEN=$(date +%s)-$$-${RANDOM}")
  elif [[ -n "${injection_var}" ]]; then
    auth_env=("EXPECTED_AUTH_VAR=${injection_var}" "${injection_var}=$(date +%s)-$$-${RANDOM}")
  fi
  set +e
  env "${auth_env[@]}" PATH="${tmpdir}/bin:${PATH}" AGENT_ID=chiara-pod WM_ROLE='Product/Planning' REPO_PATH="${repo}" REPORT_PATH="${report}" CODEX_MANAGED_PATHS="${tmpdir}/managed-paths.md" POD_ROLE_BOOTSTRAP_IDENTITY_SCRIPT="${tmpdir}/identity-ok.sh" POD_ROLE_BOOTSTRAP_TRUST_SCRIPT="${tmpdir}/trust-ok.py" POD_ROLE_BOOTSTRAP_TRUSTED_HOOK_HASHES="${MANIFEST}" POD_ROLE_BOOTSTRAP_GH_BIN="${gh_bin}" bash "${BOOTSTRAP_SCRIPT}" >"${out}" 2>"${err}"
  local actual_exit=$?
  set -e
  [[ "${actual_exit}" == "${expected_exit}" ]] || fail "${name} exit ${actual_exit}, expected ${expected_exit}"
  for captured in "${out}" "${err}" "${report}"; do
    for forbidden in private-account-value private-host-value fixture-gh-token fixture-gh-bearer; do assert_not_contains "${captured}" "${forbidden}"; done
  done
  node - "${report}" "${expected_status}" "${expected_remediation}" <<'NODE'
const fs = require('node:fs');
const [reportPath, expectedStatus, remediation] = process.argv.slice(2);
const report = JSON.parse(fs.readFileSync(reportPath, 'utf8'));
if (report.github_auth?.status !== expectedStatus) throw new Error(`github auth status ${report.github_auth?.status}`);
if (expectedStatus === 'ready' && report.github_auth?.remediation !== null) throw new Error('ready auth must not report remediation');
if (expectedStatus === 'blocked' && report.github_auth?.remediation !== remediation) throw new Error('blocked auth remediation mismatch');
if (JSON.stringify(report).includes('provenance')) throw new Error('report must not infer auth provenance');
NODE
}

run_auth_case github-auth-ready "${tmpdir}/gh-ready" 1 ready
assert_contains "${tmpdir}/github-auth-ready.err" 'pnpm install requires explicit approval'
run_auth_case github-auth-failed "${tmpdir}/gh-blocked" 1 blocked
assert_contains "${tmpdir}/github-auth-failed.err" "${auth_remediation}"
run_auth_case github-auth-missing "${tmpdir}/does-not-exist-gh" 1 blocked
assert_contains "${tmpdir}/github-auth-missing.err" "${auth_remediation}"
run_auth_case github-auth-gh-token-ready "${tmpdir}/gh-ready" 1 ready GH_TOKEN
assert_contains "${tmpdir}/github-auth-gh-token-ready.err" 'pnpm install requires explicit approval'
run_auth_case github-auth-github-token-ready "${tmpdir}/gh-ready" 1 ready GITHUB_TOKEN
assert_contains "${tmpdir}/github-auth-github-token-ready.err" 'pnpm install requires explicit approval'
run_auth_case github-auth-both-token-names-ready "${tmpdir}/gh-ready" 1 ready BOTH_EXPECT_GH
assert_contains "${tmpdir}/github-auth-both-token-names-ready.err" 'pnpm install requires explicit approval'
run_auth_case github-auth-injected-failed "${tmpdir}/gh-blocked" 1 blocked GH_TOKEN "${injected_auth_remediation}"
assert_contains "${tmpdir}/github-auth-injected-failed.err" "${injected_auth_remediation}"
assert_not_contains "${tmpdir}/github-auth-injected-failed.err" 'gh auth login'

acquisition_repo="${tmpdir}/acquired-repo"
printf '%s\n' "- ${acquisition_repo}/" >"${tmpdir}/acquisition-managed-paths.md"
PATH="${tmpdir}/bin:${PATH}" AGENT_ID=chiara-pod WM_ROLE='Product/Planning' REPO_PATH="${acquisition_repo}" REPO_CLONE_URL='https://example.invalid/repository.git' REPORT_PATH="${tmpdir}/acquisition-report.json" CODEX_MANAGED_PATHS="${tmpdir}/acquisition-managed-paths.md" POD_ROLE_BOOTSTRAP_IDENTITY_SCRIPT="${tmpdir}/identity-ok.sh" POD_ROLE_BOOTSTRAP_TRUST_SCRIPT="${tmpdir}/trust-ok.py" POD_ROLE_BOOTSTRAP_TRUSTED_HOOK_HASHES="${MANIFEST}" bash "${BOOTSTRAP_SCRIPT}" >"${tmpdir}/acquisition.out" 2>"${tmpdir}/acquisition.err" || true
for captured in "${tmpdir}/acquisition.out" "${tmpdir}/acquisition.err" "${tmpdir}/acquisition-report.json"; do
  for forbidden in private-acquisition-account private-acquisition-host fixture-acquisition-token fixture-acquisition-bearer; do assert_not_contains "${captured}" "${forbidden}"; done
done

echo "Validated pod-role-bootstrap trust, identity, redaction, and stage sequencing smoke."
