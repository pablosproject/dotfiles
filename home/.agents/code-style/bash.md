# Bash — readable terminal automation

Write Bash as commands the user would run in a terminal, made reliable enough to automate. Optimize for low cognitive load: the reader should see the execution order and effects from top to bottom. Prefer a few extra lines to cleverness or fewer processes.

Apply these rules to Bash scripts and shell fragments in automation. They refine the general design principles: in Bash, short single-use logic normally stays inline. Flag conflicts with established project conventions before changing them.

## Match the structure to the length

Start from the commands you would type by hand, in order, and add only what the task strictly needs.

- **Short script** (roughly up to 150 lines): a plain series of commands. Use `set -e`, literal values, `echo` for messages, and variables only for values that recur or need a name. Keep everything inline, without functions.
- **Longer script**: the same linear sequence, divided by section headings. Extract a function only for an operation that is actually reused.
- **Around 800 lines or more**: consider functions that separate substantial functionalities even when called once. This is a decomposition signal, not a target length.

## Keep the procedure visible

- Write a linear sequence with one meaningful operation per line. Keep related checks and changes together; separate phases with blank lines.
- Use familiar commands directly: `cd`, `mkdir`, `cp`, `mv`, `chmod`, `chown`, `grep`, `sed`, `awk`, and the tool that owns the task. Prefer readable standard tools to elaborate shell tricks.
- Keep file installation and service changes explicit. Show paths, ownership, permissions, and affected services rather than hiding them in generic helpers or encoded instruction tables.
- Use ordinary `if`, `case`, and loop blocks instead of packing control flow into chains of `&&` and `||`. A short conventional failure guard is fine.
- Break long invocations across lines with backslashes. Keep simple fixed arguments literal.

For a standalone installation script, a direct sequence is enough:

```bash
#!/bin/bash
set -e

script_dir="$HOME/example-project/script/printer"
mkdir -p "$script_dir"
cp ./script/printer/printer_daemon.sh "$script_dir/printer_daemon.sh"
chmod 755 "$script_dir/printer_daemon.sh"
```

## Show transformations in steps

- Separate obtaining data, transforming it, validating it, and acting on it when they are distinct operations. Name meaningful intermediate results so they can be inspected while debugging.
- Prefer separate steps to multi-transformation pipelines or nested command substitutions. First check whether one familiar tool can do the task clearly.
- Short, obvious pipelines are acceptable when they express one natural operation. Clarity matters, not a mechanical limit on pipe count.
- Split dense expressions with variables, not unnecessary temporary files or more shell syntax. Preserve streams as streams when binary data, filenames, size, or significant trailing newlines make text variables unsuitable.
- Use format-aware tools such as `jq` for structured data rather than fragile text substitutions.

## When a function is justified

- A real lifecycle requirement, such as cleanup shared by several exit paths through a trap, can justify a helper at any length.
- Keep helpers specific, with clear inputs and effects and `local` working variables. Prefer small duplication to generic modes, callbacks, or implicit global-variable contracts.
- Add a `main` wrapper or another sourced file only for a concrete execution, reuse, or project requirement—not as automatic scaffolding.

## Comment the main blocks

- Put one short comment above each main block saying what it accomplishes, so the script can be followed by reading the comments alone.
- Add brief comments beside non-obvious operations, ordering constraints, system quirks, destructive consequences, or unusual options. Explain the constraint, not the obvious command.
- Leave individual routine commands uncommented.
- Comments describe current behavior, not patch history. Use runtime messages for progress and operator instructions.
- These Bash comments may be added directly, including during fixes; they do not require separate permission.

## Keep reliability explicit and proportional

- Quote expansions representing single arguments. Use arrays when argument boundaries must be preserved; use globs or appropriate discovery tools for files rather than parsing `ls`.
- Use descriptive `lower_snake_case` working variables, following existing conventions. Name recurring or non-obvious values; keep obvious one-off literals inline.
- Establish the working-directory contract. Ensure `cd` succeeds before relative operations, especially deletion, and restore the directory when required. Resolve script-relative paths only when arbitrary invocation directories must be supported.
- Source known configuration files explicitly; validate discovery results before sourcing them.
- Test command status directly with `if command` or `if ! command`. Check critical reads before comparing or acting on their results: failed commands must not become apparently valid empty values.
- Choose a failure policy. `set -e` can suit sequential installation scripts, but understand its conditional and pipeline exceptions. Add `-u` and `pipefail` only when their effects fit the script, not as a ritual preamble.
- Report failures with context on stderr and a nonzero status. Keep intentional recovery visible; preserve useful diagnostics instead of masking errors.
- Keep privilege boundaries and destructive targets visible. Use least-required permissions, protect secrets from logs and tracing, and remember that `sudo` does not elevate the calling shell's redirection.
- Keep arguments as arguments rather than strings to re-evaluate. Prefer static configuration files for static content and readable heredocs for runtime-generated content.
- Apply the strictly-necessary test from `principles.md` to every check, retry, timeout, cleanup, backup, rerun guard, and compatibility branch. Propose the ones that do not pass it in chat.

## Completion check

- Run `bash -n` on every new or modified Bash script. For embedded Bash fragments, extract and syntax-check them or use an equivalent host validation mechanism.
- Run ShellCheck when available; inspect findings and narrowly scope justified suppressions. Report validation that could not be run.
- Exercise relevant behavior using safe fixtures or a test environment, including the failure paths the script handles. Never run destructive production changes merely to test them.
- Confirm target assumptions while developing, rather than adding runtime checks for them: Bash version, available tools, GNU/BSD differences, user, privileges, working directory, and sourcing behavior.
- Read the result top to bottom. Can an operator follow the sequence, inspect important values, and identify effects without jumping among helpers or decoding dense expressions? If not, simplify it before finishing.
