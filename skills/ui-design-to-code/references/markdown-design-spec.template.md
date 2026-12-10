# Markdown UI Design Breakdown Template

This reference defines the mandatory Markdown artifact produced from a supplied screenshot, Figma frame, or visual mockup.

## Output rule

- When the task includes a UI implementation plan, put the complete breakdown in that `*.plan.md` under `## Markdown UI Design Breakdown`. Do not create a second file with duplicated content.
- When the user asks only to convert/extract the design, create a standalone `*.design.md` using this template. Save it beside existing UI design/planning docs; if no convention exists, use `docs/ui-designs/<feature>.design.md`.
- For direct implementation without a plan, or design-extraction-only requests, create the standalone `*.design.md` before proceeding. Save it beside existing UI design/planning docs; if no convention exists, use `docs/ui-designs/<feature>.design.md`.
- The Markdown breakdown is a required intermediate artifact before implementation. It must be detailed enough that another engineer can reconstruct the visible rows, grouping, widths, and controls without guessing from the screenshot again.
- Keep the uploaded/linked design as the source of truth. Do not redesign or add fields.

## Width rules

1. Report each item's width relative to the usable width of its **parent row/container**, not the entire viewport. State whether the width refers to the whole field group or only the control inside it.
2. For regular layouts, use a 12-track grid where it represents the design exactly:

| Width in row | Percentage | 12-track span |
|---|---:|---:|
| `2/3` | `66.67%` | `8/12` |
| `1/2` | `50%` | `6/12` |
| `1/3` | `33.33%` | `4/12` |
| `1/4` | `25%` | `3/12` |
| `1/6` | `16.67%` | `2/12` |
| `1/1` | `100%` | `12/12` |
3. Each row's item spans should add to `12/12` (or `100%`) when the row uses a 12-track grid. Gaps are separate; do not count gaps as item width.
4. When the design uses a non-12-column relationship (for example, five equal columns), preserve the exact ratio such as `1/5 = 20%` and state the actual track definition, e.g. `repeat(5, minmax(0, 1fr))`. Do not round it to an incorrect 12-track span.
5. For nested controls, record both levels when visible: e.g. `Field group = 1/2 of row`; within it `label = 1/3`, `input = 2/3` only when that inner split is supported by the design.
6. If a screenshot does not allow a reliable width estimate, write `UNKNOWN` and explain what is missing. Never assign a ratio merely to make the row total 100%.
7. Record whether a row is fixed/no-wrap, may wrap, or has viewport-specific behavior. Only mark behavior visible in the reference or explicitly specified by the user.

## Control classification

Classify what is visually present separately from the component used by the project.

| Visual pattern | Semantic control type to record | Important distinction |
|---|---|---|
| Single-line text field | `TextInput` / text input | Do not infer number/search behavior from its appearance alone. |
| Numeric field | `NumberInput` | Record unit, precision, and formatting only when shown or specified. |
| Dropdown | `Select` | Record single/multi-select and searchability only when evidenced. |
| Searchable dropdown | `Combobox` / searchable select | Do not downgrade it to a plain select. |
| Calendar date field | `DatePicker` | Date only; do not call it DateTime. |
| Date + time field | `DateTimePicker` | Both date and time are part of the value. |
| From–To pair | `DateRangePicker` or two date controls in one group | Preserve the single-row grouping and separator. |
| Multiline field | `Textarea` | Preserve visible row count/resizing behavior when known. |
| Tick box | `Checkbox` | Do not confuse with a mutually exclusive radio group. |
| One-of-many choices | `RadioGroup` | Record selected/default state when visible. |
| On/off setting | `Switch` | Distinguish persistent toggle from checkbox semantics. |
| Action | `Button` | Record label, variant/importance, icon, and enabled/disabled state when visible. |
| Data grid | `Table` / project data-grid component | Record columns, order, actions, empty state, sort, and pagination. |
| Page navigation | `Pagination` | Record page size, current page, and placement when visible. |
| Dialog/overlay | `Modal` / `Dialog` | Distinguish modal from drawer/popover. |
| Status label | `Badge` / status tag | Record visible text and status color only when discernible. |

These are semantic categories, not assumed project component names. The project component must be discovered in source code.

## Required Markdown structure

Copy this structure and replace all placeholders. Keep every visible UI item; do not collapse repeated fields into one row.

````markdown
# <Page / Screen name>

## 1. Source and page context
- Design reference: <file/link>
- Target page/component: <route or component>
- Viewport: <width × height, or UNKNOWN>
- Confidence: <what can be read / what is unclear>

## 2. Page structure
- Breadcrumb/header:
- Main sections in visual order:
- Main content width/alignment:

## 3. Markdown wireframe

### <Section name>

ROW 01 — <row purpose> — <fixed/no-wrap | may-wrap | UNKNOWN>

| Position | Element / label | Visible control | Width in row | Grid span / tracks |
|---:|---|---|---:|---|
| 1 | <label> | <TextInput / Select / DatePicker / ...> | <1/2 = 50%> | <6/12> |
| 2 | <label> | <control> | <1/2 = 50%> | <6/12> |

```text
┌─────────────────────────────────────────────────────────────────┐
│ ROW 01                                                          │
│ [6/12 — Label A + TextInput] [6/12 — Label B + Select]          │
└─────────────────────────────────────────────────────────────────┘
```

Repeat ROW 02, ROW 03, ... in exact visual order. Create separate sections for tables, tabs, action bars, and dialogs.

## 4. Row-by-row field specification

| ID | Section | Row | Order | Label / content | Semantic control | Required | Width of group | Inner control width | Behavior / note | Confidence |
|---|---|---:|---:|---|---|---|---|---|---|---|
| UI-001 | <section> | 1 | 1 | <label> | TextInput | <yes/no/UNKNOWN> | 1/2 (50%) | 2/3 of group | <visible note> | REQUIREMENT |

## 5. Project component mapping

| UI ID | Semantic control | Existing project component | Exact import path / export | Existing usage evidence | Relevant props / composition | Decision |
|---|---|---|---|---|---|---|
| UI-001 | TextInput | <exact symbol, not guessed> | <source path> | <peer file + line/usage> | <verified API> | REUSE / EXTEND / NEW / UNKNOWN |

## 6. Layout and responsive constraints
- Container/grid definition:
- Same-row groups:
- Column/row spans:
- Gaps/alignment:
- No-wrap requirements:
- Responsive changes actually shown:

## 7. Behavior and visible states
- Defaults/readonly/disabled:
- Required/validation/helper/error:
- Empty/loading/error state:
- Table sort/filter/pagination:
- Button action/confirmation/modal:

## 8. Unknowns and assumptions
- REQUIREMENT — directly visible or explicitly specified:
- ASSUMPTION — inferred, with reason:
- UNKNOWN — cannot be determined:
````

## Project component discovery procedure

Before filling `Project component mapping`, inspect the actual target project:

1. Confirm the target repository and frontend package. Read `package.json`, UI-library dependencies, theme/provider setup, and component export barrels.
2. Search for the semantic component and close variants in the source tree (for example `Input`, `TextField`, `Select`, `Combobox`, `DatePicker`, `DateTimePicker`, `DateRangePicker`, `FormItem`, `Pagination`).
3. Open candidate component implementations, TypeScript prop types, exports, and at least one real call site. A search hit or component name alone is not sufficient evidence.
4. Map the design control to the closest existing component whose semantics and API actually match. Record exact symbol, import path, required props, controlled/uncontrolled pattern, and wrappers.
5. Use `REUSE` when the existing component matches; `EXTEND` when a small in-scope capability gap exists; `NEW` only when no suitable component exists; `UNKNOWN` when repository evidence is unavailable.
6. If the target project/repository is not available, leave the project component as `NOT INSPECTED`. Do not substitute a component from another project, invent an import path, or assume a UI library.

Special checks:

- A date-only input must map to the project's date component, not a datetime component. A control with both date and clock/time fields is a datetime control.
- A visual dropdown may be a select, searchable combobox, tree select, or async select. Inspect behavior and project usage before choosing.
- A date range may be one project component or a composed pair. Preserve the design's From–To relationship either way.
- Preserve form wrappers, validation integration, value types, nullability, formatting, timezone handling, and existing design tokens.
- Do not add a new component/dependency just because its name resembles the visual control.

## Example cues from the supplied company-management Markdown

The attached company-management example demonstrates why row ratios need to be explicit:

- The corporate identifier section has five equal fields: each is `1/5 = 20%`; represent it as five equal tracks, not a rounded 12-grid span.
- The current/proposed/effective credit section has three equal columns: each is `1/3 = 33.33% = 4/12`.
- The four action buttons form one horizontal action bar. Preserve one row; use `1/4` each only if the reference confirms equal widths.
- The credit-history table has ten ordered columns. Preserve every column and action; mark exact column widths `UNKNOWN` unless the image provides enough geometry to estimate them.
- `有効開始日` is visibly date-only in the example; do not label it DateTime merely because it has a calendar icon.
- This example does not identify the consuming application's component library. Its project component names/import paths must be filled only after source inspection.

## Quality gate

Do not start implementation until:

- Every visible item is listed once with a stable ID.
- Every visual row is represented separately and in order.
- Every field group has a width ratio or an explicit `UNKNOWN`.
- Row totals/grid tracks are internally consistent.
- Every visible control has a semantic type.
- Every project component mapping has source evidence, or is explicitly `NOT INSPECTED` / `UNKNOWN`.
- Assumptions and unknowns are separated from requirements.