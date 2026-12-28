#!/usr/bin/env python3
"""FlyLo cross-checks vs expected table. Architecture: Tom Dyer.
Aisle between C and D is NOT adjacent. Children under 12 should
sit adjacent (same row, same block ABC/DEF, neighbouring letter)
to an adult in their PNR group; violations are flagged, not hidden.
Booking: sellable = capacity + overbook limit; seats unique per
flight regardless of oversell. Bump: volunteers first, then
unprotected whole groups; family/medical/priority protected.
"""
import csv, collections, re, sys
path = sys.argv[1] if len(sys.argv)>1 else 'data/passengers.csv'
rows=list(csv.DictReader(open(path)))
def seat(s):
 m=re.match(r'(\d+)([A-F])',s); return int(m.group(1)),m.group(2)
def adjacent(a,b):
 ra,la=seat(a); rb,lb=seat(b)
 return ra==rb and abs(ord(la)-ord(lb))==1 and {la,lb}!={'C','D'}
g=collections.defaultdict(list)
for r in rows:g[r['pnr']].append(r)
def protected(rs): return any(x['medical_assistance']!='None' or int(x['age'])<12 or 'Priority' in x['booking_notes'] for x in rs)
child_bad=[]
for pnr,rs in g.items():
 adults=[r for r in rs if int(r['age'])>=18]
 for r in rs:
  if int(r['age'])<12 and not any(adjacent(r['seat'],a['seat']) for a in adults):
   child_bad.append(f"{pnr} {r['passenger_name']} age{r['age']} {r['seat']}")
checks=[
 ("passenger records",180,len(rows)),
 ("PNR groups",55,len(g)),
 ("unique seats FL-404",180,len({r['seat'] for r in rows})),
 ("seat range full 1A-30F",180,len({f"{i}{c}" for i in range(1,31) for c in 'ABCDEF'} & {r['seat'] for r in rows})),
 ("medical != None",44,sum(r['medical_assistance']!='None' for r in rows)),
 ("dietary != None",68,sum(r['dietary_restriction']!='None' for r in rows)),
 ("priority notes",14,sum('Priority' in r['booking_notes'] for r in rows)),
 ("children under 12",31,sum(int(r['age'])<12 for r in rows)),
 ("protected groups",41,sum(protected(rs) for rs in g.values())),
 ("protected passengers",149,sum(len(rs) for rs in g.values() if protected(rs))),
 ("unprotected passengers",31,sum(len(rs) for rs in g.values() if not protected(rs))),
 ("volunteers in notes",0,sum('volunteer' in r['booking_notes'].lower() for r in rows)),
 ("children NOT adjacent adult (aisle!=adjacent) FLAGGED",22,len(child_bad)),
]
print("| Check | Expected | Actual | Result |")
print("|---|---:|---:|---|")
fails=0
for name,exp,act in checks:
 ok=exp==act; fails+=not ok
 print(f"| {name} | {exp} | {act} | {'PASS' if ok else 'FAIL'} |")
print("\nFlagged child-adjacency (aisle C|D not adjacent, row change not adjacent):")
for x in child_bad: print(" -",x)
print("\nBooking rules: sellable=capacity+overlim; seat unique per flight even when oversold;")
print("oversold bookings hold no seat until capacity frees. Bump: volunteers, then")
print("unprotected whole PNR groups; family/medical/priority never involuntary;")
print("bumped/volunteers written to STANDBY in order with compensation.")
sys.exit(1 if fails else 0)
