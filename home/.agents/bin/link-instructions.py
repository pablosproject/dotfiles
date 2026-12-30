#!/usr/bin/env python3
"""Link shared working agreements into each agent's default instruction location."""
import argparse
import os
from pathlib import Path
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='verify only; change nothing')
    args = parser.parse_args()
    home = Path.home()
    source = home / '.agents' / 'AGENTS.md'
    style = home / '.agents' / 'code-style' / 'typescript.md'
    targets = [
        home / '.pi' / 'agent' / 'AGENTS.md',
        home / '.codex' / 'AGENTS.md',
        home / '.claude' / 'CLAUDE.md',
    ]
    errors = []
    for required in (source, style):
        if not required.is_file():
            errors.append(f'missing {required}')
    for target in targets[:2]:
        override = target.with_name('AGENTS.override.md')
        if override.exists() or override.is_symlink():
            errors.append(f'{override} shadows the shared instructions')
    pending = []
    for target in targets:
        relative = os.path.relpath(source, target.parent)
        if target.is_symlink() and os.readlink(target) == relative:
            print(f'OK {target} -> {relative}')
        elif target.exists() or target.is_symlink():
            errors.append(f'refusing to replace {target}; reconcile it manually')
        elif args.check:
            errors.append(f'missing link: {target} -> {relative}')
        else:
            pending.append((target, relative))
    if errors:
        for error in errors:
            print(f'ERROR {error}', file=sys.stderr)
        return 1
    for target, relative in pending:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.symlink_to(relative)
        print(f'LINK {target} -> {relative}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
