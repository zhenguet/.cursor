# PROJECT INIT — Integration Contract

## Trigger

Use when separate applications, services, components, or independently consumed modules need an agreed interface before implementation. Select this prompt only when a real integration boundary must be designed; ordinary internal calls do not need a separate contract document.

## Ownership

This file is the canonical owner of cross-application and integration-interface design for project initialization. Do not duplicate its detailed contract rules in stack-specific initialization prompts.

## Contract

Identify each distinct operation or message by the properties that make its contract different:

- HTTP: method + route + relevant version/parameters.
- GraphQL: operation name/type and input/output shape.
- RPC: service + method + version.
- Messaging: channel/topic + message type + schema version.
- File/CLI/module: format, command, public entry point, or interface + version.

Do not combine operations into one union shape merely because they share a model or implementation helper.

For each operation, define the applicable flow:

```text
Producer / caller
→ Input or message schema
→ Serialization / transport
→ Runtime validation
→ Consumer / handler
→ Output / acknowledgement
→ Errors, state changes, and side effects
```

Define only the directions that exist for the operation. A one-way event/message may have an input and no output; an output-only operation is valid when appropriate. Do not invent a response, acknowledgement, or error contract when the boundary does not provide one.

For every behavior-significant field or argument, define:

- name and semantic meaning
- type and constraints
- required/optional and nullable behavior
- enum values and defaults
- allowed/excluded status where an explicit input allow-list applies
- source of truth and producer
- owner and authorized update rule
- omitted/null/empty/clear/replace semantics where they differ

For collections, define only the semantics relevant to the operation: replacement, append, merge, deletion, ordering, pagination, filtering, or aggregation.

For failures and asynchronous behavior, define applicable error codes, retryability, timeout, delivery guarantees, ordering, idempotency, duplicate handling, and recovery behavior. Omit failure-response details when the operation has no meaningful producer-visible error contract; still document operational failure handling separately when needed.

For context and authorization, define tenant/workspace/account/environment/resource scope and permissions only when they affect the operation. Do not invent these concepts for projects that do not use them.

## Rules

1. Producers and consumers must implement the same approved contract.
2. Keep one canonical contract definition; avoid contradictory duplicate schemas.
3. Identify affected consumers before changing a contract.
4. Breaking changes require explicit approval, compatibility handling, or versioning.
5. UI screenshots and visual designs are not interface contracts.
6. Do not infer missing business semantics from implementation convenience.
7. Distinguish the caller/actor from the subject or owner of data when the domain defines them separately.
8. Identify the system of record for each relevant value; do not assume every project is server-authoritative or local-first.

## Verification

```text
Expected contract
↔ producer / caller
↔ transport or boundary
↔ consumer / receiver
↔ observable result
```

Compare field names, types, nullability, defaults, enums, validation, errors, state, and side effects only where the protocol defines them. Inspect actual runtime parsing/validation and consumer behavior when available; generated types and documentation alone are insufficient proof of runtime compatibility.

## Output

```text
## Integration Contract
Boundary / operation: ...
Protocol / version: ...
Producer / caller: ...
Consumer / receiver: ...
Input and output schemas: ...
Data provenance / ownership: ...
Errors / state / async effects: ...
Compatibility and rollout: ...
Producer verification: PASS/FAIL/UNKNOWN
Consumer verification: PASS/FAIL/UNKNOWN
Overall: PASS/FAIL/PARTIAL
```
