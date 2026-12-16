# STATE AND CONTROL-FLOW CORRECTNESS

## Trigger

Load this prompt for implementation and review whenever behavior depends on mutable state, effects/watchers, callbacks, events, asynchronous work, retries, refresh/reload, subscriptions, timers, jobs, or resource lifecycles. It applies across languages, frameworks, repositories, and application types.

This is a cross-stack correctness procedure, not a React-only style guide. The selected domain prompt still owns stack-specific conventions. `AGENTS.md` owns global scope/risk/approval policy; `review-output-baseline.md` owns finding severity and review output.

## Core principle

**State represents facts or meaningful lifecycle information. Commands perform actions.** Do not use a piece of state as an indirect command channel when the operation can be invoked directly or through the framework's native command/invalidation API.

A trigger-only state value is a counter, epoch, nonce, timestamp, boolean toggle, or other value whose only purpose is to change so that an effect, watcher, subscription, or render-driven callback runs again. Examples include `fetchEpoch`, `refreshCounter`, `retryNonce`, and `forceUpdate` when they have no domain meaning.

A state-driven effect is not inherently incorrect. Keep effects, watchers, event middleware, reducers, or state-machine transitions when they represent real dependencies or the framework's established command/effect boundary. In declarative architectures, route work through the native event/command mechanism. The target is a synthetic value with no independent meaning that exists only to make another layer run again—not the architecture's normal lifecycle.

Do not introduce trigger-only state by default. Before using it, establish why a direct operation, event/command, query refetch/invalidation, or existing lifecycle mechanism is insufficient. A state update that merely causes a second layer to notice that something should happen adds an indirect dependency and can create extra renders, stale closures, duplicate requests, and hidden control flow.

This rule does **not** ban state or counters that carry real semantics. Legitimate examples include a server revision, optimistic-concurrency version, event sequence, cursor, retry attempt count used for backoff/limits/telemetry, request generation token used to reject stale results, or a resource identity that is part of the cache key. The value must have a defined meaning and a consumer that uses that meaning—not merely exist to poke an effect.

## 1. Classify state before changing it

For each changed state value or mutable reference that controls behavior, identify:

- **Domain/source-of-truth state:** a business fact or persisted value owned by a defined source.
- **Derived state:** a value computed from authoritative inputs; prefer computing it rather than maintaining a second copy.
- **Presentation state:** user-visible interaction state such as expanded, selected, or editing.
- **Lifecycle state:** meaningful request/job state such as idle, pending, succeeded, failed, cancelled, or a real attempt/version.
- **Command/trigger:** an instruction to do work, such as reload, retry, submit, invalidate, or refresh. A command is an operation, not a synthetic state value.

Do not keep two writable representations of the same fact unless synchronization and ownership are explicit. Do not add state that has no meaningful reader except an effect dependency used to trigger a side effect.

## 2. Choose the mechanism that matches the intent

Trace the flow before choosing a pattern:

```text
cause / user event / mutation result
→ command or meaningful state transition
→ effect, watcher, query, job, or direct operation
→ asynchronous result
→ current owner / consumer
→ observable outcome
```

Use these distinctions:

| Situation | Preferred behavior | Avoid |
|---|---|---|
| Resource identity or query inputs change | Let the resource key / semantic dependencies drive the new load through the established lifecycle mechanism. | Calling a refresh function that still captures the previous identity, or triggering both automatic and manual fetches. |
| Explicit refresh of the same resource | Invoke the resource's `refetch`/reload command directly, or use the data layer's native invalidation API. Reuse the canonical loader. | Incrementing a counter solely to make an effect run again. |
| Mutation succeeds without changing resource identity | Invoke the direct refresh/invalidation command after success. | Updating unrelated state only to cause an indirect reload. |
| Mutation creates or selects a different resource identity | Update the authoritative identity; let the identity-driven load run once. Pass the new identity explicitly if an immediate command is required. | Calling a callback that closed over the old identity immediately after scheduling a state update. |
| Retry | Invoke an explicit retry command and preserve the documented retry/backoff policy. | A nonce/toggle whose only role is to re-run the same effect. |
| External synchronization | Use the framework's lifecycle/effect mechanism keyed by meaningful external inputs, with cleanup. | Routing ordinary user commands through an effect when an event handler can perform them directly. |

Framework-native query/cache libraries may expose `refetch`, `mutate`, `invalidate`, or equivalent operations. Prefer those APIs when they are already the repository convention. Do not add a new state/effect layer over a mechanism that already owns request lifecycle.

## 3. Preserve lifecycle and asynchronous correctness

Removing a trigger counter must not weaken cancellation, request ownership, or stale-result protection. A direct command still needs correct lifecycle behavior.

Check the applicable cases:

1. **Initial load:** required inputs are ready before the request starts.
2. **Identity change:** the new request uses the new resource key and the prior result cannot appear as current data.
3. **Same-identity refresh:** the command starts a new request without requiring a synthetic state change.
4. **Mutation completion:** refresh occurs only after the relevant mutation succeeds; a failed mutation must not be represented as a successful refresh.
5. **Overlapping requests:** an older request that completes late cannot overwrite the latest authoritative result.
6. **Cancellation/unmount/context change:** obsolete work is cancelled or its result is ignored; cleanup for an old request must not invalidate a newer request.
7. **Stale closure:** a callback invoked immediately after a state update must not silently use the previous value. Use the new value explicitly or allow the identity-driven lifecycle to run.
8. **Duplicate execution:** an identity change plus a manual refresh must not accidentally issue the same request twice.
9. **Error and empty states:** absent resource, valid empty result, failure, and cancellation remain distinct when the contract distinguishes them.

Do not solve stale-result problems by adding more counters without first identifying request ownership and the actual invariant. A request generation token may be correct when its semantic purpose is to reject stale completions; it is different from a counter used only to trigger another fetch.

## 4. Implementation procedure

Before editing:

1. Identify every state value, ref, event, effect, watcher, callback, subscription, or query that participates in the changed flow.
2. Record the meaning and source of truth for each behavior-significant value.
3. Identify which changes should cause automatic synchronization and which are explicit commands.
4. Inspect existing repository/framework patterns for direct commands, query invalidation, cancellation, and stale-result protection.
5. Choose the smallest mechanism that preserves the required behavior without introducing redundant state or duplicate side effects.

During implementation:

- Keep one canonical operation for the work; automatic lifecycle synchronization and explicit commands should reuse it rather than duplicate request logic.
- Keep dependencies semantic: identity, parameters, permissions, or other real inputs—not arbitrary counters used as refresh signals.
- Make manual actions explicit and callable at the correct boundary.
- Update authoritative identity/state before downstream work, or pass the intended new value explicitly; do not depend on a future render to repair a stale closure.
- Preserve cancellation, error mapping, loading state, ordering, and current-resource ownership.
- Do not refactor unrelated state or introduce a new state-management abstraction unless the approved scope requires it.

## 5. Review procedure

Reviewers MUST inspect both the changed code and its callers/consumers. Do not rely on variable names or the implementer's explanation.

### Trigger-only state audit

- Find newly added or modified counters, epochs, nonces, toggles, timestamps, `refreshKey`, `version`, `forceUpdate`, or similar state.
- Trace every read and write. Determine whether the value has domain/lifecycle meaning or only causes an effect/watcher to execute.
- Check whether a direct command or framework-native refetch/invalidation operation exists.
- Check whether a state update produces an extra render/request or hides the actual operation behind an effect.
- Check whether resource identity changes and explicit same-resource refresh are incorrectly conflated.
- Check for immediate refetch after a state setter, stale closure inputs, duplicate automatic + manual requests, and late stale responses.
- Preserve legitimate versions/generation tokens when they enforce an actual concurrency or identity invariant.

### Concrete counterexamples

Attempt the applicable sequences:

```text
same resource → explicit refresh → request must start
resource A → select resource B → refresh callback runs → request must use B, never A
resource A → automatic load starts → explicit refresh starts → no accidental duplicate or stale overwrite
request A starts → request B starts → B completes → A completes late → B remains authoritative
mutation fails → no success-only refresh or false success state
component/job is disposed → old completion cannot update the new owner
```

A finding requires a concrete consequence: wrong resource loaded, duplicate/unexpected request, stale state, lost refresh, extra side effect, incorrect loading/error state, or a demonstrably unnecessary state/effect cycle with maintenance or correctness impact. Do not report a finding solely because a counter or effect exists.

## 6. Verification

Select tests that prove the actual changed contract; do not impose the entire matrix on every task.

Where applicable, verify:

- initial load and meaningful identity/dependency change;
- explicit refresh of the same identity;
- refresh after successful mutation and no false refresh after failure;
- old request cancellation or stale completion rejection;
- no duplicate request when identity changes and refresh are both involved;
- callback behavior when invoked immediately after an identity/state update;
- error, empty, loading, and cancellation distinctions.

Use the repository's existing test/runtime tools. Do not add a new testing framework or generic abstraction solely to satisfy this checklist. If a scenario is not tested, state the residual risk in proportion to the change.

## Review / implementation note

For a behavior-changing stateful flow, record a concise decision:

- State facts and their owners:
- Explicit commands:
- Identity-driven lifecycle triggers:
- Trigger-only state considered and why it was removed or retained:
- Async ownership/cancellation/stale-result rule:
- Applicable scenarios verified:

## Done

- [ ] State values have explicit meaning and ownership.
- [ ] Commands are not hidden behind trigger-only state when direct invocation/native invalidation is available.
- [ ] Identity changes and same-identity refresh are handled as distinct cases.
- [ ] No stale closure, duplicate request, or stale completion regression was introduced.
- [ ] Applicable lifecycle scenarios were verified or residual risk recorded.
- [ ] Review findings are based on concrete behavior, not style preference.
