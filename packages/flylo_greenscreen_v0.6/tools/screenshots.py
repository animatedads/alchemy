#!/usr/bin/env python3
"""Pretty 5250-style screenshots (SVG+txt) of FlyLo detail screens.
Rendered from the DDS screen layouts and passenger data."""
import csv, html, os
rows={r['seat']:r for r in csv.DictReader(open('data/passengers.csv'))}
os.makedirs('screenshots',exist_ok=True)
def screen(title,lines):
 out=[' '*80 for _ in range(24)]
 def put(r,c,t):
  s=list(out[r-1]); 
  for i,ch in enumerate(t[:80-c+1]): s[c-1+i]=ch
  out[r-1]=''.join(s)
 put(1,22,title)
 for r,c,t in lines: put(r,c,t)
 put(24,5,'F3=Exit  F12=Cancel  Enter=Process')
 return out
r=rows['1D']
screens={
 'signon':screen('FlyLo Sign-On',[(4,5,'Company . . . . : FLYLO'),(5,5,'Role . . . . . : AGENT'),(6,5,'User . . . . . : AGENT01'),(22,5,'FLYLO/AGENT  DRAX/OPERATOR  ZORIN/FORWARDER')]),
 'menu':screen('FlyLo Main Menu',[(4,7,'1  Flights'),(5,7,'2  Search and book'),(6,7,'3  Manage booking'),(7,7,'4  Cargo'),(8,7,'5  Operations (DRAX)'),(9,7,'6  Journal'),(10,7,'7  Flight maintenance'),(11,7,'8  Passenger maintenance'),(12,7,'9  Downgrade / seat / remove'),(15,7,'10 Depart / bump (DRAX)'),(16,7,'11 Passenger detail'),(17,7,'12 Volunteer (record Y/N)'),(21,5,'Selection . . . : 12')]),
 'passenger-detail-1d':screen('FlyLo Passenger Detail',[(2,22,'FL-404  LTN-AGP  manifest'),(4,5,'Seat . . . . . . : 1D'),(6,5,f"Passenger . . . : {r['passenger_name']}"),(7,5,f"PNR / Group . . : {r['pnr']}  {r['group_name']}"),(8,5,f"Group type . . . : {r['group_type']}"),(9,5,f"Age / Status . . : {r['age']}  CHECKEDIN"),(10,5,f"Dietary . . . . : {r['dietary_restriction']}"),(11,5,f"Medical . . . . : {r['medical_assistance'][:42]}"),(12,24,r['medical_assistance'][42:]),(14,5,f"Notes . . . . . : {r['booking_notes'][:42]}"),(15,24,r['booking_notes'][42:]),(17,5,'Priority/Protect: Y  Y     Volunteer: N'),(22,5,'Passenger 1D displayed')]),
 'bump-standby':screen('FlyLo Operations',[(4,5,'Flight . . . . . : FL-404'),(5,5,'Status . . . . . : DEPARTED'),(7,2,'7A Craig McAllister:VOLUNTEER 7B Callum McAllister:VOLUNTEER'),(8,5,'Volunteers individually first, group may split'),(9,5,'Involuntary: unprotected whole groups only'),(10,5,'Protected: family child<12 / medical / priority'),(11,5,'Bumped -> STANDBY, GBP 350.00 UK261 voucher/comp'),(22,5,'DEPARTED FL-404 bumped bookings 0 passengers 3 blocked 0')]),
 'volunteer':screen('FlyLo Volunteer',[(3,5,'Seat . . . . . . : 7A'),(4,5,'Volunteer Y/N . . : Y'),(6,5,'Passenger . . . : Craig McAllister'),(7,5,'PNR / Group . . : FL09W1  The McAllisters'),(9,5,'Volunteers bump individually first;'),(10,5,'a volunteer group may be split, only'),(11,5,'as many as seats are needed. A bumped'),(12,5,'volunteer gets a GBP 350.00 UK261 voucher'),(22,5,'VOLUNTEER recorded Craig McAllister 7A')]),
}
for name,lines in screens.items():
 open(f'screenshots/{name}.txt','w').write('\n'.join(lines)+'\n')
 body=''.join(f'<text x="20" y="{36+i*22}" class="t">{html.escape(l.rstrip())}</text>' for i,l in enumerate(lines))
 svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="980" height="580"><rect width="980" height="580" rx="18" fill="#061206"/><rect x="10" y="10" width="960" height="560" rx="12" fill="#0a1f0a" stroke="#2f6"/><style>.t{{font:17px monospace;fill:#7f7;white-space:pre}}</style>{body}</svg>'
 open(f'screenshots/{name}.svg','w').write(svg)
print('screenshots',len(screens))
