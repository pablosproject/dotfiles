---
name: session-journal
description: Open the Rex session notes panel and keep a shared work journal in it, a dashboard plus one file per workstream, for the rest of the session. Use when the user runs /session-journal, or /session-journal update to rebuild your part of the journal from scratch, or asks to keep the session journal up to date.
---

# Session journal

Keep a work journal in the Rex session's notes folder. The user reads it in a floating panel and edits it with you. A Rex session often holds several agents working in parallel on related **workstreams**: the journal is shared by all of them. You own one workstream; the other agents own theirs.

Write the journal in the user's language, the one they use in this conversation. These instructions are in English; the journal is not.

## Commands

- `/session-journal`: start, or resume, keeping the journal (see Start).
- `/session-journal update`: rebuild your part of the journal from scratch (see Update).

## Files

Get the notes file with `~/.config/rex/session_notes/rex-note path`. Its folder holds:

- `notes.md`: the **dashboard**, shared by every agent and by the user.
- `streams/<name>.md`: one **detail file** per workstream, owned by the agent of that workstream.

The panel saves the user's edits as they type and merges concurrent changes into the files on its own.

## Start

1. If `REX_BLOCK` is not set, tell the user and stop: the journal only works inside a Rex session.
2. Open the panel unless it is visible:
   ```sh
   rex api call -s "$REX_BLOCK" session.view '{}' \
     | jq -r '.windows[].layers[] | select(any(.blocks[]; .label=="session-notes")) | .state // "normal"'
   ```
   If it prints nothing, the panel is closed or hidden: run `rex do session_notes_toggle -b "$REX_BLOCK"` to dock it beside your pane. If it prints `minimized`, run `rex do session_notes_toggle -b "$REX_BLOCK" floating=true` to show it again.
3. Read `notes.md` and every file in `streams/`.
4. Find your workstream:
   - if a row in the Workstreams table already describes your work, it is yours: continue it;
   - otherwise name it: one or two lowercase words joined by hyphens, after the work itself (`signing`, `e2e-tests`), and tell the user in one line. The user may rename it.
5. If `notes.md` is empty, write the dashboard template.
6. If this conversation already holds work worth recording, build your part through a worker (see Rebuild in a worker). Otherwise add your row, your block and your detail file yourself, following Format.

From then on, keep your part up to date yourself, with small edits (see When to update).

## Update

`/session-journal update` forces a rebuild of your part, for when it has drifted or is missing work. Do not rebuild it yourself: hand it to a worker (see Rebuild in a worker), so that re-reading the whole conversation does not fill your own context.

## Rebuild in a worker

A worker is a separate agent with its own context. It reads your conversation from its transcript file, rebuilds your part of the journal, and reports back in a few lines.

1. Find your transcript file:
   - **Claude Code**: `rex block call -b "$REX_BLOCK" program_resume_records` gives `claude --resume <id>`; the file is `~/.claude/projects/*/<id>.jsonl`.
   - **pi**: the newest file in `~/.pi/agent/sessions/<cwd>/`, where `<cwd>` is the working directory with each `/` turned into `-` and wrapped in `--`, such as `--Users-me-code-app--`.
2. Write the worker's task from the template below, with the paths, your workstream's name if the table already has it, and the user's language.
3. Launch the worker and do not wait for it:
   - **If you have a subagent tool** (Claude Code): start one in the background with the task as its prompt.
   - **Otherwise** (pi): save the task to `<notes folder>/.tasks/<workstream>.md` and run a fresh, visible agent in its own Rex tab, without stealing focus:
     ```sh
     rex window new "journal-<workstream>" --focus=false -c "$PWD" -- pi @"<task file>" "Execute the task"
     ```
4. Tell the user in one line that the rebuild is running. A subagent reports back to you: pass its summary on in two or three lines. A pi worker writes its report to `<notes folder>/.tasks/<workstream>.report.md` and closes its tab: read it when the user asks.

Worker task template:

```markdown
# Rebuild one workstream of a session journal

Follow the rules in `~/.agents/skills/session-journal/SKILL.md`, sections Format, Who owns what,
Conflicts between workstreams, Style and How to edit. Do not run the skill's Start or Update yourself.

- Journal: <notes.md path>, detail files in <notes folder>/streams/
- Transcript of the agent whose part you rebuild: <transcript path> (<claude | pi>)
- Workstream: <name, or "pick one from the conversation">
- Language of the journal: <language>

1. Extract the conversation text, without tool output:
   - claude: `jq -r 'select(.type=="user" or .type=="assistant") | (.message.content | if type=="string" then . else ([.[]? | select(.type=="text") | .text] | join("\n")) end) as $t | select($t != "") | "### \(.type) \(.timestamp[0:16])\n\($t)\n"' <transcript>`
   - pi: `jq -r 'select(.type=="message" and (.message.role=="user" or .message.role=="assistant")) | ([.message.content[]? | select(.type=="text") | .text] | join("\n")) as $t | select($t != "") | "### \(.message.role) \(.timestamp[0:16])\n\($t)\n"' <transcript>`
   Read all of it, from the start.
2. Read the dashboard and every detail file.
3. Rebuild, from scratch, this workstream's table row, dashboard block and detail file, derived from the
   conversation, not patched from the old text. Keep the user's edits to these parts; note any that the
   conversation contradicts.
4. Leave everything else as it is. Re-check Open decisions against the other workstreams.
5. Report in at most five lines: what changed, conflicts found, user edits kept.
<if launched in a Rex tab:> 6. Write the report to <notes folder>/.tasks/<workstream>.report.md, then close your
   own tab: `rex block close -b "$REX_BLOCK"`.
```

## Format

Titles follow the user's language. The templates below show them for an Italian-speaking user.

### Dashboard: `notes.md`

```markdown
## Todo miei
- [ ] <the user's own notes and reminders>

# Recap
- **Goal**: <shared objective of the session>
- **Blocco**: <what holds the work up, or "niente">
- **Next**: <next steps across workstreams, joined with →>

## Filoni
| Filone | Stato | Ultimo fatto | Next |
|---|---|---|---|
| [<name>](streams/<name>.md) | <in pista · a rischio · fermo · chiuso> | <short> | <short> |

## Decisioni aperte
- **<topic>**, <n> proposte:
  - <workstream>: <option>
  - vincolo: <constraint that weighs on the choice>

## <name> · [dettaglio](streams/<name>.md)
- **Fatto**: <results joined with ·, commit hashes where they exist>
- **Decisioni**:
  - <decision> (dd/mm)
  - ~~<superseded>~~ → <new one> (dd/mm)
- **In corso**: <what you are doing now, or "niente · in attesa di <what>">
```

My todos always comes first, at the very top: they are the user's notes and must be the first thing they see. If an existing dashboard has it elsewhere, move it to the top. One block per workstream after the table, in the same order as the table.

### Detail file: `streams/<name>.md`

```markdown
# <name>
- **Cosa**: <scope of the workstream in one line>

## Scoperte
- dd/mm hh:mm <component>: <symptom> → <cause or effect>

## Todo
- [ ] <action>
- [x] <action done> (<evidence: tests, commit, outcome>)

## Storia
- dd/mm <completed area>: <result, link to report, PR or commit>
```

## Who owns what

| Part | Owner | Rules |
|---|---|---|
| Recap | everyone | Update it when the overall state changes. Keep exactly Goal, Block and Next. |
| Workstreams table | each agent, its own row | State in words: on track, at risk, stopped, closed. |
| Open decisions | everyone | Choices the user still has to make, especially conflicts between workstreams. Remove an item once the user decides; the decision goes into the blocks it affects. |
| Workstream block | its agent | Rewrite Done and In progress as they change. Decisions: add, update, strike superseded ones with `~~ ~~ →`, never delete. |
| Detail file | its agent | Discoveries and History: append only. Todo: check off what is done; when an area is complete, move its checked todos to History as one fact. |
| My todos | the user | Do not edit it. These are the user's reminders: act on one only when the user asks, then check it off once done. |

Never edit another agent's row, block or detail file. The user may edit anything: their corrections win over your text.

## Conflicts between workstreams

Before you add a decision, read the decisions in the other blocks. If yours contradicts or overlaps one of them, do not just record it: add it to Open decisions with every option labelled by workstream, and tell the user in chat.

## Style

- Bullet points only, no prose. One idea per line.
- Technical, terse language: `→` for sequences and causes, `·` to separate items.
- No status emoji such as check marks or crosses: state outcomes in words.
- Labels as `workstream:` at the start of a line, not in square brackets: the panel hides brackets.
- Files, commands, branches and identifiers in backticks.
- Keep the dashboard readable at a glance: short table cells, Done on one line.
- Never write secrets, credentials or tokens.

## When to update

- Right after: a decision taken with the user, a discovery that changes the picture, a change of plan, a completed todo, a closed area.
- Before ending every reply in which something changed: bring your row, your block and the Recap in line.
- Do not log routine steps: the journal says where we are and why, not everything you did.

## How to edit

- Re-read the file before every edit: the user and other agents may have changed it.
- Use targeted edits on what you own. Never rewrite a whole file that others write to, not even during an update: you could erase lines someone is typing.
- Add no markers, comments or signatures.
