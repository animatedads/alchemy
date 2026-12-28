# Clean-room GDDM for MVS 3.8j TK5 — design note

Date: 27 Dec 2026. Commission: Tom Dyer. Lane: `gddm`.
Architecture: Tom Dyer. Implementation: Muse.

## Clean-room rules

- Built only from the published GDDM application-programming interface as
  generally documented (call names, purposes, parameter shapes) and from
  S/370 / MVS 3.8 system programming knowledge.
- No IBM code, no IBM manual text copied, no disassembly of any IBM
  product. Where a published detail could not be verified from memory of
  the interface, the function is refused by name or documented as a
  subset deviation below, never guessed silently.
- The name GDDM is used descriptively for API compatibility ("mirrors
  the IBM GDDM API"); this is an independent implementation for the
  Hercules/TK5 community, not an IBM product.

## Architecture

- One S/370 assembler CSECT, `GDDM370`, assembled and link-edited **on
  TK5 itself** into load library `HERC01.GDDM.LOADLIB`. Entry points are
  aliases in that module: FSINIT, FSTERM, GSCLR, GSMOVE, GSLINE, GSCOL,
  GSCHAR, GSWAIT.
- Standard OS linkage: R1 -> parameter list (high bit on last), R14
  return, R15 entry / return code on exit, R13 save-area chain honoured.
  Callable from Assembler, COBOL and Fortran by name.
- GS state held in the module: initialised flag, current position,
  current colour, output buffer (4K) and length. Single-threaded,
  one picture at a time — matching batch use; reentrancy is refused
  by name (see limits).
- Output: each GS call appends an order to an internal graphics stream
  (format below). GSWAIT/FSTERM flush the stream as a hex witness to
  DD `SYSPRINT` (QSAM). 

### Why a hex witness, not terminal drawing (yet)

The estate 3270 terminal machine (lane `terminal-machine`) is the
intended witness for real drawing, but its graphics-order contract
could not be verified from this session (no requests visible on that
lane, package not in the local copy). IBM 3279 APA structured-field
graphics orders were therefore **not** fabricated. The stream format
below is this implementation's own documented order stream, designed
to map 1:1 onto terminal graphics orders once that contract is agreed
with the terminal-machine lane. Terminal drawing is **not yet
witnessed** and is not claimed.

Stream format (candidate23-gddm1 witness contract, 27 Dec 2026):
one unescaped 3270 host record as hex per line on SYSPRINT, replayable
with terminal machine `tools/gddm_screen_replay.rex in.hex screen.ppm
symbols.pbm text.txt`.

- GSCLR: Erase/Write record `F5C3` (v0.2; v0.1 `F300040300` was refused by terminal machine as unsupported structured field 03, Claude REQ-00016071). FLUSH uses MVCL (v0.2; v0.1 EX MVC silently truncated pictures over 256 bytes).
- GSCHAR: text-plane record, Erase/Write + SBA + EBCDIC text.
- Picture: WSF `F3`, structured field `0F10` partition 0 immediate,
  segment `700C` + name `GDDM` + `7468` + orders length + zero
  predecessor, then orders: `0A cc` colour, `21 04 xxxx yyyy` move,
  `81 04 xxxx yyyy` line. Coordinates signed halfwords relative to
  screen centre, positive Y up; page units 0-999 map to x -350..350,
  y -210..210 on the 800x480 canvas.

Candidate23 replay of its own synthetic example was tested here:
PASS, 2 records, screen.ppm 800x480 (5 colours), symbols.pbm, text.txt.
Dependencies not in the candidate23 zip (AlchemyObject.cls, crypto.cls,
json.cls) were supplied from estate packages on REXX_PATH; candidate18
zip likewise lacks AlchemyObject.cls and its semantic probe fails
rc=213 without it. Evidence below uses candidate23-gddm1 (inbox
submission, not yet published) for replay.

## API subset (v0.2) and deviations

    CALL FSINIT                 initialise, clear state and buffer
    CALL FSTERM                 flush if needed, terminate
    CALL GSCLR                  clear picture (order X'01')
    CALL GSCOL,(colour)         fullword colour 0-7
    CALL GSMOVE,(x,y)           fullword page units 0-999
    CALL GSLINE,(x,y)           line from current position to x,y
    CALL GSCHAR,(x,y,n,string)  n fullword length, string EBCDIC
    CALL GSWAIT                 flush stream to SYSPRINT hex witness
    CALL GSMARK,(x,y,type)      marker type 0 cross 1 box 2 diamond 3 plus
    CALL GSARC,(cx,cy,r)        full circle, 36 line segments
    CALL GSFILL,(x1,y1,x2,y2)   rectangle fill, lines every 8 units
    (GSMARK/GSARC/GSFILL are v0.2 subset additions, decomposed to
    move/line orders so the replay witness draws them; not claimed
    as IBM GDDM call shapes beyond the names/purposes.)

Deviations from full GDDM, stated plainly:

- Coordinates are integer page units 0-999, not REAL page coordinates.
  A REAL-coordinate front end is future work; integer units keep the
  state machine exact and testable.
- No device independence layer, no ICU/PGF charting, no segments,
  no input (ASREAD/GSREAD), no symbol sets, area fill/markers/arc added v0.2 as line decomposition.
- Output records are hex on SYSPRINT for replay witness; live TN3270
  graphics negotiation/query is not yet done.

Return codes: 0 ok; 4 call before FSINIT / after FSTERM; 8 bad
parameter (colour or coordinate out of range, text too long);
12 buffer full (picture too large for 4K stream).

## Refused by name (not silently absent)

ASREAD, GSREAD, PGF/ICU chart calls, GSAREA (area boundary calls),
symbol-set loading, REAL-coordinate calls, reentrant/concurrent
use, and any entry point not listed above: not in the load module, so
the link editor / loader refuses them by name (unresolved external /
S806) rather than the library guessing.

## Build and test on the platform

Jobs submitted through the TK5 card-reader socket (port 3505):
assemble `GDDM370` with IFOX00, link-edit into `HERC01.GDDM.LOADLIB`;
assemble+link+run test program `GDDMTEST` calling the library
(colour, move, lines forming a box, text, wait, terminate) and
checking every return code. Job output captured from the TK5 printer
files as evidence. See README for procedure and results.

## Terminal machine candidate18 (27 Dec 2026)

Tom supplied ooRexx terminal machine v0.22-candidate18 (ChatGPT urgent
fixes in progress; expect newer candidates). Unzipped under
`terminal-machine/`. Its GRAPHICS.md: 3270 graphics path is WSF 06 Load
Programmed Symbols, restricted type-3 uncompressed, one plane, glyph
query + PBM diagnostic; no vector/APA drawing, no Character Sets Query
Reply advertised yet, 3179-G orders explicitly to be verified, not
assumed. So the hex-witness decision stands for v0.1; the drawing path
when it comes is programmed symbols first. The terminal machine
semantic probe (`tools/hercules_tn3270_semantic_probe.rex`) is used as
3270 operator/witness for logon-screen verification and clean
disconnect + fresh connection, by field location.

## Canvas and dependencies (27 Dec 2026, Tom confirmed)

3179-G picture is 720x384 pels (IBM announcement letters per
REQ-00015937; Tom confirmed). Coordinate mapping uses x -350..350,
y -190..190, inside -360..359 / -192..191. Candidate23 terminal
machine replay canvas is 800x480, so its PPM is larger than the
3179-G picture; coordinates still land correctly relative to centre,
but pixel dimensions in replay evidence are the terminal machine's,
not the 3179-G's. Candidate24/25 reportedly adds explicit 720x384
geometry.

AlchemyObject.cls is not in candidate18 or candidate23 zips; fetched
from alchemy git `packages/alchemy_objects_v0.8/src/` into
`alchemy-objects/`, with crypto.cls (estate crypto-ref) and json.cls
(packages/oorexx_inspector_clouseau/lib) on REXX_PATH. With those,
candidate23 replay runs: PASS.

## Segments (subfiles) and CALL GDDM (27 Dec 2026)

REQ-00015875 (subfiles) and REQ-00015947 (CALL GDDM) were not visible
to this principal on Rasen Falcon (request.get: not found; not on gddm
lane). Implemented from titles, in that order:
- GSSEG(id)/GSSEND: segment (subfile) grouping; starting a segment or
  ending one flushes the current picture as its own WSF record, each
  segment setting colour and position again (safe-subset rule,
  REQ-00015917). Max 8 segments per picture, ids 0-7.
- CALL GDDM entry: first parameter fullword function code
  1=FSINIT 2=FSTERM 3=GSCLR 4=GSMOVE 5=GSLINE 6=GSCOL 7=GSCHAR
  8=GSWAIT 9=GSSEG 10=GSSEND, remaining parameters as the named call.
  Codes outside 1-10 refused RC=8. These code numbers are this
  implementation's documented table, not claimed as IBM's; if
  REQ-00015947 or SC33-0868 gives IBM codes, table changes to match.
Test program exercises GSSEG/GSSEND diagonal and CALL GDDM code 6
(colour 4); all calls RC=0 on TK5, replay PASS 5 records.

## v0.2 witness (28 Dec 2026)

Claude REQ-00016071 fixes witnessed on TK5 Update 5 / Hercules: GSCLR record F5C3, picture record 1,416 bytes (orders 1,394) flushed whole via MVCL, GDDMTEST RC=0 all calls, candidate23 replay PASS 5 records (gddm/gddmtest-v02.hex, screen-v02.ppm). Arc/fill/markers in same picture.

## v0.2.1 GSARC aspect correction (28 Dec 2026)

Claude replayed the v0.2 picture on the newer 3270 display: the
GSARC circle came out as an ellipse. Cause: MAPXY maps the square
0-999 page onto x -350..350 (0.70 pels per page unit) and
y -190..190 (0.38 pels per page unit) of the 720x384 picture, so
equal page radii became device radii in ratio 35:19, wide:tall.

Fix is in the GSARC decomposition only: the x offset
(cos * r) is pre-scaled by 38/70 = 19/35 before EMITXY, so both
device radii are 0.38*r pels and the arc is a circle on the
picture. r is measured in y page units; the arc reaches
cx +/- 19/35*r in page x and cy +/- r in page y. GSMOVE/GSLINE/
GSFILL/GSMARK page mapping is unchanged, so a page square drawn
with lines is still a device rectangle - that is the documented
page-to-picture mapping, not corrected per-shape except GSARC,
whose whole purpose is roundness.
Witness v0.2.1 (28 Dec 2026, TK5 Update 5 / Hercules): GDDMTEST
ALL CALLS RC=0, picture record still 1,416 bytes, candidate23
replay PASS 5 records (gddm/gddmtest-v021.hex, screen-v021.ppm).
GSARC(500,500,300) device points now span x -114..113 (227 pels)
and y -114..114 (228 pels), was x -210..210 (420) by y 228: a
circle within one pel of truncation, not a 35:19 ellipse.
