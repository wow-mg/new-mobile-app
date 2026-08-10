#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${ROOT_DIR}/mobile-app-dev-team/runtime-sources/skills/project-bootstrap/scripts/project-bootstrap-agent-setup.sh"
PREFLIGHT_SCRIPT="${ROOT_DIR}/mobile-app-dev-team/runtime-sources/skills/project-bootstrap/scripts/project-bootstrap-preflight.sh"
POD_BOOTSTRAP_SCRIPT="${ROOT_DIR}/mobile-app-dev-team/runtime-sources/skills/pod-role-bootstrap/scripts/pod-bootstrap.sh"
NODE_BIN_DIR="$(dirname "$(command -v node)")"
NO_CODEX_PATH="${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin"
DEFAULT_WORKSPACE_ORGANIZATIONS_FIXTURE_DIR="$(mktemp -d)"
PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH="${PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH:-${DEFAULT_WORKSPACE_ORGANIZATIONS_FIXTURE_DIR}/ORGANIZATIONS.md}"
export PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH
mkdir -p "$(dirname "${PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH}")"
cat > "${PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH}" <<'EOF'
# ORGANIZATIONS.md - Organizations and Reporting

Guidance only.
EOF

make_node_only_bin() {
  local bin_dir="$1"
  mkdir -p "${bin_dir}"
  ln -sf "$(command -v node)" "${bin_dir}/node"
}

make_fake_codex() {
  local bin_dir="$1"
  cat > "${bin_dir}/codex" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
state="${FAKE_CODEX_MCP_STATE}"
if [[ "$1" == "mcp" && "$2" == "list" ]]; then
  [[ -f "$state" ]] && cat "$state"
  exit 0
fi
if [[ "$1" == "mcp" && "$2" == "add" ]]; then
  printf '%s\n' "$3" >> "$state"
  exit 0
fi
exit 1
SH
  chmod +x "${bin_dir}/codex"
}

make_fake_codex_expo_auth_split() {
  local bin_dir="$1"
  cat > "${bin_dir}/codex" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
state="${FAKE_CODEX_MCP_STATE}"
if [[ "$1" == "mcp" && "$2" == "list" ]]; then
  [[ -f "$state" ]] && cat "$state"
  exit 0
fi
if [[ "$1" == "mcp" && "$2" == "get" && "${3:-}" == "expo" ]]; then
  printf 'expo https://mcp.expo.dev/mcp authenticated\n'
  exit 0
fi
if [[ "$1" == "mcp" && "$2" == "add" ]]; then
  printf '%s\n' "$3" >> "$state"
  exit 0
fi
exit 1
SH
  chmod +x "${bin_dir}/codex"
}

make_fake_basic_cli() {
  local bin_dir="$1"
  local cli_name="$2"
  cat > "${bin_dir}/${cli_name}" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --version|version)
    printf 'fake version\n'
    ;;
  whoami)
    printf 'fake-user\n'
    ;;
  *)
    exit 0
    ;;
esac
SH
  chmod +x "${bin_dir}/${cli_name}"
}

make_fake_corepack_and_pnpm_loggers() {
  local bin_dir="$1"
  local corepack_log_path="$2"
  local pnpm_log_path="$3"
  cat > "${bin_dir}/corepack" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${corepack_log_path}"
exit 0
SH
  chmod +x "${bin_dir}/corepack"

  cat > "${bin_dir}/pnpm" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${pnpm_log_path}"
exit 64
SH
  chmod +x "${bin_dir}/pnpm"
}

make_fake_railway_unauthorized() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/railway" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
case "\${1:-}" in
  --version|version)
    printf 'railway fake version\n'
    ;;
  whoami)
    printf 'Unauthorized\n' >&2
    exit 1
    ;;
  login)
    exit 0
    ;;
  *)
    exit 64
    ;;
esac
SH
  chmod +x "${bin_dir}/railway"
}

make_fake_gcloud_logged_out() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/gcloud" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
case "\${1:-} \${2:-}" in
  "--version ")
    printf 'Google Cloud SDK fake\n'
    ;;
  "auth list")
    printf 'No credentialed accounts.\n'
    exit 0
    ;;
  "auth login")
    exit 0
    ;;
  "auth application-default")
    exit 0
    ;;
  "config get-value")
    printf '(unset)\n'
    exit 0
    ;;
  *)
    exit 64
    ;;
esac
SH
  chmod +x "${bin_dir}/gcloud"
}

make_fake_gcloud_authenticated() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/gcloud" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
case "\${1:-} \${2:-}" in
  "--version ")
    printf 'Google Cloud SDK fake\n'
    ;;
  "auth list")
    printf 'agent@example.test\n'
    ;;
  "config get-value")
    printf 'wm-test-project\n'
    ;;
  *)
    exit 0
    ;;
esac
SH
  chmod +x "${bin_dir}/gcloud"
}

make_fake_npx_expo_logged_out() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/npx" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
if [[ "\$*" == "--no-install expo whoami" ]]; then
  printf 'Not logged in\n' >&2
  exit 1
fi
if [[ "\$*" == "expo login"* ]]; then
  exit 0
fi
exit 64
SH
  chmod +x "${bin_dir}/npx"
}

make_fake_npx_expo_logged_in() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/npx" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
if [[ "\$*" == "--no-install expo whoami" ]]; then
  printf 'expo-user\n'
  exit 0
fi
exit 0
SH
  chmod +x "${bin_dir}/npx"
}

make_fake_git_clone_logger() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/git" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
if [[ "\${1:-}" == "clone" ]]; then
  mkdir -p "\${3:?target path required}"
  exit 0
fi
exec /usr/bin/git "\$@"
SH
  chmod +x "${bin_dir}/git"
}

make_fake_git_clone_logger_with_common_root() {
  local bin_dir="$1"
  local command_log_path="$2"
  local common_root="$3"
  cat > "${bin_dir}/git" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
if [[ "\${1:-}" == "clone" ]]; then
  mkdir -p "\${3:?target path required}/.git"
  exit 0
fi
if [[ "\${1:-}" == "-C" && "\${3:-}" == "rev-parse" && "\${4:-}" == "--path-format=absolute" && "\${5:-}" == "--git-common-dir" ]]; then
  printf '%s\n' "${common_root}/.git"
  exit 0
fi
exec /usr/bin/git "\$@"
SH
  chmod +x "${bin_dir}/git"
}

make_fake_pod_skill_sources() {
  local repo_path="$1"
  local skill_root="${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  mkdir -p "${repo_path}/mobile-app-dev-team/runtime-sources/organizations"
  cat > "${repo_path}/mobile-app-dev-team/runtime-sources/organizations/ORGANIZATIONS.md" <<'EOF'
# ORGANIZATIONS.md - Organizations and Reporting

Guidance only.
EOF
  for slug in \
    openclaw-pod-skills-sync \
    project-bootstrap \
    codex-cli-auth-setup \
    pod-role-bootstrap \
    eas-robot-auth-setup \
    stitch-adc-setup \
    codex-role-workflow \
    codex-interactive-repo-work
  do
    mkdir -p "${skill_root}/${slug}/scripts"
    printf '# skill\n' > "${skill_root}/${slug}/SKILL.md"
    printf '#!/usr/bin/env bash\nset -euo pipefail\n' > "${skill_root}/${slug}/scripts/${slug}.sh"
    chmod +x "${skill_root}/${slug}/scripts/${slug}.sh"
  done
  cat > "${skill_root}/openclaw-pod-skills-sync/scripts/sync-pod-skills.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail

source_root="${OPENCLAW_POD_SKILLS_SOURCE_ROOT:?source root required}"
target_root="${OPENCLAW_POD_SKILLS_ROOT:?target root required}"
agents_path="${OPENCLAW_WORKSPACE_AGENTS_PATH:?workspace AGENTS path required}"
workflow_path="${OPENCLAW_WORKSPACE_WORKFLOW_PATH:?workspace WORKFLOW path required}"
heartbeat_path="${OPENCLAW_WORKSPACE_HEARTBEAT_PATH:?workspace HEARTBEAT path required}"
tools_path="${OPENCLAW_WORKSPACE_TOOLS_PATH:?workspace TOOLS path required}"
organizations_source_path="${OPENCLAW_ORGANIZATIONS_SOURCE_PATH:?organizations source path required}"
workspace_organizations_path="${OPENCLAW_WORKSPACE_ORGANIZATIONS_PATH:?workspace ORGANIZATIONS path required}"
role_slug="${OPENCLAW_ROLE_SLUG:?role slug required}"
report_path="${OPENCLAW_POD_SKILLS_SYNC_REPORT_PATH:?sync report path required}"
marker_path="${OPENCLAW_POD_SKILLS_SYNC_MARKER_PATH:-${STATE_DIR:-$(dirname "${report_path}")}/openclaw-pod-skills-sync-called}"

mkdir -p "${target_root}" "$(dirname "${agents_path}")" "$(dirname "${workflow_path}")" "$(dirname "${heartbeat_path}")" "$(dirname "${tools_path}")" "$(dirname "${workspace_organizations_path}")" "$(dirname "${report_path}")" "$(dirname "${marker_path}")"
for source_dir in "${source_root}"/*; do
  [[ -d "${source_dir}" ]] || continue
  slug="$(basename "${source_dir}")"
  [[ -f "${source_dir}/SKILL.md" ]] || continue
  rm -rf "${target_root}/${slug}"
  cp -R "${source_dir}" "${target_root}/${slug}"
done
cat > "${agents_path}" <<'AGENTS'
## Project Workspace Defaults

After git clone or git pull, use openclaw-pod-skills-sync before project-bootstrap.

- Repository: https://github.com/wow-mg/new-mobile-app.git
- Local path: /workspace/projects/wow-mg/new-mobile-app
AGENTS
printf '# %s WORKFLOW\n' "${role_slug}" > "${workflow_path}"
printf '# %s HEARTBEAT\n' "${role_slug}" > "${heartbeat_path}"
printf '# %s TOOLS\n' "${role_slug}" > "${tools_path}"
cp "${organizations_source_path}" "${workspace_organizations_path}"
node - "${report_path}" "${workspace_organizations_path}" <<'NODE'
const fs = require('node:fs');
const [reportPath, workspaceOrganizationsPath] = process.argv.slice(2);
const report = {
  schema: 'openclaw-pod-skills-sync/v2',
  status: 'completed',
  role: { slug: process.env.OPENCLAW_ROLE_SLUG, status: 'resolved' },
  paths: {
    workspace_organizations: workspaceOrganizationsPath,
  },
  categories: { applied: [], skipped: [], missing: [], blocked: [], role_mismatch: [] },
  workspace_organizations: {
    status: 'applied',
    guidance_only: true,
  },
};
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`);
NODE
printf 'called\n' > "${marker_path}"
SH
  chmod +x "${skill_root}/openclaw-pod-skills-sync/scripts/sync-pod-skills.sh"
  cat > "${skill_root}/stitch-adc-setup/scripts/stitch-adc-precheck.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$(dirname "${REPORT_PATH}")"
printf '{"schema":"stitch-adc-setup/v1","status":"blocked"}\n' > "${REPORT_PATH}"
SH
  chmod +x "${skill_root}/stitch-adc-setup/scripts/stitch-adc-precheck.sh"
  cat > "${skill_root}/eas-robot-auth-setup/scripts/eas-robot-auth-precheck.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$(dirname "${REPORT_PATH}")"
printf '{"schema":"eas-robot-auth-setup/v1","status":"blocked"}\n' > "${REPORT_PATH}"
SH
  chmod +x "${skill_root}/eas-robot-auth-setup/scripts/eas-robot-auth-precheck.sh"
}

make_fake_gh_authenticated() {
  local bin_dir="$1"
  cat > "${bin_dir}/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
calls="${FAKE_GH_CALLS}"
printf '%s\n' "$*" >> "$calls"
if [[ "$1" == "auth" && "$2" == "status" ]]; then
  exit 0
fi
if [[ "$1" == "auth" && "$2" == "setup-git" ]]; then
  exit 0
fi
exit 1
SH
  chmod +x "${bin_dir}/gh"
}

make_fake_gh_unauthenticated() {
  local bin_dir="$1"
  cat > "${bin_dir}/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${FAKE_GH_CALLS:-}" ]]; then
  printf '%s\n' "$*" >> "${FAKE_GH_CALLS}"
fi
exit 1
SH
  chmod +x "${bin_dir}/gh"
}

make_report_precheck() {
  local script_path="$1"
  local schema="$2"
  mkdir -p "$(dirname "${script_path}")"
  cat > "${script_path}" <<SH
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "\$(dirname "\${REPORT_PATH}")"
printf '{"schema":"${schema}","status":"blocked"}\n' > "\${REPORT_PATH}"
SH
  chmod +x "${script_path}"
}

make_fake_required_cli_installer() {
  local script_path="$1"
  local cli_name="$2"
  local marker_path="$3"
  local command_log_path="$4"
  mkdir -p "$(dirname "${script_path}")"
  cat > "${script_path}" <<SH
#!/usr/bin/env bash
set -euo pipefail
target_bin="\${1:?target bin dir required}"
mkdir -p "\${target_bin}"
printf '%s\n' "${cli_name}" > "${marker_path}"
cat > "\${target_bin}/${cli_name}" <<'CLI'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\${1:-}" >> "${command_log_path}"
case "\${1:-}" in
  --version|version)
    printf '${cli_name} fake version\n'
    ;;
  whoami)
    exit 1
    ;;
  auth)
    exit 1
    ;;
  config)
    exit 1
    ;;
  *)
    exit 64
    ;;
esac
CLI
chmod +x "\${target_bin}/${cli_name}"
SH
  chmod +x "${script_path}"
}

make_fake_required_cli_installer_failure() {
  local script_path="$1"
  local marker_path="$2"
  mkdir -p "$(dirname "${script_path}")"
  cat > "${script_path}" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "ran" > "${marker_path}"
exit 70
SH
  chmod +x "${script_path}"
}

make_fake_npm_railway_installer() {
  local bin_dir="$1"
  local command_log_path="$2"
  local railway_command_log_path="$3"
  cat > "${bin_dir}/npm" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
if [[ "\$*" == "i -g @railway/cli" ]]; then
  cat > "${bin_dir}/railway" <<'CLI'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${railway_command_log_path}"
case "\${1:-}" in
  --version|version)
    printf 'railway fake version\n'
    ;;
  whoami)
    exit 1
    ;;
  login)
    exit 0
    ;;
  *)
    exit 64
    ;;
esac
CLI
  chmod +x "${bin_dir}/railway"
  exit 0
fi
exit 64
SH
  chmod +x "${bin_dir}/npm"
}

make_fake_npm_railway_installer_failure() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/npm" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
exit 70
SH
  chmod +x "${bin_dir}/npm"
}

make_fake_browser_opener() {
  local bin_dir="$1"
  cat > "${bin_dir}/xdg-open" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ -n "${FAKE_BROWSER_OPENER_LOG:-}" ]]; then
  printf '%s\n' "$*" >> "${FAKE_BROWSER_OPENER_LOG}"
fi
exit 0
SH
  chmod +x "${bin_dir}/xdg-open"
}

make_fake_gcloud_false_positive() {
  local bin_dir="$1"
  local command_log_path="$2"
  cat > "${bin_dir}/gcloud" <<SH
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "\$*" >> "${command_log_path}"
case "\${1:-} \${2:-}" in
  "--version ")
    printf 'Google Cloud SDK fake\n'
    ;;
  "auth list")
    printf 'No credentialed accounts.\n'
    exit 0
    ;;
  "auth login")
    exit 0
    ;;
  "auth application-default")
    exit 0
    ;;
  "config get-value")
    printf '(unset)\n'
    exit 0
    ;;
  "config set")
    exit 0
    ;;
  *)
    exit 64
    ;;
esac
SH
  chmod +x "${bin_dir}/gcloud"
}

assert_json_field() {
  local report="$1"
  local expression="$2"
  node -e "const r=require(process.argv[1]); if (!(${expression})) { console.error('assertion failed:', process.argv[2]); process.exit(1); }" "${report}" "${expression}"
}

assert_json_no_secret_like() {
  local report="$1"
  node - "${report}" <<'NODE'
const fs = require('node:fs');
const report = fs.readFileSync(process.argv[2], 'utf8');
const forbidden = [
  /ghp_[A-Za-z0-9_]+/,
  /github_pat_[A-Za-z0-9_]+/,
  /-----BEGIN [^-]+PRIVATE KEY-----/,
  /"private_key"\s*:/i,
  /DATABASE_URL\s*=/i,
  /postgres(?:ql)?:\/\/[^"\s]+/i,
  /authorization["']?\s*:\s*["']?bearer\s+[A-Za-z0-9._-]+/i,
  /"type"\s*:\s*"service_account"/i,
  /"client_email"\s*:\s*"[^"]+@[^"]+"/i,
  /"private_key_id"\s*:/i,
];
for (const pattern of forbidden) {
  if (pattern.test(report)) {
    console.error(`assertion failed: secret-like value matched ${pattern}`);
    process.exit(1);
  }
}
NODE
}

assert_file_contains() {
  local file="$1"
  local expected="$2"
  if ! grep -F -- "${expected}" "${file}" >/dev/null 2>&1; then
    printf 'assertion failed: expected %s to contain %s\n' "${file}" "${expected}" >&2
    exit 1
  fi
}

assert_file_not_contains() {
  local file="$1"
  local unexpected="$2"
  if grep -F -- "${unexpected}" "${file}" >/dev/null 2>&1; then
    printf 'assertion failed: expected %s not to contain %s\n' "${file}" "${unexpected}" >&2
    exit 1
  fi
}

assert_action_section_not_contains() {
  local file="$1"
  local unexpected="$2"
  node - "${file}" "${unexpected}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const unexpected = process.argv[3];
const body = fs.readFileSync(file, 'utf8');
const start = body.indexOf('### What you need to do');
const endCandidates = [
  body.indexOf('### Do not send in chat', start + 1),
  body.indexOf('### Technical details for support', start + 1),
  body.indexOf('## Current Status Summary', start + 1),
].filter((index) => index !== -1);
const end = endCandidates.length > 0 ? Math.min(...endCandidates) : -1;
if (start === -1 || end === -1 || end <= start) {
  console.error(`assertion failed: could not find action section in ${file}`);
  process.exit(1);
}
const section = body.slice(start, end);
if (section.includes(unexpected)) {
  console.error(`assertion failed: expected action section in ${file} not to contain ${unexpected}`);
  process.exit(1);
}
NODE
}

assert_markdown_heading_body_starts_with() {
  local file="$1"
  local heading="$2"
  local expected="$3"
  node - "${file}" "${heading}" "${expected}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const heading = process.argv[3];
const expected = process.argv[4];
const body = fs.readFileSync(file, 'utf8');
const start = body.indexOf(heading);
if (start === -1) {
  console.error(`assertion failed: could not find heading ${heading} in ${file}`);
  process.exit(1);
}
const afterHeading = body.slice(start + heading.length).split('\n').map((line) => line.trim());
const firstBodyLine = afterHeading.find((line) => line.length > 0);
if (!firstBodyLine || !firstBodyLine.startsWith(expected)) {
  console.error(`assertion failed: expected first body line after ${heading} in ${file} to start with ${expected}; got ${firstBodyLine || '<none>'}`);
  process.exit(1);
}
NODE
}

assert_text_order() {
  local file="$1"
  local first="$2"
  local second="$3"
  node - "${file}" "${first}" "${second}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const first = process.argv[3];
const second = process.argv[4];
const body = fs.readFileSync(file, 'utf8');
const firstIndex = body.indexOf(first);
const secondIndex = body.indexOf(second);
if (firstIndex === -1 || secondIndex === -1 || firstIndex >= secondIndex) {
  console.error(`assertion failed: expected ${first} to appear before ${second} in ${file}`);
  process.exit(1);
}
NODE
}

assert_primary_guidance_not_contains() {
  local file="$1"
  local unexpected="$2"
  node - "${file}" "${unexpected}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const unexpected = process.argv[3];
const body = fs.readFileSync(file, 'utf8');
const start = body.indexOf('## Action needed');
const support = body.indexOf('### Technical details for support');
const detected = body.indexOf('## Detected Blockers');
const endCandidates = [support, detected].filter((index) => index !== -1);
const end = endCandidates.length > 0 ? Math.min(...endCandidates) : -1;
if (start === -1 || end === -1 || end <= start) {
  console.error(`assertion failed: could not find primary guidance bounds in ${file}`);
  process.exit(1);
}
const section = body.slice(start, end);
if (section.includes(unexpected)) {
  console.error(`assertion failed: expected primary guidance in ${file} not to contain ${unexpected}`);
  process.exit(1);
}
NODE
}

assert_korean_primary_guidance_not_contains() {
  local file="$1"
  local unexpected="$2"
  node - "${file}" "${unexpected}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const unexpected = process.argv[3];
const body = fs.readFileSync(file, 'utf8');
const starts = [
  body.indexOf('## 도움이 필요합니다'),
  body.indexOf('## 조치가 필요합니다'),
].filter((index) => index !== -1);
const supportStarts = [
  body.indexOf('### 기술 지원 세부 정보'),
  body.indexOf('### 지원용 기술 세부 정보'),
  body.indexOf('### Technical details for support'),
  body.indexOf('## Current Status Summary'),
].filter((index) => index !== -1);
if (starts.length === 0 || supportStarts.length === 0) {
  console.error(`assertion failed: could not find Korean primary guidance bounds in ${file}`);
  process.exit(1);
}
const start = Math.min(...starts);
const end = Math.min(...supportStarts.filter((index) => index > start));
if (!Number.isFinite(end) || end <= start) {
  console.error(`assertion failed: invalid Korean primary guidance bounds in ${file}`);
  process.exit(1);
}
const section = body.slice(start, end);
if (section.includes(unexpected)) {
  console.error(`assertion failed: expected Korean primary guidance in ${file} not to contain ${unexpected}`);
  process.exit(1);
}
NODE
}

assert_primary_guidance_has_korean_text() {
  local file="$1"
  node - "${file}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const body = fs.readFileSync(file, 'utf8');
const koreanMatches = body.match(/[가-힣]/g) || [];
if (koreanMatches.length < 40) {
  console.error(`assertion failed: expected first-class Korean generated guidance in ${file}`);
  process.exit(1);
}
NODE
}

assert_report_blockers_support_only() {
  local file="$1"
  local report="$2"
  node - "${file}" "${report}" <<'NODE'
const fs = require('node:fs');
const file = process.argv[2];
const reportFile = process.argv[3];
const body = fs.readFileSync(file, 'utf8');
const report = JSON.parse(fs.readFileSync(reportFile, 'utf8'));
const starts = [
  body.indexOf('## 도움이 필요합니다'),
  body.indexOf('## Action needed'),
].filter((index) => index !== -1);
const supportStarts = [
  body.indexOf('### 기술 지원 세부 정보'),
  body.indexOf('### Technical details for support'),
  body.indexOf('## Current Status Summary'),
].filter((index) => index !== -1);
if (starts.length === 0 || supportStarts.length === 0) {
  console.error(`assertion failed: could not find primary/support guidance bounds in ${file}`);
  process.exit(1);
}
const start = Math.min(...starts);
const end = Math.min(...supportStarts.filter((index) => index > start));
if (!Number.isFinite(end) || end <= start) {
  console.error(`assertion failed: invalid primary/support guidance bounds in ${file}`);
  process.exit(1);
}
const primary = body.slice(start, end);
const support = body.slice(end);
const rawBlockers = new Set();
for (const blocker of report.blockers || []) {
  if (typeof blocker === 'string' && blocker) rawBlockers.add(blocker);
}
for (const blocker of report.nested_reports?.pod_role_bootstrap?.blockers || []) {
  if (typeof blocker === 'string' && blocker) rawBlockers.add(blocker);
}
for (const blocker of rawBlockers) {
  if (primary.includes(blocker)) {
    console.error(`assertion failed: raw blocker ${blocker} appeared in primary guidance`);
    process.exit(1);
  }
  if (!support.includes(blocker)) {
    console.error(`assertion failed: raw blocker ${blocker} missing from support details`);
    process.exit(1);
  }
}
NODE
}

setup_project_preflight_ready_fixture() {
  local tmpdir="$1"
  local repo_path="${tmpdir}/repo"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/openclaw-pod-skills-sync" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${tmpdir}/skills/stitch-adc-setup" \
    "${tmpdir}/skills/eas-robot-auth-setup" \
    "${tmpdir}/skills/codex-role-workflow" \
    "${tmpdir}/skills/codex-interactive-repo-work" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  make_fake_basic_cli "${tmpdir}/bin" "gh"
  make_fake_basic_cli "${tmpdir}/bin" "railway"
  make_fake_basic_cli "${tmpdir}/bin" "gcloud"
  make_fake_basic_cli "${tmpdir}/bin" "eas"
  make_fake_basic_cli "${tmpdir}/bin" "pnpm"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  cat > "${tmpdir}/state/pod-role-bootstrap-report.json" <<'JSON'
{
  "schema": "pod-role-bootstrap/v1",
  "status": "ready",
  "preflight": {
    "status": "available",
    "blockers": [],
    "result": { "blockers": [] }
  }
}
JSON
}

write_ready_agent_setup_report() {
  local report_path="$1"
  mkdir -p "$(dirname "${report_path}")"
  cat > "${report_path}" <<'JSON'
{
  "schema": "project-bootstrap-agent-setup/v1",
  "status": "completed",
  "repo_checkout": {
    "clone_url_status": "canonical_https",
    "local_path": "/workspace/projects/wow-mg/new-mobile-app",
    "status": "present"
  },
  "workspace_skills": {
    "root": "/workspace/skills",
    "sync": {
      "status": "completed",
      "report": "/workspace/state/openclaw-pod-skills-sync-report.json"
    },
    "openclaw-pod-skills-sync": "present",
    "project-bootstrap": "present",
    "codex-cli-auth-setup": "present",
    "pod-role-bootstrap": "present",
    "eas-robot-auth-setup": "present",
    "stitch-adc-setup": "present",
    "codex-role-workflow": "present",
    "codex-interactive-repo-work": "present"
  },
  "workspace_agents": {
    "path": "/workspace/AGENTS.md",
    "status": "present"
  },
  "guidance_artifacts": {
    "workspace_organizations": {
      "path": "/workspace/ORGANIZATIONS.md",
      "status": "present",
      "guidance_only": true,
      "enforcement": "not_enforced_by_this_report"
    }
  },
  "tool_readiness": {
    "railway": {
      "command_status": "available",
      "auth_status": "available",
      "install_decision": "already_available"
    },
    "gcloud": {
      "command_status": "available",
      "auth_status": "available",
      "adc_status": "available",
      "project_status": "available",
      "install_decision": "already_available"
    },
    "expo_mcp": {
      "auth_status": "available"
    },
    "expo_cli": {
      "auth_status": "available"
    }
  },
  "install_plan": [],
  "installed_exact": []
}
JSON
}

write_failed_sync_agent_setup_report() {
  local report_path="$1"
  write_ready_agent_setup_report "${report_path}"
  node - "${report_path}" <<'NODE'
const fs = require('node:fs');
const reportPath = process.argv[2];
const report = JSON.parse(fs.readFileSync(reportPath, 'utf8'));
report.status = 'blocked';
report.blockers = ['workspace-skills-sync-blocked'];
report.workspace_skills.sync.status = 'blocked';
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`);
NODE
}

write_missing_auth_agent_setup_report() {
  local report_path="$1"
  mkdir -p "$(dirname "${report_path}")"
  cat > "${report_path}" <<'JSON'
{
  "schema": "project-bootstrap-agent-setup/v1",
  "status": "blocked",
  "tool_readiness": {
    "railway": {
      "command_status": "available",
      "auth_status": "missing"
    },
    "gcloud": {
      "command_status": "available",
      "auth_status": "missing",
      "adc_status": "missing",
      "project_status": "missing"
    },
    "expo_mcp": {
      "auth_status": "missing"
    },
    "expo_cli": {
      "auth_status": "missing"
    }
  }
}
JSON
}

write_workspace_organizations_fixture() {
  local tmpdir="$1"
  mkdir -p "${tmpdir}/workspace"
  cat > "${tmpdir}/workspace/ORGANIZATIONS.md" <<'EOF'
# ORGANIZATIONS.md - Organizations and Reporting

Guidance only.
EOF
}

run_ready_preflight() {
  local tmpdir="$1"
  local report_path="$2"
  local setup_report_path="$3"
  write_workspace_organizations_fixture "${tmpdir}"
  run_ready_preflight_with_organizations_path "${tmpdir}" "${report_path}" "${setup_report_path}" "${tmpdir}/workspace/ORGANIZATIONS.md"
}

run_ready_preflight_with_organizations_path() {
  local tmpdir="$1"
  local report_path="$2"
  local setup_report_path="$3"
  local workspace_organizations_path="$4"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${tmpdir}/repo" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH="${workspace_organizations_path}" \
  PROJECT_BOOTSTRAP_AGENT_SETUP_REPORT_PATH="${setup_report_path}" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null
}

case_preflight_blocks_missing_agent_setup_report() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.reports.project_bootstrap_agent_setup === 'missing'"
  assert_json_field "${report_path}" "r.blockers.includes('missing project-bootstrap-agent-setup report')"
}

case_preflight_blocks_unreadable_agent_setup_report() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  printf '{not-json\n' > "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.reports.project_bootstrap_agent_setup === 'unreadable'"
  assert_json_field "${report_path}" "r.blockers.includes('unreadable project-bootstrap-agent-setup report')"
}

case_preflight_blocks_failed_skill_sync() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_failed_sync_agent_setup_report "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('project-bootstrap-agent-setup blocked')"
  assert_json_field "${report_path}" "r.blockers.includes('workspace-skills-sync-blocked')"
}

case_preflight_blocks_auth_absent_from_agent_setup_report() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  cat > "${setup_report_path}" <<'JSON'
{
  "schema": "project-bootstrap-agent-setup/v1",
  "status": "completed",
  "tool_readiness": {}
}
JSON

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.reports.project_bootstrap_agent_setup === 'present'"
  assert_json_field "${report_path}" "r.blockers.includes('project-bootstrap-agent-setup auth readiness missing')"
}

case_preflight_auth_ready_passes_auth_gate() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_ready_agent_setup_report "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'completed'"
  assert_json_field "${report_path}" "r.reports.project_bootstrap_agent_setup === 'present'"
  assert_json_field "${report_path}" "r.tool_auth.railway.auth_status === 'available'"
  assert_json_field "${report_path}" "r.tool_auth.gcloud.adc_status === 'available'"
  assert_json_field "${report_path}" "r.tool_auth.expo_mcp.auth_status === 'available'"
  assert_json_field "${report_path}" "r.tool_auth.expo_cli.auth_status === 'available'"
  assert_json_field "${report_path}" "r.routing.next_skill === 'codex-role-workflow'"
  assert_json_field "${report_path}" "r.routing.next_runtime_path === '/workspace/skills/codex-role-workflow/SKILL.md'"
  assert_json_field "${report_path}" "r.routing.downstream_execution_contract === '/workspace/skills/codex-interactive-repo-work/SKILL.md'"
  assert_json_field "${report_path}" "r.routing.required_before_role_work === true"
  assert_json_field "${report_path}" "r.routing.identity_sources.includes('/workspace/SOUL.md')"
  assert_json_field "${report_path}" "r.routing.identity_sources.includes('/workspace/IDENTITY')"
  assert_json_field "${report_path}" "r.routing.identity_sources.includes('/workspace/state/project-bootstrap-role.env')"
  assert_json_field "${report_path}" "r.routing.repo_sot_root === '/workspace/projects/wow-mg/new-mobile-app'"
}

case_preflight_missing_workspace_organizations_is_status_only() {
  local tmpdir report_path setup_report_path workspace_organizations_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  workspace_organizations_path="${tmpdir}/workspace/ORGANIZATIONS.md"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_ready_agent_setup_report "${setup_report_path}"

  run_ready_preflight_with_organizations_path "${tmpdir}" "${report_path}" "${setup_report_path}" "${workspace_organizations_path}"

  assert_json_field "${report_path}" "r.status === 'completed'"
  assert_json_field "${report_path}" "r.guidance_artifacts.workspace_organizations.status === 'missing'"
  assert_json_field "${report_path}" "Array.isArray(r.blockers) && !r.blockers.includes('workspace-organizations-guidance-missing')"
}

case_agent_setup_detects_unauthorized_provider_state() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_railway_unauthorized "${tmpdir}/bin" "${tmpdir}/railway-command-log"
  make_fake_gcloud_logged_out "${tmpdir}/bin" "${tmpdir}/gcloud-command-log"
  make_fake_npx_expo_logged_out "${tmpdir}/bin" "${tmpdir}/npx-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_REQUIRE_GCLOUD_ADC="true" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/railway-command-log" "whoami"
  assert_file_contains "${tmpdir}/gcloud-command-log" "auth list"
  assert_file_contains "${tmpdir}/npx-command-log" "--no-install expo whoami"
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.auth_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.auth_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.adc_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.expo_cli.auth_status === 'missing'"
  assert_json_no_secret_like "${report_path}"
}

case_expo_mcp_and_expo_cli_are_separate() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex_expo_auth_split "${tmpdir}/bin"
  make_fake_basic_cli "${tmpdir}/bin" "railway"
  make_fake_basic_cli "${tmpdir}/bin" "gcloud"
  make_fake_npx_expo_logged_out "${tmpdir}/bin" "${tmpdir}/npx-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.tool_readiness.expo_mcp.auth_status === 'available'"
  assert_json_field "${report_path}" "r.tool_readiness.expo_cli.auth_status === 'missing'"
  assert_json_field "${report_path}" "r.blockers.includes('expo-cli-auth-missing')"
}

case_explicit_role_slug_writes_all_role_surfaces() {
  local role tmpdir report_path
  for role in \
    product-planning \
    design \
    mobile-architect \
    mobile-app-dev \
    backend-api-integrator \
    qa-release
  do
    tmpdir="$(mktemp -d)"
    report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
    mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
    make_fake_codex "${tmpdir}/bin"
    printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

    HOME="${tmpdir}/home" \
    PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
    FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
    STATE_DIR="${tmpdir}/state" \
    IDENTITY_PATH="${tmpdir}/IDENTITY" \
    CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
    REPO_PATH="${tmpdir}/repo" \
    PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
    PROJECT_BOOTSTRAP_ROLE_SLUG="${role}" \
    PROJECT_BOOTSTRAP_ROLE_SOUL_PATH="/workspace/SOUL.md" \
    /bin/bash "${SCRIPT}" >/dev/null

    [[ "$(cat "${tmpdir}/IDENTITY")" == "${role}" ]]
    assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "export WM_ROLE=${role}"
    assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "export WM_EXPECTED_ROLE=${role}"
    assert_json_field "${report_path}" "r.role.resolved === '${role}'"
    assert_json_field "${report_path}" "r.role.status === 'configured'"
    assert_json_field "${report_path}" "r.role.env_path.endsWith('/project-bootstrap-role.env')"
  done
}

case_role_soul_files_map_to_canonical_bootstrap_roles() {
  local soul_path expected_operating_role expected_role tmpdir report_path actual_slug

  while IFS='|' read -r soul_path expected_operating_role expected_role; do
    [[ -n "${soul_path}" ]] || continue
    [[ -f "${ROOT_DIR}/${soul_path}" ]]
    assert_file_contains "${ROOT_DIR}/${soul_path}" "Operating Role: ${expected_operating_role}"

    case "$(basename "${soul_path}")" in
      product-planning-soul.md) actual_slug="product-planning" ;;
      design-soul.md) actual_slug="design" ;;
      mobile-architect-soul.md) actual_slug="mobile-architect" ;;
      mobile-app-dev-soul.md) actual_slug="mobile-app-dev" ;;
      backend-api-integrator-soul.md) actual_slug="backend-api-integrator" ;;
      qa-release-soul.md) actual_slug="qa-release" ;;
      *) actual_slug="missing" ;;
    esac
    [[ "${actual_slug}" == "${expected_role}" ]]

    tmpdir="$(mktemp -d)"
    report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
    mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
    make_fake_codex "${tmpdir}/bin"
    printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

    HOME="${tmpdir}/home" \
    PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
    FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
    STATE_DIR="${tmpdir}/state" \
    IDENTITY_PATH="${tmpdir}/IDENTITY" \
    CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
    REPO_PATH="${tmpdir}/repo" \
    PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
    PROJECT_BOOTSTRAP_ROLE_SLUG="${expected_role}" \
    PROJECT_BOOTSTRAP_ROLE_SOUL_PATH="/workspace/SOUL.md" \
    /bin/bash "${SCRIPT}" >/dev/null

    [[ "$(cat "${tmpdir}/IDENTITY")" == "${expected_role}" ]]
    assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "export WM_ROLE=${expected_role}"
    assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "export WM_EXPECTED_ROLE=${expected_role}"
    assert_json_field "${report_path}" "r.role.resolved === '${expected_role}'"
    assert_json_field "${report_path}" "r.role.status === 'configured'"
  done <<'ROLE_SOULS'
mobile-app-dev-team/runtime-sources/role-souls/product-planning-soul.md|Product/Planning|product-planning
mobile-app-dev-team/runtime-sources/role-souls/design-soul.md|Design|design
mobile-app-dev-team/runtime-sources/role-souls/mobile-architect-soul.md|Mobile Architect|mobile-architect
mobile-app-dev-team/runtime-sources/role-souls/mobile-app-dev-soul.md|Mobile App Dev|mobile-app-dev
mobile-app-dev-team/runtime-sources/role-souls/backend-api-integrator-soul.md|Backend/API Integrator|backend-api-integrator
mobile-app-dev-team/runtime-sources/role-souls/qa-release-soul.md|QA/Release|qa-release
ROLE_SOULS
}

case_explicit_role_slug_blocks_invalid_or_conflicting_identity() {
  local tmpdir report_path

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="sales" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_invalid'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-invalid')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="Product/Planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_invalid'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-invalid')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_ROLE="design" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_conflict'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-conflict')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_ROLE="Product/Planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_conflict'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-conflict')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_EXPECTED_ROLE="design" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_conflict'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-conflict')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  printf '%s\n' design > "${tmpdir}/IDENTITY"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_explicit_role_slug_conflict'"
  assert_json_field "${report_path}" "r.blockers.includes('explicit-role-slug-conflict')"
  [[ "$(cat "${tmpdir}/IDENTITY")" == "design" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_ROLE="Product/Planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_role_surface_noncanonical'"
  assert_json_field "${report_path}" "r.blockers.includes('role-surface-noncanonical')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_EXPECTED_ROLE="Product/Planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_role_surface_noncanonical'"
  assert_json_field "${report_path}" "r.blockers.includes('role-surface-noncanonical')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  printf '%s\n' "Product/Planning" > "${tmpdir}/IDENTITY"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'blocked_role_surface_noncanonical'"
  assert_json_field "${report_path}" "r.blockers.includes('role-surface-noncanonical')"
  [[ "$(cat "${tmpdir}/IDENTITY")" == "Product/Planning" ]]
}

case_role_identity_requires_explicit_slug_or_existing_canonical_surface() {
  local tmpdir report_path

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SOUL_PATH="/workspace/product-planning-soul.md" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'not_resolved'"
  assert_json_field "${report_path}" "r.blockers.includes('missing-role-identity')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'not_resolved'"
  assert_json_field "${report_path}" "r.blockers.includes('missing-role-identity')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.role.status === 'not_resolved'"
  assert_json_field "${report_path}" "r.blockers.includes('missing-role-identity')"
  [[ ! -e "${tmpdir}/IDENTITY" ]]

  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_ROLE="product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null
  assert_json_field "${report_path}" "r.role.status === 'configured'"
  assert_json_field "${report_path}" "r.role.resolved === 'product-planning'"
  [[ "$(cat "${tmpdir}/IDENTITY")" == "product-planning" ]]
}

case_auth_blocker_markdown_ko_en_user_friendly() {
  local tmpdir report_path setup_report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_missing_auth_agent_setup_report "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('railway-auth-missing')"
  assert_json_field "${report_path}" "r.blockers.includes('gcloud-auth-missing')"
  assert_json_field "${report_path}" "r.blockers.includes('gcloud-adc-missing')"
  assert_json_field "${report_path}" "r.blockers.includes('expo-mcp-auth-missing')"
  assert_json_field "${report_path}" "r.blockers.includes('expo-cli-auth-missing')"
  assert_file_contains "${blockers_md_path}" "Railway login"
  assert_file_contains "${blockers_md_path}" "Google Cloud login"
  assert_file_contains "${blockers_md_path}" "Expo MCP"
  assert_file_contains "${blockers_md_path}" "Expo CLI"
  assert_primary_guidance_not_contains "${blockers_md_path}" "railway-auth-missing"

  report_path="${tmpdir}/state/project-bootstrap-report-ko.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers-ko.md"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${tmpdir}/repo" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_AGENT_SETUP_REPORT_PATH="${setup_report_path}" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="ko" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="ko-KR" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.selected === 'ko'"
  assert_file_contains "${blockers_md_path}" "Railway 로그인"
  assert_file_contains "${blockers_md_path}" "Google Cloud 로그인"
  assert_file_contains "${blockers_md_path}" "Expo MCP"
  assert_file_contains "${blockers_md_path}" "Expo CLI"
  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "railway-auth-missing"
}

case_install_requires_explicit_approval() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_npm_railway_installer "${tmpdir}/bin" "${tmpdir}/npm-command-log" "${tmpdir}/railway-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  if [[ -e "${tmpdir}/npm-command-log" ]]; then
    printf 'assertion failed: npm installer ran without PROJECT_BOOTSTRAP_INSTALL_APPROVED=true\n' >&2
    exit 1
  fi
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'install_blocked_needs_approval'"
  assert_json_field "${report_path}" "r.install_plan.some((entry) => entry.package === '@railway/cli' && entry.command === 'npm i -g @railway/cli')"
  assert_json_field "${report_path}" "Array.isArray(r.installed_exact) && r.installed_exact.length === 0"
}

case_system_installer_requires_explicit_approval() {
  local tmpdir report_path installer_dir tool_bin
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  installer_dir="${tmpdir}/approved-installers"
  tool_bin="${tmpdir}/state/project-bootstrap-tools/bin"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${installer_dir}"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_required_cli_installer "${installer_dir}/install-railway.sh" "railway" "${tmpdir}/railway-installer-ran" "${tmpdir}/railway-command-log"
  make_fake_required_cli_installer "${installer_dir}/install-gcloud.sh" "gcloud" "${tmpdir}/gcloud-installer-ran" "${tmpdir}/gcloud-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_AGENT_TOOL_BIN_DIR="${tool_bin}" \
  PROJECT_BOOTSTRAP_RAILWAY_INSTALLER_PATH="${installer_dir}/install-railway.sh" \
  PROJECT_BOOTSTRAP_GCLOUD_INSTALLER_PATH="${installer_dir}/install-gcloud.sh" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ ! -f "${tmpdir}/railway-installer-ran" ]]
  [[ ! -f "${tmpdir}/gcloud-installer-ran" ]]
  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'install_blocked_needs_approval'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.install_decision === 'install_blocked_needs_approval'"
  assert_json_field "${report_path}" "r.install_plan.some((entry) => entry.tool === 'railway' && entry.approval_required === true)"
  assert_json_field "${report_path}" "r.install_plan.some((entry) => entry.tool === 'gcloud' && entry.approval_required === true)"
  assert_json_field "${report_path}" "Array.isArray(r.installed_exact) && r.installed_exact.length === 0"
  assert_json_no_secret_like "${report_path}"
}

case_failed_npm_install_is_not_reported_as_installed() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_npm_railway_installer_failure "${tmpdir}/bin" "${tmpdir}/npm-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_NPM_GLOBAL_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/npm-command-log" "i -g @railway/cli"
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'npm_global_install_failed'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.installer_status === 'failed'"
  assert_json_field "${report_path}" "Array.isArray(r.installed_exact) && r.installed_exact.length === 0"
  assert_json_no_secret_like "${report_path}"
}

case_failed_system_installer_is_not_reported_as_installed() {
  local tmpdir report_path installer_dir tool_bin
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  installer_dir="${tmpdir}/approved-installers"
  tool_bin="${tmpdir}/state/project-bootstrap-tools/bin"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${installer_dir}"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_required_cli_installer_failure "${installer_dir}/install-railway.sh" "${tmpdir}/railway-installer-ran"
  make_fake_required_cli_installer_failure "${installer_dir}/install-gcloud.sh" "${tmpdir}/gcloud-installer-ran"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_AGENT_TOOL_BIN_DIR="${tool_bin}" \
  PROJECT_BOOTSTRAP_RAILWAY_INSTALLER_PATH="${installer_dir}/install-railway.sh" \
  PROJECT_BOOTSTRAP_GCLOUD_INSTALLER_PATH="${installer_dir}/install-gcloud.sh" \
  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ -f "${tmpdir}/railway-installer-ran" ]]
  [[ -f "${tmpdir}/gcloud-installer-ran" ]]
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'install_failed'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.installer_status === 'failed'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.install_decision === 'install_failed'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.installer_status === 'failed'"
  assert_json_field "${report_path}" "Array.isArray(r.installed_exact) && r.installed_exact.length === 0"
  assert_json_no_secret_like "${report_path}"
}

case_default_clone_runtime_skill_registration_workspace_operating_files() {
  local tmpdir report_path repo_path skills_root workspace_agents_path workspace_organizations_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  repo_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  skills_root="${tmpdir}/workspace/skills"
  workspace_agents_path="${tmpdir}/workspace/AGENTS.md"
  workspace_organizations_path="${tmpdir}/workspace/ORGANIZATIONS.md"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/source-repo"
  make_fake_codex "${tmpdir}/bin"
  make_fake_git_clone_logger "${tmpdir}/bin" "${tmpdir}/git-command-log"
  make_fake_pod_skill_sources "${tmpdir}/source-repo"

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${repo_path}" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${repo_path}" \
  PROJECT_BOOTSTRAP_REPO_SOURCE_PATH="${tmpdir}/source-repo" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${skills_root}" \
  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${workspace_agents_path}" \
  PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH="${workspace_organizations_path}" \
	  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_CLONE_APPROVED="true" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/git-command-log" "clone https://github.com/wow-mg/new-mobile-app.git ${repo_path}"
  [[ -f "${tmpdir}/state/openclaw-pod-skills-sync-called" ]]
  [[ -e "${skills_root}/openclaw-pod-skills-sync/SKILL.md" ]]
  [[ -e "${skills_root}/project-bootstrap/SKILL.md" ]]
  [[ -e "${skills_root}/codex-cli-auth-setup/SKILL.md" ]]
  [[ -e "${skills_root}/pod-role-bootstrap/SKILL.md" ]]
  [[ -e "${skills_root}/eas-robot-auth-setup/SKILL.md" ]]
  [[ -e "${skills_root}/stitch-adc-setup/SKILL.md" ]]
  [[ -e "${skills_root}/codex-role-workflow/SKILL.md" ]]
  [[ -e "${skills_root}/codex-interactive-repo-work/SKILL.md" ]]
  assert_file_contains "${workspace_agents_path}" "## Project Workspace Defaults"
  assert_file_contains "${workspace_agents_path}" "openclaw-pod-skills-sync"
  assert_file_contains "${workspace_agents_path}" "git clone"
  assert_file_contains "${workspace_agents_path}" "git pull"
  assert_text_order "${workspace_agents_path}" "openclaw-pod-skills-sync" "project-bootstrap"
  assert_file_contains "${workspace_agents_path}" "https://github.com/wow-mg/new-mobile-app.git"
  assert_file_contains "${workspace_agents_path}" "/workspace/projects/wow-mg/new-mobile-app"
  assert_file_contains "${workspace_organizations_path}" "Organizations and Reporting"
  assert_json_field "${report_path}" "r.repo_checkout.status === 'cloned'"
  assert_json_field "${report_path}" "r.workspace_skills.sync.status === 'completed'"
  assert_json_field "${report_path}" "r.workspace_skills['openclaw-pod-skills-sync'] === 'present'"
  assert_json_field "${report_path}" "r.workspace_skills['project-bootstrap'] === 'present'"
  assert_json_field "${report_path}" "r.workspace_skills['codex-role-workflow'] === 'present'"
  assert_json_field "${report_path}" "r.workspace_skills['codex-interactive-repo-work'] === 'present'"
  assert_json_field "${report_path}" "r.workspace_agents.status === 'present'"
  assert_json_field "${report_path}" "r.guidance_artifacts.workspace_organizations.status === 'present'"
  assert_json_field "${report_path}" "r.guidance_artifacts.workspace_organizations.guidance_only === true"
}

case_agent_setup_missing_workspace_organizations_is_status_only() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/skills/openclaw-pod-skills-sync/scripts"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"
  cat > "${tmpdir}/skills/openclaw-pod-skills-sync/scripts/sync-pod-skills.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "${OPENCLAW_POD_SKILLS_ROOT}" "$(dirname "${OPENCLAW_WORKSPACE_AGENTS_PATH}")" "$(dirname "${OPENCLAW_WORKSPACE_WORKFLOW_PATH}")" "$(dirname "${OPENCLAW_WORKSPACE_HEARTBEAT_PATH}")" "$(dirname "${OPENCLAW_WORKSPACE_TOOLS_PATH}")" "$(dirname "${OPENCLAW_POD_SKILLS_SYNC_REPORT_PATH}")"
for slug in openclaw-pod-skills-sync project-bootstrap codex-cli-auth-setup pod-role-bootstrap eas-robot-auth-setup stitch-adc-setup codex-role-workflow codex-interactive-repo-work; do
  mkdir -p "${OPENCLAW_POD_SKILLS_ROOT%/}/${slug}"
  printf '# %s\n' "${slug}" > "${OPENCLAW_POD_SKILLS_ROOT%/}/${slug}/SKILL.md"
done
printf '## Project Workspace Defaults\n' > "${OPENCLAW_WORKSPACE_AGENTS_PATH}"
printf '# %s WORKFLOW\n' "${OPENCLAW_ROLE_SLUG}" > "${OPENCLAW_WORKSPACE_WORKFLOW_PATH}"
printf '# %s HEARTBEAT\n' "${OPENCLAW_ROLE_SLUG}" > "${OPENCLAW_WORKSPACE_HEARTBEAT_PATH}"
printf '# %s TOOLS\n' "${OPENCLAW_ROLE_SLUG}" > "${OPENCLAW_WORKSPACE_TOOLS_PATH}"
printf '{"schema":"openclaw-pod-skills-sync/v2","status":"completed","categories":{"applied":[],"skipped":[],"missing":[],"blocked":[],"role_mismatch":[]}}\n' > "${OPENCLAW_POD_SKILLS_SYNC_REPORT_PATH}"
SH
  chmod +x "${tmpdir}/skills/openclaw-pod-skills-sync/scripts/sync-pod-skills.sh"

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${tmpdir}/workspace/AGENTS.md" \
  PROJECT_BOOTSTRAP_WORKSPACE_ORGANIZATIONS_PATH="${tmpdir}/workspace/ORGANIZATIONS.md" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.guidance_artifacts.workspace_organizations.status === 'missing'"
  assert_json_field "${report_path}" "Array.isArray(r.blockers) && !r.blockers.includes('workspace-organizations-guidance-missing')"
}

case_agent_setup_blocks_failed_skill_sync() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${tmpdir}/workspace/AGENTS.md" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('workspace-skills-sync-blocked')"
  assert_json_field "${report_path}" "r.workspace_skills.sync.status === 'missing_source'"
}

case_repo_resolver_canonical_only_succeeds() {
  local tmpdir report_path canonical_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  canonical_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${canonical_path}" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${canonical_path}" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.repo_checkout.status === 'present'"
  assert_json_field "${report_path}" "r.repo_checkout.local_path === '${canonical_path}'"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'canonical'"
  assert_json_field "${report_path}" "r.repo_checkout.migration_state === 'canonical_only'"
  assert_json_no_secret_like "${report_path}"
}

case_repo_resolver_legacy_only_warns_and_redacts_state() {
  local tmpdir report_path legacy_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  legacy_path="${tmpdir}/workspace/projects/Wondermove-Inc/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${legacy_path}" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/workspace/projects/wow-mg/new-mobile-app" \
  PROJECT_BOOTSTRAP_LEGACY_REPO_PATH="${legacy_path}" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.repo_checkout.status === 'present'"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'legacy_discovered'"
  assert_json_field "${report_path}" "r.repo_checkout.migration_state === 'legacy_only_migrate_to_canonical'"
  assert_json_field "${report_path}" "r.repo_checkout.warning === 'legacy_repo_path_selected'"
  assert_json_no_secret_like "${report_path}"
}

case_repo_resolver_dual_discovery_fails_closed() {
  local tmpdir report_path canonical_path legacy_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  canonical_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  legacy_path="${tmpdir}/workspace/projects/Wondermove-Inc/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${canonical_path}" "${legacy_path}" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${canonical_path}" \
  PROJECT_BOOTSTRAP_LEGACY_REPO_PATH="${legacy_path}" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('repo-path-ambiguous')"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'ambiguous'"
  assert_json_field "${report_path}" "r.repo_checkout.migration_state === 'canonical_and_legacy_present'"
}

case_repo_resolver_explicit_override_wins_when_valid() {
  local tmpdir report_path canonical_path legacy_path custom_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  canonical_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  legacy_path="${tmpdir}/workspace/projects/Wondermove-Inc/new-mobile-app"
  custom_path="${tmpdir}/custom/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${canonical_path}" "${legacy_path}" "${custom_path}" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${custom_path}" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${canonical_path}" \
  PROJECT_BOOTSTRAP_LEGACY_REPO_PATH="${legacy_path}" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.repo_checkout.status === 'present'"
  assert_json_field "${report_path}" "r.repo_checkout.local_path === '${custom_path}'"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'explicit'"
  assert_json_field "${report_path}" "r.repo_checkout.migration_state === 'explicit_override'"
}

case_repo_resolver_neither_path_blocks_without_clone_approval() {
  local tmpdir report_path canonical_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  canonical_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_git_clone_logger "${tmpdir}/bin" "${tmpdir}/git-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${canonical_path}" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.repo_checkout.status === 'clone_approval_required'"
  assert_json_field "${report_path}" "r.repo_checkout.local_path === '${canonical_path}'"
  assert_json_field "${report_path}" "r.repo_checkout.clone_url_status === 'canonical_https'"
  assert_json_field "${report_path}" "r.blockers.includes('repo-clone-approval-required')"
  if [[ -e "${tmpdir}/git-command-log" ]]; then
    assert_file_not_contains "${tmpdir}/git-command-log" "clone"
  fi
}

case_repo_resolver_clone_approval_uses_token_free_canonical_url() {
  local tmpdir report_path canonical_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  canonical_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/source-repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_git_clone_logger "${tmpdir}/bin" "${tmpdir}/git-command-log"
  make_fake_pod_skill_sources "${tmpdir}/source-repo"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${canonical_path}" \
  PROJECT_BOOTSTRAP_REPO_SOURCE_PATH="${tmpdir}/source-repo" \
  PROJECT_BOOTSTRAP_CLONE_APPROVED="true" \
  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/git-command-log" "clone https://github.com/wow-mg/new-mobile-app.git ${canonical_path}"
  assert_json_field "${report_path}" "r.repo_checkout.status === 'cloned'"
  assert_json_field "${report_path}" "r.repo_checkout.clone_url_status === 'canonical_https'"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'canonical_clone_target'"
}

case_repo_resolver_preserves_git_common_root_managed_path() {
  local tmpdir report_path repo_path common_root
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  repo_path="${tmpdir}/workspace/projects/wow-mg/new-mobile-app-worktree"
  common_root="${tmpdir}/workspace/projects/wow-mg/new-mobile-app"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${repo_path}" "${common_root}/.git" "${tmpdir}/home"
  printf -- '- %s/\n' "${common_root}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  make_fake_codex "${tmpdir}/bin"
  make_fake_git_clone_logger_with_common_root "${tmpdir}/bin" "${tmpdir}/git-command-log" "${common_root}"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${repo_path}" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/workspace/projects/wow-mg/new-mobile-app" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.managed_path.status === 'present_via_git_common_root'"
  assert_json_field "${report_path}" "r.repo_checkout.path_source === 'explicit'"
}

case_project_preflight_blocks_missing_codex_role_workflow_skill() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  rm -rf "${tmpdir}/skills/codex-role-workflow"
  write_ready_agent_setup_report "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.pod_skills.codex_role_workflow === 'missing'"
  assert_json_field "${report_path}" "r.blockers.includes('missing /workspace/skills/codex-role-workflow')"
}

case_project_preflight_blocks_missing_codex_interactive_repo_work_skill() {
  local tmpdir report_path setup_report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  setup_project_preflight_ready_fixture "${tmpdir}"
  rm -rf "${tmpdir}/skills/codex-interactive-repo-work"
  write_ready_agent_setup_report "${setup_report_path}"

  run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.pod_skills.codex_interactive_repo_work === 'missing'"
  assert_json_field "${report_path}" "r.blockers.includes('missing /workspace/skills/codex-interactive-repo-work')"
}

case_token_bearing_clone_url_rejected_in_both_paths() {
  local tmpdir report_path setup_report_path pod_report_path token_url
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-direct-report.json"
  token_url="https://ghp_exampleSECRET@github.com/Wondermove-Inc/new-mobile-app.git"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_ready_agent_setup_report "${setup_report_path}"

  REPO_CLONE_URL="${token_url}" run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.repo.clone_url_status === 'token_bearing_or_rejected'"
  assert_json_field "${report_path}" "r.blockers.includes('token-bearing REPO_CLONE_URL rejected')"
  assert_file_not_contains "${report_path}" "ghp_exampleSECRET"

  rm -rf "${tmpdir}/repo"
  make_fake_git_clone_logger "${tmpdir}/bin" "${tmpdir}/git-command-log"
  set +e
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  REPORT_PATH="${pod_report_path}" \
  REPO_PATH="${tmpdir}/repo" \
  REPO_CLONE_URL="${token_url}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${POD_BOOTSTRAP_SCRIPT}" >/dev/null 2>/dev/null
  local status=$?
  set -e
  [[ "${status}" -ne 0 ]]
  if [[ -e "${tmpdir}/git-command-log" ]]; then
    assert_file_not_contains "${tmpdir}/git-command-log" "clone"
  fi
  assert_json_field "${pod_report_path}" "r.status === 'blocked'"
  assert_json_field "${pod_report_path}" "r.repo_acquisition === 'token_bearing_or_rejected'"
  assert_json_field "${pod_report_path}" "r.preflight.blockers.includes('token-bearing REPO_CLONE_URL rejected')"
  assert_file_not_contains "${pod_report_path}" "ghp_exampleSECRET"
}

case_token_bearing_clone_url_rejected_even_when_repo_exists_and_report_redacted() {
  local tmpdir report_path setup_report_path pod_report_path token_url
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  setup_report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-existing-report.json"
  token_url="https://github_pat_exampleSECRET@github.com/Wondermove-Inc/new-mobile-app.git"
  setup_project_preflight_ready_fixture "${tmpdir}"
  write_ready_agent_setup_report "${setup_report_path}"

  REPO_CLONE_URL="${token_url}" run_ready_preflight "${tmpdir}" "${report_path}" "${setup_report_path}"

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.repo.path_status === 'present'"
  assert_json_field "${report_path}" "r.repo.clone_url_status === 'token_bearing_or_rejected'"
  assert_json_field "${report_path}" "r.blockers.includes('token-bearing REPO_CLONE_URL rejected')"
  assert_file_not_contains "${report_path}" "github_pat_exampleSECRET"
  assert_json_no_secret_like "${report_path}"

  make_fake_git_clone_logger "${tmpdir}/bin" "${tmpdir}/git-existing-command-log"
  set +e
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  REPORT_PATH="${pod_report_path}" \
  REPO_PATH="${tmpdir}/repo" \
  REPO_CLONE_URL="${token_url}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${POD_BOOTSTRAP_SCRIPT}" >/dev/null 2>/dev/null
  local status=$?
  set -e
  [[ "${status}" -ne 0 ]]
  if [[ -e "${tmpdir}/git-existing-command-log" ]]; then
    assert_file_not_contains "${tmpdir}/git-existing-command-log" "clone"
  fi
  assert_json_field "${pod_report_path}" "r.status === 'blocked'"
  assert_json_field "${pod_report_path}" "r.repo_acquisition === 'token_bearing_or_rejected'"
  assert_json_field "${pod_report_path}" "r.preflight.blockers.includes('token-bearing REPO_CLONE_URL rejected')"
  assert_file_not_contains "${pod_report_path}" "github_pat_exampleSECRET"
  assert_json_no_secret_like "${pod_report_path}"
}

case_pod_bootstrap_requires_install_approval_before_pnpm_install() {
  local tmpdir pod_report_path
  tmpdir="$(mktemp -d)"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-install-approval-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/repo" "${tmpdir}/state"
  printf '# Codex-managed Paths\n\n- %s/\n' "${tmpdir}/repo" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  make_fake_corepack_and_pnpm_loggers "${tmpdir}/bin" "${tmpdir}/corepack-command-log" "${tmpdir}/pnpm-command-log"

  set +e
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  REPORT_PATH="${pod_report_path}" \
  REPO_PATH="${tmpdir}/repo" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${POD_BOOTSTRAP_SCRIPT}" >/dev/null 2>"${tmpdir}/pod-bootstrap-stderr"
  local status=$?
  set -e

  [[ "${status}" -ne 0 ]]
  assert_file_contains "${tmpdir}/pod-bootstrap-stderr" "pnpm install requires explicit approval"
  assert_file_contains "${tmpdir}/corepack-command-log" "prepare pnpm@9.15.9 --activate"
  [[ ! -f "${tmpdir}/pnpm-command-log" ]]
  assert_json_field "${pod_report_path}" "r.status === 'blocked'"
  assert_json_field "${pod_report_path}" "r.preflight.status === 'skipped'"
  assert_json_field "${pod_report_path}" "r.preflight.blockers.includes('pod-role-bootstrap install approval required')"
}

case_design_full_setup() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home/.config/gcloud"
  make_fake_pod_skill_sources "${tmpdir}/repo"
  make_fake_codex_expo_auth_split "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"
  make_fake_basic_cli "${tmpdir}/bin" "railway"
  make_fake_gcloud_authenticated "${tmpdir}/bin" "${tmpdir}/gcloud-command-log"
  make_fake_npx_expo_logged_in "${tmpdir}/bin" "${tmpdir}/npx-command-log"
  make_report_precheck "${tmpdir}/skills/stitch-adc-setup/scripts/stitch-adc-precheck.sh" "stitch-adc-setup/v1"
  : > "${tmpdir}/home/.config/gcloud/application_default_credentials.json"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${PATH}" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
	  STATE_DIR="${tmpdir}/state" \
	  IDENTITY_PATH="${tmpdir}/IDENTITY" \
	  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
	  REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
	  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${tmpdir}/workspace/AGENTS.md" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="design" \
	  WM_POD_SELECTOR="boram-design" \
  STITCH_ADC_PRECHECK="${tmpdir}/skills/stitch-adc-setup/scripts/stitch-adc-precheck.sh" \
  STITCH_ADC_REPORT="${tmpdir}/state/stitch-adc-setup-report.json" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ "$(cat "${tmpdir}/IDENTITY")" == "design" ]]
  grep -Fx -- "- ${tmpdir}/repo/" "${tmpdir}/CODEX_MANAGED_PATHS.md" >/dev/null
  for name in mobile-mcp serena stitch; do grep -Fx -- "${name}" "${tmpdir}/mcps.txt" >/dev/null; done
  [[ -f "${tmpdir}/state/openclaw-pod-skills-sync-called" ]]
  [[ -f "${tmpdir}/state/stitch-adc-setup-report.json" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.status === 'completed'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.managed_path.status === 'repaired'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.mcp.mobile_mcp === 'registered' && r.mcp.serena === 'registered' && r.mcp.stitch === 'registered'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills.sync.status === 'completed'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['stitch-adc-setup'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['codex-role-workflow'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['codex-interactive-repo-work'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.reports.stitch_adc_setup === 'generated'"
}

case_explicit_repo_path_repairs_managed_registry() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/canonical"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/canonical" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="design" \
  WM_POD_SELECTOR="boram-design" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.managed_path.status === 'repaired'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.repo_checkout.path_source === 'explicit'"
  grep -Fx -- "- ${tmpdir}/repo/" "${tmpdir}/CODEX_MANAGED_PATHS.md" >/dev/null
}

case_missing_codex_orders_precheck() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/skills/codex-cli-auth-setup/scripts"
  cat > "${tmpdir}/skills/codex-cli-auth-setup/scripts/codex-cli-precheck.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'codex precheck ran\n' > "${STATE_DIR}/codex-precheck-ran"
SH
  chmod +x "${tmpdir}/skills/codex-cli-auth-setup/scripts/codex-cli-precheck.sh"
  make_node_only_bin "${tmpdir}/node-bin"

  PATH="${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${tmpdir}/workspace/AGENTS.md" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="qa-release" \
  WM_POD_SELECTOR="boram-qa-release" \
  CODEX_CLI_PRECHECK="${tmpdir}/skills/codex-cli-auth-setup/scripts/codex-cli-precheck.sh" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ -f "${tmpdir}/state/codex-precheck-ran" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.codex_cli_setup === 'missing_after_precheck'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.mcp.mobile_mcp === 'codex_cli_missing'"
}

case_qa_role_report_generation() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_pod_skill_sources "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"
  make_report_precheck "${tmpdir}/skills/eas-robot-auth-setup/scripts/eas-robot-auth-precheck.sh" "eas-robot-auth-setup/v1"

  PATH="${tmpdir}/bin:${PATH}" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_WORKSPACE_AGENTS_PATH="${tmpdir}/workspace/AGENTS.md" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="qa-release" \
  WM_POD_SELECTOR="boram-qa-release" \
  EAS_ROBOT_AUTH_PRECHECK="${tmpdir}/skills/eas-robot-auth-setup/scripts/eas-robot-auth-precheck.sh" \
  EAS_ROBOT_AUTH_REPORT="${tmpdir}/state/eas-robot-auth-setup-report.json" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ -f "${tmpdir}/state/openclaw-pod-skills-sync-called" ]]
  [[ -f "${tmpdir}/state/eas-robot-auth-setup-report.json" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.role.resolved === 'qa-release'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills.sync.status === 'completed'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['eas-robot-auth-setup'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['codex-role-workflow'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.workspace_skills['codex-interactive-repo-work'] === 'present'"
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.reports.eas_robot_auth_setup === 'generated'"
}

case_git_identity_from_approved_env() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_GIT_USER_NAME="WonderMove Pod Agent" \
  PROJECT_BOOTSTRAP_GIT_USER_EMAIL="pod-agent@wondermove.local" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ "$(HOME="${tmpdir}/home" git config --global --get user.name)" == "WonderMove Pod Agent" ]]
  [[ "$(HOME="${tmpdir}/home" git config --global --get user.email)" == "pod-agent@wondermove.local" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'configured_from_approved_source'"
}

case_git_identity_from_wm_env() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  WM_GIT_USER_NAME="WonderMove WM Pod" \
  WM_GIT_USER_EMAIL="wm-pod@wondermove.local" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ "$(HOME="${tmpdir}/home" git config --global --get user.name)" == "WonderMove WM Pod" ]]
  [[ "$(HOME="${tmpdir}/home" git config --global --get user.email)" == "wm-pod@wondermove.local" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'configured_from_approved_source'"
}

case_git_identity_from_approved_file() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"
  printf '%s\n' \
    'PROJECT_BOOTSTRAP_GIT_USER_NAME=WonderMove File Pod' \
    'PROJECT_BOOTSTRAP_GIT_USER_EMAIL=file-pod@wondermove.local' \
    > "${tmpdir}/git-identity.env"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_GIT_IDENTITY_PATH="${tmpdir}/git-identity.env" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ "$(HOME="${tmpdir}/home" git config --global --get user.name)" == "WonderMove File Pod" ]]
  [[ "$(HOME="${tmpdir}/home" git config --global --get user.email)" == "file-pod@wondermove.local" ]]
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'configured_from_approved_source'"
}

case_missing_git_identity_does_not_invent_values() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.name >/dev/null
  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.email >/dev/null
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'missing_approved_source'"
}

case_git_identity_rejects_mixed_approved_sources() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_GIT_USER_NAME="Project Name Only" \
  WM_GIT_USER_EMAIL="wm-email-only@wondermove.local" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.name >/dev/null
  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.email >/dev/null
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'partial_approved_source'"

  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"
  printf 'PROJECT_BOOTSTRAP_GIT_USER_EMAIL=file-email-only@wondermove.local\n' > "${tmpdir}/git-identity.env"

  PATH="${tmpdir}/bin:${PATH}" \
  HOME="${tmpdir}/home" \
  GIT_CONFIG_NOSYSTEM=1 \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_GIT_USER_NAME="Project Env Name Only" \
  PROJECT_BOOTSTRAP_GIT_IDENTITY_PATH="${tmpdir}/git-identity.env" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.name >/dev/null
  ! HOME="${tmpdir}/home" GIT_CONFIG_NOSYSTEM=1 git config --global --get user.email >/dev/null
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.identity === 'partial_approved_source'"
}

case_github_auth_setup_git_when_authenticated() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_authenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  FAKE_GH_CALLS="${tmpdir}/gh-calls.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  grep -Fx -- "auth status" "${tmpdir}/gh-calls.txt" >/dev/null
  grep -Fx -- "auth setup-git" "${tmpdir}/gh-calls.txt" >/dev/null
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.github_auth === 'setup_git_completed'"
}

case_github_auth_missing_skips_setup_git() {
  local tmpdir
  tmpdir="$(mktemp -d)"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_fake_gh_unauthenticated "${tmpdir}/bin"

  PATH="${tmpdir}/bin:${PATH}" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  FAKE_GH_CALLS="${tmpdir}/gh-calls.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="mobile-app-dev" \
  WM_POD_SELECTOR="boram-mobile-app-dev" \
  /bin/bash "${SCRIPT}" >/dev/null

  grep -Fx -- "auth status" "${tmpdir}/gh-calls.txt" >/dev/null
  ! grep -Fx -- "auth setup-git" "${tmpdir}/gh-calls.txt" >/dev/null
  assert_json_field "${tmpdir}/state/project-bootstrap-agent-setup-report.json" "r.git.github_auth === 'missing'"
}

case_required_tool_readiness_without_approved_installers() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('railway-cli-unavailable')"
  assert_json_field "${report_path}" "r.blockers.includes('gcloud-cli-unavailable')"
  assert_json_field "${report_path}" "r.tool_readiness.node_repl.required === false"
  assert_json_field "${report_path}" "r.tool_readiness.node_repl.owner === 'codex_app_plugin_optional'"
  assert_json_field "${report_path}" "r.tool_readiness.node_repl.status === 'app_environment_missing'"
  assert_json_field "${report_path}" "r.tool_readiness.node_repl.minimum_user_action === 'None. node_repl is optional Codex app/plugin inventory and does not block project-bootstrap.'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.required === true"
  assert_json_field "${report_path}" "r.tool_readiness.railway.command_status === 'missing'"
  assert_json_field "${report_path}" "['install_unavailable_npm_missing', 'install_blocked_needs_approval'].includes(r.tool_readiness.railway.install_decision)"
  assert_json_field "${report_path}" "r.tool_readiness.railway.minimum_user_action.includes('npm i -g @railway/cli')"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.required === true"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.command_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.install_decision === 'install_unavailable_needs_platform_source'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.minimum_user_action.includes('approved official Google Cloud CLI installer source')"
  assert_json_no_secret_like "${report_path}"
}

case_railway_npm_install_and_login_flow_are_attempted() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_npm_railway_installer "${tmpdir}/bin" "${tmpdir}/npm-command-log" "${tmpdir}/railway-command-log"
  make_fake_browser_opener "${tmpdir}/bin"
  mkdir -p "${tmpdir}/home/.railway"
  : > "${tmpdir}/home/.railway/config.json"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_HUMAN_PRESENT="true" \
	  PROJECT_BOOTSTRAP_OPEN_CREDENTIAL_FILE_EXPLORER="true" \
	  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_NPM_GLOBAL_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/npm-command-log" "i -g @railway/cli"
  assert_file_contains "${tmpdir}/railway-command-log" "--version"
  assert_file_contains "${tmpdir}/railway-command-log" "whoami"
  assert_file_contains "${tmpdir}/railway-command-log" "login"
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'npm_global_install_attempted'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.command_status === 'available'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.version_status === 'checked'"
  assert_json_field "${report_path}" "r.installed_exact.some((entry) => entry.tool === 'railway' && entry.package === '@railway/cli' && entry.command === 'npm i -g @railway/cli')"
  assert_json_field "${report_path}" "r.tool_readiness.railway.login_flow === 'railway_login_started'"
  assert_json_field "${report_path}" "r.credential_storage.railway.path.endsWith('/.railway')"
  assert_json_field "${report_path}" "r.credential_storage.railway.contents_checked === false"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.command === 'xdg-open'"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.open_attempted === true"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.open_status === 'opened'"
  assert_json_field "${report_path}" "r.credential_storage.railway.metadata.entries.some((entry) => entry.name === 'config.json' && entry.mode && entry.modified)"
  assert_json_no_secret_like "${report_path}"
}

case_credential_file_explorer_is_opt_in() {
  local tmpdir report_path opener_log
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  opener_log="${tmpdir}/opener-log"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_npm_railway_installer "${tmpdir}/bin" "${tmpdir}/npm-command-log" "${tmpdir}/railway-command-log"
  make_fake_browser_opener "${tmpdir}/bin"
  mkdir -p "${tmpdir}/home/.railway"
  : > "${tmpdir}/home/.railway/config.json"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  FAKE_BROWSER_OPENER_LOG="${opener_log}" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_HUMAN_PRESENT="true" \
	  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_NPM_GLOBAL_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  if [[ -e "${opener_log}" ]]; then
    printf 'assertion failed: file explorer opener should not run without PROJECT_BOOTSTRAP_OPEN_CREDENTIAL_FILE_EXPLORER=true\n' >&2
    exit 1
  fi
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.command === 'xdg-open'"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.open_policy === 'disabled_by_default'"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.open_attempted === false"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.open_status === 'disabled'"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.fallback === 'terminal_metadata'"
  assert_json_no_secret_like "${report_path}"
}

case_railway_browserless_fallback_is_attempted() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_npm_railway_installer "${tmpdir}/bin" "${tmpdir}/npm-command-log" "${tmpdir}/railway-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
	  PROJECT_BOOTSTRAP_HUMAN_PRESENT="true" \
	  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_NPM_GLOBAL_INSTALL_APPROVED="true" \
	  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/railway-command-log" "login"
  assert_json_field "${report_path}" "['railway_login_browserless_started', 'railway_login_started'].includes(r.tool_readiness.railway.login_flow)"
  assert_json_field "${report_path}" "r.credential_storage.railway.file_explorer.fallback === 'terminal_metadata'"
  assert_json_no_secret_like "${report_path}"
}

case_gcloud_false_positive_auth_and_project_are_rejected() {
  local tmpdir report_path
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${tmpdir}/home/.config/gcloud"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_gcloud_false_positive "${tmpdir}/bin" "${tmpdir}/gcloud-command-log"
  : > "${tmpdir}/home/.config/gcloud/application_default_credentials.json"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  HOME="${tmpdir}/home" \
  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_HUMAN_PRESENT="true" \
  PROJECT_BOOTSTRAP_REQUIRE_GCLOUD_ADC="true" \
  PROJECT_BOOTSTRAP_GCLOUD_PROJECT_ID="wm-test-project" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  assert_file_contains "${tmpdir}/gcloud-command-log" "auth list"
  assert_file_contains "${tmpdir}/gcloud-command-log" "auth login"
  assert_file_contains "${tmpdir}/gcloud-command-log" "config get-value project"
  assert_file_contains "${tmpdir}/gcloud-command-log" "config set project wm-test-project"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.auth_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.login_flow === 'gcloud_auth_login_started'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.project_status === 'missing'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.project_set_flow === 'attempted'"
  assert_json_field "${report_path}" "r.credential_storage.gcloud.metadata.entries.some((entry) => entry.name === 'application_default_credentials.json' && entry.mode && entry.modified)"
  assert_json_no_secret_like "${report_path}"
}

case_required_cli_approved_installers_are_attempted() {
  local tmpdir report_path installer_dir tool_bin
  tmpdir="$(mktemp -d)"
  report_path="${tmpdir}/state/project-bootstrap-agent-setup-report.json"
  installer_dir="${tmpdir}/approved-installers"
  tool_bin="${tmpdir}/state/project-bootstrap-tools/bin"
  mkdir -p "${tmpdir}/bin" "${tmpdir}/state" "${tmpdir}/repo" "${installer_dir}"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  make_fake_required_cli_installer "${installer_dir}/install-railway.sh" "railway" "${tmpdir}/railway-installer-ran" "${tmpdir}/railway-command-log"
  make_fake_required_cli_installer "${installer_dir}/install-gcloud.sh" "gcloud" "${tmpdir}/gcloud-installer-ran" "${tmpdir}/gcloud-command-log"
  printf '%s\n' mobile-mcp serena stitch expo atlassian playwright > "${tmpdir}/mcps.txt"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  STATE_DIR="${tmpdir}/state" \
  IDENTITY_PATH="${tmpdir}/IDENTITY" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_CANONICAL_REPO_PATH="${tmpdir}/repo" \
  PROJECT_BOOTSTRAP_AGENT_TOOL_BIN_DIR="${tool_bin}" \
  PROJECT_BOOTSTRAP_RAILWAY_INSTALLER_PATH="${installer_dir}/install-railway.sh" \
  PROJECT_BOOTSTRAP_GCLOUD_INSTALLER_PATH="${installer_dir}/install-gcloud.sh" \
  PROJECT_BOOTSTRAP_INSTALL_APPROVED="true" \
  PROJECT_BOOTSTRAP_ROLE_SLUG="product-planning" \
  WM_POD_SELECTOR="boram-product-planning" \
  /bin/bash "${SCRIPT}" >/dev/null

  [[ -f "${tmpdir}/railway-installer-ran" ]]
  [[ -f "${tmpdir}/gcloud-installer-ran" ]]
  [[ -x "${tool_bin}/railway" ]]
  [[ -x "${tool_bin}/gcloud" ]]
  assert_file_contains "${tmpdir}/railway-command-log" "--version"
  assert_file_contains "${tmpdir}/gcloud-command-log" "--version"
  assert_json_field "${report_path}" "r.tool_readiness.railway.install_decision === 'install_attempted'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.command_status === 'available'"
  assert_json_field "${report_path}" "r.tool_readiness.railway.version_status === 'checked'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.install_decision === 'install_attempted'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.command_status === 'available'"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.version_status === 'checked'"
  assert_json_field "${report_path}" "r.installed_exact.some((entry) => entry.tool === 'railway' && entry.command === 'approved railway installer')"
  assert_json_field "${report_path}" "r.installed_exact.some((entry) => entry.tool === 'gcloud' && entry.package === 'google-cloud-cli' && entry.command === 'approved Google Cloud CLI installer')"
  assert_json_field "${report_path}" "r.tool_readiness.gcloud.project_command === 'gcloud config get-value project'"
  assert_json_field "${report_path}" "r.credential_storage.gcloud.path.endsWith('/.config/gcloud')"
  assert_json_field "${report_path}" "r.credential_storage.gcloud.contents_checked === false"
  assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "PROJECT_BOOTSTRAP_AGENT_TOOL_BIN_DIR"
  assert_file_contains "${tmpdir}/state/project-bootstrap-role.env" "PATH="
  assert_json_no_secret_like "${report_path}"
}

case_product_planning_status_only_missing_preflight() {
  local tmpdir repo_path report_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  make_node_only_bin "${tmpdir}/node-bin"
  printf '%s\n' mobile-mcp serena stitch > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"

  PATH="${tmpdir}/bin:${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
	  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
	  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers.md" \
	  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
	  PROJECT_BOOTSTRAP_USER_LANGUAGE="auto" \
	  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="en-US" \
	  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
	  WM_ROLE="product-planning" \
	  WM_EXPECTED_ROLE="product-planning" \
	  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

	  assert_json_field "${report_path}" "r.status === 'blocked'"
	  assert_json_field "${report_path}" "r.user_summary.language.requested === 'auto'"
	  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === 'en-US'"
	  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
	  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === null"
	  assert_json_field "${report_path}" "r.role.normalized === 'product-planning' && r.role.requires_stitch === false && r.role.requires_eas === false"
	  assert_json_field "${report_path}" "r.cli.railway === 'missing' && r.cli.gcloud === 'missing' && r.cli.eas === 'missing'"
	  assert_json_field "${report_path}" "r.reports.pod_role_bootstrap === 'missing'"
	  assert_json_field "${report_path}" "r.blockers.includes('missing required MCP expo')"
	  assert_json_field "${report_path}" "r.blockers.includes('missing required MCP atlassian')"
	  assert_json_field "${report_path}" "!r.blockers.includes('missing required MCP node_repl')"
	  assert_json_field "${report_path}" "r.blockers.includes('missing required MCP playwright')"
	  assert_json_field "${report_path}" "r.blockers.includes('missing required CLI railway')"
	  assert_json_field "${report_path}" "r.blockers.includes('missing required CLI gcloud')"
	  assert_json_field "${report_path}" "!r.blockers.includes('missing required CLI eas')"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "project environment tools"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Expo MCP"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Atlassian MCP"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Playwright MCP"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Railway CLI"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud CLI"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Railway CLI is mandatory"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "npm i -g @railway/cli"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "railway login"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud CLI is mandatory"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud auth login"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud auth application-default login"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud config set project <project-id>"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "gcloud config get-value project"
		  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "EAS CLI is the only baseline exception"
		  assert_primary_guidance_not_contains "${tmpdir}/state/project-bootstrap-blockers.md" "missing required MCP expo"
		  assert_file_not_contains "${tmpdir}/state/project-bootstrap-blockers.md" "node_repl is mandatory"
		  assert_primary_guidance_not_contains "${tmpdir}/state/project-bootstrap-blockers.md" "missing required MCP node_repl"
		  assert_primary_guidance_not_contains "${tmpdir}/state/project-bootstrap-blockers.md" "missing required CLI railway"
		  assert_primary_guidance_not_contains "${tmpdir}/state/project-bootstrap-blockers.md" "missing required CLI gcloud"
}

case_project_preflight_blocks_on_pod_role_report_blocked() {
  local tmpdir repo_path report_path pod_report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  cat > "${pod_report_path}" <<'JSON'
{
  "schema": "pod-role-bootstrap/v1",
  "status": "blocked",
  "preflight": {
    "blockers": ["codex-preflight --pod reported blockers"],
    "result": {
      "blockers": [
        { "reason": "git-identity-missing" },
        { "reason": "github-auth-unavailable" }
      ]
    }
  }
}
JSON

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  POD_ROLE_BOOTSTRAP_REPORT="${pod_report_path}" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.reports.pod_role_bootstrap === 'present'"
  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.status === 'blocked'"
  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.blockers.includes('git-identity-missing')"
  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.blockers.includes('github-auth-unavailable')"
  assert_json_field "${report_path}" "r.blockers.includes('pod-role-bootstrap blocked')"
  assert_file_contains "${blockers_md_path}" "## Action needed"
  assert_markdown_heading_body_starts_with "${blockers_md_path}" "## Action needed" "GitHub connection is needed"
  assert_file_contains "${blockers_md_path}" "GitHub connection is needed"
  assert_file_contains "${blockers_md_path}" "GitHub login screen"
  assert_file_contains "${blockers_md_path}" "sign in with your GitHub account and approve"
  assert_file_contains "${blockers_md_path}" "### What you need to do"
  assert_file_contains "${blockers_md_path}" "GitHub login"
  assert_file_contains "${blockers_md_path}" "Git commit author name and email"
  assert_text_order "${blockers_md_path}" "GitHub login" "Git commit author name and email"
  assert_file_contains "${blockers_md_path}" "### What I will do after that"
  assert_file_contains "${blockers_md_path}" "check the GitHub connection"
  assert_file_contains "${blockers_md_path}" "### Do not send in chat"
  assert_file_contains "${blockers_md_path}" "passwords, tokens, 2FA codes"
  assert_file_contains "${blockers_md_path}" "### Technical details for support"
  assert_file_contains "${blockers_md_path}" "github-auth-unavailable"
  assert_file_contains "${blockers_md_path}" "## Support Reference"
  assert_primary_guidance_not_contains "${blockers_md_path}" "Technical details:"
  assert_primary_guidance_not_contains "${blockers_md_path}" "github-auth-unavailable"
  assert_primary_guidance_not_contains "${blockers_md_path}" "git-identity-missing"
  assert_primary_guidance_not_contains "${blockers_md_path}" "pod-role-bootstrap blocked"
  assert_file_not_contains "${blockers_md_path}" "## Detected Blockers"
  assert_file_not_contains "${blockers_md_path}" "## Resolution Guide"
  assert_file_not_contains "${blockers_md_path}" "The pod agent cannot continue because"
  assert_file_not_contains "${blockers_md_path}" "approved artifact"
  assert_file_not_contains "${blockers_md_path}" "platform owner action"
  assert_file_not_contains "${blockers_md_path}" "nested pod role readiness result"
  assert_file_not_contains "${blockers_md_path}" "codex-preflight --pod"
  assert_file_not_contains "${blockers_md_path}" "authenticated gh state"
  assert_file_not_contains "${blockers_md_path}" "mounted/managed GitHub auth source"
  assert_file_not_contains "${blockers_md_path}" "Create /workspace/state/pod-role-bootstrap-report.json"
  assert_file_not_contains "${blockers_md_path}" 'create `/workspace/state/pod-role-bootstrap-report.json`'
}

case_project_preflight_guides_missing_sot_and_mcp() {
  local tmpdir repo_path report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  : > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('missing repo SoT file .codex/config.toml')"
  assert_json_field "${report_path}" "r.blockers.includes('missing required MCP mobile-mcp')"
  assert_file_contains "${blockers_md_path}" "## Action needed"
  assert_file_contains "${blockers_md_path}" "approved project file source"
  assert_file_contains "${blockers_md_path}" ".codex/config.toml"
  assert_file_contains "${blockers_md_path}" "pinned repo config"
  assert_file_contains "${blockers_md_path}" "OAuth/login"
  assert_file_contains "${blockers_md_path}" "Do not install arbitrary tools"
  assert_file_contains "${blockers_md_path}" 'Do not use `@latest`'
  assert_file_contains "${blockers_md_path}" "I will recheck the project files"
  assert_file_not_contains "${blockers_md_path}" 'Run `codex mcp list` yourself'
  assert_action_section_not_contains "${blockers_md_path}" 'linked `human-gate/v1` decision'
}

case_project_preflight_guides_missing_codex_cli() {
  local tmpdir repo_path report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  mkdir -p \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  make_node_only_bin "${tmpdir}/node-bin"

  PATH="${tmpdir}/node-bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('missing codex CLI')"
  assert_file_contains "${blockers_md_path}" "platform owner refresh"
  assert_file_contains "${blockers_md_path}" "approved Codex CLI artifact"
  assert_file_contains "${blockers_md_path}" "pod image/runtime"
  assert_file_contains "${blockers_md_path}" "I will rerun version checks"
  assert_file_not_contains "${blockers_md_path}" "install Codex yourself"
}

case_project_preflight_guides_role_specific_secure_sources() {
  local tmpdir repo_path report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${tmpdir}/skills/stitch-adc-setup" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="design" \
  WM_EXPECTED_ROLE="design" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.status === 'blocked'"
  assert_json_field "${report_path}" "r.blockers.includes('missing stitch-adc-setup report')"
  assert_file_contains "${blockers_md_path}" "approved secure credential source"
  assert_file_contains "${blockers_md_path}" "Secret, secure store, tool auth, mounted file, or human-present login"
  assert_file_contains "${blockers_md_path}" "## Support Reference"
  assert_file_contains "${blockers_md_path}" "Google ADC JSON"
  assert_file_contains "${blockers_md_path}" "service account JSON"
  assert_file_contains "${blockers_md_path}" "database URLs"
  assert_file_contains "${blockers_md_path}" "bearer tokens"
  assert_file_not_contains "${blockers_md_path}" 'Create `/workspace/state`'
  assert_file_not_contains "${blockers_md_path}" 'Choose `WM_ROLE`'
  assert_file_not_contains "${blockers_md_path}" 'Repair `/workspace/CODEX_MANAGED_PATHS.md` yourself'
  assert_file_not_contains "${blockers_md_path}" "Register missing required MCPs yourself"
  assert_file_not_contains "${blockers_md_path}" 'Align `pnpm-pin-mismatch` yourself'
}

case_project_preflight_korean_language_contract() {
  local tmpdir repo_path report_path pod_report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  cat > "${pod_report_path}" <<'JSON'
{
  "schema": "pod-role-bootstrap/v1",
  "status": "blocked",
  "preflight": {
    "result": {
      "blockers": [
        { "reason": "git-identity-missing" },
        { "reason": "github-auth-unavailable" }
      ]
    }
  }
}
JSON

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="ko" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="한국어" \
  POD_ROLE_BOOTSTRAP_REPORT="${pod_report_path}" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'ko'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === '한국어'"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'ko'"
  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === null"
  assert_file_contains "${blockers_md_path}" "## 도움이 필요합니다"
  assert_file_contains "${blockers_md_path}" "### 현재 상태"
  assert_file_contains "${blockers_md_path}" "### 이미 확인한 내용"
  assert_file_contains "${blockers_md_path}" "### 제가 다음에 할 수 있는 일"
  assert_file_contains "${blockers_md_path}" "### 사용자에게 필요한 최소 작업"
  assert_file_contains "${blockers_md_path}" "### 채팅으로 보내지 마세요"
  assert_file_contains "${blockers_md_path}" "### 기술 지원 세부 정보"
  assert_file_contains "${blockers_md_path}" "Selected language: ko"
  assert_file_contains "${blockers_md_path}" "제가 GitHub 로그인 화면을 열어드리면, 사용자는 그 화면에서 로그인하고 승인만 해주세요. 이후 연결 확인과 재검사는 제가 처리합니다."
  assert_file_contains "${blockers_md_path}" "원하는 commit 이름/이메일이 있으면 알려주세요. 없으면 승인된 GitHub 계정 기준으로 설정 가능한지 확인하겠습니다."
  assert_primary_guidance_has_korean_text "${blockers_md_path}"
  assert_file_not_contains "${blockers_md_path}" "## Action needed"
  assert_file_not_contains "${blockers_md_path}" "### What you need to do"
  assert_file_not_contains "${blockers_md_path}" "### What I will do after that"
  assert_file_not_contains "${blockers_md_path}" "### Do not send in chat"
  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "github-auth-unavailable"
  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "git-identity-missing"
  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "pod-role-bootstrap blocked"
  assert_report_blockers_support_only "${blockers_md_path}" "${report_path}"
}

# full blocker matrix coverage labels for validate-team-doc:
# role identity; repo/managed path; Git identity; CLI/runtime; package-manager;
# package manager mismatch; MCP; approved MCP/tool-auth config; conditional login/auth; GitHub auth;
# secure credentials/API/Railway; public non-secret app config;
# human-gate/v1; nested pod role report.
# Language contract literals: PROJECT_BOOTSTRAP_USER_LANGUAGE=ko,
# PROJECT_BOOTSTRAP_USER_LANGUAGE=en, PROJECT_BOOTSTRAP_USER_LANGUAGE=auto,
# agent running project-bootstrap-preflight.sh sets PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE from the current user message,
# PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE=ko-KR, PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE=한국어,
# fallback_reason: "missing_current_user_language_hint",
# fallback_reason: "unsupported_requested_language".
# raw blocker IDs are support-only; support-only raw blockers;
# Raw blockers must appear only in support details and JSON.
# browser-use and computer-use can open or guide the login surface; user only signs in, approves, or enters credentials in the real login surface.
# Korean GitHub auth primary copy must include: GitHub 연결이 필요합니다.
case_project_preflight_korean_language_fallbacks() {
  local tmpdir repo_path report_path pod_report_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-report.json"
  mkdir -p \
    "${tmpdir}/bin" \
    "${tmpdir}/state" \
    "${tmpdir}/skills/project-bootstrap" \
    "${tmpdir}/skills/codex-cli-auth-setup" \
    "${tmpdir}/skills/pod-role-bootstrap" \
    "${repo_path}/.codex" \
    "${repo_path}/docs" \
    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  printf '%s\n' mobile-mcp serena stitch > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    .codex/config.toml \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  printf -- '- %s/\n' "${repo_path}" > "${tmpdir}/CODEX_MANAGED_PATHS.md"
  cat > "${pod_report_path}" <<'JSON'
{
  "schema": "pod-role-bootstrap/v1",
  "status": "blocked",
  "preflight": {
    "result": {
      "blockers": [
        { "reason": "github-auth-unavailable" }
      ]
    }
  }
}
JSON

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="auto" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'auto'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === ''"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === 'missing_current_user_language_hint'"
  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Selected language: en"
  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers.md" "Fallback reason: missing_current_user_language_hint"

  report_path="${tmpdir}/state/project-bootstrap-report-auto-ko-language.json"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-auto-ko-language.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="auto" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="ko-KR" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'auto'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === 'ko-KR'"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'ko'"
  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === null"
  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-auto-ko-language.md" "Selected language: ko"
  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-auto-ko-language.md" "제가 GitHub 로그인 화면을 열어드리면, 사용자는 그 화면에서 로그인하고 승인만 해주세요. 이후 연결 확인과 재검사는 제가 처리합니다."

  report_path="${tmpdir}/state/project-bootstrap-report-auto-en-language.json"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-auto-en-language.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="auto" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="en-US" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'auto'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === 'en-US'"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === null"

  report_path="${tmpdir}/state/project-bootstrap-report-en-language.json"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-en-language.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="en" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="English" \
  POD_ROLE_BOOTSTRAP_REPORT="${pod_report_path}" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'en'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === 'English'"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
	  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === null"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-en-language.md" "## Action needed"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-en-language.md" "Selected language: en"
	  assert_text_order "${tmpdir}/state/project-bootstrap-blockers-en-language.md" "### What the agent already checked" "### What I will do after that"
	  assert_text_order "${tmpdir}/state/project-bootstrap-blockers-en-language.md" "### What I will do after that" "### What you need to do"
	  assert_file_not_contains "${tmpdir}/state/project-bootstrap-blockers-en-language.md" "## 도움이 필요합니다"

  report_path="${tmpdir}/state/project-bootstrap-report-invalid-language.json"
  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-invalid-language.md" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="fr" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="한국어" \
  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
  WM_ROLE="product-planning" \
  WM_EXPECTED_ROLE="product-planning" \
  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

  assert_json_field "${report_path}" "r.user_summary.language.requested === 'fr'"
  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === '한국어'"
  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === 'unsupported_requested_language'"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-invalid-language.md" "Selected language: en"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-invalid-language.md" "Fallback reason: unsupported_requested_language"

	  report_path="${tmpdir}/state/project-bootstrap-report-invalid-alias-language.json"
	  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
	  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
	  REPO_PATH="${repo_path}" \
	  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
	  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
	  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-invalid-alias-language.md" \
	  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
	  PROJECT_BOOTSTRAP_USER_LANGUAGE="ko-KR" \
	  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="ko-KR" \
	  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
	  WM_ROLE="product-planning" \
	  WM_EXPECTED_ROLE="product-planning" \
	  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

	  assert_json_field "${report_path}" "r.user_summary.language.requested === 'ko-KR'"
	  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === 'ko-KR'"
	  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
	  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === 'unsupported_requested_language'"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-invalid-alias-language.md" "Selected language: en"
	  assert_file_contains "${tmpdir}/state/project-bootstrap-blockers-invalid-alias-language.md" "Fallback reason: unsupported_requested_language"

	  report_path="${tmpdir}/state/project-bootstrap-report-secret-current-language.json"
	  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
	  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
	  REPO_PATH="${repo_path}" \
	  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
	  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
	  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${tmpdir}/state/project-bootstrap-blockers-secret-current-language.md" \
	  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
	  PROJECT_BOOTSTRAP_USER_LANGUAGE="auto" \
	  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="token=do-not-persist" \
	  POD_ROLE_BOOTSTRAP_REPORT="${tmpdir}/state/pod-role-bootstrap-report.json" \
	  WM_ROLE="product-planning" \
	  WM_EXPECTED_ROLE="product-planning" \
	  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

	  assert_json_field "${report_path}" "r.user_summary.language.requested === 'auto'"
	  assert_json_field "${report_path}" "r.user_summary.language.current_user_hint === '[redacted_current_user_language_hint]'"
	  assert_json_field "${report_path}" "r.user_summary.language.selected === 'en'"
	  assert_json_field "${report_path}" "r.user_summary.language.fallback_reason === 'missing_current_user_language_hint'"
	  assert_file_not_contains "${report_path}" "token=do-not-persist"
	  assert_file_not_contains "${tmpdir}/state/project-bootstrap-blockers-secret-current-language.md" "token=do-not-persist"
	}

case_project_preflight_korean_full_blocker_matrix() {
  local tmpdir repo_path report_path pod_report_path blockers_md_path
  tmpdir="$(mktemp -d)"
  repo_path="${tmpdir}/repo"
  report_path="${tmpdir}/state/project-bootstrap-report.json"
  pod_report_path="${tmpdir}/state/pod-role-bootstrap-report.json"
  blockers_md_path="${tmpdir}/state/project-bootstrap-blockers.md"
	  mkdir -p \
	    "${tmpdir}/bin" \
	    "${tmpdir}/state" \
	    "${tmpdir}/skills/project-bootstrap" \
	    "${tmpdir}/skills/pod-role-bootstrap" \
	    "${tmpdir}/skills/stitch-adc-setup" \
	    "${repo_path}/.codex" \
	    "${repo_path}/docs" \
	    "${repo_path}/mobile-app-dev-team/runtime-sources/skills"
  make_fake_codex "${tmpdir}/bin"
  : > "${tmpdir}/mcps.txt"
  for file in \
    AGENTS.md \
    REPO_OPERATIONS.md \
    PROJECT_ENVIRONMENT.md \
    docs/TEMPLATE_VARIABLES.md \
    docs/CREDENTIALS.md \
    mobile-app-dev-team/runtime-sources/skills/README.md
  do
    : > "${repo_path}/${file}"
  done
  cat > "${pod_report_path}" <<'JSON'
{
  "schema": "pod-role-bootstrap/v1",
  "status": "blocked",
  "preflight": {
	    "result": {
	      "blockers": [
	        { "reason": "missing role identity" },
	        { "reason": "missing managed path entry" },
	        { "reason": "missing /workspace/skills/codex-cli-auth-setup" },
	        { "reason": "pnpm-pin-mismatch" },
	        { "reason": "conditional-auth-unavailable" },
	        { "reason": "public-app-config-missing" },
        { "reason": "api-railway-secure-source-missing" },
        { "reason": "human-gate/v1 required" }
      ]
    }
  }
}
JSON

  PATH="${tmpdir}/bin:${NODE_BIN_DIR}:/usr/bin:/bin:/usr/sbin:/sbin" \
  FAKE_CODEX_MCP_STATE="${tmpdir}/mcps.txt" \
  REPO_PATH="${repo_path}" \
  CODEX_MANAGED_PATHS="${tmpdir}/CODEX_MANAGED_PATHS.md" \
  PROJECT_BOOTSTRAP_REPORT_PATH="${report_path}" \
  PROJECT_BOOTSTRAP_BLOCKERS_MD_PATH="${blockers_md_path}" \
  PROJECT_BOOTSTRAP_SKILLS_ROOT="${tmpdir}/skills" \
  PROJECT_BOOTSTRAP_USER_LANGUAGE="ko" \
  PROJECT_BOOTSTRAP_CURRENT_USER_LANGUAGE="ko-KR" \
  POD_ROLE_BOOTSTRAP_REPORT="${pod_report_path}" \
  WM_ROLE="design" \
  WM_EXPECTED_ROLE="design" \
	  /bin/bash "${PREFLIGHT_SCRIPT}" >/dev/null

	  assert_json_field "${report_path}" "r.status === 'blocked'"
	  assert_json_field "${report_path}" "r.blockers.includes('missing registry')"
	  assert_json_field "${report_path}" "r.blockers.includes('missing /workspace/skills/codex-cli-auth-setup')"
	  assert_json_field "${report_path}" "r.user_summary.language.selected === 'ko'"
	  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.blockers.includes('missing role identity')"
	  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.blockers.includes('missing managed path entry')"
	  assert_json_field "${report_path}" "r.nested_reports.pod_role_bootstrap.blockers.includes('missing /workspace/skills/codex-cli-auth-setup')"
	  assert_file_contains "${blockers_md_path}" "역할"
	  assert_file_contains "${blockers_md_path}" "관리 경로"
	  assert_file_contains "${blockers_md_path}" "프로젝트 파일"
  assert_file_contains "${blockers_md_path}" "pod skill"
  assert_file_contains "${blockers_md_path}" "Codex CLI"
  assert_file_contains "${blockers_md_path}" "MCP"
  assert_file_contains "${blockers_md_path}" "pnpm@9.15.9"
  assert_file_contains "${blockers_md_path}" "package.json"
  assert_file_contains "${blockers_md_path}" "pnpm-lock.yaml"
  assert_file_contains "${blockers_md_path}" "corepack --version"
  assert_file_contains "${blockers_md_path}" "pnpm --version"
  assert_file_contains "${blockers_md_path}" "공개 앱 설정"
  assert_file_contains "${blockers_md_path}" "보안 credential source"
  assert_file_contains "${blockers_md_path}" "human-gate/v1"
  assert_file_contains "${blockers_md_path}" "사용자에게 pnpm 버전을 고르게 하지 않습니다"
  assert_file_contains "${blockers_md_path}" "Secret, secure store, tool auth, mounted file, human-present login"
	  assert_file_contains "${blockers_md_path}" "### 기술 지원 세부 정보"
	  assert_file_contains "${blockers_md_path}" "missing role identity"
	  assert_file_contains "${blockers_md_path}" "missing managed path entry"
	  assert_file_contains "${blockers_md_path}" "missing /workspace/skills/codex-cli-auth-setup"
	  assert_file_contains "${blockers_md_path}" "pnpm-pin-mismatch"
	  assert_file_contains "${blockers_md_path}" "public-app-config-missing"
	  assert_file_contains "${blockers_md_path}" "api-railway-secure-source-missing"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "missing role identity"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "missing managed path entry"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "missing /workspace/skills/codex-cli-auth-setup"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "pnpm-pin-mismatch"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "public-app-config-missing"
	  assert_korean_primary_guidance_not_contains "${blockers_md_path}" "api-railway-secure-source-missing"
  assert_report_blockers_support_only "${blockers_md_path}" "${report_path}"
  assert_file_not_contains "${blockers_md_path}" "Choose a pnpm version"
  assert_file_not_contains "${blockers_md_path}" 'Align `pnpm-pin-mismatch` yourself'
}

case_design_full_setup
case_explicit_repo_path_repairs_managed_registry
case_missing_codex_orders_precheck
case_qa_role_report_generation
case_git_identity_from_approved_env
case_git_identity_from_wm_env
case_git_identity_from_approved_file
case_missing_git_identity_does_not_invent_values
case_git_identity_rejects_mixed_approved_sources
case_github_auth_setup_git_when_authenticated
case_github_auth_missing_skips_setup_git
case_required_tool_readiness_without_approved_installers
case_railway_npm_install_and_login_flow_are_attempted
case_credential_file_explorer_is_opt_in
case_railway_browserless_fallback_is_attempted
case_gcloud_false_positive_auth_and_project_are_rejected
case_required_cli_approved_installers_are_attempted
case_product_planning_status_only_missing_preflight
case_project_preflight_blocks_missing_codex_role_workflow_skill
case_project_preflight_blocks_missing_codex_interactive_repo_work_skill
case_project_preflight_blocks_on_pod_role_report_blocked
case_project_preflight_guides_missing_sot_and_mcp
case_project_preflight_guides_missing_codex_cli
case_project_preflight_guides_role_specific_secure_sources
case_project_preflight_korean_language_contract
case_project_preflight_korean_language_fallbacks
case_project_preflight_korean_full_blocker_matrix
case_preflight_blocks_missing_agent_setup_report
case_preflight_blocks_unreadable_agent_setup_report
case_preflight_blocks_failed_skill_sync
case_preflight_blocks_auth_absent_from_agent_setup_report
case_preflight_auth_ready_passes_auth_gate
case_preflight_missing_workspace_organizations_is_status_only
case_agent_setup_detects_unauthorized_provider_state
case_expo_mcp_and_expo_cli_are_separate
case_explicit_role_slug_writes_all_role_surfaces
case_role_soul_files_map_to_canonical_bootstrap_roles
case_explicit_role_slug_blocks_invalid_or_conflicting_identity
case_role_identity_requires_explicit_slug_or_existing_canonical_surface
case_auth_blocker_markdown_ko_en_user_friendly
case_install_requires_explicit_approval
case_system_installer_requires_explicit_approval
case_failed_npm_install_is_not_reported_as_installed
case_failed_system_installer_is_not_reported_as_installed
case_default_clone_runtime_skill_registration_workspace_operating_files
case_agent_setup_missing_workspace_organizations_is_status_only
case_agent_setup_blocks_failed_skill_sync
case_repo_resolver_canonical_only_succeeds
case_repo_resolver_legacy_only_warns_and_redacts_state
case_repo_resolver_dual_discovery_fails_closed
case_repo_resolver_explicit_override_wins_when_valid
case_repo_resolver_neither_path_blocks_without_clone_approval
case_repo_resolver_clone_approval_uses_token_free_canonical_url
case_repo_resolver_preserves_git_common_root_managed_path
case_token_bearing_clone_url_rejected_in_both_paths
case_token_bearing_clone_url_rejected_even_when_repo_exists_and_report_redacted
case_pod_bootstrap_requires_install_approval_before_pnpm_install

printf 'project-bootstrap-agent-setup smoke passed\n'
