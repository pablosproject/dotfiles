#!/usr/bin/env python3
"""Write a private digest of one day's Pi and Claude Code sessions, grouped by project."""
import argparse
import datetime as dt
import json
import os
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).parent))
import standup_lib as lib


ROLE = {'user': 'utente', 'assistant': 'agente', 'nota': 'nota'}


def as_markdown(digest):
    lines = [f'# Sessioni del {digest["day"]} (standup del {digest["date"]})', '']
    for name, items in digest['projects'].items():
        m = lib.metrics(items)
        lines += [f'## {name}', f'{m["sessions"]} · {m["span"]} · attività ≈ {m["time"]}', '']
        for s in items:
            start, end = s['start'][11:16], s['end'][11:16]
            if s['subagent']:
                lines += [f'- sottoagente {s["source"]} `{s["id"]}` {start}–{end}: {s["topic"][:160]}'.replace('\n', ' '), '']
                continue
            lines += [f'### {s["source"]} `{s["id"]}` · {start}–{end}', f'Cartella: {s["cwd"]}', f'Argomento: {s["topic"][:300]}'.replace('\n', ' '), '']
            lines += [f'- {t} {ROLE.get(r, r)}: {x}'.replace('\n', ' ') for t, r, x in s['excerpt']]
            lines.append('')
    return '\n'.join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--date', type=dt.date.fromisoformat, default=dt.date.today(), help='standup date (default: today)')
    parser.add_argument('--day', type=dt.date.fromisoformat, help='day to report (default: the day before --date)')
    args = parser.parse_args()
    day = args.day or args.date - dt.timedelta(days=1)

    sessions, malformed = lib.collect(day)
    projects = {}
    for session in sorted(sessions, key=lambda s: min(s['events'].values())):
        projects.setdefault(session['project'], []).append(lib.to_digest(session))
    digest = {'date': args.date.isoformat(), 'day': day.isoformat(), 'malformed_lines': malformed, 'projects': projects}

    folder = Path(tempfile.mkdtemp(prefix=f'standup-{day}-'))
    path = folder / 'digest.json'
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'w') as handle:
        json.dump(digest, handle, ensure_ascii=False, indent=1)

    readable = folder / 'sessions.md'
    fd = os.open(readable, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'w') as handle:
        handle.write(as_markdown(digest))

    print(f'digest: {path}')
    print(f'da leggere: {readable}')
    print(f'giorno: {day}  sessioni: {len(sessions)}  righe malformate saltate: {malformed}')
    for name, items in projects.items():
        m = lib.metrics(items)
        print(f'- {name}: {m["sessions"]}, {m["span"]}, ≈ {m["time"]}')
    if not sessions:
        print('Nessuna sessione trovata per quel giorno.')


if __name__ == '__main__':
    main()
