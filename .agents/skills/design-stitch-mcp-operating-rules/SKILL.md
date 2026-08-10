---
name: design-stitch-mcp-operating-rules
description: Use when Design work will run Stitch MCP, define Stitch handoff rules, compare legacy Stitch artifacts, or extract/publish Stitch handoff output. This design-* skill enforces DESIGN.md decision handling, P0/P1 Stitch gates, exactly two Stitch screen design options when new Stitch generation is in scope, Stitch HTML/image extraction only after approval, dated design-pub-html publication when extraction/publication is in scope, shadcn-compatible HTML semantics for Stitch artifacts, mobile NativeWind/RN handoff constraints, and reviewer evidence without implementing app code. It does not make Stitch canonical for an accepted Figma-canonical source-transition handoff with no new Stitch exploration.
---

# Design Stitch MCP Operating Rules

Use this skill with `design-mobile-design-handoff` whenever Stitch MCP is used to turn a plan into concrete screen design and HTML, or when a task explicitly scopes legacy Stitch comparison, extraction, or publication. Do not invoke Stitch generation/extraction requirements for an accepted canonical Figma handoff where no new Stitch exploration or HTML publication is in scope.

## Source Crosswalk

- Local Codex skill: `design-stitch-mcp-operating-rules`
- Design source skill: `mobile-design-handoff`
- Design source skill page: `1373765661`
- Design SOUL page: `1373765702`
- Codex practice page: `1374290207`

## Required Sequence

1. Explain the execution order to the user before running Stitch.
2. Load the approved plan or requirement, current `DESIGN.md`, selected design reference, target route, platform, non-goals, requested publication date, and selected design-system baseline fields: `design_system_baseline`, `design_md_source_path_or_url`, `design_md_hash_or_version`, `stitch_project_id_or_share_link`, `extends_existing_project`, `fork_reason`, `drift_check_result`, and `design_reviewer_verdict_path`.
3. Reframe the request objectively in UI/UX terms: user goal, task flow, information architecture, hierarchy, interaction model, accessibility, and measurable acceptance signal.
4. Confirm the `DESIGN.md` decision before Stitch generation: `KEEP_EXISTING_DESIGN_MD`, `UPDATE_DESIGN_MD_REQUIRED`, or `BLOCKED_BY_DESIGN_SYSTEM_DECISION`.
5. If the task is an accepted canonical Figma source-transition handoff with no new Stitch generation, comparison, extraction, or publication, stop the Stitch sequence and record Stitch as legacy/reference. Use the Figma node/state matrix path in `design-mobile-design-handoff` instead.
6. Build the P0 Product/Planning approval packet before Stitch generation. Include artifact purpose and reason, exactly two proposed design directions, non-goals, expected artifact paths, requested date, DESIGN.md decision, and human-gate matrix.
7. Stop until Product/Planning records scope/evidence approval for the Design Stitch generation task. Valid P0 outcomes use existing Product/Planning readiness language: `READY_FOR_EXECUTION`, `NEEDS_REWORK`, `HUMAN_DECISION_REQUIRED`, or `BLOCKED_BY_RUNTIME_CAPABILITY`. Product/Planning approves scope, non-goals, evidence readiness, and human-gate routing only; it does not approve Design quality or own the selected option.
8. Confirm Stitch MCP uses the pinned repo config, Google Application Default Credentials, and a project value without printing credentials, tokens, `.env`, or Google credential content.
9. Create or select a Stitch project and apply the design-system context from `DESIGN.md` and the selected reference. Continue in the same Stitch project when extending an approved design; if a new project is needed, require an approved fork with `fork_reason`, `drift_check_result`, and `design_reviewer_verdict_path`.
10. Apply prompt enhancement before any Stitch generation: structure the prompt around platform, content, page/screen structure, information hierarchy, interactions, states, and UI/UX terminology; avoid duplicating DESIGN.md token values in generation prompts. Use a prompt template and cite an official source for Stitch behavior when external tool requirements are uncertain.
11. Prefer Gemini 3.1 Pro, Pro, or Thinking mode as a best-effort model/mode request when the Stitch UI, MCP surface, or tool schema exposes model selection. Record requested model/mode, exposed tool capability, actual returned model/mode when available, and any limitation in `manifest.json`.
12. Generate exactly two design directions, Option A and Option B, when new Stitch generation is in scope. Each option must cover all approved screens and the five required states.
13. Before P1, fetch or save image/visual evidence only. Do not call or persist HTML extraction through Stitch MCP `fetch_screen_code`, official ZIP `code.html`, SDK `getHtml`, `htmlCode.downloadUrl`, or equivalent screen metadata that stores HTML download paths.
14. Produce the P1 Product/Planning scope/evidence approval packet from actual generated visuals. Include image/design artifact summary, purpose and reason, PRD acceptance mapping, option comparison, Design-selected candidate and rationale, alternate rejection/defer reason, risk/open decision list, and human-gate matrix.
15. Stop until Product/Planning records P1 scope/evidence approval for HTML extraction with `READY_FOR_EXECUTION`. If the P1 decision is `NEEDS_REWORK`, `HUMAN_DECISION_REQUIRED`, or `BLOCKED_BY_RUNTIME_CAPABILITY`, do not extract HTML.
16. After P1 approval only, fetch both options as HTML through Stitch MCP `fetch_screen_code` or official ZIP `code.html`.
17. Fetch both option images through Stitch MCP `fetch_screen_image` when MCP access is available.
18. Publish artifacts under project-root `design-pub-html/<YYYY-MM-DD>/`.
19. Produce `handoff.md` and `manifest.json`, then request `design-reviewer` read-only review.

## Artifact Contract

When Stitch extraction/publication is in scope, the publication folder must contain:

- `option-a.html`
- `option-a.png`
- `option-b.html`
- `option-b.png`
- `manifest.json`
- `handoff.md`

The manifest records requested date, actual generation timestamp, Stitch project id or share link when available, screen ids, selected option, source inputs, and artifact filenames. If the requested date differs from the current date, record both dates.

The manifest also records P0/P1 Product/Planning decision artifact paths, requested Stitch model/mode, actual model/mode when returned, model/mode selection capability, and any limitation when Gemini 3.1 Pro or Thinking mode cannot be selected through the available Stitch surface.

The manifest must also record design-system continuity fields:

- `design_system_baseline`
- `design_md_source_path_or_url`
- `design_md_hash_or_version`
- `stitch_project_id_or_share_link`
- `extends_existing_project`
- `fork_reason`
- `drift_check_result`
- `design_reviewer_verdict_path`

Use the same Stitch project for approved design extensions. A different Stitch project requires an approved fork, `fork_reason`, `drift_check_result`, and Design reviewer evidence. Stop on unapproved design-system drift.

## Design Constraints

- Stitch is the canonical authoring tool only for Product/Planning-approved Stitch generation/extraction tasks. For an accepted Figma-canonical transition, Stitch is legacy/reference unless a new task explicitly scopes Stitch work.
- `DESIGN.md` is the design-system source of truth.
- The same Stitch project must be used for extensions unless there is an approved fork.
- Any design-system drift must be explicitly recorded and reviewed before handoff.
- The Stitch prompt template must preserve the selected baseline, five states, screen inventory, and non-goals.
- Use shadcn-compatible component semantics for Stitch HTML artifacts when useful, but do not require shadcn/ui in React Native screens.
- Mobile implementation handoff must remain NativeWind, React Native primitives, semantic tokens, and stable testID oriented.
- Every screen in a new Stitch generation task must include default, loading, empty, error, and permission-denied states. For read-only canonical Figma handoffs, record which states are verified in Figma and classify absent states as blockers, owner-approved N/A candidates, or implementation constraints without inventing frames.
- Product/Planning approval is scope/evidence approval for PRD fit, non-goals, evidence readiness, and human-gate routing; Design remains responsible for design quality and design-reviewer evidence.
- Do not expand PRD scope, invent backend contracts, or add decorative work outside approved acceptance criteria.

## Forbidden

- Do not implement mobile UI, backend APIs, migrations, test flows, release operations, or app runtime changes.
- Do not treat Stitch as canonical when Product/Human has accepted Figma as the current source of truth for the task.
- Do not print or persist API keys, tokens, Google credentials, `.env` values, or credential file contents.
- Do not use `@latest` for Stitch MCP.
- Do not produce one option or three options for the same request.
- Do not run Stitch generation before P0 Product/Planning approval.
- Do not call or persist `fetch_screen_code`, `code.html`, SDK `getHtml`, `htmlCode.downloadUrl`, or equivalent HTML extraction before P1 Product/Planning approval.
- Do not create `po-*` Design aliases for this handoff path.
- Do not modify external platform/runtime repositories or external platform/runtime configuration.

## Required Evals

- Positive: Stitch MCP design handoff request triggers this rule skill.
- Negative: mobile implementation request does not trigger this rule skill.
- Negative: review-only design review request does not trigger this rule skill.
