# MULTI-SOURCE STATE (REVIEW & IMPLEMENT)

Read this file when a changed flow reads, merges, or chooses between multiple sources for the same logical field/value at a user-action boundary (especially submit, save, search, command execution, or persistence).

Applies across frontend, backend, CLI, and service workflows. Do not tie checks to a specific screen, field name, or feature.

Do not require this prompt merely because multiple variables or copies exist. It applies only when the same logical value can be supplied by multiple sources and the choice can change the action's observable result.

---

## SOURCE-OF-TRUTH GATE

Before deciding which value wins, establish the source precedence from the authoritative specification, API/command contract, data ownership rule, or confirmed existing behavior.

Record for each affected field:

```text
Logical field:
Primary source:
Secondary source(s):
Authoritative source at action time:
Meaning of absent:
Meaning of present-empty / clear:
Meaning of present-value:
Conflict rule:
Evidence:
```

Do not assume that the "secondary" source is newer or more authoritative merely because it is read closer to submit time. Do not assume the primary source always wins either.

If the authoritative source or conflict rule cannot be established, mark it `UNKNOWN / SPEC_GAP` and stop before implementing a precedence rule that changes behavior. Do not infer product intent from variable names, truthiness, or a convenient fallback.

---

## CORE SEMANTICS

At the action boundary, distinguish these states whenever the data type or protocol supports them:

| Source state | Meaning to establish | Failure to avoid |
|---|---|---|
| **Absent** (undefined, omitted key, source unavailable) | No value was supplied by that source. Apply the documented fallback only if one exists. | Treating absent as an explicit clear, or silently selecting an undocumented fallback. |
| **Present, empty** (empty string, empty list, null, explicit clear marker) | May mean clear, empty result, unknown, or invalid input depending on the contract. Preserve the distinction the protocol defines. | Replacing an intentional clear with a stale value through a falsy fallback. |
| **Present, non-empty** | Candidate value from that source. Its precedence is determined by the source-of-truth contract. | Assuming it wins without establishing authority, or discarding it through an implicit default. |
| **Unavailable / failed / stale** | Source did not provide a trustworthy current value. Determine whether the action must wait, fail safely, recompute, or use a documented fallback. | Treating failure or stale data as a valid empty/default value. |

**Anti-pattern:** using falsy checks (`!x`, `x || fallback`, `x ? x : fallback`) to mean "no override" when empty values have a distinct contract meaning.

Use explicit presence checks or a discriminated representation when `undefined`, `null`, empty, and failure must remain distinct.

---

## REVIEW CHECKLIST (ACTION BOUNDARY)

Trace the full path:

```text
control / caller
→ all candidate sources
→ validation / normalization
→ precedence decision
→ payload / command / persistence operation
→ observable outcome
```

For each merged field, verify every applicable case:

| Scenario | Expected behavior |
|---|---|
| Authoritative source has a new value while another source is stale | The contract-defined authoritative value is used. |
| Authoritative source explicitly clears the value | Clear is preserved; stale fallback is not restored unless the contract explicitly defines that fallback. |
| Optional source is absent | The documented fallback is used, or the action remains unresolved/blocked if no fallback exists. |
| Source is unavailable, failed, or still loading | The action follows the documented wait/block/recompute/fail-safe behavior. |
| Sources disagree or one belongs to a different owner/actor/context | The documented ownership and precedence rule is preserved; no identity substitution occurs. |
| Only some fields use a secondary source | Precedence is resolved per field; no cross-field fallback or accidental object spread. |
| User triggers the action immediately after an edit/clear | The action observes the correct action-time value without assuming a debounce or render has completed unless the contract requires it. |
| A newer request/context replaces an earlier source | A late stale result cannot overwrite the current authoritative value. |

When this prompt applies, explicitly answer:

- Where can present-empty be mistaken for absent?
- Can a stale or failed source be selected as if it were current?
- Is source precedence supported by contract evidence?
- Was the action path traced end-to-end?

---

## IMPLEMENTATION

When adding or changing merge-at-action behavior:

1. Encode source presence separately from the value when the contract distinguishes absent, empty, clear, and failure.
2. Implement precedence as explicit branches derived from the approved source-of-truth rule.
3. Validate/normalize each source before merging when the contract requires it.
4. Keep per-field precedence explicit; avoid broad spreads that allow unrelated fields to overwrite one another.
5. Synchronize primary state after resolution only when the product contract and existing repository pattern require it.
6. If the authoritative source is asynchronous, prevent the action from consuming incomplete state by disabling/blocking, awaiting it, or recomputing the authoritative value at action time according to the contract.

### Frontend

- Type optional presence explicitly (for example, `T | undefined`) only when that representation faithfully expresses the contract.
- Use a discriminated union or explicit presence flag when empty/null/clear/error are semantically distinct.
- Do not rely on a React render/debounce cycle to make action-time state current unless that timing is part of the contract.

### Backend / CLI / service

- Distinguish omitted request fields from explicit null/empty/clear values where the protocol does.
- Verify whether a prior persisted value, caller context, authenticated actor, record subject, cache, or request body is authoritative for each field.
- Never substitute caller identity for resource ownership/assignment without an explicit rule.

---

## TESTING

When tests are in scope, cover every distinct contract branch that can change the outcome. At minimum, where applicable:

- authoritative source present and another source stale;
- explicit empty/clear versus stale value;
- source absent and documented fallback;
- source unavailable/failed/pending;
- conflicting source ownership or scope;
- newer request replacing older request;
- immediate action after edit/clear.

Do not force all scenarios into every feature. Choose tests from the actual source matrix. Do not encode an assumed precedence rule merely to make a test pass.

---

## REPORTING

When this prompt applies, report:

- **Multi-source state:** checked / not applicable
- Sources and owners:
- Authoritative source per field:
- Absent / empty / clear / failure semantics:
- Conflict rule and evidence:
- Scenarios verified: list IDs or N/A with reason
- UNKNOWN / SPEC_GAP:
- Finding, if any: file + symbol/line + failed scenario
