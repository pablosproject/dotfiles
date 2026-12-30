#!/usr/bin/env python3
"""Validate a curated standup and render it as a self-contained Filo HTML page."""
import argparse
import datetime as dt
import json
from pathlib import Path
import shutil
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).parent))
import standup_lib as lib

TEMPLATE = Path(__file__).parent.parent / 'assets' / 'template.html'
STATES = {
    'fix': {'label': 'Da correggere', 'glyph': '!'},
    'todo': {'label': 'Da completare', 'glyph': '◐'},
    'check': {'label': 'Da verificare', 'glyph': '?'},
    'decide': {'label': 'Da decidere', 'glyph': '◆'},
}
WEEKDAYS = ['lunedì', 'martedì', 'mercoledì', 'giovedì', 'venerdì', 'sabato', 'domenica']


def text(value, where, errors):
    if not isinstance(value, str) or not value.strip():
        errors.append(f'{where}: testo mancante')
        return ''
    return value.strip()


def validate(curated, errors):
    projects = curated.get('projects')
    if not isinstance(projects, list) or not projects:
        errors.append('projects: serve almeno un progetto')
        return []
    result = []
    for n, p in enumerate(projects):
        where = f'projects[{n}]'
        name = text(p.get('name'), f'{where}.name', errors)
        done = [[text(d.get('short'), f'{where}.done[{i}].short', errors), text(d.get('full'), f'{where}.done[{i}].full', errors)]
                for i, d in enumerate(p.get('done') or [])]
        open_items, evidence = [], []
        for i, o in enumerate(p.get('open') or []):
            w = f'{where}.open[{i}]'
            if o.get('state') not in STATES:
                errors.append(f'{w}.state: usa uno di {", ".join(STATES)}')
            origin = o.get('from')
            if origin is not None and not (isinstance(origin, int) and 0 <= origin < len(done)):
                errors.append(f'{w}.from: indice di un risultato di questo progetto (0–{len(done) - 1}) oppure null')
            open_items.append([o.get('state'), text(o.get('subject'), f'{w}.subject', errors), text(o.get('action'), f'{w}.action', errors), origin])
            evidence.append(text(o.get('evidence'), f'{w}.evidence', errors))
        if not done and not open_items:
            errors.append(f'{where}: nessun risultato e nessun aperto')
        sources = p.get('sources') or [name]
        result.append({'name': name, 'sources': sources, 'done': done, 'open': open_items, 'evidence': evidence})
    return result


def day_phrase(date, day):
    if day == date - dt.timedelta(days=1):
        return 'Ieri', f'ieri, {day:%d.%m.%Y}'
    return WEEKDAYS[day.weekday()].capitalize(), f'{WEEKDAYS[day.weekday()]} {day:%d.%m.%Y}'


OUT_DIR = Path('/tmp/standup')


def write_today(page, date):
    """Keep one ephemeral page: today's replaces any earlier standup in OUT_DIR."""
    OUT_DIR.mkdir(mode=0o700, exist_ok=True)
    out = OUT_DIR / f'{date}-standup.html'
    partial = out.with_suffix('.tmp')
    partial.write_text(page)
    partial.replace(out)
    for old in OUT_DIR.glob('*-standup.html'):
        if old != out:
            old.unlink()
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('curated', type=Path, help='curated standup JSON')
    parser.add_argument('--digest', type=Path, required=True, help='digest.json written by collect.py')
    parser.add_argument('--open', action='store_true', help='open the page when done')
    parser.add_argument('--cleanup', action='store_true', help='delete the digest folder after rendering')
    args = parser.parse_args()

    digest = json.loads(args.digest.read_text())
    errors = []
    projects = validate(json.loads(args.curated.read_text()), errors)
    groups = digest['projects']
    by_id = {s['id']: s for items in groups.values() for s in items}
    refs = [s for p in projects for s in p['sources']]
    unknown = sorted({r for r in refs if r not in groups and r not in by_id})
    if unknown:
        errors.append(f'sources non presenti nel digest (né gruppi né id di sessione): {", ".join(unknown)}')
    if errors:
        print('Standup non generato:', *errors, sep='\n- ', file=sys.stderr)
        return 1
    claimed = {r for r in refs if r in by_id}

    def sessions_for(sources):
        found = []
        for src in sources:
            found += [s for s in groups[src] if s['id'] not in claimed] if src in groups else [by_id[src]]
        return found

    covered = {s['id'] for p in projects for s in sessions_for(p['sources'])}
    skipped = sorted(name for name, items in groups.items() if any(s['id'] not in covered for s in items))

    date, day = dt.date.fromisoformat(digest['date']), dt.date.fromisoformat(digest['day'])
    label, phrase = day_phrase(date, day)
    data = {'date': f'{date:%d.%m.%Y}', 'day': f'{day:%d.%m.%Y}', 'label': label, 'states': STATES, 'projects': []}
    for p in projects:
        sessions = sessions_for(p['sources'])
        data['projects'].append({'name': p['name'], 'done': p['done'], 'open': p['open'], 'evidence': p['evidence'], **lib.metrics(sessions)})

    page = (TEMPLATE.read_text()
            .replace('__STANDUP_DATA__', json.dumps(data, ensure_ascii=False).replace('</', '<\\/'))
            .replace('__DATE__', data['date'])
            .replace('__DAY_PHRASE__', phrase))
    out = write_today(page, date)

    print(f'standup: {out}')
    if skipped:
        print(f'gruppi con sessioni non incluse: {", ".join(skipped)}')
    if args.cleanup:
        shutil.rmtree(args.digest.parent, ignore_errors=True)
    if args.open and sys.platform == 'darwin':
        subprocess.run(['open', str(out)], check=False)
    return 0


if __name__ == '__main__':
    sys.exit(main())
