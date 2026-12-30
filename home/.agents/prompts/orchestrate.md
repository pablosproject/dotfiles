---
description: Coordinate planner, implementers, testers and reviewer in Rex or Herdr terminals
argument-hint: "[what to implement] [harness, provider, models] [PR or local branch]"
disable-model-invocation: true
---

# Coordinate an implementation

My request: $ARGUMENTS

You are the **coordinator**: you coordinate execution of the planner's work plan, launch one agent per job, verify what comes back, and answer to me.

The request can name an issue, a work plan, or something we discussed; if it names nothing, use this conversation. It can also choose the harness, provider and models, and where the work is delivered. Before launching anything, record the starting commit and restate the target, the launch settings and the delivery in a few lines.

## Launching agents

**Terminal.** If `HERDR_ENV` is `1`, use Herdr and read its guide with `herdr --skill`. Otherwise, if `REX_BLOCK` is set, use Rex and read its guide with `rex __internal skill`. If neither holds, ask me how to launch. This request is my explicit permission to open tabs in either one.

**Tabs.** Give each agent its own named background tab with an interactive session, in the directory of the code, so I can watch and step in. Leave the tabs open when the agents finish.

**Harness and models.** Use what I asked for. For anything I left out:

| Choice                            | Default                                                  |
| --------------------------------- | -------------------------------------------------------- |
| Harness and provider              | the ones you are running on                              |
| Planner, implementers, testers and simplifier | low cost: `sonnet` for Claude, newest `terra` for OpenAI |
| Reviewer                          | strongest: `opus` for Claude, newest `sol` for OpenAI    |
| Permission mode                   | the same as yours                                        |

**Brief.** An agent starts without this conversation. Write its brief to a file in a run directory outside the repository, then start it with a one-line prompt that points to the file. The brief holds the goal, what to read, the files it owns, my decisions kept apart from your assumptions, the checks to run, and the reporting rule below.

**Reporting.** As its last action, each agent writes a report in the run directory and submits one line to your pane saying that the report is ready. Put your pane's ID and the exact command in the brief. After launching, end your turn: that line wakes you up. Trust the diff and the checks over the report.

## Shared execution rules

**Review and cleanup.** Follow the scoped, single-agent instructions in steps 2, 4 and 5 directly, rather than invoking the multi-agent `simplify` or `code-review` skills. Always pass the commit to compare against.

**Defect handling.** Implementers reproduce suspected defects from testers or the reviewer before fixing confirmed ones. Their reports include reproduction evidence or the attempts and limitations when a suspicion cannot be reproduced. The reviewer evaluates disputed evidence in step 5.

**Checks after fixes.** Implementers run checks affected by their fixes; testers repeat behavioral checks whose results may have been invalidated. You run the combined checks on the final integrated code before delivery.

## Steps

### 1. Plan

**Agent:** planner.

**Task:** translate the final issue or spec into an execution plan. Read code only as needed to identify files, dependencies and checks. Product decisions and requirements are settled; refinement stays outside this step.

**Output:** one of:
- Blocking questions: cite each ambiguity, contradiction or missing decision that prevents planning, with a bounded question.
- A phased work plan: outcome, files, dependencies, checks, parallelism and tester needs for each phase. If I supplied a plan, check and complete its execution details against the code.

**Coordinator:** bring all blocking questions to me together, pass my answers back to the planner and repeat.

**Done:** no question is open and every requirement belongs to a phase.

### 2. Implement

**Agents:** one implementer per phase, in dependency order. Parallel phases must be independent, touch different files and use separate worktrees.

**Task:** implement the phase, pass its checks, clean up its own diff inline without subagents, and repeat affected checks. Cleanup covers reuse, unnecessary complexity, wasted work and fixes at the right level, preserving agreed behavior.

**Output:** commit range, changed files, checks and results, integration risks and unresolved issues.

**Coordinator:**
- Inspect the diff for scope, ownership, integration interfaces and reported risks; use the phase's check evidence instead of repeating its full review and checks.
- Send anomalies back to the same implementer.
- Run combined checks after integration. Rerun phase checks when evidence is missing, a failure needs investigation or integration may have invalidated it.

**Done:** every phase has check evidence and its integration has been verified.

### 3. Test

**Agents:** testers for behavior that phase checks do not prove, such as a real browser, several devices or an external integration.

**Task:** observe the behavior. Implementers handle defects under the shared rules.

**Output:** results, evidence and limitations.

**Coordinator:** ensure each required behavior has evidence, or explain why no tester was needed.

**Done:** each such behavior has been observed working, or the reason no tester was needed is stated.

### 4. Simplify

**Agent:** one low-cost simplifier, after integration and the testers' confirmed fixes.

**Task:** inspect the whole diff from the starting commit, with the phase reports, in read-only mode without subagents. Scope is cross-phase duplication, unnecessary complexity, repeated work and misplaced responsibilities introduced at integration boundaries. Local file cleanup belongs to step 2.

**Output:** cross-phase cleanup suggestions that preserve agreed behavior and avoid unrelated refactors.

**Coordinator:** evaluate suggestions, send accepted changes to the responsible implementers, and apply the shared check rules. Run combined checks before review.

**Done:** accepted cross-phase cleanup is integrated and checks pass.

### 5. Review

**Agent:** one strong reviewer after step 4 is complete; no review subagents.

**Task:** inspect the whole diff against the spec and repository standards, with tester reports and accepted limitations. Look for evident defects, architectural violations and missing or wrong requirements; leave out minor details. Evaluate evidence rather than writing tests or prototyping fixes.

**Output:** findings with a concrete scenario and code reference, distinguishing suspected defects from reproduced ones.

**Coordinator:**
- Verify findings in the code; delegate reproductions and confirmed fixes to low-cost implementers under the shared rules.
- Send the same reviewer the fixes, reproduction evidence and reasons for rejecting other findings. Follow-up reviews cover only the delta since its last reviewed commit and affected behavior. Repeat until done.
- Ask me about taste, changes to agreed behavior or findings still disputed after the reviewer's second answer.

**Done:** the reviewer has no open findings and checks pass on the final code.

### 6. Deliver

**Owner:** coordinator.

**Task:** deliver the requested PR or local branch. Default to a local branch without pushing. Running this command approves commits on the working branch and, when I requested a PR, pushing and opening it as a draft. Merging, deploying and changing remote resources each need my explicit go-ahead.

**Output:** a short report covering changes, tests and methods, review findings and decisions left to me.

**Done:** the requested delivery and report are complete.
