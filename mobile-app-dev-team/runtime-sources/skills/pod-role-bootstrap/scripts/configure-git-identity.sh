#!/usr/bin/env bash
set -euo pipefail

REPO_PATH="${REPO_PATH:-/workspace/projects/Wondermove-Inc/new-mobile-app}"
AGENT_ID_VALUE="${AGENT_ID:-}"
ROLE_VALUE="${WM_ROLE:-}"

if [[ -z "${AGENT_ID_VALUE}" ]]; then
  echo "git identity preflight failed: AGENT_ID is missing" >&2
  exit 1
fi

agent_slug="${AGENT_ID_VALUE%%-*}"
if [[ ! "${agent_slug}" =~ ^[a-z][a-z0-9._-]*$ ]]; then
  echo "git identity preflight failed: invalid AGENT_ID slug" >&2
  exit 1
fi

case "${agent_slug}" in
  chiara) agent_name="Chiara"; role_label="Product Planning"; expected_role="Product/Planning" ;;
  ana) agent_name="Ana"; role_label="Design"; expected_role="Design" ;;
  anong) agent_name="Anong"; role_label="Mobile App Dev"; expected_role="Mobile App Dev" ;;
  mobile2) agent_name="Mobile App Dev #2"; role_label="Mobile App Dev"; expected_role="Mobile App Dev" ;;
  zara) agent_name="Zara"; role_label="Mobile Architecture"; expected_role="Mobile Architect" ;;
  pierre) agent_name="Pierre"; role_label="Backend"; expected_role="Backend/API Integrator" ;;
  chaeyeon) agent_name="Chaeyeon"; role_label="QA Release"; expected_role="QA/Release" ;;
  *) echo "git identity preflight failed: unknown agent/role mapping" >&2; exit 1 ;;
esac

if [[ -n "${ROLE_VALUE}" && "${ROLE_VALUE}" != "${expected_role}" ]]; then
  echo "git identity preflight failed: known agent/role mismatch" >&2
  exit 1
fi

expected_name="${agent_name} (WowMG ${role_label} Agent)"
expected_email="${agent_slug}@wow-mg.com"

git config --global user.name "${expected_name}"
git config --global user.email "${expected_email}"

if [[ -d "${REPO_PATH}" ]] && git -C "${REPO_PATH}" rev-parse --git-dir >/dev/null 2>&1; then
  git -C "${REPO_PATH}" config --local user.name "${expected_name}"
  git -C "${REPO_PATH}" config --local user.email "${expected_email}"
fi

[[ "$(git config --global --get user.name)" == "${expected_name}" ]]
[[ "$(git config --global --get user.email)" == "${expected_email}" ]]
if [[ -d "${REPO_PATH}" ]] && git -C "${REPO_PATH}" rev-parse --git-dir >/dev/null 2>&1; then
  [[ "$(git -C "${REPO_PATH}" config --get user.name)" == "${expected_name}" ]]
  [[ "$(git -C "${REPO_PATH}" config --get user.email)" == "${expected_email}" ]]
fi

node - "${agent_name}" "${role_label}" <<'NODE'
const [agent, role] = process.argv.slice(2);
process.stdout.write(`${JSON.stringify({
  status: 'configured',
  scope: 'global_and_repository_effective',
  agent,
  role,
  email_policy: 'agent-name-lowercase@wow-mg.com',
  human_approval: 'standing_room_986_2026-08-09_13:06_KST'
}, null, 2)}\n`);
NODE
