# FlyLo for MVS — COBOL/BMS port

Architecture: Tom Dyer. This is the MVS/CICS port of the FlyLo
green-screen airline system whose IBM i / AlchemyOS4 version lives in
`../FLYLO/` (RPG IV + DDS). Same screens, same rules, 3270 instead of
5250: BMS mapset, pseudo-conversational CICS COBOL, VSAM KSDS files,
and a batch loader. Transaction **FLYL**.

**Status: not compiled or run on MVS.** No MVS, CICS, KICKS or
GnuCOBOL was available in the environment where this was written
(`cobc` absent; an `apt-get update` attempt timed out), so nothing
here has been through a COBOL compiler, a BMS assembly, or a CICS
region. What has been checked is listed under *Checks* below. Treat
the first compile as a debugging session, not a formality — the
likely friction points are site library names in the JCL, the BMS
DSECT regeneration, and any COBOL dialect detail a real compiler
objects to.

## Files

| File | What |
|---|---|
| `FLYMAP.bms` | BMS mapset source, 12 maps, 24x80 |
| `FLYMAP.cpy` | Symbolic map copybook, as the BMS DSECT assembly generates it |
| `FLYLO.cbl` | CICS COBOL program (4,700+ lines, fixed format) |
| `FLLOAD.cbl` | Batch COBOL loader, sequential/CSV → VSAM |
| `FLFLT.cpy` `FLBKG.cpy` `FLCGO.cpy` `FLJRN.cpy` `FLPAX.cpy` `FLSTB.cpy` | VSAM record layouts |
| `FLYLO.jcl` | IDCAMS VSAM definitions, BMS assembly, compiles, load, CSD definitions |
| `flights.dat` | 41 sample flight records, FB 80 |
| `passengers.dat` | 66 sample booking records, FB 128 |
| `passengers-fl404.csv` | FL-404 LTN–AGP manifest: header + 180 rows, seats 1A–30F |
| `check_mvs.py` | Static checker with hardcoded expected tables (see *Checks*) |

## Screens (FLYMAP, all 24x80)

Sign-on `SGNMAP`, menu `MENMAP`, flights `FLSMAP`, search `SRCMAP`,
book `BOKMAP`, manage `MNGMAP`, cargo `CGOMAP`, ops `OPSMAP`,
flight maintenance `FMTMAP`, passenger maintenance `PAXMAP`,
passenger detail `PAXDTL`, journal `JRNMAP`. PF3 exits, PF12 backs up
(from `PAXDTL`, back to `PAXMAP` with its inputs retained in the
COMMAREA; Enter on `PAXDTL` does the same),
PF7/PF8 page the flight and journal lists (11 rows a page).
Session and the pinned offer ride in a 512-byte COMMAREA; each
screen is one task.

Menu: 1 Flights, 2 Book (search, then Enter again unchanged to
book the pinned offer), 3 Manage, 4 Cargo, 5 Ops (DRAX),
6 Journal, 7 Flight maintenance, 8 Passenger maintenance.
The menu **selection line** (`MNSEL`, row 15) shows the last
selection (`Selection: 5 Ops (DRAX)`, or the invalid-option
text), retained in the COMMAREA so it is still there when the
menu comes back via PF12 or a denial; before any selection it
reads `Selection: type 1 to 8, then Enter`, and the option
field itself is refilled with the last option entered.

## Rules (mirrored from the RPG version)

- **Authority.** Only `FLYLO/AGENT` (ruleset `FLYLO_VALUE`),
  `DRAX/OPERATOR` (`DRAX_FREIGHT`) and `ZORIN/FORWARDER`
  (`ZORIN_FWD`) sign on. Another company is `DENY_COMPANY`, a known
  company in the wrong role is `DENY_ROLE`. Booking, manage and
  passenger maintenance need FLYLO/AGENT; ops and cargo operation
  need DRAX/OPERATOR (`DENY_OPERATOR_AUTHORITY` — Zorin books
  cargo, it cannot operate it); flight maintenance is FLYLO or
  DRAX, never ZORIN. Using another company's ruleset in search is
  `DENY_COMPANY`. There is no password: sign-on is company/role/user
  exactly as in the source system.
- **Fares** are minor units (AUD). SYD–LON under `FLYLO_VALUE` is
  the pinned through fare **245000** on FL1001 SYD–HKG + FL1002
  HKG–LON, pinned in the COMMAREA at search and never re-priced at
  booking. SYD–LON under `FLYLO_LIGHT` is `ZERO_THROUGH_FARES` —
  no offer, nothing booked. Other routes take the first direct
  FLYLO-operated flight in FLIGHTS. Cabin F is 3x fare and takes
  first seats. Booking needs name, payment token (checked present,
  never stored), accept `COC-2027.1` and confirm Y. The confirmation
  is capture-only, revenue deferred to carriage.
- **Seats and the overbook limit.** `FL-SEATS` is sellable seats
  remaining: capacity + overlimit at creation, decremented on
  booking, restored on cancel/remove/bump (never restored past
  capacity + overlimit). `FL-FSEATS` is first-cabin seats
  remaining. Booking and passenger-add do not trust the counter
  alone: active passengers on the leg (either leg of a booking,
  not cancelled/bumped) plus the new passengers must fit
  **capacity + overlimit**, else `REJECT_OVERBOOK_LIMIT` with
  active/limit/capacity/overlimit shown; the sellable counter
  and first-cabin count are checked as well
  (`REJECT_NO_SEATS`). Seat assignment is canonicalised
  (`012A` is `12A`) and a seat is held **once per flight**
  across active `BOOKINGS` and active `PASSENGERS` —
  `REJECT_SEAT_TAKEN`. The loader likewise rejects a duplicate
  active seat in its booking/CSV input and a flight whose
  sellable seats exceed capacity + overlimit.
- **Child-adjacency validation.** A child under 12 must have an
  adult (18+) of the **same PNR** beside them in the **same
  row**: neighbours are within `A B C` or `D E F`, and **C|D
  across the aisle is not adjacent** (nor is the row in front
  or behind). Violations are flagged `ADJ-VIOLATION`, never
  silently reseated: per child on the passenger group display,
  as a count on the group header and on Ops display of a
  `PASSENGERS` flight, on the passenger detail screen, and by
  the batch loader at load time (flagged, rows still load).
  On the shipped FL-404 manifest **22 of the 31 children** are
  flagged — several sit across the aisle from their adults
  (1D, 2D, 3D…) and some beside only other children
  (12A–12C, 13A–13C); the exact expected list is in
  `check_mvs.py` (`EXPECTED_ADJ_VIOLATIONS`).
- **Volunteers and STANDBY.** Manage action **V** enrols a
  booking PNR as volunteer; passenger maintenance action **V**
  enrols a whole `PASSENGERS` PNR group; `VOLUNTEER` in the
  manifest booking notes also counts. Enrolled volunteers are
  written to the **STANDBY** VSAM file (below), and
  **volunteers bump
  first** in oversell resolution — including a protected group
  that volunteered, because protection bars *involuntary*
  bumping only. Every bumped passenger/booking also lands on
  STANDBY with reason `VOLUNTEER` or `INVOLUNTARY`, status
  `STANDBY`, compensation and standby sequence; re-bumping the
  same flight+PNR+seat rewrites that record and keeps its
  original sequence. Volunteer enrolment names every volunteer
  on screen with the voucher: passenger-maintenance V lists
  seat/name/PNR/`VOLUNTEER`/voucher per passenger (e.g.
  `7A  Craig McAllister     FL09W1   VOLUNTEER    voucher
  GBP 350 UK261 35000m` for Craig McAllister, whose protected
  group `FL09W1` may volunteer whole), and the message and
  journal carry `voucher GBP 350 UK261 (35000 minor)`.
- **Manage** actions D/C/B/G/X/W/S/R/V: display, check-in, board,
  bag, cancel, downgrade, seat, remove, volunteer (to STANDBY). Boarding before check-in
  is `REJECT_SEQUENCE prior coupon OPEN`, except waiver
  `FULLRACK_FIRST` on a `FLYLO_VALUE` booking. Bags: VALUE piece
  over 23000g is rejected, LIGHT excess is 7000 AUD, VALUE included.
  Seat assignment (first leg) is unique per flight as above. Downgrade F→Y compensates
  **2/3 of the fare paid** into `BK-COMP`, reduces the fare to the
  Y fare, and returns the first seat(s).
- **Cargo** Q books, O operates (DRAX only, → `ACCEPTED`),
  D displays. Volumetric grams = `ceil(L×W×H cm × 1000 / 6000)`
  (divisor 6000), chargeable = max(gross, volumetric).
- **Ops** S sets flight status (ON_TIME DELAYED CANCELLED DIVERTED
  DEPARTED ARRIVED), D displays with active passenger count,
  V resolves **oversell**, volunteers first on both paths.
  Setting **DEPARTED bumps the oversell once**, to capacity;
  **Enter again on DEPARTED is idempotent — no rebump**, no
  new compensation, STANDBY record or journal row (the same
  holds for V after departure, and for re-entering any
  unchanged status). The idempotent Enter instead redisplays
  the bumped names/reasons from STANDBY, so the output is not
  lost. A repeated `BUMP_BLOCKED` Enter likewise adds no
  second journal row. **Bump output** (`OPB01`–`OPB11`, ops
  rows 11–21) names each bumped passenger/booking with seat,
  name, PNR, full reason (`VOLUNTEER`/`INVOLUNTARY`) and
  compensation with units; the first 10 are listed and line
  11 becomes a `+N more bumped - see STANDBY` overflow count
  (every name/reason/compensation is on STANDBY regardless).
  On a
  flight with `PASSENGERS` records (FL-404) the protected-group
  rules below apply; on other flights, while active passengers
  (either leg) exceed capacity, bump a **volunteer booking
  first**, else the **lowest-fare, latest booking** (highest
  `BK-SEQ` on a fare tie), compensation = full fare paid into
  `BK-COMP`, status `BUMPED`, seat cleared, sellable seats
  restored, a STANDBY record, and a `BUMP` journal row per
  victim (`PNR flight f<fare> c<comp> s<seq> VOL/INV`), and a
  named bump-output line (`comp<amount> AUD minor`).
  `BOOKINGS` carries no age/medical/priority, so protection
  applies on the `PASSENGERS` path only. Ops D on a
  `PASSENGERS` flight also shows the `ADJ-VIOLATION` count.
- **FL-404 volunteer/protected-group bumping** (Ops V,
  DRAX/OPERATOR). Volunteers first (whole volunteer groups,
  protected or not), then whole unprotected groups; a
  protected non-volunteer is **never bumped involuntarily**.
  Target capacity is a numeric value in the status field on V,
  else `FL-CAP` from `FLIGHTS` — FL-404 is not in `FLIGHTS`, so
  its target must be entered (no flight record, fare or times
  were invented for it). A PNR group is **protected** — never
  bumped involuntarily — if any passenger in it has medical
  assistance other than `None`, or is aged under 12, or has
  `Priority Boarding` in the booking notes. Then only **whole
  unprotected PNR groups** bump, smallest group covering the
  excess first (largest if none covers it, first-seen/seat order
  on ties), so a group is never split. Each bumped passenger
  gets status `BUMPED` (seat text kept) and **GBP 350 UK261
  compensation, 35000 minor units** (`WS-BUMP-COMP-EACH` =
  35000), accumulated in `PS-COMP` — the manifest carries no
  fare, so this policy constant replaces full-fare
  compensation — shown with units everywhere it appears: the
  ops message (`Bumped … GBP 350 UK261 (35000 minor) ea;
  names/reasons below`), each named bump-output line
  (`GBP 350 UK261 (35000 minor)`, or `voucher GBP 350 UK261
  35000m` for a volunteer — the volunteer's GBP 350 UK261 is
  a voucher), the passenger detail standby/bump lines, and
  one `BUMP` journal row per group (`PNR FL-404 n<count>
  VOL/INV GBP 350 UK261 35000m ea`). If Craig McAllister's
  group `FL09W1` (5, protected by medical in the group)
  volunteers, target 175 bumps that whole group first, Craig
  named first as `VOLUNTEER` with the voucher; target 170
  then bumps `FLEBMT` and `FL8FSV` involuntarily. If only
  protected groups remain above target, the result is
  **`BUMP_BLOCKED`**, journalled as `BUMP_BLOCKED` with active
  and target counts; no protected group is bumped to finish the
  job. Each bumped passenger also gets a STANDBY record with
  that reason. On the shipped manifest 41
  of 55 groups (149 of 180 passengers) are protected and 14
  groups (31 passengers) are not: target 170 bumps `FLEBMT`
  (4), `FLT2FG` (4), `FLKU7U` (2); target 149 bumps all 14
  unprotected groups; target 140 bumps those 31 and then
  reports `BUMP_BLOCKED` at 149 active. If protected family
  `FL89X2` (4) volunteers, target 176 bumps them first and
  target 170 bumps them, then `FLEBMT`, then `FLKU7U`.
- **Flight maintenance** A/R/D: add (sellable = capacity +
  overlimit, duplicate key rejected), remove (rejected while
  active bookings exist), display. **Passenger maintenance** A/R/D/V:
  add priced from the flight (F = 3x, overbook limit checked),
  remove, display, and **V** volunteer the whole group to
  STANDBY. Display first looks in `PASSENGERS`: a PNR shows
  the whole group on `PAXMAP` rows 11–20 (flight/route/PNR/
  group, group type, protection with reasons and the
  `ADJ-VIOLATION` count, then seat/name/age/dietary/status
  per passenger with `ADJ-VIOLATION` flagged on each child
  with no adult beside them); a seat (e.g. `1A`) plus flight
  shows the **`PAXDTL` passenger detail screen** — flight/
  route/seat/status, PNR/group/type, name/age/protection,
  dietary, medical and notes verbatim in full — medical
  (file `PS-MEDICAL` 80) and notes (file `PS-NOTES` 96) over
  two 62-character screen lines each (`Medical`/`Medical2`,
  `Notes`/`Notes2`: chars 1–62, then the second line chars
  63–80 medical / 63–96 notes; 62+62 ≥ 96, so **no
  truncation** in file or on screen, and the loader rejects a
  CSV medical/notes field longer than 80/96 rather than
  shortening it; longest shipped values are Rajesh Patel's
  64-char medical at 1E, second line `at`, and Craig
  McAllister's 73-char notes at 7A, second line
  `sonal items`) — the adjacency verdict for
  that passenger, their STANDBY record if any, a cabin-row
  diagram (`[A][B][C] | [D][*][F]`, `*` = this seat, `|` =
  aisle) and their bump standing (volunteer / protected,
  never involuntary / unprotected) with compensation so far.
  Anything else falls back to the `BOOKINGS` display.
- **Journal.** Every mutation — sign-on, book, check-in, board,
  bag, cancel, downgrade, seat, remove, volunteer enrolment,
  cargo book/accept, ops, bump, flight/passenger add/remove —
  writes a JOURNAL row.
  Sequence allocation and inventory scans are serialised with
  `EXEC CICS ENQ` (`FLYLO-BOOKING`, `FLYLO-JOURNAL`); scans are
  browse-the-file, which is fine at this scale and would be the
  first thing to replace (alternate index / TS queue counter)
  at a real one.

## VSAM files and record layouts

Numeric fields are display, so records are inspectable in the file
and the `.dat` input is the record image itself.

- `FLIGHTS` KSDS 80, key flight 8/0: flight, from, to, dep, arr,
  fare(9), cur, seats(3), capacity(3), overlimit(2), first
  seats(2), status(10), operator(8), filler.
- `BOOKINGS` KSDS 128, key PNR 8/0: PNR, flight, flight2, name(28),
  pax(2), company, ruleset(14), fare(9), cur, status(10), bag(5),
  checked, boarded, cabin, seat(4), compensation(9), sequence(9).
- `CARGO` KSDS 64, key AWB 10/0: AWB, company, from, to, gross(9),
  volumetric(9), chargeable(9), status(10), filler.
- `JOURNAL` KSDS 96, key sequence 9/0: sequence, event(20),
  detail(50), user(10), filler.
- `PASSENGERS` KSDS 382, key 11/0 (`FLPAX.cpy`): flight(8) +
  seat row `9(2)` + seat letter, derived by the loader so browse
  order is true seat order and a seat is held once per flight;
  then route(8), seat(4), PNR(8), group name(32), group
  type(32), passenger name(32), age as text(3) — `9` stays `9`,
  not `009` — dietary(48), medical(80), notes(96), status(10,
  ACTIVE/BUMPED), bump compensation(9), CSV sequence(9). Every
  CSV field is stored verbatim, blank-padded, in a field wider
  than its longest source value (notes 73, medical 64, dietary
  34, group type 24, name 20, group name 18). The CICS file and
  batch DD name is `PAXVSAM` (8-character limit); the cluster is
  `FLYLO.PASSENGERS`.
- `STANDBY` KSDS 128, key 20/0 (`FLSTB.cpy`): flight(8) +
  PNR(8) + seat(4), then name(32), reason(12,
  `VOLUNTEER`/`INVOLUNTARY`), status(10, `STANDBY`; `CLEARED`
  is reserved, not yet used), compensation(9), standby
  sequence(9), protected flag, protection reasons(28),
  filler. Cluster `FLYLO.STANDBY`, CICS file `STANDBY`.
  Starts empty; the loader does not load it.

## Batch loader (FLLOAD)

Reads **every** record of `FLTIN` (flights, FB 80), `PAXIN`
(passengers, FB 128) and `CSVIN` (`passengers-fl404.csv`, FB 256
CSV) and upserts into the `FLIGHTS`/`BOOKINGS`/`PASSENGERS`
KSDS: new key written, existing key rewritten, invalid record
rejected with the reason displayed and counted — nothing is
silently dropped and re-running is safe. Summary counts per file;
return code 0 clean, 4 rejects, 8 open failure. Validation covers
blank keys/routes/names, non-numeric numerics, flight status list,
capacity and HHMM ranges, checked/boarded Y/N, cabin F/Y. The CSV
path counts the header separately, requires exactly 11 fields,
validates age digits and seat row+letter, and **rejects a field
longer than its `PASSENGERS` field rather than truncating it**;
all 180 FL-404 rows load as ACTIVE with zero compensation, and
reloading the manifest resets bump state on rewritten seats
(STANDBY records are not cleared by a reload). It also rejects
a flight whose sellable seats exceed capacity + overlimit, a
duplicate active seat per flight in either passenger input
(canonical seat, so `012A` duplicates `12A`), and **flags**
each child-adjacency violation (`FLLOAD ADJ-VIOLATION SEAT …
PNR … AGE …`, then a count — 22 on the shipped manifest)
without rejecting those rows or changing the return code.
Seats in `flights.dat` are sellable seats remaining **as loaded**;
the loader does not decrement them for passenger records.
`CARGO`, `JOURNAL` and `STANDBY` start empty.

The FL-404 manifest is the supplied 180-row file byte for byte
(`passengers-fl404.csv`): every row FL-404 LTN–AGP, seats
1A–30F each exactly once, 55 PNR groups. Two source characters
need a codepage decision on upload — `£` in Priority Boarding
notes and `ń` in one passenger name: field widths and the
loader preserve the bytes as uploaded, but what a 3270 shows
depends on the EBCDIC codepage chosen, and no translation is
claimed here.
Sample data: 41 flights (including the SYD–HKG–LON pair summing to
245000, two DRAX freight flights, and FL9001/FL9002 below) and 66
passengers (through passengers at 245000 and one at 735000 in F,
checked-in/boarded/cancelled examples, a LIGHT booking).
**FL9001** SYD–MEL is the oversell demo: capacity 2, overlimit 2
(limit 4), four active bookings, sellable 0 — a further booking
is `REJECT_OVERBOOK_LIMIT`, and Ops action V must bump PNR00018
(9000, latest) then PNR00016 (9000) to STANDBY as involuntary,
leaving 12000 and 20000 (unless one of them volunteered first
via Manage V, in which case the volunteer bumps first).
**FL9002** carries one F passenger at 45000 for the downgrade demo
(compensation 30000, fare becomes 15000).

## Building on MVS CICS

`FLYLO.jcl` does it in one job; tailor the dataset qualifier
(`FLYLO`), the CICS libraries (`CICSTS61.SDFHMAC/SDFHCOB/SDFHLOAD`),
the LE library and the CSD dataset first. Source members are
expected in `FLYLO.SOURCE` (FLYMAP, FLYLO, FLLOAD) and copybooks in
`FLYLO.COPYLIB` (including `FLPAX` and `FLSTB`); data uploaded as FB datasets
`FLYLO.FLIGHTS.INPUT` (80), `FLYLO.PASSENGERS.INPUT` (128) and
`FLYLO.FL404.CSV` (256) — upload the `.dat` files as fixed
records without stripping trailing blanks. Steps:

1. `VSAMDEF` — IDCAMS delete/define the six KSDS clusters
   (`SHAREOPTIONS(2 3)`).
2. `BMSDSECT` — assemble FLYMAP with `SYSPARM(DSECT)`, deck into
   `FLYLO.COPYLIB(FLYMAP)`. This regenerates the symbolic map;
   the shipped `FLYMAP.cpy` matches the BMS source field for field
   and can be used as-is if you skip regeneration.
3. `BMSMAP`/`BMSLINK` — assemble with `SYSPARM(MAP)`, link the
   physical mapset into `FLYLO.LOADLIB`.
4. `FLYLOCOB`/`FLYLOLNK` — Enterprise COBOL with the integrated
   CICS translator (`PARM='CICS,LIB,RENT,OFFSET'`), link `FLYLO`.
   With the separate translator instead, run `DFHECP1$` first and
   compile the translated source without the `CICS` option.
5. `FLLOADCB`/`FLLOADLK` — batch COBOL, no CICS option.
6. `LOAD` — run FLLOAD. Do this with the CICS files
   closed/disabled, or accept shareoptions contention.
7. `CSDDEF` — DFHCSDUP definitions: program FLYLO, mapset FLYMAP,
   transaction FLYL, and the six files (`PASSENGERS` cluster as
   CICS file `PAXVSAM`, plus `STANDBY`), in group FLYLO; add the
   group to your startup list and install it (`CEDA INSTALL
   GROUP(FLYLO)`), with `FLYLO.LOADLIB` in the DFHRPL.

Then clear the screen, type `FLYL`, sign on `FLYLO / AGENT`.

## Building under KICKS

KICKS (the free CICS-like monitor for MVS 3.8j / TK5) can run this
in principle: it supports BMS maps, pseudo-conversational RETURN
with COMMAREA, and VSAM file control. The route is the same shape
with KICKS libraries substituted: define the six KSDS with IDCAMS
as in `VSAMDEF`; assemble FLYMAP against the KICKS BMS macros
(`SYSPARM=MAP` physical, `SYSPARM=DSECT` symbolic — or keep the
shipped `FLYMAP.cpy`); translate/compile FLYLO.cbl with the KICKS
COBOL translator procedure for your installation and link it into
the KICKS load library; compile FLLOAD as plain batch COBOL and
run it to load the files; then define program FLYLO, mapset FLYMAP,
transaction FLYL and files FLIGHTS/BOOKINGS/CARGO/JOURNAL/PAXVSAM/STANDBY in the
KICKS tables (PCT/PPT/FCT equivalents for your release) pointing at
the KSDS datasets. Exact proc and table names vary by KICKS
release, so they are deliberately not guessed here. Two things to
watch: `ENQ`/`DEQ` support (if absent, the RESP-checked calls fail
soft and only the serialisation is lost), and the COBOL compiler
level on TK5 — this source uses EVALUATE, inline PERFORM,
reference modification, FUNCTION MOD-free arithmetic and hex
literals, which need a COBOL II-or-better compiler; a 1974 ANS
COBOL will not take it.

## Checks actually done

`python3 check_mvs.py` (shipped here, 18,827 assertions, all
passing — most are per-line fixed-format and BMS rectangle
checks) verifies the FL-404 manifest end to end (header and
180 rows, flight/route, seats exactly 1A–30F, 55 PNR groups,
41 protected groups / 149 protected passengers vs 14 / 31
unprotected, every CSV field fitting its `FLPAX.cpy` width
verbatim), all six VSAM layouts against the JCL
`RECORDSIZE`/`KEYS` (`EXPECTED_FILES`, including STANDBY
128/key 20), BMS fields (including `PXL01`–`PXL10`, the
`PAXDTL` detail fields, `MNSEL` and `OPB01`–`OPB11`) against
the symbolic copybook with
no 24x80 overlaps, BMS map names against every `MAP()` in
the COBOL (12 maps), CICS `FILE()` names against the CSD
definitions, record-field references against their
copybooks, PERFORM targets in both programs, `EXEC CICS`
balance, FLLOAD `SELECT` DD names against the JCL, and rule
tokens. The rules themselves are cross-checked against
hardcoded **expected tables** in the checker — the Python
simulations mirror `PICK-BUMP-GROUP`, `ADJ-EVAL-ALL`,
`CHECK-ONE-LEG`, the `ADD-BUMP-LINE` format, the
medical/notes two-line split and the DEPARTED idempotence
state machine, and must reproduce the table exactly:

| Scenario | Expected |
|---|---|
| Bump FL-404 to 179 / 176 / 170 | `FL8FSV`(1) / `FLEBMT`(4) / `FLEBMT`,`FLT2FG`,`FLKU7U`, all INVOLUNTARY on STANDBY |
| Bump FL-404 to 160 / 149 | 6 groups to 160; all 14 unprotected groups (31 pax) to 149 |
| Bump FL-404 to 140 | same 31 bumped, then `BUMP_BLOCKED` at 149 active — protected never involuntary |
| `FL89X2` (protected family, 4) volunteers, target 176 / 170 | `FL89X2` first (VOLUNTEER); then `FLEBMT`, `FLKU7U` |
| `FL89X2`+`FL31K9` volunteer, target 170 | `FL31K9`(6) then `FL89X2`(4), both VOLUNTEER, nobody else |
| `FL09W1` (Craig McAllister, protected) volunteers, target 175 / 170 | whole group VOLUNTEER first, Craig named with voucher GBP 350 UK261 35000m; then `FLEBMT`, `FL8FSV` INVOLUNTARY |
| Compensation | `WS-BUMP-COMP-EACH` = 35000 minor = GBP 350 UK261, shown with units; volunteer = voucher |
| Medical/notes second line | every row reconstructs exactly from 62+rest; longest medical 1E (64, 2nd line `at`), longest notes 7A Craig McAllister (73, 2nd line `sonal items`); file 80/96, screen 62+62, loader rejects over-length |
| DEPARTED Enter idempotent | FL9001 first DEPARTED bumps PNR00018, PNR00016; re-Enter ×3 and V after departure: no rebump, comp/standby/journal unchanged |
| Menu selection line | `MNSEL` row 15/70, retained `Selection: n …` for options 1–8 plus invalid/default text |
| Adjacency unit cases | 1B–1C, 1D–1E adjacent; **1C–1D not** (aisle), 1A–1C not, 1A–2A not |
| Adjacency on shipped manifest | exactly 22 `ADJ-VIOLATION` children (list in `EXPECTED_ADJ_VIOLATIONS`) |
| Overbook table | FL9001 limit 4 active 4 headroom 0; FL9002 limit 5 active 2; FL1001 limit 190 active 13 |
| Booking accept/reject | FL9001 +1 reject; FL9002 +3 accept, +4 reject; FL1001 +177 accept, +178 reject; DR4001 +1 reject (sellable 0) |
| Seat uniqueness | sample booking seats and manifest seats unique per flight; `012A` canonicalises to `12A` |
| VSAM files | FLIGHTS 80/8, BOOKINGS 128/8, CARGO 64/10, JOURNAL 96/9, PASSENGERS 382/11, STANDBY 128/20 |

An earlier scripted cross-check (107 assertions, all passing) verified:
fixed-format hygiene (every line ≤ 72 columns, no tabs, blank
sequence area); BMS map/field names against the symbolic copybook
and against every `MAP()` and map-field reference in the COBOL;
BMS fields/constants inside 24x80 with no overlaps
(attribute bytes included, checked at generation; the
mapset has since grown to 12 maps / 256 DFHMDFs and the
shipped checker re-verifies rectangles); paragraph
uniqueness and every PERFORM target existing; EXEC CICS/END-EXEC,
EVALUATE and inline-PERFORM balance; record lengths from the
copybooks against IDCAMS `RECORDSIZE`/`KEYS`; JCL DD names against
FLLOAD `SELECT`s; CSD definitions against the files and
transaction the COBOL uses; rule tokens present (DENY_COMPANY,
ZERO_THROUGH_FARES, 245000, divisor 6000, …); both `.dat` files
record-length exact, keys unique, every record passing the
loader's validation rules re-implemented in the checker, SYD–LON
legs summing to 245000, sample seats unique per flight, and the
FL9001 oversell bump order simulated to PNR00018 then PNR00016.
The BMS mapset and copybook and the sample data were generated
from one definition so they cannot drift apart.

Not done, because the tools were not available: GnuCOBOL syntax
check of FLLOAD (and of FLYLO with EXEC CICS stripped), BMS
assembly, any compile, any execution. If GnuCOBOL is available
where you are: `cobc -fsyntax-only -fixed -I. FLLOAD.cbl` is the
first check to run; for FLYLO, strip `EXEC CICS … END-EXEC` to
`CONTINUE` and stub `EIBCALEN`/`EIBAID`/`DFHCOMMAREA` first.

## Known limitations

Group/volunteer/member tables hold 200 entries and a bumped
or volunteering group 30 seats (manifest: 55 groups, largest
6, 180 members); passenger group display shows 8 passengers
(largest group 6). Bump output lists the first 10 bumped
names/reasons on screen (line 11 is the overflow count);
the full list is STANDBY. Bump-line names use a 20-character
column (longest manifest name is 20; STANDBY keeps 32).
Once a flight is DEPARTED it is never rebumped, even if a
`BUMP_BLOCKED` oversell later gains volunteers — departure
is final in this port. FL-404 has no `FLIGHTS` record, so
its bump is Ops V with an entered target, not S DEPARTED;
re-entering that V at the same target bumps nobody again
(active already at/below target, or the identical
`BUMP_BLOCKED` journal row is not duplicated). Adjacency is validated and flagged, not
fixed: there is no reseating or seat-swap function, and a
child beside a 12–17-year-old sibling still flags (adult is
18+). STANDBY `CLEARED` status is reserved — nothing yet
clears standby passengers back onto a flight. Volunteer
compensation is the same policy constant as involuntary on
the manifest path and full fare on the bookings path; no
separate volunteer offer/auction. The loader's duplicate-seat
check is within its input files (the CICS seat check is
against the live files), and it flags adjacency from the CSV
as loaded, not from pre-existing PASSENGERS records. One departure
instance per flight (no dates); seat assignment is
for the first leg and one seat per booking even when pax > 1;
PNR/AWB/journal sequences are found by scanning (PNR sequence
wraps in display after 99999); direct search takes the first
matching flight in key order, no schedule optimisation; the
payment token is presence-checked only; sign-on has no password,
as in the source system.
