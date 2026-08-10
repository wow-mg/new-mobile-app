#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CANONICAL_REPO_URL="https://github.com/wow-mg/new-mobile-app.git"
LEGACY_REPO_PATH="${POD_ROLE_BOOTSTRAP_LEGACY_REPO_PATH:-/workspace/projects/Wondermove-Inc/new-mobile-app}"
REPO_PATH_INPUT="${REPO_PATH-}"
CANONICAL_REPO_PATH="${POD_ROLE_BOOTSTRAP_CANONICAL_REPO_PATH:-/workspace/projects/wow-mg/new-mobile-app}"
REPO_PATH=""
REPO_CLONE_URL="${REPO_CLONE_URL:-${CANONICAL_REPO_URL}}"
CLONE_APPROVED="${POD_ROLE_BOOTSTRAP_CLONE_APPROVED:-${REPO_CLONE_APPROVED:-false}}"
REPORT_PATH="${REPORT_PATH:-/workspace/state/pod-role-bootstrap-report.json}"
EXPECTED_PNPM_VERSION="${EXPECTED_PNPM_VERSION:-9.15.9}"
CODEX_MANAGED_PATHS="${CODEX_MANAGED_PATHS:-/workspace/CODEX_MANAGED_PATHS.md}"
INSTALL_APPROVED="${POD_ROLE_BOOTSTRAP_INSTALL_APPROVED:-false}"
EXPECTED_HEAD="${POD_ROLE_BOOTSTRAP_EXPECTED_HEAD:-}"
IDENTITY_SCRIPT="${POD_ROLE_BOOTSTRAP_IDENTITY_SCRIPT:-${SKILL_DIR}/scripts/configure-git-identity.sh}"
TRUST_SCRIPT="${POD_ROLE_BOOTSTRAP_TRUST_SCRIPT:-${SKILL_DIR}/scripts/codex-trust-preflight.py}"
TRUSTED_HOOK_HASHES="${POD_ROLE_BOOTSTRAP_TRUSTED_HOOK_HASHES:-${SKILL_DIR}/references/trusted-hook-hashes.txt}"
GH_BIN="${POD_ROLE_BOOTSTRAP_GH_BIN:-gh}"
GITHUB_AUTH_NO_INJECTION_REMEDIATION="operator attaches the existing organization-managed GitHub credential to the new pod using the same mount/injection mechanism as existing pods, or a human runs gh auth login interactively in the new pod terminal"
GITHUB_AUTH_INJECTED_REMEDIATION="operator verifies the organization-managed GitHub credential injection for this pod and reruns pod-role-bootstrap"

redact() {
  sed -E \
    -e 's#([a-z][a-z0-9+.-]*://)[^/@[:space:]]+@#\1***REDACTED***@#Ig' \
    -e 's/(Bearer[[:space:]]+)[^",[:space:]]+/\1***REDACTED***/Ig' \
    -e 's/("(token|access_token|refresh_token|api_key|client_secret|key|secret|password|authorization)"[[:space:]]*:[[:space:]]*)"[^"]*"/\1"***REDACTED***"/Ig' \
    -e 's/(token|key|secret|password)([=: ][^ ,]+)/\1=***REDACTED***/Ig'
}
has_token_bearing_clone_url() {
  [[ "${REPO_CLONE_URL}" =~ ://[^/[:space:]]+@ ]] || [[ "${REPO_CLONE_URL}" =~ (token|password|secret|key)= ]]
}

repo_path_source="unresolved"
repo_migration_state="unresolved"
repo_warning=""
repo_resolution_status="resolved"

resolve_repo_path() {
  local canonical="${CANONICAL_REPO_PATH%/}"
  local legacy="${LEGACY_REPO_PATH%/}"
  local explicit="${REPO_PATH_INPUT%/}"
  local canonical_exists="false"
  local legacy_exists="false"
  if [[ -n "${explicit}" ]]; then
    REPO_PATH="${explicit}"
    repo_path_source="explicit"
    repo_migration_state="explicit_override"
    return
  fi
  [[ -d "${canonical}" ]] && canonical_exists="true"
  [[ -d "${legacy}" ]] && legacy_exists="true"
  if [[ "${canonical_exists}" == "true" && "${legacy_exists}" == "true" ]]; then
    REPO_PATH="${canonical}"
    repo_path_source="ambiguous"
    repo_migration_state="canonical_and_legacy_present"
    repo_warning="repo_path_ambiguous"
    repo_resolution_status="ambiguous"
    return
  fi
  if [[ "${canonical_exists}" == "true" ]]; then
    REPO_PATH="${canonical}"
    repo_path_source="canonical"
    repo_migration_state="canonical_only"
    return
  fi
  if [[ "${legacy_exists}" == "true" ]]; then
    REPO_PATH="${legacy}"
    repo_path_source="legacy_discovered"
    repo_migration_state="legacy_only_migrate_to_canonical"
    repo_warning="legacy_repo_path_selected"
    return
  fi
  REPO_PATH="${canonical}"
  repo_path_source="canonical_clone_target"
  repo_migration_state="canonical_missing_clone_required"
}

resolve_role() {
  if [[ -n "${WM_ROLE:-}" ]]; then printf '%s\n' "${WM_ROLE}"; return; fi
  case "${AGENT_ID%%-*}" in
    chiara) printf '%s\n' "Product/Planning" ;;
    ana) printf '%s\n' "Design" ;;
    anong) printf '%s\n' "Mobile App Dev" ;;
    zara) printf '%s\n' "Mobile Architect" ;;
    pierre) printf '%s\n' "Backend/API Integrator" ;;
    chaeyeon) printf '%s\n' "QA/Release" ;;
    *) return 1 ;;
  esac
}

write_status_report() {
  local status="$1" repo_acquisition="$2" managed_path="$3" preflight_status="$4" blocker="$5"
  local preflight_json="${6:-}" trust_json="${7:-}" identity_json="${8:-}" package_manager_status="${9:-not_started}"
  local github_auth_status="${10:-}" github_auth_remediation="${11:-}"
  node - "$REPORT_PATH" "$role" "$REPO_PATH" "$CODEX_MANAGED_PATHS" "$EXPECTED_PNPM_VERSION" "$status" "$repo_acquisition" "$managed_path" "$preflight_status" "$blocker" "$preflight_json" "$trust_json" "$identity_json" "$package_manager_status" "$github_auth_status" "$github_auth_remediation" "$repo_path_source" "$repo_migration_state" "$repo_warning" <<'NODE'
const fs = require('node:fs');
const [reportPath, role, repoPath, managedPathsRegistry, expectedPnpmVersion, status, repoAcquisition, managedPath, preflightStatus, blocker, preflightJsonPath, trustJsonPath, identityJsonPath, packageManagerStatus, githubAuthStatus, githubAuthRemediation, pathSource, migrationState, warning] = process.argv.slice(2);
const readJson = (path) => {
  if (!path || !fs.existsSync(path)) return null;
  try { return JSON.parse(fs.readFileSync(path, 'utf8')); }
  catch { return { parse_status: 'unavailable' }; }
};
const report = {
      schema: 'pod-role-bootstrap/v2', status, role, repo_path: repoPath,
      repo_acquisition: repoAcquisition,
      repo_resolution: { path_source: pathSource, migration_state: migrationState, warning: warning || null },
  managed_path: { registry: managedPathsRegistry, status: managedPath },
  git_identity: readJson(identityJsonPath),
  codex_startup_trust: readJson(trustJsonPath),
  ...(githubAuthStatus ? { github_auth: { status: githubAuthStatus, remediation: githubAuthRemediation || null } } : {}),
  package_manager: { expected: `pnpm@${expectedPnpmVersion}`, status: packageManagerStatus },
  preflight: { status: preflightStatus, blockers: blocker ? [blocker] : [], result: readJson(preflightJsonPath) },
  status_only: { github_auth: githubAuthStatus || 'not_checked', codex_managed_path: managedPath },
};
fs.mkdirSync(require('node:path').dirname(reportPath), { recursive: true });
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`);
NODE
}

ensure_repo_checkout() {
  if has_token_bearing_clone_url; then
    write_status_report "blocked" "token_bearing_or_rejected" "not_checked" "skipped" "token-bearing REPO_CLONE_URL rejected"
    echo "pod-role-bootstrap failed: token-bearing REPO_CLONE_URL rejected" >&2; exit 1
  fi
  if [[ "${repo_resolution_status}" == "ambiguous" ]]; then
    write_status_report "blocked" "ambiguous" "not_checked" "skipped" "repo-path-ambiguous"
    echo "pod-role-bootstrap failed: repo path ambiguous; report=${REPORT_PATH}" >&2; exit 1
  fi
  if [[ -d "${REPO_PATH}" ]]; then printf '%s\n' "existing"; return; fi
  if [[ "${CLONE_APPROVED}" != "true" ]]; then
    write_status_report "blocked" "clone_approval_required" "not_checked" "skipped" "repo-clone-approval-required"
    echo "pod-role-bootstrap blocked: repo clone requires explicit approval; report=${REPORT_PATH}" >&2; exit 1
  fi
  if command -v gh >/dev/null 2>&1; then gh auth status >/dev/null 2>/dev/null || true; fi
  mkdir -p "$(dirname "${REPO_PATH}")"
  git clone "${REPO_CLONE_URL}" "${REPO_PATH}" 2> >(redact >&2)
  printf '%s\n' "cloned"
}

check_managed_path() {
  if [[ ! -r "${CODEX_MANAGED_PATHS}" ]]; then
    write_status_report "blocked" "${repo_acquisition}" "missing registry" "skipped" "missing ${CODEX_MANAGED_PATHS}"
    echo "pod-role-bootstrap failed: missing ${CODEX_MANAGED_PATHS}" >&2; exit 1
  fi
  local direct="${REPO_PATH%/}/"
  if grep -Fx -- "- ${direct}" "${CODEX_MANAGED_PATHS}" >/dev/null 2>&1; then printf '%s\n' "present"; return; fi
  local common_dir canonical_root
  common_dir="$(git -C "${REPO_PATH}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  if [[ -n "${common_dir}" ]]; then
    canonical_root="$(dirname "${common_dir}")/"
    if grep -Fx -- "- ${canonical_root}" "${CODEX_MANAGED_PATHS}" >/dev/null 2>&1; then printf '%s\n' "present_via_git_common_root"; return; fi
  fi
  write_status_report "blocked" "${repo_acquisition}" "missing managed path entry" "skipped" "missing managed path entry for ${REPO_PATH} or its Git common root"
  echo "pod-role-bootstrap failed: missing managed path entry in ${CODEX_MANAGED_PATHS}" >&2; exit 1
}

role="$(resolve_role || true)"
if [[ -z "${role}" ]]; then echo "pod-role-bootstrap failed: missing role identity" >&2; exit 1; fi
if [[ -n "${WM_EXPECTED_ROLE:-}" && "${role}" != "${WM_EXPECTED_ROLE}" ]]; then echo "pod-role-bootstrap failed: role identity mismatch" >&2; exit 1; fi
mkdir -p "$(dirname "${REPORT_PATH}")"
resolve_repo_path
repo_acquisition="$(ensure_repo_checkout)"
managed_path="$(check_managed_path)"

identity_tmp="$(mktemp)"
trust_tmp="$(mktemp)"
trap 'rm -f "${identity_tmp:-}" "${trust_tmp:-}" "${preflight_tmp:-}"' EXIT
if ! REPO_PATH="${REPO_PATH}" WM_ROLE="${role}" bash "${IDENTITY_SCRIPT}" >"${identity_tmp}" 2> >(redact >&2); then
  write_status_report "blocked" "${repo_acquisition}" "${managed_path}" "skipped" "deterministic git identity preflight failed" "" "" "${identity_tmp}" || true
  echo "pod-role-bootstrap failed: deterministic Git identity preflight failed; report=${REPORT_PATH}" >&2; exit 1
fi

trust_args=(--cwd "${REPO_PATH}" --allow-hook-hash-file "${TRUSTED_HOOK_HASHES}")
if [[ -n "${EXPECTED_HEAD}" ]]; then trust_args+=(--expected-head "${EXPECTED_HEAD}"); fi
if ! python3 "${TRUST_SCRIPT}" "${trust_args[@]}" >"${trust_tmp}" 2> >(redact >&2); then
  write_status_report "blocked" "${repo_acquisition}" "${managed_path}" "skipped" "codex startup trust preflight failed" "" "${trust_tmp}" "${identity_tmp}" || true
  echo "pod-role-bootstrap failed: Codex repository/hook trust preflight failed; report=${REPORT_PATH}" >&2; exit 1
fi

github_auth_remediation="${GITHUB_AUTH_NO_INJECTION_REMEDIATION}"
if [[ -v GH_TOKEN ]]; then
  github_auth_remediation="${GITHUB_AUTH_INJECTED_REMEDIATION}"
elif [[ -v GITHUB_TOKEN ]]; then
  github_auth_remediation="${GITHUB_AUTH_INJECTED_REMEDIATION}"
fi
if ! command -v "${GH_BIN}" >/dev/null 2>&1 || ! "${GH_BIN}" auth status >/dev/null 2>/dev/null; then
  write_status_report "blocked" "${repo_acquisition}" "${managed_path}" "skipped" "github-auth-unavailable" "" "${trust_tmp}" "${identity_tmp}" "not_started" "blocked" "${github_auth_remediation}" || true
  echo "pod-role-bootstrap failed: GitHub auth unavailable; ${github_auth_remediation}; report=${REPORT_PATH}" >&2
  exit 1
fi
github_auth_status="ready"

cd "${REPO_PATH}"
corepack enable
corepack prepare "pnpm@${EXPECTED_PNPM_VERSION}" --activate
if [[ "${INSTALL_APPROVED}" != "true" ]]; then
  write_status_report "blocked" "${repo_acquisition}" "${managed_path}" "skipped" "pod-role-bootstrap install approval required" "" "${trust_tmp}" "${identity_tmp}" "activated" "${github_auth_status}"
  echo "pod-role-bootstrap blocked: pnpm install requires explicit approval; set POD_ROLE_BOOTSTRAP_INSTALL_APPROVED=true after approval; report=${REPORT_PATH}" >&2; exit 1
fi
pnpm install --frozen-lockfile

preflight_tmp="$(mktemp)"
if node scripts/codex-preflight.mjs --pod --json >"${preflight_tmp}" 2> >(redact >&2); then
  write_status_report "ready" "${repo_acquisition}" "${managed_path}" "available" "" "${preflight_tmp}" "${trust_tmp}" "${identity_tmp}" "install_completed" "${github_auth_status}"
else
  status=$?
  write_status_report "blocked" "${repo_acquisition}" "${managed_path}" "blocked" "codex-preflight --pod reported blockers" "${preflight_tmp}" "${trust_tmp}" "${identity_tmp}" "install_completed" "${github_auth_status}" || true
  echo "pod-role-bootstrap failed: codex-preflight --pod reported blockers; report=${REPORT_PATH}" >&2; exit "${status}"
fi

echo "pod-role-bootstrap complete: role=${role} report=${REPORT_PATH}"
