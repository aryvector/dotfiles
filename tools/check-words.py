#!/usr/bin/env python3
"""Reads the QML of the themes, without a desktop: check-words.py [theme...], all of them without a name.
A time or date goes through Settings (When in the lock), so that 12 hours and the order of the date count everywhere. And an
id must not have the name of a property of every Item: inside another item that name is the property, not the id."""
import re, sys
from pathlib import Path

themes = Path(__file__).resolve().parent.parent / 'shell/themes'
RULES = [
    ('its own time or date', re.compile(r'"[^"]*\bh{1,2}:mm|toLocale(Date|Time)?String\((?![^)]*"d{3,4}"\))|sun(rise|set)?\S*\.slice\(11|\.sun\?\.\[1\]\.slice')),
    ('an id with the name of a property', re.compile(r'\bid: (state|states|scale|data|children|clip|focus|enabled|visible|opacity|rotation|layer|transform|width|height)\b')),
    ('a command to type for the weather', re.compile(r'aryshell weather <')),
]
bad = 0
for name in sys.argv[1:] or sorted(f.parent.name for f in themes.glob('*/theme.json')):
    files = sorted((themes / name).glob('*.qml'))
    if not files: sys.exit(f'no theme {name}')
    found = [f'{f.name}:{n}: {what}' for f in files for n, line in enumerate(f.read_text().splitlines(), 1) for what, rule in RULES if rule.search(line)]
    bad += len(found)
    print('ok  ' if not found else 'BAD ', name, *('\n       ' + line for line in found))
sys.exit(bad > 0)
