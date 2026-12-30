# judge.py N SEED -- GR19: a second reading of the ordinal rule, which shares no code with the plugin or with Reasoned Thought.
# It makes N random sets, asks the plugin through tests/batch.rex, and compares every status.
# It was written from the README of oorexx_reasoned_thought v0.2-dev6 and the contract of its combiner, by the same author as the
# plugin: it shows faults of the plugin's plumbing, and not of the reading of the rule.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
import json, random, subprocess, sys, tempfile, os
T = {'STYLOMETRIC': 1, 'TESTIMONY': 2, 'DOCUMENTARY': 3, 'PROVENANCE': 4}
def claim_state(c, evs):
    best = {}
    for e in sorted(evs, key=lambda e: e['id']):
        k = (e.get('source', 'id:' + e['id']), e['kind'], e.get('undercuts', ''), e.get('binds', 'GENERAL'))
        if k not in best or T[e['class']] > T[best[k]['class']]: best[k] = e
    st = {e['id']: 'DUPLICATE' for e in evs if best[(e.get('source', 'id:' + e['id']), e['kind'], e.get('undercuts', ''), e.get('binds', 'GENERAL'))] is not e}
    todo = [e for e in evs if e['id'] not in st]
    while todo:
        left = []
        for e in todo:
            att = [u for u in evs if u['kind'] == 'UNDERCUT' and u.get('undercuts') == e['id']]
            if any(u['id'] not in st for u in att): left.append(e); continue
            live = [T[u['class']] for u in att if st[u['id']] == 'LIVE']
            if e.get('binds', 'GENERAL') != 'GENERAL' and e['binds'] not in c.get('accepts', []): st[e['id']] = 'INELIGIBLE'
            elif live and max(live) > T[e['class']]: st[e['id']] = 'DEFEATED'
            elif T[e['class']] in live or any(st[u['id']] == 'DISPUTED' for u in att): st[e['id']] = 'DISPUTED'
            else: st[e['id']] = 'LIVE'
        if len(left) == len(todo): return None, st
        todo = left
    s = max([T[e['class']] for e in evs if st[e['id']] == 'LIVE' and e['kind'] == 'SUPPORT'] or [0])
    r = max([T[e['class']] for e in evs if st[e['id']] == 'LIVE' and e['kind'] == 'REBUT'] or [0])
    quarantined = [T[e['class']] for e in evs if st[e['id']] == 'DISPUTED']
    say, settle = T[c.get('sayAt', 'TESTIMONY')], T.get(c.get('settleAt'), 0)
    if quarantined and max(quarantined) >= max(s, r): return 'DISPUTED', st
    if s == r: return ('DISPUTED' if s or quarantined else 'UNDETERMINED'), st
    if s > r: return ('SETTLED' if settle and s >= settle and s >= say else 'SUPPORTED' if s >= say else 'HINT'), st
    return ('REBUTTED' if r >= say else 'HINT'), st
def decisions(q, cs):
    byid = {d['id']: d for d in q['decisions']}
    def ok(i, seen):
        if i in cs: return cs[i] in ('SETTLED', 'SUPPORTED')
        if i in seen: return False
        d = byid[i]
        return all((cs[o] == 'SETTLED' if o in d.get('needsSettled', []) else ok(o, seen | {i})) for o in d['restsOn'])
    return {i: 'STANDS' if ok(i, frozenset()) else 'FALLS' for i in byid}
def make(R):
    q = {'claims': [], 'evidence': [], 'decisions': []}
    for i in range(R.randint(1, 5)):
        c = {'id': 'C%02d' % i}
        if R.random() < .4: c['settleAt'] = R.choice(list(T))
        if R.random() < .3: c['sayAt'] = R.choice(list(T))
        if 'settleAt' in c and T[c['settleAt']] < T[c.get('sayAt', 'TESTIMONY')]: c['settleAt'] = c.get('sayAt', 'TESTIMONY')
        if R.random() < .4: c['accepts'] = ['INVOICE']
        q['claims'].append(c); mine = []
        for k in range(R.randint(0, 7)):
            e = {'id': 'E%02d_%02d' % (i, k), 'claim': c['id'], 'class': R.choice(list(T)), 'kind': R.choice(['SUPPORT', 'SUPPORT', 'REBUT'])}
            if mine and R.random() < .35: e['kind'] = 'UNDERCUT'; e['undercuts'] = R.choice(mine)['id']
            if R.random() < .4: e['source'] = R.choice(['Ann', 'Bob', 'the log'])
            if R.random() < .2: e['binds'] = R.choice(['INVOICE', 'DELIVERY'])
            mine.append(e)
        q['evidence'] += mine
    ids = [c['id'] for c in q['claims']]
    for i in range(R.randint(0, 4)):
        on = R.sample(ids, R.randint(1, min(3, len(ids)))); d = {'id': 'D%02d' % i, 'restsOn': on}
        ns = [o for o in on if o.startswith('C') and R.random() < .3 and any(c['id'] == o and 'settleAt' in c for c in q['claims'])]
        if ns: d['needsSettled'] = ns
        q['decisions'].append(d); ids.append(d['id'])
    R.shuffle(q['evidence']); R.shuffle(q['claims'])
    return q
n, R = int(sys.argv[1]), random.Random(int(sys.argv[2])); qs = [make(R) for _ in range(n)]
f = tempfile.NamedTemporaryFile('w', suffix='.txt', delete=False); f.write(''.join('weigh|' + json.dumps(q) + '\n' for q in qs)); f.close()
out = subprocess.run(['rexx', 'tests/batch.rex', f.name], capture_output=True, text=True).stdout.strip().split('\n'); os.unlink(f.name)
bad = 0; seen = {}
if len(out) != n: print('the plugin gave', len(out), 'answers for', n, 'questions:', out[-1][:300]); sys.exit(1)
for q, line in zip(qs, out):
    code, body = line.split(' ', 1); a = json.loads(body); cs = {}; want_ev = {}; cyc = False
    for c in q['claims']:
        s, st = claim_state(c, [e for e in q['evidence'] if e['claim'] == c['id']])
        if s is None: cyc = True
        cs[c['id']] = s; want_ev.update(st)
    if cyc: got = (code, a['status']); want = ('422', 'INVALID')
    else:
        want = ('200', cs, want_ev, decisions(q, cs))
        got = (code, {c['id']: c['status'] for c in a.get('claims', [])}, {e['id']: e['state'] for c in a.get('claims', []) for e in c['evidence']}, {d['id']: d['status'] for d in a.get('decisions', [])})
        for s in cs.values(): seen[s] = seen.get(s, 0) + 1
        for s in want[3].values(): seen[s] = seen.get(s, 0) + 1
        for s in want_ev.values(): seen[s] = seen.get(s, 0) + 1
    if got != want:
        bad += 1
        if bad < 4: print('DIFFERENT', json.dumps(q), '\n want', want, '\n got ', got)
print('seen:', ' '.join('%s %d' % kv for kv in sorted(seen.items())))
need = ['SETTLED', 'SUPPORTED', 'REBUTTED', 'DISPUTED', 'HINT', 'UNDETERMINED', 'STANDS', 'FALLS', 'LIVE', 'DEFEATED', 'INELIGIBLE', 'DUPLICATE']
miss = [s for s in need if seen.get(s, 0) < 5]
if miss: print('too few of', miss); sys.exit(1)
print('GR19', 'PASS' if not bad else 'FAIL', n, 'sets,', bad, 'different'); sys.exit(1 if bad else 0)
