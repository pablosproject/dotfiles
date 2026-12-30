"""Read local Pi and Claude Code session logs for one day and measure them per project."""
import datetime as dt
import json
from pathlib import Path

HOME = Path.home()
SOURCES = [('Pi', HOME / '.pi/agent/sessions'), ('Claude', HOME / '.claude/projects')]
ACTIVE_GAP = 300
TURN_CHARS = 600
SESSION_TURNS = (10, 30)


def plain(message):
    content = message.get('content', '')
    if isinstance(content, str):
        return content
    if not isinstance(content, list):
        return ''
    return '\n'.join(b.get('text', '') for b in content if isinstance(b, dict) and b.get('type') == 'text')


def project_for(cwd, roots={}):
    """Name a session's project after its git repository, or its working folder."""
    if not cwd:
        return 'Senza cartella'
    if cwd not in roots:
        folder = Path(cwd)
        root = next((d for d in [folder, *folder.parents] if (d / '.git').exists() and d != HOME), folder)
        roots[cwd] = root.name or str(root)
    return roots[cwd]


def parse_time(value):
    if not isinstance(value, str):
        return None
    try:
        return dt.datetime.fromisoformat(value.replace('Z', '+00:00')).astimezone()
    except ValueError:
        return None


def is_narrative(role, text):
    return role in ('user', 'assistant') and text.strip() and not text.lstrip().startswith('<')


def collect(day):
    """Return sessions with events on `day` (local time), keyed by (source, session id)."""
    sessions, malformed = {}, 0
    for source, base in SOURCES:
        for path in base.rglob('*.jsonl'):
            if dt.datetime.fromtimestamp(path.stat().st_mtime).astimezone().date() < day:
                continue
            cwd, first, session_id, records = '', '', path.stem.split('.sync-conflict-')[0], []
            with path.open(errors='replace') as handle:
                for line in handle:
                    try:
                        entry = json.loads(line)
                    except ValueError:
                        malformed += 1
                        continue
                    if not isinstance(entry, dict):
                        continue
                    cwd = cwd or entry.get('cwd', '')
                    if entry.get('type') == 'session':
                        session_id = entry.get('id', session_id)
                    message = entry.get('message') or {}
                    if not first and message.get('role') == 'user' and is_narrative('user', plain(message)):
                        first = plain(message).strip()
                    time = parse_time(entry.get('timestamp'))
                    if time and time.date() == day and (message.get('role') in ('user', 'assistant', 'toolResult') or entry.get('type') == 'usage'):
                        records.append((time, entry))
            if not records:
                continue
            subagent = 'subagents' in path.parts
            session = sessions.setdefault((source, session_id), {
                'source': source, 'id': session_id, 'paths': set(), 'events': {}, 'usage': {}, 'turns': {},
                'project': project_for(cwd), 'cwd': cwd, 'topic': first[:300], 'subagent': subagent,
            })
            session['paths'].add(str(path))
            for time, entry in records:
                message = entry.get('message') or {}
                role = message.get('role')
                event_id = entry.get('uuid') or entry.get('id') or f'{time.isoformat()}:{role}'
                if role in ('user', 'assistant', 'toolResult'):
                    session['events'][event_id] = time
                    text = plain(message)
                    if not subagent and is_narrative(role, text):
                        session['turns'][event_id] = (time, role, text.strip()[:TURN_CHARS])
                usage = message.get('usage') if role == 'assistant' else entry.get('usage') if entry.get('type') == 'usage' else None
                if not usage:
                    continue
                usage_id = message.get('id') or event_id
                values = [usage.get('input', usage.get('input_tokens', 0)) or 0, usage.get('output', usage.get('output_tokens', 0)) or 0,
                          usage.get('cacheRead', usage.get('cache_read_input_tokens', 0)) or 0, usage.get('cacheWrite', usage.get('cache_creation_input_tokens', 0)) or 0]
                cost = (usage.get('cost') or {}).get('total') if isinstance(usage.get('cost'), dict) else None
                previous = session['usage'].get(usage_id)
                if previous:
                    values = [max(a, b) for a, b in zip(values, previous['tokens'])]
                    cost = cost if cost is not None else previous['cost']
                session['usage'][usage_id] = {'tokens': values, 'cost': cost}
    return [s for s in sessions.values() if s['events']], malformed


def to_digest(session):
    times = sorted(set(session['events'].values()))
    turns = sorted(session['turns'].values())
    head, tail = SESSION_TURNS
    if len(turns) > head + tail:
        turns = turns[:head] + [(turns[head][0], 'nota', f'… {len(turns) - head - tail} messaggi omessi …')] + turns[-tail:]
    usage = list(session['usage'].values())
    return {
        'source': session['source'], 'id': session['id'], 'subagent': session['subagent'], 'cwd': session['cwd'],
        'topic': session['topic'], 'paths': sorted(session['paths']),
        'start': times[0].isoformat(), 'end': times[-1].isoformat(),
        'intervals': [[a.isoformat(), b.isoformat()] for a, b in zip(times, times[1:]) if 0 < (b - a).total_seconds() <= ACTIVE_GAP],
        'tokens': [sum(u['tokens'][i] for u in usage) for i in range(4)],
        'responses': len(usage), 'priced': sum(u['cost'] is not None for u in usage),
        'cost': sum(u['cost'] for u in usage if u['cost'] is not None),
        'excerpt': [[t.strftime('%H:%M'), role, text] for t, role, text in turns],
    }


def merged_seconds(intervals):
    merged = []
    for start, end in sorted(intervals):
        if merged and start <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], end))
        else:
            merged.append((start, end))
    return sum((b - a).total_seconds() for a, b in merged)


def duration(value):
    if 0 < value < 30:
        return '< 1 min'
    minutes = round(value / 60)
    return f'{minutes // 60} h {minutes % 60:02d} min' if minutes >= 60 else f'{minutes} min'


def number(value):
    if value >= 1_000_000:
        return f'{value / 1_000_000:.2f} M'.replace('.', ',')
    if value >= 1000:
        return f'{value / 1000:.0f} k'
    return str(value)


def metrics(sessions):
    """Summarise digest sessions (any mix of projects) for the details panel."""
    if not sessions:
        return {'time': '—', 'agent': '—', 'span': 'nessuna sessione', 'sessions': '0 sessioni', 'tokens': '—'}
    iv = lambda s: [(dt.datetime.fromisoformat(a), dt.datetime.fromisoformat(b)) for a, b in s['intervals']]
    main = [s for s in sessions if not s['subagent']]
    start = min(dt.datetime.fromisoformat(s['start']) for s in sessions)
    end = max(dt.datetime.fromisoformat(s['end']) for s in sessions)
    span = f'{start:%H:%M}' if f'{start:%H:%M}' == f'{end:%H:%M}' else f'{start:%H:%M}–{end:%H:%M}'
    by_source = {}
    for s in main:
        by_source[s['source']] = by_source.get(s['source'], 0) + 1
    count = len(main)
    sources = ', '.join(f'{n} {k}' for k, n in by_source.items()) if len(by_source) > 1 else next(iter(by_source), '')
    label = f'{count} {"sessione" if count == 1 else "sessioni"}' + (f' · {sources}' if sources else '')
    if len(main) < len(sessions):
        label += ' · sottoagenti inclusi'
    return {
        'time': duration(merged_seconds([i for s in sessions for i in iv(s)])),
        'agent': duration(sum(merged_seconds(iv(s)) for s in sessions)),
        'span': span, 'sessions': label,
        'tokens': number(sum(sum(s['tokens']) for s in sessions)),
    }
