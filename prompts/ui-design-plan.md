# UI Design Planning

## Trigger

Read this workflow when planning a new frontend page/component from a screenshot, Figma, mockup, wireframe, or explicit UI layout requirements.

For UI implementation, this workflow feeds `ui-design-to-code.md`; the resulting plan is the implementation handoff artifact.

## Goal

Produce a standalone Markdown implementation plan that lets another agent implement the UI without reopening the original design to infer basic layout structure.

The plan MUST convert the visual reference into explicit, testable layout constraints. Do not write a generic component checklist.

## Universal requirement coverage

Before drafting the UI plan, load prompts/requirement-traceability.md and complete its source inventory, atomic requirement ledger, bidirectional requirement↔TODO audit, and pre-approval plan-completeness review. The visual reference is authoritative for observable layout/visual constraints; it does not automatically define business rules, data ownership, API semantics, permission behavior, persistence, or error handling. Inventory and reconcile the additional applicable user instructions, issue/specification, product decisions, interface contracts, and existing implementation evidence.

The UI Design Breakdown is the UI-specific expansion of the generic requirement ledger, not a replacement for it. Every in-scope UI requirement must map to a task TODO and verification. Do not classify a UI requirement as out of scope because the data source or behavior is owned by another stack/repository; record the local work and external dependency separately.

## Required output artifact

Before creating a plan, apply the existing-plan reuse gate in `AGENTS.md` and `autonomous-execution.md`: search by exact task/issue ID and requested UI scope, then reuse the matching plan file and preserve its task TODOs/check state. If the existing plan lacks the UI Design Breakdown, add it to that same plan. Do not create a duplicate `*.plan.md` for an already-planned task. Create a standalone Markdown implementation plan only when no matching plan exists or the user explicitly requests materially different scope:



`<feature-name>.plan.md`

Use the repository's existing planning directory when one exists. If no convention exists, use:

`docs/plans/ui/<feature-name>.plan.md`

The plan MUST contain:

1. Design reference
2. Target page/component
3. Visible element inventory
4. Exact section hierarchy
5. Exact row-by-row layout specification
6. A Markdown wireframe derived from the design
7. Grid/Flex constraints
8. Same-row / From-To grouping constraints
9. DOM/component hierarchy proposal
10. Existing implementation references and exact UI component mapping (symbol, import path, props, call-site evidence)
11. Business logic / binding preservation constraints
12. Responsive behavior when determinable
13. UI Design Contract mapping
14. Verification checklist
15. Unknowns / assumptions
16. Authoritative UI requirements with requirement IDs and explicit In scope / Out of scope registers
17. Requirement Source Inventory, Requirement Traceability Matrix, and Plan Completeness Review from `requirement-traceability.md`
18. Agent Execution TODO, Review / Fix / Test Cycles, and Verification Evidence blocks from `autonomous-execution.md`

The Out of scope register MUST list adjacent redesigns, UX polish, refactors, unrelated defects, and speculative enhancements unless required by an explicit approved requirement.

Copy the complete TODO, cycle log, and verification evidence blocks from `autonomous-execution.md` without changing their IDs or required evidence labels. Mark T01–T03 checked only after plan preparation is complete; keep T04–T12 unchecked until each action is actually completed.

## Mandatory row width specification

The Markdown breakdown MUST make the width of every row item explicit. Ratios are relative to the usable width of that row's parent container:

| Width | Percent | 12-column span |
|---|---:|---:|
| `2/3` | `66.67%` | `8/12` |
| `1/2` | `50%` | `6/12` |
| `1/3` | `33.33%` | `4/12` |
| `1/4` | `25%` | `3/12` |
| `1/6` | `16.67%` | `2/12` |
| `1/1` | `100%` | `12/12` |

Use exact fractions/percentages for non-12-column layouts (e.g. five equal cells are `1/5 = 20%` and `repeat(5, minmax(0, 1fr))`). Never coerce such layouts to approximate spans. State whether the ratio is the field-group width or an internal label/control split. The row's spans must be consistent; mark unmeasurable ratios `UNKNOWN` rather than guessing.

For **each row**, provide an ordered table with: UI ID, label/content, visible control, width fraction, percentage, grid span/tracks, same-row/wrap behavior, and notes. Then draw the same row in Markdown/ASCII so the allocation can be reviewed visually.

## Mandatory project component mapping

Every visible control MUST have two distinct classifications:

1. **Semantic control** — what the reference shows (`TextInput`, `NumberInput`, `Select`, searchable `Combobox`, `DatePicker`, `DateTimePicker`, `DateRangePicker`, `Checkbox`, `RadioGroup`, `Switch`, `Textarea`, `Button`, `Table`, `Pagination`, `Modal`, etc.).
2. **Existing project component** — the exact component symbol actually available in the target frontend repository.

Inspect the target project's package dependencies, component directories, export barrels, prop/type definitions, component implementation, and real call sites before naming a project component. Record exact import path/export, verified props/composition, a usage reference, and decision: `REUSE`, `EXTEND`, `NEW`, or `UNKNOWN`. A matching identifier from search results alone is not enough evidence.

Do not treat a date-only calendar input as DateTimePicker. Do not treat every dropdown as a simple Select if the screenshot shows search, hierarchy, or async selection. Preserve a From–To range as one horizontal group when shown. When the target project is unavailable, write `NOT INSPECTED`; never invent a library, symbol, prop, or import path.

Read `skills/ui-design-to-code/references/markdown-design-spec.template.md` for the exact output structure and detailed inspection rules.

## Design extraction rules

Treat the supplied design image/Figma/mockup as authoritative for observable UI structure.

Extract, explicitly:

- every visible field/control/button/tab
- visual order
- grouping
- section boundaries
- row membership
- column membership
- column/row spans
- same-row relationships
- From-To relationships
- approximate width proportions when visually determinable
- alignment rules
- important gaps/padding
- controls that must never wrap
- controls that may wrap
- viewport dimensions when known

Never replace an observed layout with a generic `grid-cols-3`, `space-between`, or auto-wrap interpretation merely because it is simpler.

When the reference is ambiguous, record the ambiguity as `UNKNOWN` or `ASSUMPTION`; do not silently invent a layout.

## Mandatory wireframe

The plan MUST contain a human-readable Markdown/ASCII wireframe.

The wireframe is a structural representation, not an artistic recreation. It must make row/column relationships obvious to an implementation agent.

Example:

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ 検索条件                                                                     │
├────────────────────┬──────────────────────┬──────────────────┬───────────────┤
│ 対象年月            │ 発注先名              │ 発注先コード       │ 発注担当部署    │
│ [📅 YYYY/MM]       │ [________________]  │ [▼ code]         │ [▼ 部署]       │
│                    │                      │                  │ 発注担当者 [▼] │
├────────────────────┼──────────────────────┼──────────────────┤               │
│ 発注番号            │ 発注日               │ 発注金額           │               │
│ [____________]     │ [📅 From] ~ [📅 To] │ [From] ~ [To]    │               │
├────────────────────┼──────────────────────┼──────────────────┤               │
│ 検収番号            │ 検収日               │ 検収金額           │               │
│ [____________]     │ [📅 From] ~ [📅 To] │ [From] ~ [To]    │               │
├────────────────────┼──────────────────────┼──────────────────┤               │
│ 工事注文書 送信状況   │ 検収明細通知書 送信状況   │ 支払通知書 送信状況 │               │
│ [▼]                │ [▼]                  │ [▼]              │               │
├────────────────────┼──────────────────────┼──────────────────┤               │
│ 検収状況            │ 請書受領状況            │ 完了報告書受領状況 │               │
│ [▼]                │ [▼]                  │ [▼]              │               │
├────────────────────┼──────────────────────┼──────────────────┤               │
│ 表示順1             │ 表示順2               │ 表示順3            │               │
│ [▼ field] ○昇順 ○降順│ [▼ field] ○昇順 ○降順 │ [▼ field] ○昇順 ○降順│               │
└────────────────────┴──────────────────────┴──────────────────┴───────────────┘

[検索] [CSV出力] [工事注文書を再送信]                         表示件数 [20件 ▼]

[発注] [検収] [支払]
┌──────────────────────────────────────────────────────────────────────────────┐
│ table header ...                                                             │
└──────────────────────────────────────────────────────────────────────────────┘
```

The actual wireframe MUST be adapted to the supplied design. Do not copy the example literally.

For layouts with precise grid spans, add a machine-readable layout matrix beside the wireframe, for example:

```text
Search row 1:  [対象年月:1] [発注先名:1] [発注先コード:1] [担当部署+担当者:1]
Search row 2:  [発注番号:1] [発注日:1] [発注金額:1]
Search row 3:  [検収番号:1] [検収日:1] [検収金額:1]
Search row 4:  [工事注文書送信状況:1] [検収明細通知書送信状況:1] [支払通知書送信状況:1]
Search row 5:  [検収状況:1] [請書受領状況:1] [完了報告書受領状況:1]
Search row 6:  [表示順1:1] [表示順2:1] [表示順3:1]
```

## Component/DOM plan

For every major section, define the intended hierarchy. Use verified component symbols from the target project when possible; keep semantic control labels separate from source component names. Include the per-control mapping table required above.


```text
Page
├── SearchSection
│   ├── SearchRow1
│   │   ├── TargetMonth
│   │   ├── SupplierName
│   │   ├── SupplierCode
│   │   └── OrderingStaffGroup
│   ├── SearchRow2
│   │   ├── OrderNumber
│   │   ├── OrderDateRange
│   │   └── OrderAmountRange
│   └── ...
├── ActionToolbar
└── DataTabs + Table
```

Use exact project component symbols only when verified by source evidence. Otherwise mark the mapping `NOT INSPECTED` or `UNKNOWN`. A descriptive proposed name may be shown only when clearly labelled `PROPOSED`; never present it as an existing component.

## Layout contract

Every important layout relationship MUST be stated as a constraint.

Examples:

- `OrderDateRange` is one horizontal block containing From, `~`, and To.
- From/To controls MUST NOT become separate grid rows at the reference desktop viewport.
- Search rows MUST preserve the visual row boundaries from the design.
- `表示順1/2/3` are three equal horizontal groups.
- Each sort radio group stays adjacent to its corresponding select.
- Toolbar action buttons share one horizontal row and remain left-aligned.
- `表示件数` is right-aligned within the toolbar row.
- Tabs appear immediately above the table header.

Prefer explicit CSS/Grid terminology:

```text
display: grid
grid-template-columns: ...
grid-template-rows: ...
column-span: ...
same-row group: ...
display: flex
flex-direction: row
flex-wrap: nowrap
```

Do not mandate exact pixel values unless they can be established from the reference or existing design system.

## UI Design Contract mapping

Map the plan to `contracts/ui-design-contract.schema.json`.

At minimum identify:

- element IDs/types
- order
- parent section
- row/column
- columnSpan/rowSpan
- grid/flex containers
- sameRowGroups
- expectedItemOrder
- reference viewport

The implementation agent should be able to turn this section directly into the machine-readable Design Contract before coding.

## Existing implementation references

Inspect the target page/component and one structurally relevant peer.

Record:

| Reference | Purpose | Reuse | Do not copy |
|---|---|---|---|
| path | existing layout/component pattern | ... | ... |

Preserve:

- existing data binding
- hooks/state behavior
- validation
- API contracts
- event handlers
- existing shared components

Unless the requirement explicitly changes them.

## Verification checklist

The implementation agent MUST verify:

- [ ] Every visible design element exists.
- [ ] No unrequested visible elements were added.
- [ ] DOM order matches the plan.
- [ ] Parent/child hierarchy matches the plan.
- [ ] Every specified row contains exactly the planned groups.
- [ ] From/To pairs remain on one horizontal row.
- [ ] `~` remains between From and To.
- [ ] Required grid spans match.
- [ ] No unexpected wrapping occurs at the reference viewport.
- [ ] Toolbar buttons share one row.
- [ ] Result-count control is aligned to the right.
- [ ] Tabs sit directly above the table.
- [ ] Existing data binding and business logic remain unchanged unless explicitly requested.
- [ ] Structural evidence is collected with DOM/computed-style inspection where available.
- [ ] Unknown requirements remain marked `UNKNOWN`, not assumed `PASS`.

## Handoff

The implementation agent should read the existing or newly created `*.plan.md` first, then:

1. inspect the target code
2. create/update the machine-readable UI Design Contract
3. implement the layout
4. render/inspect the page
5. validate against the contract
6. correct structural mismatches
7. report remaining UNKNOWN items

The plan is an implementation contract, not merely a task summary.
