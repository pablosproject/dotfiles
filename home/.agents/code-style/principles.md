# Code design — simplicity first

## Clarify before coding

When the request leaves the workflow, the meaning of a term, or the expected result open to different readings, ask before writing code. State the reading you would choose, so the user can confirm or correct it in one reply.

Before writing a new script that has several steps or acts on remote machines, send a 5-10 line outline in chat and wait for approval, even when the request seems clear. Cover how it is launched, its steps, the exact commands that matter, and what is left out. Changes to an existing script do not need an outline.

## Start with the model

Before implementing or changing behavior, identify domain concepts, invariants, and required operations. Design data structures and relationships first, then choose algorithms and implement behavior: the model determines the solution. Keep this reasoning proportional to the task.

Choose representations that make correct operations natural and reduce special cases. Prefer the simplest algorithm adequate for current needs. Measure before introducing performance-driven complexity.

## Reuse existing concepts

Look for existing types, structures, and operations before adding new ones. Reuse them when their meaning and guarantees match, not merely because their shapes or implementations look similar.

Prefer small duplication over an abstraction that combines different responsibilities through flags and exceptions.

Keep one source of truth. Derive values rather than maintaining copies that must be synchronized. Use confirmed results rather than reconstructing them from earlier data.

An external response's shape is not necessarily the internal domain model. Model mutually exclusive states as explicit alternatives when multiple booleans would allow inconsistent combinations.

## Design deep modules

A module is a function, class, or package with an interface and an implementation. Its interface includes everything callers must know: inputs, outputs, invariants, ordering constraints, and error behavior.

Prefer deep modules: useful behavior behind a simple interface. Judge depth by the knowledge and coordination saved for callers, not by implementation size.

### Design cohesive classes

Before introducing or expanding a class, identify its responsibility, the state and invariants it owns, and the operations callers need. Use a class when shared state and lifecycle make those operations belong together; otherwise use functions or simpler objects. Keep this reasoning proportional to the change.

Evaluate interface depth and internal cohesion separately. A small public interface does not justify unrelated responsibilities inside it. Private methods should support the same responsibility, with clear inputs and state changes; privacy alone does not establish cohesion. Judge methods by the concepts they express and the coordination they remove, not by a numeric limit.

Keep each invariant and repeated mechanism under one owner. Share genuinely identical mechanisms while keeping different domain rules explicit; a helper should reduce repetition or knowledge required, rather than merely add another call to follow.

Make external dependencies explicit and replaceable where tests or current callers need substitution. Keep their setup at the appropriate composition point, without adding speculative interfaces or pass-through wrappers.

Before completing a class change, inspect its callers and private method chains. Check for caller-managed sequencing, duplicated rules, unrelated uses of shared state, and avoidable dependencies. Resolve the findings or explain the concrete requirement that justifies retaining them.

### Hide decisions

Give each implementation decision a clear owner. Keep the knowledge needed to apply or change that decision inside the owning module.

Private fields alone do not provide information hiding when callers still depend on implementation details.

Keep constants and implementation details near the concept that owns them. Group shared constants by meaning, not in a miscellaneous container.

### Pull complexity inward

Expose operations that complete the caller's task. Keep shared validation, sequencing, and consistency rules inside the owning module.

Accept internal complexity when it meaningfully simplifies callers, while keeping the implementation understandable.

Illustrative pseudocode: when reserving inventory requires checking availability and updating stock atomically, let the inventory module own that invariant.

```text
Caller coordinates the invariant:
  available = inventory.available(item)
  if available >= quantity:
    inventory.decrease(item, quantity)

Owner enforces the invariant:
  result = inventory.reserve(item, quantity)
```

The second interface helps only if its implementation actually enforces the invariant atomically; wrapping the same unprotected steps is not enough. Callers should not need to reconstruct the invariant. The result must distinguish successful reservation from insufficient stock and operational failure.

### Give each layer a distinct abstraction

Introduce a layer when it provides a different abstraction or owns a real decision. Forwarding calls alone does not justify another layer, except where a concrete compatibility, package, or platform role requires it.

## Make abstractions reduce complexity

Add a function, type, file, or layer when it expresses a meaningful concept, hides substantial complexity, or supports real reuse.

Keep short, obvious, single-use logic inline. Extract single-use logic when doing so makes an operation meaningfully easier to understand.

Evaluate the caller and the abstraction together. An extraction should reduce what readers must understand, not simply move code elsewhere.

Keep the exported interface limited to what callers need. When exports accumulate, inspect their callers before splitting the module: remove unused exports and keep implementation details private.

## Keep related logic together

Organize code around coherent responsibilities rather than arbitrary function or file lengths. Keep domain rules and calculations together; separate processing from presentation without scattering domain logic across UI components, controllers, and transports.

Inside functions, group conceptually related statements into blocks and separate the blocks with a blank line. Split distinct procedural steps into functions or files when they form useful concepts that can be understood separately, rather than forcing readers to follow tightly coupled fragments.

Prefer direct control flow and guard clauses over unnecessary nesting. Use names and intermediate results that expose meaningful steps. Choose loops and collection operators for what they express; use a transformation to transform, not a reduction that simulates one. Use explicit object construction when dense expressions obscure behavior.

## Design for current needs

Implement capabilities required today. Choose interfaces that express the underlying concept without unnecessary coupling to one caller.

Write the main path first. Include an error check, option, state, fallback, or special case only when it is strictly necessary: the user asked for it, the task fails without it, or its absence causes concrete damage that would go unnoticed. Propose the others in chat as possible optimizations, one line each, and let the user choose.

Rely on what an earlier step, tool, or library already guarantees.

Inspect existing behavior and its callers before preserving or removing it. Existing code alone does not establish a requirement.

For consequential or uncertain design choices, compare two materially different interfaces. Prefer the one that satisfies current needs with less knowledge and coordination required from callers.

## Simplify without weakening guarantees

Where the domain permits, design operations so unnecessary error cases cannot arise. Prefer explicit, predictable semantics such as idempotency over requiring every caller to handle harmless conditions.

Validate external data at the boundary. When natural, normalize it in the schema that defines its contract, only when the intended result is clear and required information is preserved. Otherwise, report the problem rather than silently guessing. Distinguish errors with different consequences.

Prefer explicit checks and narrowing for optional values; in Swift, prefer `if let` or `guard let` to force unwrapping. Use defaults only when their domain meaning is correct.

When changing existing code, preserve the validation, error handling, lifecycle management, and security guarantees it needs. Simplify asynchronous sequencing and cleanup by sharing ownership, not by deleting lifecycle checks.

Before finishing, check whether helpers, types, exports, fields, branches, or files can disappear without reducing clarity or required guarantees.

## Verify meaningful behavior

Test core logic and edge cases. Use mocks to isolate boundaries when needed, without limiting the suite to assertions about mocks or private details. Choose unit or integration tests according to risk; use real boundaries, such as files or APIs, when those are what you need to verify. Avoid unnecessary network dependencies in tests.

Make execution, configuration, and results understandable to project users. Remove commented-out code and debugging leftovers. Follow project formatters and conventions; flag conflicts before changing established conventions.
