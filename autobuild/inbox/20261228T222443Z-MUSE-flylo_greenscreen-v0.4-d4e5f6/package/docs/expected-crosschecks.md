| Check | Expected | Actual | Result |
|---|---:|---:|---|
| passenger records | 180 | 180 | PASS |
| PNR groups | 55 | 55 | PASS |
| unique seats FL-404 | 180 | 180 | PASS |
| seat range full 1A-30F | 180 | 180 | PASS |
| medical != None | 44 | 44 | PASS |
| dietary != None | 68 | 68 | PASS |
| priority notes | 14 | 14 | PASS |
| children under 12 | 31 | 31 | PASS |
| protected groups | 41 | 41 | PASS |
| protected passengers | 149 | 149 | PASS |
| unprotected passengers | 31 | 31 | PASS |
| volunteers in notes | 0 | 0 | PASS |
| children NOT adjacent adult (aisle!=adjacent) FLAGGED | 22 | 22 | PASS |

Flagged child-adjacency (aisle C|D not adjacent, row change not adjacent):
 - FL89X2 Alfie Henderson age9 1D
 - FL31K9 Maya Patel age2 2D
 - FL52P1 Zuzanna Kowalski age11 3D
 - FL52P1 Kacper Kowalski age8 3E
 - FL52P1 Filip Kowalski age4 3F
 - FL14V8 Leo Briggs-Turner age7 5C
 - FL28R5 Omar Al-Mansoor age10 6D
 - FL4KB6 Oliver Papadopoulos age4 11C
 - FLPDXM Bethany Tan age8 12A
 - FLPDXM Laura Tan age3 12B
 - FLPDXM Jessica Tan age8 12C
 - FLGNBN David Brown age9 13A
 - FLGNBN Evie Brown age4 13B
 - FLGNBN Grace Brown age8 13C
 - FL9T8D Ibrahim Thompson age10 16B
 - FL9T8D Amelia Thompson age7 16C
 - FLKG3V Richard Begum age10 17D
 - FL28A6 Harry Wood age7 19B
 - FLHPTH Hassan Kelly age1 21D
 - FLHPTH Dylan Kelly age1 21F
 - FLWX7P George Hall age8 24C
 - FLSU55 Tomasz Silva age5 27D

Booking rules: sellable=capacity+overlim; seat unique per flight even when oversold;
oversold bookings hold no seat until capacity frees. Bump: volunteers, then
unprotected whole PNR groups; family/medical/priority never involuntary;
bumped/volunteers written to STANDBY in order with compensation.
