#!/usr/bin/env python3
"""Build the rx2cpp sphere v0.28 (records only) from v0.27. Claude (Sonnet 5.6), 2026-12-31; architecture of rx2cpp: Tom Dyer.

usage: python3 -I build28.py V027_PACKAGE ARCHIVE.zip SHA256 OUTDIR

v0.27's articles keep what they say about main and their provenance against rx2cpp-bd690ab9.zip. v0.28 adds one article
about the work on branch wip-2026-10-29, which is not merged to main, with provenance against a second archive.
"""
import hashlib, json, os, shutil, sys, zipfile

BASE, ARCHIVE, SHA, OUT = sys.argv[1:5]
AN = os.path.basename(ARCHIVE)
Z = zipfile.ZipFile(ARCHIVE)
V = '0.28'
H = 'oorexx2cpp/HANDOFF_2026-10-13.md'
F = 'oorexx2cpp/FOUND_2027-01.md'


def load(*p):
    return json.load(open(os.path.join(OUT, *p)))


def dump(obj, *p):
    with open(os.path.join(OUT, *p), 'w') as f:
        json.dump(obj, f, indent=2, ensure_ascii=False)
        f.write('\n')


def sec(member, heading, claim):
    ls = Z.read(member).decode('utf-8').split('\n')
    starts = [i for i, l in enumerate(ls) if l.startswith(heading)]
    if len(starts) != 1:
        sys.exit('FAIL heading %r in %s: %d matches' % (heading, member, len(starts)))
    s = starts[0]
    e = next((j for j in range(s + 1, len(ls)) if ls[j].startswith('## ')), len(ls))
    while e > s + 1 and not ls[e - 1].strip():
        e -= 1
    return {'artifact': AN, 'sha256': SHA, 'member': member, 'line_start': s + 1, 'line_end': e, 'claim': claim}


def whole(member, claim):
    Z.getinfo(member)
    return {'artifact': AN, 'sha256': SHA, 'member': member, 'claim': claim}


def sub(path, old, new, count=1):
    s = open(os.path.join(OUT, path)).read()
    if s.count(old) != count:
        sys.exit('FAIL %r in %s: %d matches, want %d' % (old, path, s.count(old), count))
    open(os.path.join(OUT, path), 'w').write(s.replace(old, new))


if os.path.exists(OUT):
    sys.exit('FAIL %s exists' % OUT)
shutil.copytree(BASE, OUT)
P = 'packs/rx2cpp'

sphere = load(P, '00-sphere.json')
sphere['version'] = V
dump(sphere, P, '00-sphere.json')
for path in ((P, '01-access-policy.json'), ('profiles', 'rx2cpp.json'), (P, 'corpora', 'rx2cpp.lessons.json')):
    d = load(*path)
    d['version'] = V
    dump(d, *path)

branch = {
    'kind': 'article', 'id': 'rx2cpp.branch-work', 'version': V, 'sphere': 'rx2cpp', 'section': 'start',
    'title': 'Work on branch wip-2026-10-29 that is NOT on main (31 December 2026)',
    'summary': "On branch wip-2026-10-29 and NOT merged to main. Commit 682c324e, records in ee63e78c. In compiled code "
        ".CONTEXT~EXECUTABLE~SOURCE now answers the source lines as the interpreter does (fee15ded, then 682c324e, which "
        "keeps the executable's identity after test_context.sh caught it). The whole gate of 682c324e passed against ooRexx "
        "trunk r14504: regression 147 of 147, ooTest groups at their baseline, self-build, pbench2 dumps identical; Debug "
        "4.29x, Release 1.75x (an earlier build run beside it: 1.83x; not examined). Found and not repaired: two cases of "
        "wrong output with no error (PROCEDURE EXPOSE of a compound variable; an object with UNKNOWN and no MAKESTRING used "
        "as a string) and two refusals. The other articles describe main; where they say SOURCE is empty, that is still so on main.",
    'procedure': ['Read FOUND_2027-01.md before working on any of the finds; the programs are in experiments/found_2027-01/.',
                  'Merging to main is a separate step that Tom Dyer orders; this sphere does not record one.'],
    'invariants': ['Nothing in this article is true of main until a merge is recorded.',
                   'A sphere publication receipt says the sphere is well formed; it says nothing about the compiler.'],
    'authority': 'project-artifact',
    'topics': ['branch', 'not merged', 'r14504', 'SOURCE', 'found'],
    'provenance': [
        sec(H, '## 2026-12-31: what was done', 'What changed, the gate of 682c324e, not merged.'),
        sec(H, '## 2026-12-31: work plan for Sonnet', 'The plan.'),
        whole('oorexx2cpp/SONNET_PLAN_2026-12-31.md', 'Tasks, rules and known differences.'),
        whole(F, 'What was found and not repaired.'),
        whole('oorexx2cpp/experiments/found_2027-01/expose_tail.rex', 'Wrong output: PROCEDURE EXPOSE of a compound variable.'),
        whole('oorexx2cpp/experiments/found_2027-01/unknown_string.rex', 'Wrong output: UNKNOWN and no MAKESTRING.'),
        whole('oorexx2cpp/native/test_program_constructs10.sh', 'Fixtures of the work.'),
    ],
}
if not 200 < len(branch['summary']) <= 1200:
    sys.exit('FAIL summary %d characters' % len(branch['summary']))
dump(branch, P, 'articles', 'rx2cpp.branch-work.json')

for name in sorted(os.listdir(os.path.join(OUT, P, 'articles'))):
    a = load(P, 'articles', name)
    a['version'] = V
    if a['id'] == 'rx2cpp.start':
        old = 'Since 2026-12-30 the reference interpreter is ooRexx trunk r14482 (Debug for the tests, Release as the second benchmark lane); before: r14383. '
        if old not in a['summary']:
            sys.exit('FAIL start summary')
        a['summary'] = a['summary'].replace(old, 'Main: reference ooRexx trunk r14482. Branch wip-2026-10-29 is at 682c324e, NOT merged to main, gated against r14504: see rx2cpp.branch-work. ')
        if len(a['summary']) > 1200:
            sys.exit('FAIL start summary %d characters' % len(a['summary']))
    dump(a, P, 'articles', name)

c = load(P, 'corpora', 'rx2cpp.continuity.json')
c['version'] = V
c['records'].append({'topic': 'branch not merged',
    'rule': "31 December 2026: wip-2026-10-29 at 682c324e (records ee63e78c) is NOT merged to main. Gate against ooRexx trunk r14504: regression 147 of 147, self-build and pbench2 passed. Main is still b150cf41."})
dump(c, P, 'corpora', 'rx2cpp.continuity.json')

d = load('integration.json')
d['package']['version'] = V
d['publish']['tree']['path'] = 'spheres/rx2cpp_compiler_sphere_v' + V
dump(d, 'integration.json')

sub('README.md', '# rx2cpp compiler sphere v0.27', '# rx2cpp compiler sphere v0.28')
sub('README.md', 'Grounded baseline:', """**Branch work, not on main:** branch `wip-2026-10-29` is at commit `682c324e` (records `ee63e78c`) and is NOT merged
to main. Its gate ran against ooRexx trunk r14504 and passed. See article `rx2cpp.branch-work`, whose provenance is the
second archive `%s` (SHA-256 `%s`,
`git archive --format=zip ee63e78c oorexx2cpp`).

Grounded baseline (main):""" % (AN, SHA))
sub('README.md', "Every article's `provenance[]`", "Every other article's `provenance[]`")
sub('README.md', 'Articles: start,', 'Articles: start, branch-work,')
sub('CHANGELOG.md', '# Changelog\n\n', """# Changelog

## 0.28 (2026-12-31)
- Records only. New article rx2cpp.branch-work: the work on wip-2026-10-29 (682c324e, records ee63e78c), NOT merged to
  main, gated against ooRexx trunk r14504: the plan, the gate, the repair, what was found. Nothing said about main changed.

""")
sub('tests/run.sh', 'for id in rx2cpp.start ', 'for id in rx2cpp.start rx2cpp.branch-work ')
sub('tests/run.sh', ' r14482; do', ' r14482 r14504; do')
sub('tests/run.sh', 'PASS RX2CPP SPHERE v0.27', 'PASS RX2CPP SPHERE v0.28')
t = 'tests/test_sphere.rex'
sub(t, '31 December 2026 (v0.27).', "31 December 2026 (v0.27), Claude (Sonnet 5.6), 31 December 2026 (v0.28).")
sub(t, "artifact = 'rx2cpp-bd690ab9.zip'\n", "artifact = 'rx2cpp-bd690ab9.zip'\nbranchArtifact = '%s'\nbranchSha = '%s'\n" % (AN, SHA))
sub(t, "articles~items = 15, '15 articles (", "articles~items = 16, '16 articles (")
sub(t, "call check p['artifact'] = artifact & p['sha256'] = sha, aname': provenance names' artifact\n",
       "if aname == 'rx2cpp.branch-work' then call check p['artifact'] = branchArtifact & p['sha256'] = branchSha, aname': provenance names' branchArtifact\n"
       "    else call check p['artifact'] = artifact & p['sha256'] = sha, aname': provenance names' artifact\n")
n = 300 + len(branch['provenance'])
sub(t, "call check provs = 300, '300 provenance entries (", "call check provs = %d, '%d provenance entries (" % (n, n))

sub('qualification/QUALIFICATION.txt', 'rx2cpp compiler sphere v0.27 qualification', """rx2cpp compiler sphere v0.28 qualification (records only; Claude (Sonnet 5.6), 2026-12-31)
Added: article rx2cpp.branch-work and one continuity record, about branch wip-2026-10-29 at 682c324e, NOT merged to
main, gated against ooRexx trunk r14504. %d provenance entries against %s (SHA-256
%s).
16 articles; %d provenance entries in all. What follows is v0.27's qualification, unchanged, about main.

----- v0.27 -----
rx2cpp compiler sphere v0.27 qualification""" % (len(branch['provenance']), AN, SHA, n))
shutil.copy(os.path.abspath(__file__), os.path.join(OUT, 'qualification', 'build', 'build28.py'))
rows = []
for dp, dn, fn in os.walk(OUT):
    for f in fn:
        rel = os.path.relpath(os.path.join(dp, f), OUT)
        if rel != 'qualification/MANIFEST.sha256':
            rows.append((rel, hashlib.sha256(open(os.path.join(dp, f), 'rb').read()).hexdigest()))
open(os.path.join(OUT, 'qualification', 'MANIFEST.sha256'), 'w').write(''.join('%s  %s\n' % (h, r) for r, h in sorted(rows)))
print('BUILT', OUT, n, 'provenance entries')
