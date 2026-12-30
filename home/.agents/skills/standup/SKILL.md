---
name: standup
description: Morning standup from the local Pi and Claude Code sessions of the previous day — what was done and what was left open per project, rendered as a local "Filo" HTML page. Use only when the user invokes it.
disable-model-invocation: true
---

# Standup

Build the user's morning standup: for each project worked on **yesterday**, the concrete results and what was left open, with the missing action or check for each open point. Output is one self-contained local HTML page (the "Filo" design: every open point sits on the line of the result it came from). Write the page and your reply in Italian.

The scripts do the mechanical parts (reading logs, grouping, timing, rendering). You do the part that needs judgement: reading the conversations and writing the curated summary. Projects are never configured in advance; derive them from the sessions every time.

## 1. Collect

```sh
python3 ~/.agents/skills/standup/scripts/collect.py
```

Defaults: standup date = today, reported day = the day before. If the user names another day (e.g. on Monday, "standup di venerdì"), pass `--day YYYY-MM-DD`; the page labels it by weekday instead of "Ieri".

It prints a private temporary folder containing:
- `sessions.md` — what you read: sessions of that day grouped by git repository (or working folder), each with folder, opening request and an excerpt of user/agent messages of that day.
- `digest.json` — machine data for the renderer (intervals, tokens, paths). Don't summarise it.

## 2. Read

Read `sessions.md` completely. When a session's outcome is unclear from the excerpt, open its raw JSONL (paths are in `digest.json`) and read only the relevant part. Do not run commands against projects or systems to check their current state: the standup reports how things stood **at the end of that day** according to the logs. Never carry in anything that happened after that day.

## 3. Curate

Write `curated.json` in the same temporary folder:

```json
{
  "projects": [
    {
      "name": "Example project",
      "sources": ["Example project", "example-frontend", "01a22d43-…"],
      "done": [
        {"short": "Test dei flussi: 57 corretti, 3 fallimenti attesi", "full": "Ampliati i test dei flussi: 57 esecuzioni corrette, 3 fallimenti attesi sul bug di riconnessione; typecheck riuscito."}
      ],
      "open": [
        {"state": "fix", "subject": "Riconnessione", "action": "Correggere il bug riprodotto dai 3 fallimenti attesi.", "from": 0, "evidence": "Bug di riconnessione ancora presente, riprodotto dai test."}
      ]
    }
  ]
}
```

- **Projects.** Name them as the user would, not by folder. `sources` lists the `sessions.md` groups (`## name`) and/or single session ids that belong to the project: merge several repositories of one client, and claim by id a session that started in one folder but was about something else (a session claimed by id is removed from its group). Every session with real work should land in some project; the renderer lists groups left out — leave one out only on purpose (e.g. a trivial or empty session).
- **done** — one entry per concrete result. `short`: scannable, about 70 characters, facts and numbers, no adjectives. `full`: one sentence with the specifics. “Completato” is about that single result, not the whole project. Merge near-duplicates; don't pad.
- **open** — only what the logs show as unfinished at the end of the day. `state`: `fix` (da correggere: a known defect), `todo` (da completare: work not finished), `check` (da verificare: an outcome to observe or confirm), `decide` (da decidere: waiting for the user's choice). `subject`: 2–4 words. `action`: the missing action or check, in the infinitive. `from`: index in this project's `done` of the result it stems from, or `null`. `evidence`: how it stood at the end of the day, per the logs.
- Never add priorities, ordering advice, deadlines, schedules or “what to resume first”: the user plans the day. No totals or KPIs. Never invent outcomes; if something is uncertain, say so in `evidence`.
- Order of projects doesn't matter: the page sorts them by first activity.

## 4. Render

```sh
python3 ~/.agents/skills/standup/scripts/render.py <folder>/curated.json --digest <folder>/digest.json --open --cleanup
```

It validates the summary (fix any listed error and rerun), computes time, sessions and tokens per project for the expandable details, writes `/tmp/standup/YYYY-MM-DD-standup.html`, opens it and deletes the temporary folder. The page is ephemeral: a rerun on the same day replaces it, and earlier days' pages are removed. Don't copy it elsewhere unless the user asks. If it reports groups left out, check they were left out on purpose.

Always open the generated page automatically in the user's default browser using `--open`, without asking for confirmation. On macOS, if the browser does not open, run `open /tmp/standup/YYYY-MM-DD-standup.html` with the actual generated path; an unset `DISPLAY` does not mean macOS is headless. If opening fails or the environment is genuinely headless, report that explicitly and give the page path.

## 5. Reply

At most three lines: the page path, the number of projects, and anything you could not determine from the logs. Don't repeat the page.

## Privacy

Logs and the digest contain private conversations, code and command output. Keep everything local; never upload, publish or paste session content elsewhere. `--cleanup` removes the temporary digest; if rendering fails, delete the folder yourself when done.
