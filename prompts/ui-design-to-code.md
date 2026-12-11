# UI Design to Code

## Trigger

Read this workflow when implementing a frontend page or component from a screenshot, Figma, mockup, or other existing visual reference.

Use `ui-design-to-code` as the implementation skill and `ui-design-validator` as the independent validation skill. When the implementation contains user-visible actions, add `ui-interaction-contract`; when the flow crosses FE/API/BE, add `cross-layer-contract`.

For frontend behavior, state, data-flow, or component architecture, also load `frontend.md`. The design workflow does not replace FE conventions or defect-prevention rules.

## Input

Design reference:

[ATTACH DESIGN / SCREENSHOT / FIGMA HERE]

Implementation target:

[PAGE / COMPONENT / FEATURE]

Additional requirements:

[OPTIONAL REQUIREMENTS]

## Scope

Implement the provided design in the existing frontend codebase.

Treat the design reference as the authoritative source for observable UI requirements. Do not rely on memory, generic UI conventions, or subjective visual similarity when the reference provides concrete information.

## Planning gate

When the user asks to plan a new UI from a screenshot/Figma/mockup, read `ui-design-plan.md`. Before creating an artifact, apply the existing-plan reuse gate in `AGENTS.md` and `autonomous-execution.md`: search by task/issue ID and requested UI scope, reuse a matching plan, and add the complete UI Design Breakdown to that same file. Create a new standalone `*.plan.md` only when no matching plan exists or the user requests materially different scope. The plan MUST include a row-by-row layout specification and a Markdown/ASCII wireframe derived from the reference. Do not treat a generic component checklist as a sufficient UI plan.

## Context gate

Before implementation:

1. Load `frontend.md` for FE implementation conventions and defect-prevention gates.
2. Inspect the target page/component and relevant existing FE patterns.
3. For Standard/High behavior changes, use the `Implementation Risk Contract` required by `AGENTS.md` / `reference-crosscheck.md`.
4. Load only interaction, cross-layer, runtime, or upstream skills whose triggers are active.

A screenshot, Figma, or mockup does not waive the approval gate. When the user asks for a plan or plan approval, wait for approval before editing. Approval authorizes the complete autonomous lifecycle in `autonomous-execution.md`; do not ask the user to separately request implementation, review, fixes, or tests. Skip the approval pause only when the user explicitly asks for direct implementation without a plan.

## Design extraction

Before code, create the mandatory Markdown UI Design Breakdown from `skills/ui-design-to-code/references/markdown-design-spec.template.md`, then create the machine-readable Design Contract. A field inventory alone is incomplete.

- If planning, embed the breakdown in `*.plan.md`. For direct implementation or extraction-only, save a standalone design Markdown artifact beside existing UI design docs (default folder: `docs/ui-designs/`; use a feature-specific filename with the .design.md suffix).
- Enumerate every visible row and item in order. Record each width as fraction + percentage + grid span/tracks, or `UNKNOWN`; preserve non-12-column layouts exactly.
- Record the semantic control (`Select`, `TextInput`, `DatePicker`, `DateTimePicker`, etc.) separately from the exact project component, import path, verified props, and real usage evidence.
- Inspect dependencies, component exports/types/implementations, and call sites. Never guess component APIs. Mark unavailable source `NOT INSPECTED`; if implementation was requested, stop and report `BLOCKED` until the target code can be inspected.

Then map the breakdown to the Design Contract:

- complete element IDs/types/order/parent and section hierarchy
- rows, columns, spans, same-row groups, and wrapping
- grid/flex containers and expected item order
- viewport, geometry, requirements, assumptions, and unknowns

For important or repeated layouts, prefer machine-readable constraints, for example:

```json
{
  "layout": {
    "rows": [
      { "items": [1, 1, 2, 1, 1, 2] }
    ]
  }
}
```

The Design Contract is the implementation input and validation baseline; it is not optional documentation.

## Implementation rules

- Preserve existing business logic and repository conventions.
- Reuse existing components where appropriate.
- Do not omit, merge, reorder, or invent UI elements unless explicitly required.
- Do not reinterpret a concrete layout merely because another layout looks visually similar.
- Preserve same-row and span relationships from the reference.
- Do not redesign the provided UI unless explicitly requested.
- Apply the FE defect-prevention gates from `frontend.md` for state, data flow, interaction, navigation, API boundaries, and UI behavior.

## Validation handoff

After implementation:

1. Pass the Design Contract and rendered implementation to `ui-design-validator`.
2. Use `ui-interaction-contract` only when user-visible interaction is in scope.
3. Use `cross-layer-contract` only when the flow crosses the FE/API/BE boundary.
4. Use browser/DOM/computed-style evidence when available.
5. Do not substitute a subjective visual inspection for structural validation.

A successful build, typecheck, or visual impression is not sufficient to declare design compliance.

If a requirement cannot be verified, report `UNKNOWN`, not `PASS`.

## Done

- [ ] `frontend.md` loaded for FE implementation work.
- [ ] Markdown UI Design Breakdown created with every row, width ratio, and semantic control.
- [ ] Every project component mapping has verified source evidence or is marked NOT INSPECTED/UNKNOWN.
- [ ] Design Contract extracted.
- [ ] Existing implementation patterns inspected.
- [ ] UI implemented without unrequested redesign.
- [ ] Applicable FE defect-prevention risks challenged before coding.
- [ ] `ui-design-validator` run when contract + observed evidence are available.
- [ ] Interaction/cross-layer validation loaded only when triggered.
- [ ] Structural and visual evidence reported.
