# judge.py -- python3 -I tests/judge.py PLACE N SEED DAY : random final codes and countries, asked of this package and of HMRC's Trade Tariff service, which
# has its own data feed and its own code. Needs the network, so it is not run on Autobuild. Python on purpose: another program in another language.
# VAT and excise (types 305, 306, 3xx of HMRC) are not in the list of the Department for Business and Trade and are left out of the comparison.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
import sys, json, random, subprocess, time
book, n, seed = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); random.seed(seed)
rows = [l.rstrip('\n').split('\t') for l in open('data/eu/codes.tsv' if book == 'EU' else 'data/codes.tsv')][1:]; parents = {r[3] for r in rows}
final = [r[1] for r in rows if r[2] == '80' and r[0] not in parents]
land = ['CN', 'US', 'IN', 'FR', 'RU', 'TR', 'JP', 'NG', 'BD', 'VN', 'BR', 'NO', 'KP', 'IR', 'AU', 'ZA', 'CH', 'UA', 'KE', 'MX']
if book == 'EU': land.remove('FR')   # the EU does not trade abroad with itself
ask = [(random.choice(final), random.choice(land)) for _ in range(n)]
ours = subprocess.run(['rexx', 'tests/ours.rex', book, sys.argv[4]], input='\n'.join(' '.join(a) for a in ask) + '\n', capture_output=True, text=True).stdout.strip().split('\n')
def plain(s):
    import re
    s = re.sub(r'\bm[23]\b|100 litres|1000 litres|[Hh]ectolitres?( \(100 litres\))?', '', (s or '').replace('£', '')); s = s.replace('/ 100 l', ''); return ' '.join(format(float(x), 'g') for x in re.findall(r'\d+(?:\.\d+)?', s.replace(',', '')))
same = diff = lost = 0; seen = {}
for (code, k), line in zip(ask, ours):
    mine = {tuple(x.split(':')) for x in line.split('|', 1)[1].split(';') if x}
    r = subprocess.run(['curl', '-sS', '--max-time', '40', '-g', 'https://www.trade-tariff.service.gov.uk/%sapi/v2/commodities/%s?filter[geographical_area_id]=%s' % ('xi/' if book == 'EU' else '', code, k)], capture_output=True, text=True).stdout
    time.sleep(0.25)
    try: d = json.loads(r); d['data']
    except Exception: lost += 1; print('NO ANSWER', code, k, r[:80]); continue
    inc = {(i['type'], i['id']): i for i in d['included']}; theirs = set()
    for way in ('import_measures', 'export_measures'):
        for x in d['data']['relationships'][way]['data']:
            m = inc[('measure', x['id'])]; rel = m['relationships']; t = rel['measure_type']['data']['id']
            q = (rel.get('order_number') or {}).get('data'); e = (rel.get('duty_expression') or {}).get('data'); b = inc[(e['type'], e['id'])]['attributes'].get('verbose_duty') if e else ''
            theirs.add((way[0].upper(), t, rel['geographical_area']['data']['id'], q['id'] if q else '', plain(b)))
    theirs = {x for x in theirs if x[1] not in ('305', '306') and not x[1].startswith(('DA', 'DB', 'DC', 'DD', 'DE', 'DF', 'DG', 'DH', 'DI', 'DJ', 'DO', 'DP', 'EA', 'EB', 'EC', 'ED', 'EE', 'EF', 'EG', 'EH', 'EI', 'EX', 'FA', 'FB', 'FC', 'LA', 'LB', 'LC', 'LD', 'LE', 'LF'))}
    # EU quotas that HMRC does not list for Northern Ireland are counted apart; VAT and excise stand in neither
    q = {x for x in mine if x[1] in ('122', '123') and not any(y[3] == x[3] for y in theirs)} if book == 'EU' else set()
    if q: seen['quota'] = seen.get('quota', 0) + 1; mine = mine - q
    if {(a, b, c, d, plain(e)) for a, b, c, d, e in mine} == theirs: same += 1
    else:
        diff += 1; print('DIFFERS', code, k, 'only ours', sorted({(a, b, c, d, plain(e)) for a, b, c, d, e in mine} - theirs)[:6], 'only HMRC', sorted(theirs - {(a, b, c, d, plain(e)) for a, b, c, d, e in mine})[:6])
print('JUDGE', n, 'same', same, 'differ', diff, 'no answer', lost, 'of them with quotas that HMRC does not list', seen.get('quota', 0))
