#!/usr/bin/env node
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const workflowPath = '.github/workflows/auto-merge.yml';
const workflow = fs.readFileSync(workflowPath, 'utf8');

function count(pattern) {
  return (workflow.match(pattern) || []).length;
}

function extractBlock(name) {
  const pattern = new RegExp(`node <<'${name}'\\n([\\s\\S]*?)\\n\\s*${name}\\n`);
  const match = workflow.match(pattern);
  assert(match, `missing inline workflow Node block ${name}`);
  const lines = match[1].split('\n');
  const indent = Math.min(
    ...lines
      .filter((line) => line.trim().length > 0)
      .map((line) => line.match(/^\s*/)[0].length),
  );
  return lines.map((line) => line.slice(indent)).join('\n');
}

function runBlock(name, env = {}) {
  const stdout = [];
  const stderr = [];
  let status = 0;

  try {
    vm.runInNewContext(extractBlock(name), {
      console: {
        log: (...args) => stdout.push(args.join(' ')),
        error: (...args) => stderr.push(args.join(' ')),
      },
      process: {
        env: { ...process.env, ...env },
        exit: (code = 0) => {
          throw { workflowExit: true, code };
        },
      },
    }, { filename: `${workflowPath}:${name}` });
  } catch (error) {
    if (error?.workflowExit) {
      status = error.code;
    } else {
      status = 1;
      stderr.push(error?.stack || String(error));
    }
  }

  return { status, stdout: stdout.join('\n').trim(), stderr: stderr.join('\n').trim() };
}

function parseJsonResult(result) {
  assert.equal(result.status, 0, result.stderr || result.stdout);
  assert.notEqual(result.stdout, '', 'expected inline workflow block to print a JSON decision');
  return JSON.parse(result.stdout);
}

function pr(overrides = {}) {
  return {
    state: 'open',
    number: 7,
    html_url: 'https://github.com/Wondermove-Inc/new-mobile-app/pull/7',
    node_id: 'PR_node_7',
    base: { ref: 'main' },
    head: { sha: 'head-sha' },
    ...overrides,
  };
}

function view(overrides = {}) {
  return {
    state: 'OPEN',
    isDraft: false,
    headRefOid: 'head-sha',
    baseRefName: 'main',
    labels: [{ name: 'human-approved' }],
    number: 7,
    ...overrides,
  };
}

function statuses(statuses = [{ context: 'human-approved/current-head', state: 'success' }]) {
  return { statuses };
}

function event(overrides = {}) {
  return {
    action: 'labeled',
    label: { name: 'human-approved' },
    sender: { login: 'approved-human' },
    pull_request: {
      number: 7,
      state: 'open',
      draft: false,
      base: { ref: 'main' },
      head: { sha: 'head-sha' },
      node_id: 'PR_node_7',
      labels: [{ name: 'human-approved' }],
    },
    ...overrides,
  };
}

function assertDecision(name, actual, expected) {
  assert.equal(actual.decision, expected, `${name}: expected ${expected}, got ${actual.decision}`);
}

const candidateCases = [
  ['zero matching PRs skip', [], 'SKIP_NO_MATCH'],
  ['closed PR skips', [pr({ state: 'closed' })], 'SKIP_NO_MATCH'],
  ['wrong base skips', [pr({ base: { ref: 'develop' } })], 'SKIP_NO_MATCH'],
  ['wrong head skips candidate lookup', [pr({ head: { sha: 'old-sha' } })], 'SKIP_NO_MATCH'],
  ['single matching PR accepted', [pr()], 'CANDIDATE_ACCEPTED'],
];

for (const [name, prs, expected] of candidateCases) {
  const result = parseJsonResult(runBlock('NODE_SELECT_CANDIDATE', {
    HEAD_SHA: 'head-sha',
    PRS_JSON: JSON.stringify(prs),
  }));
  assertDecision(name, result, expected);
}

const ambiguous = runBlock('NODE_SELECT_CANDIDATE', {
  HEAD_SHA: 'head-sha',
  PRS_JSON: JSON.stringify([pr(), pr({ number: 8, html_url: 'https://github.com/Wondermove-Inc/new-mobile-app/pull/8' })]),
});
assert.equal(ambiguous.status, 1);
assert.match(ambiguous.stderr, /ambiguous/i);

for (const [name, prJson, statusesJson, expected] of [
  ['non-open final skips', view({ state: 'CLOSED' }), statuses(), 'SKIP_NOT_OPEN'],
  ['draft final skips', view({ isDraft: true }), statuses(), 'SKIP_DRAFT'],
  ['wrong base final skips', view({ baseRefName: 'develop' }), statuses(), 'SKIP_WRONG_BASE'],
  ['missing label skips', view({ labels: [] }), statuses(), 'SKIP_NO_HUMAN_APPROVAL'],
  ['wrong-case label skips', view({ labels: [{ name: 'Human-Approved' }] }), statuses(), 'SKIP_NO_HUMAN_APPROVAL'],
  ['stale marker skips', view(), statuses([{ context: 'human-approved/current-head', state: 'failure' }]), 'SKIP_NO_CURRENT_HEAD_APPROVAL'],
  ['missing marker skips', view(), statuses([]), 'SKIP_NO_CURRENT_HEAD_APPROVAL'],
  ['approved current head accepted', view(), statuses(), 'READY_TO_MERGE'],
]) {
  const result = parseJsonResult(runBlock('NODE_VALIDATE_READY_PR', {
    HEAD_SHA: 'head-sha',
    PR_JSON: JSON.stringify(prJson),
    STATUSES_JSON: JSON.stringify(statusesJson),
  }));
  assertDecision(name, result, expected);
}

const malformedLabels = runBlock('NODE_VALIDATE_READY_PR', {
  HEAD_SHA: 'head-sha',
  PR_JSON: JSON.stringify(view({ labels: null })),
  STATUSES_JSON: JSON.stringify(statuses()),
});
assert.equal(malformedLabels.status, 1);
assert.match(malformedLabels.stderr, /labels/i);

const headChanged = runBlock('NODE_VALIDATE_READY_PR', {
  HEAD_SHA: 'head-sha',
  PR_JSON: JSON.stringify(view({ headRefOid: 'new-sha' })),
  STATUSES_JSON: JSON.stringify(statuses()),
});
assert.equal(headChanged.status, 1);
assert.match(headChanged.stderr, /head/i);

const malformedStatuses = runBlock('NODE_VALIDATE_READY_PR', {
  HEAD_SHA: 'head-sha',
  PR_JSON: JSON.stringify(view()),
  STATUSES_JSON: JSON.stringify({ statuses: null }),
});
assert.equal(malformedStatuses.status, 1);
assert.match(malformedStatuses.stderr, /statuses/i);

for (const [name, eventJson, approvers, expected] of [
  ['authorized approval marker', event(), 'approved-human,other-human', 'CREATE_CURRENT_HEAD_APPROVAL'],
  ['wrong label ignored', event({ label: { name: 'Human-Approved' } }), 'approved-human', 'SKIP_NOT_EXACT_LABEL'],
  ['missing approver config fails closed', event(), '', 'SKIP_UNAUTHORIZED_ACTOR'],
  ['unauthorized actor fails closed', event(), 'other-human', 'SKIP_UNAUTHORIZED_ACTOR'],
  ['draft approval skipped', event({ pull_request: { ...event().pull_request, draft: true } }), 'approved-human', 'SKIP_DRAFT'],
]) {
  const result = parseJsonResult(runBlock('NODE_APPROVAL_EVENT', {
    EVENT_JSON: JSON.stringify(eventJson),
    AUTO_MERGE_HUMAN_APPROVERS: approvers,
  }));
  assertDecision(name, result, expected);
}

for (const [name, eventJson, expectedActions] of [
  ['synchronize revokes', event({ action: 'synchronize' }), ['removeLabel', 'invalidateStatus', 'disableAutoMerge']],
  ['unlabeled revokes', event({ action: 'unlabeled' }), ['invalidateStatus', 'disableAutoMerge']],
  ['converted to draft revokes', event({ action: 'converted_to_draft' }), ['removeLabel', 'invalidateStatus', 'disableAutoMerge']],
  ['closed revokes', event({ action: 'closed' }), ['removeLabel', 'invalidateStatus', 'disableAutoMerge']],
  ['base edit revokes', event({ action: 'edited', changes: { base: { ref: { from: 'develop' } } } }), ['removeLabel', 'invalidateStatus', 'disableAutoMerge']],
  ['head edit revokes', event({ action: 'edited', changes: { head: { ref: { from: 'old-branch' } } } }), ['removeLabel', 'invalidateStatus', 'disableAutoMerge']],
]) {
  const result = parseJsonResult(runBlock('NODE_REVOCATION_EVENT', {
    EVENT_JSON: JSON.stringify(eventJson),
  }));
  assertDecision(name, result, 'REVOKE_CURRENT_HEAD_APPROVAL');
  for (const action of expectedActions) {
    assert.equal(result.actions[action], true, `${name}: ${action} should be true`);
  }
}

assert.equal(count(/node <<'NODE_VALIDATE_READY_PR'/g), 2, 'workflow must run ready guard twice for initial and final reads');
assert.match(workflow, /Re-reading PR state, labels, and current-head approval immediately before merge\./);
assert.match(workflow, /gh pr merge "\$PR_URL" --auto --squash --match-head-commit "\$HEAD_SHA"/);
assert.equal(count(/^\s*concurrency:\s*$/gm), 2, 'workflow must define both approval and enable concurrency groups');
assert.match(workflow, /group: auto-merge-enable-\$\{\{ github\.repository \}\}-\$\{\{ github\.event\.workflow_run\.head_sha \}\}/);
assert.match(workflow, /group: auto-merge-approval-\$\{\{ github\.repository \}\}-\$\{\{ github\.event\.pull_request\.number \}\}/);

console.log('Validated auto-merge guard inline workflow fixtures.');
