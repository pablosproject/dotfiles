# TypeScript — modeling and readable code

Apply alongside `~/.agents/code-style/principles.md` and project conventions. The examples illustrate the rules; they do not prescribe project formatting.

## 1. Data structures before algorithms

Use optional properties for genuinely optional data or capabilities. When alternative states carry different data, preserve that relationship with a discriminated union; a simple string union is enough for states without payloads.

Prefer:

```ts
type LoadState<T> =
  | { status: "idle" }
  | { status: "loading" }
  | { status: "loaded"; data: T }
  | { status: "failed"; error: Error };
```

Over a combination that allows contradictory states:

```ts
type LoadState<T> = {
  isLoading: boolean;
  hasError: boolean;
  data?: T;
  error?: Error;
};
```

Use a union when that relationship matters, not as a requirement for every optional field. Derive values from the authoritative model instead of keeping copies that must be synchronized.

## 2. Types that express contracts

- Reuse existing types when their meaning and guarantees match. Distinguish API inputs, persistence and UI state when their contracts genuinely differ.
- Derive types from authoritative schemas or contracts instead of duplicating them.
- Name meaningful contracts and complex or repeated structures; keep simple, single-use shapes inline when a name would only add indirection. Choose `type` or `interface` for the contract's needs.
- Use generics to preserve a relationship useful to callers. Prefer concrete shapes over mapped or conditional types that make the contract harder to read; accept a little repetition when it improves clarity.
- Use inference for local values and clear results. Annotate inputs and contracts when needed to make guarantees visible, prevent unwanted widening or satisfy tooling. Do not annotate every value out of habit.

## 3. Validation and narrowing

Treat external data as `unknown` until validated. Use an existing schema at the boundary; normalize there only when the transformation has clear semantics. `as`, `!` and an HTTP client's generic type parameters do not validate runtime data: use assertions only for guarantees already established and not reasonably expressible through narrowing.

Prefer a check that establishes the precondition:

```ts
const user = users.find(user => user.id === selectedId);
if (user === undefined) {
  throw new Error("Selected user not found");
}

return user.name;
```

Instead of `users.find(user => user.id === selectedId)!.name`. The contract determines whether absence is an error, an optional result or a normal case. Use `??` when the fallback applies only to `null`/`undefined`; a truthiness check is appropriate only when `0`, `false` and empty strings should also be excluded. Preserve compiler checks; do not simplify by replacing contracts with `any` or suppressing type errors.

## 4. Collections and control flow

- Use `find` for the first matching element, `some` for existence, `filter` for selection, `map` for transformation and `reduce` for meaningful accumulation. For example, prefer `users.find(matchesId)` to `users.filter(matchesId)[0]`.
- Use a loop when early exits, intermediate state or side effects make the operation more readable. Avoid dense chains and reductions that simulate another operation; neither functional nor imperative style is mandatory.
- Keep preconditions and exceptional cases near the check that detects them; use guard clauses and early returns to keep the main path readable.
- Name meaningful steps and intermediate results. Keep short, obvious operations inline; extract an operation when its name clarifies a concept or hides substantial complexity.

## 5. Explicit asynchronous flows

For Promise-based code, prefer `async/await` to express the sequence. Keep the style consistent within a flow, avoiding a mixture of `.then`, callbacks and `await` without a concrete need. Do not convert streams or callback protocols to Promises merely for stylistic uniformity.

Await dependent operations in order; use `Promise.all` for independent operations when concurrency and failure behavior are appropriate:

```ts
const [user, permissions] = await Promise.all([
  loadUser(userId),
  loadPermissions(userId),
]);

return buildProfile(user, permissions);
```

For large collections, choose concurrency compatible with the actual limits of dependencies. Add `catch` where you can recover, translate the error or add useful context; otherwise propagate it. Distinguish expected absence from operational failure and preserve necessary cleanup, cancellation and lifecycle management.

## 6. Scripts

- Put a `main` function at the top that reads as the procedure: one clear step after another, with the important decisions visible. Move the details into functions below it.
- Put one short comment above each main block of a script.

## 7. Locality and conventions

- Choose a function, object or class according to the responsibility and state it must own; the corpus does not justify a universal preference for one form.
- Follow project formatters and conventions for imports, quotes, semicolons, naming and function declarations. Readability does not require reformatting code unrelated to the change.
- Express intent through names, types and control flow. Apply the shared instructions on comments.
