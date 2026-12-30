---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Call the Skill tool with "tdd" where possible, at pre-agreed seams.

Use a smaller model for mechanical phases: lint/typecheck fixes, package-install fixes, local verification loops, and review-feedback cleanup. Reserve the strongest model for ambiguous design or architecture work.

Keep tool output tight: search with `rg`/`find` first, then `read` only the needed line ranges. Prefer `git diff -- <path>` over rereading whole files, and avoid reading generated files, lockfiles, or database types unless the specific lines are needed.

Run typechecking regularly, single test files regularly, and the full test suite once at the end.

Once done, commit your work to the current branch.

Then call the Skill tool with "code-review" to review the work. Commit any fixes on top.
