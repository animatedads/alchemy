#!/usr/bin/env python3
"""Strict RPG source check: real AS/400 rules OS4 is lenient about.
Every .rpgle line <= 80 columns; at most one statement per line
(nothing but a comment may follow a statement's semicolon).
Semicolons inside string literals and // comments do not count.
"""
import glob, os, sys
os.chdir(os.path.join(os.path.dirname(__file__), '..'))
bad = []
for f in sorted(glob.glob('FLYLO/*.rpgle')):
    for n, line in enumerate(open(f), 1):
        line = line.rstrip('\n')
        if len(line) > 80:
            bad.append(f'{f}:{n}: {len(line)} columns')
        if line.lstrip().startswith('//'):
            continue
        code, q = '', False
        for ch in line:
            if ch == "'":
                q = not q
                code += ch
                continue
            if q:
                continue
            if code.endswith('/') and ch == '/':
                code = code[:-1]
                break
            code += ch
        if code.count(';') > 1:
            bad.append(f'{f}:{n}: more than one statement: {line.strip()}')
        elif ';' in code and code.split(';', 1)[1].strip():
            bad.append(f'{f}:{n}: text after semicolon: {line.strip()}')
for b in bad:
    print('STRICT FAIL', b)
print(f'rpg strict: {len(glob.glob("FLYLO/*.rpgle"))} programs, '
      f'{len(bad)} violations')
sys.exit(1 if bad else 0)
