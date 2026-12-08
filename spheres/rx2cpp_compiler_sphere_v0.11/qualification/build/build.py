#!/usr/bin/env python3
"""Build the rx2cpp sphere v0.11 from v0.10 (Claude (Opus 5.5), 2026-12-08; architecture of rx2cpp: Tom Dyer).

usage: python3 -I build.py ARCHIVE.zip SHA256 BASE_COMMIT OUTDIR

Every provenance entry is computed against the archive: a section entry gives the heading's line through the last
non-blank line before the next heading (of any level); a row entry gives the one line that contains the text.
The build fails if a member, heading or row is not in the archive.
"""
import json, os, shutil, sys, zipfile

ARCHIVE, SHA, BASE, OUT = sys.argv[1:5]
V6 = '/tmp/cc/sphere10/pkg'   # the published v0.10 package (name kept from v0.7's builder)
VERSION = '0.11'
AN = os.path.basename(ARCHIVE)
Z = zipfile.ZipFile(ARCHIVE)
H = 'oorexx2cpp/HANDOFF_2026-10-13.md'
PB = 'oorexx2cpp/ootest/parser_bench/README.md'


def lines(member):
    return Z.read(member).decode('utf-8').split('\n')


def sec(member, heading, claim):
    ls = lines(member)
    starts = [i for i, l in enumerate(ls) if l.rstrip() == heading or l.startswith(heading)]
    if len(starts) != 1:
        sys.exit('FAIL heading %r in %s: %d matches' % (heading, member, len(starts)))
    s = starts[0]
    level = len(heading) - len(heading.lstrip('#'))
    e = len(ls)
    for j in range(s + 1, len(ls)):
        l = ls[j]
        if l.startswith('#'):   # the section's own text: up to the next heading of any level
            e = j
            break
    while e > s + 1 and ls[e - 1].strip() == '':
        e -= 1
    return {'artifact': AN, 'sha256': SHA, 'member': member, 'line_start': s + 1, 'line_end': e, 'claim': claim}


def row(member, text, claim):
    ls = lines(member)
    hits = [i for i, l in enumerate(ls) if text in l]
    if len(hits) != 1:
        sys.exit('FAIL row %r in %s: %d matches' % (text, member, len(hits)))
    return {'artifact': AN, 'sha256': SHA, 'member': member, 'line_start': hits[0] + 1, 'line_end': hits[0] + 1,
            'claim': claim}


def span(member, text, count, claim):
    r = row(member, text, claim)
    r['line_end'] = r['line_start'] + count - 1
    return r


def whole(member, claim):
    Z.getinfo(member)
    return {'artifact': AN, 'sha256': SHA, 'member': member, 'claim': claim}


def article(id, section, title, summary, procedure, invariants, topics, provenance):
    a = {'kind': 'article', 'id': id, 'version': VERSION, 'sphere': 'rx2cpp', 'section': section, 'title': title,
         'summary': summary}
    if procedure:
        a['procedure'] = procedure
    if invariants:
        a['invariants'] = invariants
    a['authority'] = 'project-artifact'
    a['topics'] = topics
    a['provenance'] = provenance
    return a


exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'content.py')).read())

if os.path.exists(OUT):
    sys.exit('FAIL %s exists' % OUT)
shutil.copytree(V6, OUT)
P = os.path.join(OUT, 'packs', 'rx2cpp')


def dump(path, obj):
    with open(path, 'w') as f:
        json.dump(obj, f, indent=2, ensure_ascii=False)
        f.write('\n')


for name in ('00-sphere.json', '01-access-policy.json'):
    d = json.load(open(os.path.join(P, name)))
    d['version'] = VERSION
    if name == '00-sphere.json':
        d['start_here'] = START_HERE
        d['sections'] = SECTIONS
        d['purpose'] = PURPOSE
    dump(os.path.join(P, name), d)
d = json.load(open(os.path.join(OUT, 'profiles', 'rx2cpp.json')))
d['version'] = VERSION
dump(os.path.join(OUT, 'profiles', 'rx2cpp.json'), d)

for f in os.listdir(os.path.join(P, 'articles')):
    os.remove(os.path.join(P, 'articles', f))
for a in ARTICLES:
    dump(os.path.join(P, 'articles', a['id'] + '.json'), a)

for cid, extra, drop in (('rx2cpp.lessons', LESSONS_ADD, ()), ('rx2cpp.continuity', CONTINUITY_ADD, CONTINUITY_DROP)):
    path = os.path.join(P, 'corpora', cid + '.json')
    d = json.load(open(path))
    d['version'] = VERSION
    d['records'] = [r for r in d['records'] if r.get('topic') not in drop] + extra
    dump(path, d)

open(os.path.join(OUT, 'README.md'), 'w').write(README)
open(os.path.join(OUT, 'CHANGELOG.md'), 'w').write(CHANGELOG + open(os.path.join(V6, 'CHANGELOG.md')).read().split('\n', 2)[2])
open(os.path.join(OUT, 'tests', 'run.sh'), 'w').write(RUN_SH)
n = sum(len(a['provenance']) for a in ARTICLES)
print('BUILT', OUT, len(ARTICLES), 'articles', n, 'provenance entries')
