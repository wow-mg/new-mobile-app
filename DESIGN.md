# DESIGN.md

> **Owner**: Design agent.
> **Visual source decision**: DEC-022 Figma canonical design SoT supersedes DEC-021 for the accepted current app/admin source transition. The app Figma V3 32-screen cohort is the canonical visual source; V2 is retained archive/history only; Stitch artifacts are legacy/reference unless Product/Planning explicitly scopes new Stitch exploration or extraction.
> **Repo token contract**: This file remains the repo-local design-system and implementation-token contract for NativeWind, React Native primitives, semantic tokens, and any future approved admin runtime.
> **Sync rule**: When mobile semantic tokens are changed, update this file and the corresponding CSS variable values in `apps/mobile/global.css` together in the same PR. Admin/dark-surface tokens must use a separate approved namespace and runtime boundary; do not force mobile light tokens and admin dark tokens into one global token block.
> **Reference**: `docs/design-references/` contains a vendored copy of awesome-design-md for DESIGN.md authoring examples (MIT, see LICENSE and NOTICE); runtime and skills do not consume this corpus.

---

## Decision Log

### DEC-022 Figma Canonical Design SoT

Status: accepted for the TASK-5.11.10.1 source-transition handoff.

- App visual source: Figma file `vKxjIXGkiL3KNYPSorlV8j`, current V3 32-screen cohort, status `CANONICAL_VISUAL_SOT`.
- App V2 source: retained historical/archive reference, status `HISTORICAL_RETAINED_REFERENCE_NO_DELETION`.
- Admin visual source candidate: Figma file `FLHWFBplGJrtpGpzrje6XP`, limited to the verified 19 `대회운영 /` screens until Product/Planning approves any broader admin scope.
- Stitch source: legacy/reference/comparison only for this accepted transition. New Stitch generation, exactly-two Stitch options, HTML extraction, and dated `design-pub-html/<YYYY-MM-DD>/` publication are required only when a future Product/Planning-approved task explicitly scopes new Stitch exploration, Stitch comparison, or Stitch extraction.
- App Figma component fact: the verified app V3 source has 0 component definitions and 0 component instances. This is not a Design gap by itself; Mobile App Dev and Architecture must derive RN shared-component boundaries from repeated frame patterns without changing copy, route, state, behavior, or contracts.

### DEC-021 Stitch-Only Authoring

Status: superseded for current canonical app/admin source-transition work.

DEC-021 is retained as project history. Its Stitch-only origin and HTML publication requirements still apply to tasks that explicitly create, extend, compare, extract, or publish Stitch artifacts. It no longer blocks an accepted canonical Figma handoff where Product/Human has already selected Figma V3 and no new design exploration is in scope.

---

## Design System

This file defines the semantic design tokens used across `apps/mobile` (NativeWind + CSS variables) and, when present, any approved web/admin runtime. It is not the canonical visual authoring surface for the current accepted app V3 handoff; the verified Figma V3 32-screen cohort is.

This is a template repository. No customer brand values are hardcoded here. Token values below are neutral defaults that must be replaced at project scaffolding time when a customer design system is confirmed.

### Semantic Tokens

The following tokens are defined as CSS custom properties in `apps/mobile/global.css` under `:root`, then exposed to Tailwind CSS v4 through the CSS-first `@theme` block. Values use HSL channel notation compatible with Tailwind CSS / NativeWind.

| Token | CSS Variable | Default Value (HSL channels) | Meaning |
|-------|-------------|------------------------------|---------|
| Background | `--background` | `0 0% 100%` | Page / screen background |
| Foreground | `--foreground` | `222 47% 11%` | Primary text color |
| Primary | `--primary` | `221 83% 53%` | Primary action / brand color |
| Primary Foreground | `--primary-foreground` | `210 40% 98%` | Text on primary background |

Usage in Tailwind CSS v4 / NativeWind:

```css
@theme {
  --color-background: hsl(var(--background));
  --color-foreground: hsl(var(--foreground));
  --color-primary: hsl(var(--primary));
  --color-primary-foreground: hsl(var(--primary-foreground));
}
```

Apply via className: `bg-background`, `text-foreground`, `bg-primary`, `text-primary-foreground`.

### Updating Tokens

When a project design system is confirmed:

1. Replace the HSL values in this table with the confirmed mobile brand values.
2. Update the corresponding `--variable` values and `@theme` mappings in `apps/mobile/global.css` to match.
3. If an approved admin or console runtime is included, update its scoped token namespace in the owning runtime files instead of overloading the mobile `:root` values.
4. Commit all token-contract files in the same PR.

Do not update one token contract without the others. Drift between `DESIGN.md` and implementation token files is a defect.

---

## Authoring Guide

For accepted canonical Figma handoffs:

1. Use read-only Figma evidence: file key, node IDs, renders, frame dimensions, prototype metadata, component/instance facts, and reviewer-accessible node links.
2. Record the screen inventory, route/state mapping, accessibility notes, implementation constraints, UX acceptance criteria, API/backend disposition, non-goals, and required reviewer evidence in the work-unit `01-design/` package.
3. Do not invent missing loading, empty, error, permission, responsive, or prototype states. Record absent states as blockers, owner-approved N/A candidates, or implementation constraints with owner and evidence requirement.
4. Do not write to Figma, generate Stitch, extract HTML, publish `design-pub-html`, implement app/API/contracts, install dependencies, merge, deploy, or perform provider/production actions unless a separate approved task explicitly scopes that action.

For new Stitch exploration, Stitch comparison, or Stitch extraction tasks:

1. Preserve Product/Planning P0 before Stitch generation and P1 before HTML extraction.
2. Generate exactly two Stitch options only when new design exploration/generation is in scope.
3. Extract and publish Stitch HTML/images only after the required approval gate for that Stitch task.
4. Treat Stitch output as legacy/reference when it conflicts with an accepted canonical Figma source unless Product/Planning and Design reviewer record a new disposition.

For DESIGN.md format examples and brand-specific reference implementations, see `docs/design-references/` (vendored awesome-design-md, MIT).
