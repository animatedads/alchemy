# judge_sale.py -- who accounts, tax points and periods, written a second time from the sources and not from the table. Python on purpose.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. python3 -I judge_sale.py who | dates SETS SEED
import calendar, datetime as D, itertools, json, random, sys
from fractions import Fraction as F
def ni(f):
    biz, mp, at = f['customerVatNumber'], f['marketplace'], f['goodsAt']
    if at in ('GB', 'NI'):
        if biz or not mp: return 'SELLER'
        return 'SELLER' if at == 'NI' and f['sellerBase'] == 'EU' else 'MARKETPLACE'
    if f['exciseOrGift']: return 'GAP'
    if at == 'ELSEWHERE':
        if f['value'] > 135: return 'IMPORT'
        return 'CUSTOMER' if biz else ('MARKETPLACE' if mp else 'SELLER')
    if biz: return 'CUSTOMER'
    if f['sellerBase'] == 'EU': return 'SELLER' if max(f['distanceSales'], f['distanceSalesLastYear']) > 8818 else 'NO_UK_VAT' if f['sentFromHome'] else 'GAP'
    return 'MARKETPLACE' if mp else 'GAP'
def eu(f):
    if f['goodsAt'] != 'NI': return 'GAP'
    if not f['sellerInBusiness']: return 'NO_UK_VAT'
    if f['exciseOrGift']: return 'GAP'
    if f['customerEUVatNumber']: return 'CUSTOMER'
    base = f['sellerBase']
    if base in ('OTHER', 'GB') and f['marketplace']: return 'MARKETPLACE'
    if base in ('EU', 'OTHER') or max(f['distanceSales'], f['distanceSalesLastYear']) > 8818: return 'SELLER_ABROAD'
    if base == 'GB': return 'GAP'
    return 'SELLER' if f['sellerRegistered'] else 'NO_UK_VAT'
def who(f, day):
    if f['supply'] == 'GOODS' and f['deliveredTo'] == 'EU': return eu(f)
    if not f['sellerInBusiness']:
        if f['supply'] == 'SERVICES': return 'NO_UK_VAT'
        if f['deliveredTo'] == 'OUTSIDE_UK': return 'GAP'
        return 'IMPORT' if f['goodsAt'] == 'ELSEWHERE' or (f['goodsAt'] == 'EU' and f['deliveredTo'] == 'GB') else 'NO_UK_VAT'
    if f['supply'] == 'GOODS' and f['deliveredTo'] != 'OUTSIDE_UK' and f['goodsAt'] in ('GB', 'NI') and f['goldAtMetalValue'] and f['customerVatNumber']: return 'CUSTOMER'
    if f['supply'] == 'GOODS' and f['deliveredTo'] == 'OUTSIDE_UK': return 'GAP'
    if f['supply'] == 'SERVICES' and f['customerIn'] == 'OUTSIDE_UK':
        if f['serviceKind'] != 'DIGITAL': return 'GAP'
        if not f['customerIsBusiness']: return 'NO_UK_VAT'
        if f['customerVatNumber'] and (f['customerUKOffice'] or f['usedInUK']): return 'CUSTOMER'
        if f['customerUKOffice']: return 'SELLER' if day >= '2027-04-01' else 'CUSTOMER'
        return 'SELLER' if f['usedInUK'] else 'NO_UK_VAT'
    if f['supply'] == 'GOODS':
        if f['deliveredTo'] == 'NI': return ni(f)
        if f['goodsAt'] in ('GB', 'NI'):
            if not f['marketplace']: return 'SELLER'
            return 'SELLER' if f['customerVatNumber'] else 'MARKETPLACE'
        if f['exciseOrGift']: return 'GAP'
        if f['value'] > 135: return 'IMPORT'
        return 'CUSTOMER' if f['customerVatNumber'] else 'MARKETPLACE' if f['marketplace'] else 'SELLER'
    k = f['serviceKind']
    if k == 'OTHER': return 'GAP'
    if f['customerVatNumber']: return 'CUSTOMER'
    if k in ('LAND', 'EVENT', 'RESTAURANT'): return 'SELLER'
    if f['customerIsBusiness']: return 'CUSTOMER' if day < '2027-04-01' else 'SELLER'
    if k == 'GENERAL': return 'NO_UK_VAT'
    return 'MARKETPLACE' if f['marketplace'] else 'SELLER'
out = lambda d: print(json.dumps(d, separators=(',', ':')))
if sys.argv[1] == 'who':
    B = [False, True]
    for day in ('2026-12-27', '2027-03-31', '2027-04-01'):
        for g in itertools.product(['GB', 'NI', 'OUTSIDE_UK'], ['GB', 'NI', 'EU', 'ELSEWHERE'], [False], [135, 135.01], B, B, [('EU', True), ('EU', False), ('OTHER', False)], [8818, 8818.01], [8818, 8818.01], [(True, False), (True, True), (False, False)]) if day == '2026-12-27' else []: f = dict(zip('deliveredTo goodsAt exciseOrGift value marketplace customerVatNumber base distanceSales distanceSalesLastYear'.split(), g), supply='GOODS', sellerInBusiness=g[9][0], goldAtMetalValue=g[9][1]); f['sellerBase'], f['sentFromHome'] = f.pop('base'); out({'day': day, 'facts': f, 'want': who(f, day)})
        for g in itertools.product(['GB', 'NI'], ['EU', 'ELSEWHERE'], B, B, B) if day == '2026-12-27' else []: f = dict(zip('deliveredTo goodsAt marketplace customerVatNumber sellerInBusiness'.split(), g), supply='GOODS', exciseOrGift=True, value=10, sellerBase='EU', sentFromHome=True, distanceSales=1, distanceSalesLastYear=1, goldAtMetalValue=False); out({'day': day, 'facts': f, 'want': who(f, day)})
        for g in itertools.product(['NI'], [False], B, B, ['EU', 'NI', 'GB', 'OTHER'], [8818, 8818.01], [8818, 8818.01], B, B) if day == '2026-12-27' else []: f = dict(zip('goodsAt exciseOrGift marketplace customerEUVatNumber sellerBase distanceSales distanceSalesLastYear sellerRegistered sellerInBusiness'.split(), g), supply='GOODS', deliveredTo='EU', value=10); out({'day': day, 'facts': f, 'want': who(f, day)})
        for g in itertools.product(['GB', 'NI', 'EU', 'ELSEWHERE'], B, ['EU', 'NI'], B) if day == '2026-12-27' else []: f = dict(zip('goodsAt customerEUVatNumber sellerBase sellerInBusiness'.split(), g), supply='GOODS', deliveredTo='EU', value=10, exciseOrGift=g[0] == 'NI', marketplace=False, distanceSales=1, distanceSalesLastYear=1, sellerRegistered=True); out({'day': day, 'facts': f, 'want': who(f, day)})
        for g in itertools.product(['GENERAL', 'DIGITAL', 'LAND', 'EVENT', 'RESTAURANT', 'OTHER'], B, B, B, ['GB', 'NI', 'OUTSIDE_UK'], B, B, B): f = dict(zip('serviceKind marketplace customerVatNumber customerIsBusiness customerIn sellerInBusiness customerUKOffice usedInUK'.split(), g), supply='SERVICES'); out({'day': day, 'facts': f, 'want': who(f, day)})
    sys.exit()
R = random.Random(int(sys.argv[3])); day = lambda a, b: D.date(2026, 1, 1) + D.timedelta(R.randint(a, b))
def period(d, how, ends):
    n = {'MONTHLY': 1, 'QUARTERLY': 3, 'YEARLY': 12}[how]; last = lambda y, m: D.date(y, m, calendar.monthrange(y, m)[1])
    y, m = d.year, d.month
    while n > 1 and (m - ends) % n: m, y = (1, y + 1) if m == 12 else (m + 1, y)
    ny, nm = y, m
    for _ in range(n - 1): nm, ny = (12, ny - 1) if nm == 1 else (nm - 1, ny)
    add = lambda k: ((y * 12 + m - 1 + k) // 12, (y * 12 + m - 1 + k) % 12 + 1)
    return str(D.date(ny, nm, 1)), str(last(y, m)), str(last(*add(2)) if n == 12 else last(*add(1)) + D.timedelta(7))
for _ in range(int(sys.argv[2])):
    b = day(60, 500); inv = R.choice([None, b + D.timedelta(R.randint(-20, 20)), b + D.timedelta(R.choice([14, 15, 0]))]); total = R.randint(1, 90000)
    pay = [(b + D.timedelta(R.randint(-25, 6)), R.randint(1, max(1, total))) for _ in range(R.choice([0, 0, 1, 2, 3]))]
    left, pts = total, []
    for d, a in sorted(pay):
        if d < b and not (inv and inv < b and inv <= d) and left: x = min(a, left); pts.append([str(d), x]); left -= x
    if left: pts.append([str(inv if inv and (inv < b or (inv - b).days <= 14) else b), left])
    how = R.choice(['MONTHLY', 'QUARTERLY', 'YEARLY']); ends = R.randint(1, 3) if how == 'QUARTERLY' else R.randint(1, 12); e = period(b, how, ends); m = lambda c: '%d.%02d' % (c // 100, c % 100)
    g = {'supplied': str(b), 'total': m(total), 'payments': [{'day': str(d), 'amount': m(a)} for d, a in pay]}
    if inv: g['invoiced'] = str(inv)
    out({'given': g, 'points': ' '.join('%s=%s' % (d, m(a)) for d, a in pts), 'how': how, 'ends': str(ends), 'period': ' '.join(e)})
