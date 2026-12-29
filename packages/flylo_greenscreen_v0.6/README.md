# FlyLo green screen v0.3 - RPG/DDS on AlchemyOS4 + COBOL/BMS on MVS

Architecture: Tom Dyer. Airline on OS4, banking tests on MVS side.
Real RPGLE programs, DDS display/physical/printer files and CL,
running live on AlchemyOS4 dev33. Portable COBOL/BMS twin in `mvs/`
(not compiled on MVS/CICS/KICKS - see mvs/README.md).

## Run (OS4)
Attach `FLYLO/` as library FLYLO, then `CALL FLYRUN` (sign-on/menu),
`CALL FLYLO/FLLOAD` loads every passenger record (180, FL-404),
menu option 2 in `FLYLO.menu` daily report via FLBATCH/FLRPT printer.

## Objects
PF: FLIGHTS BOOKINGS CARGO JOURNAL PASSENGERS STANDBY.
DSPF: FLYDSP FLLSTDSP FLBOKDSP FLMGTDSP FLOPSDSP FLMNTDSP FLPAXDSP.
PRTF: FLYLOP. RPGLE: FLYLO FLYLIST FLYBOOK FLYMGMT FLYSEAT FLYCARGO
FLYOPS FLYBUMP FLYFMNT FLYPMNT FLYPAXD FLYVOL FLSEED FLRPT.
CL: FLYRUN FLBATCH FLLOAD FLLOD1-6. Menu: FLYLO.menu.

## Rules
Authority FLYLO/AGENT, DRAX/OPERATOR, ZORIN/FORWARDER; other
company/ruleset DENY_COMPANY; cargo operate/ops/bump DRAX only
DENY_OPERATOR_AUTHORITY. SYD-LON VALUE through fare 245000
(FL1001+FL1002), LIGHT zero through fares. Cabin F 3x fare.
Cargo volumetric ceil(L*W*H*1000/6000). Check-in before board,
FULLRACK_FIRST waiver VALUE only. Bag rules per v0.1.

Flights/passengers from data files, every record loaded
(data/passengers.csv 180 rows FL-404 LTN-AGP 1A-30F; groups,
dietary, medical, notes preserved; pound sign transliterated
GBP and n-acute to n in PF, original CSV shipped unchanged).
Add/remove flights and passengers, downgrade F->Y comp 30%,
seat assignment unique per flight.

Booking vs overbook: sellable = capacity + overbook limit;
booking beyond that REJECT_OVERSOLD_FULL. Seat uniqueness is
per flight regardless of oversell; oversold bookings hold no
seat until capacity frees.

Bump at departure (menu 5 Ops DEPARTED bumps bookings, sets
DEPARTING and chains to menu 10 FLYBUMP for passengers;
already-DEPARTED never re-bumps): volunteers first, individually - a volunteer group
may be split, only as many volunteers as seats are needed,
never skipped for an involuntary bump; volunteering waives
protection. Record volunteers on menu 12 (FLYVOL, seat Y/N).
Then involuntary whole unprotected groups only (first that
fits the excess), never split.
Protected groups never involuntary: family with child under
12, any medical assistance, Priority Boarding. Compensation
GBP 350.00 UK261 (35000 minor) each, a volunteer's is a
voucher by volunteering, not by name; journalled BUMP_PAX,
bumped written to STANDBY in order with name/seat/PNR/reason.
If only protected groups remain BUMP_BLOCKED journalled.
Bookings bump lowest fare/latest PNR, boarded never.
RPG source strict: one statement per line, <=80 columns,
checked by tools/check_rpg_strict.py (real AS/400 rules).

Cross-checks: `tools/crosscheck.py` vs expected table in
`docs/expected-crosschecks.md`. Aisle C|D is NOT adjacent;
22 children are flagged not adjacent to a group adult under
that rule (row change also not adjacent) - flagged, not hidden.

Screenshots: `screenshots/*.svg/.txt` pretty detail screens
(sign-on, menu, passenger detail 1D, volunteer, bump/standby), rendered
from DDS layouts + passenger data.

## Limits
Fixture schedule; accounting capture-only; no comparison with
real IBM i; COBOL/BMS uncompiled on MVS and still whole-group volunteers there; loader is generated CL
RUNSQL chunks (OS4 has no CPYFRMIMPF), slow on this box.
