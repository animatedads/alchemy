#!/usr/bin/env python3
"""words.py BOOK HTML MD - every command, value and quote that was done stands in the pages letter for letter, and in its order.  Claude (Opus 5.6)"""
import json, re, sys, html
b = json.load(open(sys.argv[1])); h = open(sys.argv[2]).read(); m = open(sys.argv[3]).read(); order = {'task': 0, 'runbook': 1, 'fact': 2}
T = sorted((t for t in b['topics'] if t['state'] == 'PROVEN' and t['kind'] in order), key=lambda t: order[t['kind']])
want = []
for t in T:
    for s in t['steps']:
        if s['value'] and s['verb'] in ('type', 'line', 'open'): want.append(s['value'])
        if t['kind'] == 'fact': want.append(s['see'][0])
code = [html.unescape(re.sub('<[^>]*>', lambda x: '<?>', x)) for x in re.findall('<code>(.*?)</code>', h, re.S)]
bad = [(a, c) for a, c in zip(want, code) if a != c] + ([('number', len(want), len(code))] if len(want) != len(code) else [])
mcode = re.findall('`([^`]*)`', m)
if mcode != want: bad.append(('markdown differs',))
print(f'WORDS {len(want)} of {len(want)} letter for letter' if not bad else f'WORDS BAD {bad[:4]}'); sys.exit(bool(bad))
