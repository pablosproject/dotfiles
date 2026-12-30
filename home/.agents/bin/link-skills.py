#!/usr/bin/env python3
"""Expose named canonical skills to Claude Code without making copies."""
import argparse
import os
from pathlib import Path
import re
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='verify only; change nothing')
    parser.add_argument('skills', nargs='+', help='names in ~/.agents/skills')
    args = parser.parse_args()
    home = Path.home()
    errors = 0
    for name in args.skills:
        if not re.fullmatch(r'[a-z0-9]+(?:-[a-z0-9]+)*', name) or len(name) > 64:
            print(f'ERROR invalid skill name: {name}', file=sys.stderr)
            errors += 1
            continue
        source = home / '.agents' / 'skills' / name
        target = home / '.claude' / 'skills' / name
        if not (source / 'SKILL.md').is_file():
            print(f'ERROR missing {source / "SKILL.md"}', file=sys.stderr)
            errors += 1
            continue
        relative = os.path.relpath(source, target.parent)
        if target.is_symlink() and os.readlink(target) == relative:
            print(f'OK {target} -> {relative}')
        elif target.exists() or target.is_symlink():
            print(f'ERROR refusing to replace {target}; reconcile it manually', file=sys.stderr)
            errors += 1
        elif args.check:
            print(f'ERROR missing link: {target} -> {relative}', file=sys.stderr)
            errors += 1
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            try:
                target.symlink_to(relative, target_is_directory=True)
                print(f'LINK {target} -> {relative}')
            except OSError as exc:
                print(f'ERROR {target}: {exc}', file=sys.stderr)
                errors += 1
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
