---
name: design-mobile-design-handoff
description: Use when Design must convert an approved mobile plan, requirement, PRD slice, or accepted canonical Figma source-transition package into an implementation handoff. This repo-local Codex adapter maps mobile-design-handoff to design-* naming and must produce objective UI/UX framing, DESIGN.md decision handling, screen/state matrix, UX acceptance, implementation constraints, and evidence without implementing app code. Exactly two Stitch options, Stitch HTML/image extraction, and dated design-pub-html publication are mandatory only when new Stitch exploration, Stitch generation, Stitch comparison, or Stitch extraction is actually in scope.
---

# Design Mobile Design Handoff

Use this Design adapter after Product/Planning has approved the requirement, PRD slice, or canonical source-transition package and before Mobile App Dev starts UI implementation.

## Source Crosswalk

- Local Codex skill: `design-mobile-design-handoff`
- Design source skill: `mobile-design-handoff`
- Design source skill page: `1373765661`
- Design SOUL page: `1373765702`
- Codex practice page: `1374290207`

The `design-*` slug is the required repo-local Codex adapter name for Design-owned Stitch handoff work.

## Required Inputs

- Approved requirement, PRD slice, Story, or bounded work unit.
- Target route, platform, user goal, known backend/API dependency, non-goals, and human-gate flags.
- Current `DESIGN.md`, canonical Figma file/node matrix or relevant Stitch link/project context, and expected evidence path.
- Selected design-system baseline manifest values: `design_system_baseline`, `design_md_source_path_or_url`, `design_md_hash_or_version`, `stitch_project_id_or_share_link`, `extends_existing_project`, `fork_reason`, `drift_check_result`, and `design_reviewer_verdict_path`.
- Requested publication date for `design-pub-html/<YYYY-MM-DD>/` only when Stitch extraction/publication is in scope; record the requested date separately from actual generation timestamp.
- Known implementation constraints for Expo Router, React Native primitives, NativeWind, semantic tokens, and stable testID needs.
- Product/Planning decision records for P0 and P1 when the workflow includes new Stitch generation or Stitch HTML extraction and has already passed either gate.

## Workflow

1. Load the accepted SoT and separate facts, assumptions, unknowns, non-goals, and open decisions.
2. Request the DESIGN.md decision before Stitch generation: `KEEP_EXISTING_DESIGN_MD`, `UPDATE_DESIGN_MD_REQUIRED`, or `BLOCKED_BY_DESIGN_SYSTEM_DECISION`. If the design system must change, block generation until the update decision is approved.
3. Reframe the requirement objectively in UI/UX terms: user goal, task flow, information architecture, navigation impact, hierarchy, interaction model, accessibility, and measurable acceptance signal.
4. Choose the design artifact level. ASCII is only for early flow alignment; do not approve implementation from text-only design. Use the accepted canonical Figma source when Product/Human has already selected Figma and no new exploration is in scope. Use Stitch for high-fidelity mobile design whenever a new layout, interaction, visual hierarchy, or Stitch comparison/extraction task is explicitly scoped.
5. For accepted canonical Figma handoffs with no new exploration, produce a reviewer-accessible Figma node inventory, route/state matrix, accessibility notes, implementation constraints, UX acceptance criteria, API/backend disposition, non-goals, and legacy Stitch disposition. Do not require exactly two new Stitch options, Stitch generation, HTML extraction, or dated HTML publication for that path.
6. Create the P0 Product/Planning approval packet before Stitch generation. It must explain the target requirement, why image and design artifacts are needed, what design decisions exactly two directions will explore, non-goals, expected evidence paths, requested date, DESIGN.md decision, and human-gate matrix.
7. Stop until Product/Planning records scope/evidence approval for the Design Stitch generation task. Valid P0 outcomes use existing Product/Planning readiness language: `READY_FOR_EXECUTION`, `NEEDS_REWORK`, `HUMAN_DECISION_REQUIRED`, or `BLOCKED_BY_RUNTIME_CAPABILITY`. Product/Planning approves scope, non-goals, evidence readiness, and human-gate routing only; Design still owns design quality.
8. Explain the Stitch execution order to the user before running Stitch.
9. Enhance the Stitch prompt before any Stitch tool call. Use structure, content, platform, information architecture, interaction states, and professional UI/UX terms; keep visual tokens in `DESIGN.md` instead of duplicating theme values in generation prompts.
   - Use a prompt template that cites the selected `DESIGN.md`, official source for Stitch requirements when an external tool rule is uncertain, and the target same Stitch project.
   - Continue in the same Stitch project whenever extending an approved design. If a new project is required, stop unless an approved fork and `fork_reason` are recorded.
   - Run a design-system drift check before handoff. Treat unapproved design-system drift as blocked until Design reviewer evidence exists.
10. Produce exactly two Stitch design directions, Option A and Option B, when new Stitch exploration/generation is in scope. Each option must cover all approved screens and default, loading, empty, error, and permission-denied states. Do not stop at one option and do not create a third option without a new approved requirement.
11. Use current `DESIGN.md` plus the selected design reference. For mobile handoff, translate visual intent to NativeWind, React Native primitives, and semantic tokens. Use shadcn-style component semantics only for Stitch HTML or optional web-console artifacts, never as a React Native implementation dependency.
12. Prefer Gemini 3.1 Pro, Pro, or Thinking mode as a best-effort Stitch model/mode request when the Stitch UI, MCP surface, or tool schema exposes model selection. If model selection is unavailable, record the requested model/mode, exposed tool capability, actual returned model/mode when available, and limitation in `manifest.json`.
13. After P0, fetch or save visual/image evidence only. Before P1, do not call or persist HTML extraction through `fetch_screen_code`, official ZIP `code.html`, SDK `getHtml`, `htmlCode.downloadUrl`, or equivalent screen metadata that stores HTML download paths.
14. Compare both visual options against PRD acceptance, five-state completeness, accessibility, route/API impact, implementation complexity, and evidenceability.
15. Create the P1 Product/Planning scope/evidence approval packet after generated visuals and before HTML extraction. It must include actual image/design artifact summary, artifact purpose and reason, PRD acceptance mapping, option comparison, Design-selected candidate and rationale, alternate rejection/defer reason, risks, open decisions, and human-gate matrix.
16. Stop until Product/Planning records P1 scope/evidence approval for the HTML extraction task with `READY_FOR_EXECUTION`. If Product/Planning returns `NEEDS_REWORK`, `HUMAN_DECISION_REQUIRED`, or `BLOCKED_BY_RUNTIME_CAPABILITY`, do not extract HTML.
17. After P1 approval only, extract both Stitch options as HTML using official ZIP `code.html` or Stitch MCP `fetch_screen_code`, and extract both option images through Stitch MCP `fetch_screen_image` when MCP is available.
18. Publish artifacts under project-root `design-pub-html/<YYYY-MM-DD>/`, including `option-a.html`, `option-a.png`, `option-b.html`, `option-b.png`, `manifest.json`, and `handoff.md`.
19. Build the handoff package. For canonical Figma handoffs, include Figma node links and verified state disposition. For Stitch handoffs, include P0/P1 decision links, Stitch links, selected-option HTML, and publication artifacts. All handoffs must include screen inventory, route impact, state matrix, accessibility notes, implementation constraints, UX acceptance criteria, evidence path, open decisions, and next responsible role.
20. Ask `design-reviewer` for read-only review before Mobile App Dev implementation starts when the handoff will drive code changes.

## Baseline And Stitch Continuity

The Design handoff must preserve design-system continuity.

Record these manifest fields before publication:

- `design_system_baseline`
- `design_md_source_path_or_url`
- `design_md_hash_or_version`
- `stitch_project_id_or_share_link`
- `extends_existing_project`
- `fork_reason`
- `drift_check_result`
- `design_reviewer_verdict_path`

Continue in the same Stitch project for extensions of an approved design. If the same Stitch project cannot be used, require an approved fork with `fork_reason`, `drift_check_result`, and `design_reviewer_verdict_path`.

Block design-system drift unless the drift is explicitly approved by Design reviewer evidence. External Stitch tool behavior must be checked against an official source when uncertain, and the prompt template must include the selected design-system baseline, target screen inventory, five states, non-goals, and handoff evidence path.

## Output

- Objective UI/UX requirement framing.
- DESIGN.md decision record: `KEEP_EXISTING_DESIGN_MD`, `UPDATE_DESIGN_MD_REQUIRED`, or `BLOCKED_BY_DESIGN_SYSTEM_DECISION`.
- P0 Product/Planning scope/evidence approval packet and decision before Stitch generation.
- P1 Product/Planning scope/evidence approval packet and decision before HTML extraction.
- Option comparison with exactly two options and selected-option rationale when new Stitch exploration/generation is in scope.
- Stitch handoff links, option HTML extraction from `code.html` or MCP fetch, option image extraction from `fetch_screen_image`, and dated publication package under `design-pub-html/<YYYY-MM-DD>/` when Stitch extraction/publication is in scope.
- Canonical Figma file/node links, source-priority disposition, and verified state matrix when an accepted Figma source-transition handoff is in scope.
- Screen inventory, five-state matrix, accessibility notes, implementation constraints, UX acceptance criteria, evidence path, open decisions, and next responsible role.

## Forbidden

- Do not implement mobile UI, backend APIs, migrations, test flows, release operations, or app runtime changes.
- Do not treat legacy Stitch output as canonical when Product/Human has accepted Figma as the current source of truth for the task.
- Do not approve implementation from text-only design when layout, interaction, or hierarchy is unresolved.
- Do not expand PRD scope, add decorative work, or change acceptance criteria without Product/Planning approval.
- Do not ask Product/Planning to approve Design quality or own the selected design option; it approves scope/evidence readiness and human-gate routing only.
- Do not run Stitch generation before P0 Product/Planning approval.
- Do not fetch, persist, or publish HTML before P1 Product/Planning approval, including `fetch_screen_code`, `code.html`, SDK `getHtml`, or `htmlCode.downloadUrl`.
- Do not expose tokens, API keys, credentials, `.env` values, or Google credentials in chat, files, evidence, or command output.
- Do not modify external platform/runtime repositories or external platform/runtime configuration.
- Do not create `po-*` Design aliases for this handoff path.

## Required Evals

- Positive: approved mobile requirement requiring Stitch handoff triggers this skill.
- Negative: Mobile App Dev implementation request does not trigger this skill.
- Negative: review-only design review request does not trigger this skill.
