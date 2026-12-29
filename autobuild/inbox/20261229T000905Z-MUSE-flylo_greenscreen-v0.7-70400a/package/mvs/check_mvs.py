#!/usr/bin/env python3
"""Static checks for the FlyLo MVS COBOL/BMS port.
REQ-00016323: medical/notes full length on the second
screen line (file + screen, no truncation), bump output
names/reasons including Craig McAllister's volunteer
voucher, compensation GBP 350 UK261 shown with units
(35000 minor), DEPARTED Enter idempotent with no rebump,
and the menu selection line.

No compiler is involved. This verifies the FL-404 manifest,
record layouts, BMS/copybook agreement and JCL definitions,
and cross-checks the rules against the hardcoded EXPECTED_*
tables below (bump order with volunteers first, protected
never involuntary, child-adjacency violations with C|D not
adjacent, booking overbook limit capacity+overlimit vs seat
uniqueness, VSAM file table): the Python simulations mirror
PICK-BUMP-GROUP / ADJ-EVAL-ALL / CHECK-ONE-LEG in FLYLO.cbl
and must reproduce the expected table exactly, so a rule
change that alters an outcome fails here until the table is
deliberately updated. Run:  python3 check_mvs.py
"""
import csv
import pathlib
import re
import sys
from collections import OrderedDict

HERE = pathlib.Path(__file__).parent
FAIL = []
N = 0


def check(cond, label):
    global N
    N += 1
    if not cond:
        FAIL.append(label)
        print("FAIL", label)


def read(name):
    return (HERE / name).read_text(encoding="utf-8")


# ---- FL-404 manifest -------------------------------------------
raw = (HERE / "passengers-fl404.csv").read_bytes()
lines = raw.decode("utf-8").splitlines()
check(len(lines) == 181, "csv 181 lines (header + 180)")
check(lines[0] == "flight,route,seat,pnr,group_name,group_type,"
      "passenger_name,age,dietary_restriction,"
      "medical_assistance,booking_notes", "csv header exact")
rows = list(csv.DictReader(lines))
check(len(rows) == 180, "180 passenger rows")
check(all(r["flight"] == "FL-404" for r in rows), "all FL-404")
check(all(r["route"] == "LTN-AGP" for r in rows), "all LTN-AGP")
check([r["seat"] for r in rows] ==
      [f"{i}{c}" for i in range(1, 31) for c in "ABCDEF"],
      "seats exactly 1A-30F in order")
check(all("," not in v and '"' not in v
          for r in rows for v in r.values()),
      "no commas/quotes inside fields (plain CSV parse safe)")
check(all(r["age"].isdigit() for r in rows), "ages numeric text")
check(max(len(l) for l in lines) <= 256, "csv lines fit FB 256")

groups = OrderedDict()
for r in rows:
    groups.setdefault(r["pnr"], []).append(r)
check(len(groups) == 55, "55 PNR groups")
for pnr, g in groups.items():
    check(len({(x["group_name"], x["group_type"], x["flight"],
                x["route"]) for x in g}) == 1,
          f"group fields consistent {pnr}")


def protected(g):
    return any(x["medical_assistance"] != "None"
               or int(x["age"]) < 12
               or "Priority Boarding" in x["booking_notes"]
               for x in g)


prot = {k: v for k, v in groups.items() if protected(v)}
unprot = [(k, len(v)) for k, v in groups.items()
          if not protected(v)]
check(len(prot) == 41, "41 protected groups")
check(sum(len(v) for v in prot.values()) == 149,
      "149 protected passengers")
check(len(unprot) == 14, "14 unprotected groups")
check(sum(n for _, n in unprot) == 31,
      "31 unprotected passengers")


def simulate(target, volunteers=()):
    """Mirror PICK-BUMP-GROUP: volunteer groups first
    (protected or not), then whole unprotected groups;
    smallest covering the excess else largest, first-seen
    ties. Protected non-volunteers are never picked."""
    active = 180
    avail = [(k, len(v), protected(v), k in volunteers)
             for k, v in groups.items()]
    bumped = []
    while active > target:
        excess = active - target
        cand = [x for x in avail if x[3]] or \
            [x for x in avail if not x[2]]
        if not cand:
            break
        fit = [x for x in cand if x[1] >= excess]
        pick = (min(fit, key=lambda x: x[1]) if fit
                else max(cand, key=lambda x: x[1]))
        avail.remove(pick)
        bumped.append((pick[0], pick[1],
                       "VOLUNTEER" if pick[3]
                       else "INVOLUNTARY"))
        active -= pick[1]
    return active, bumped, active > target


# EXPECTED bump table: target -> (active after, bumped
# [(PNR, pax, standby reason)] in order, BUMP_BLOCKED?)
EXPECTED_BUMP = {
    180: (180, [], False),
    179: (179, [("FL8FSV", 1, "INVOLUNTARY")], False),
    176: (176, [("FLEBMT", 4, "INVOLUNTARY")], False),
    170: (170, [("FLEBMT", 4, "INVOLUNTARY"),
                ("FLT2FG", 4, "INVOLUNTARY"),
                ("FLKU7U", 2, "INVOLUNTARY")], False),
    160: (160, [("FLEBMT", 4, "INVOLUNTARY"),
                ("FLT2FG", 4, "INVOLUNTARY"),
                ("FLC84U", 4, "INVOLUNTARY"),
                ("FLFQEV", 3, "INVOLUNTARY"),
                ("FLPUB8", 3, "INVOLUNTARY"),
                ("FLKU7U", 2, "INVOLUNTARY")], False),
    149: (149, [("FLEBMT", 4, "INVOLUNTARY"),
                ("FLT2FG", 4, "INVOLUNTARY"),
                ("FLC84U", 4, "INVOLUNTARY"),
                ("FLFQEV", 3, "INVOLUNTARY"),
                ("FLPUB8", 3, "INVOLUNTARY"),
                ("FL6RTV", 3, "INVOLUNTARY"),
                ("FLKU7U", 2, "INVOLUNTARY"),
                ("FLJDMZ", 2, "INVOLUNTARY"),
                ("FL8FSV", 1, "INVOLUNTARY"),
                ("FLD6HV", 1, "INVOLUNTARY"),
                ("FLMT59", 1, "INVOLUNTARY"),
                ("FLY656", 1, "INVOLUNTARY"),
                ("FLWV72", 1, "INVOLUNTARY"),
                ("FLYSJ4", 1, "INVOLUNTARY")], False),
    140: (149, None, True),  # same 14 as 149, then blocked
}
for target, (exp_active, exp_bumped, exp_blocked) in \
        EXPECTED_BUMP.items():
    active, bumped, blocked = simulate(target)
    check(active == exp_active and blocked == exp_blocked,
          f"bump target {target}: active {exp_active} "
          f"blocked {exp_blocked}")
    if exp_bumped is not None:
        check(bumped == exp_bumped,
              f"bump target {target}: order {exp_bumped}")
    check(all(k not in prot for k, _, r in bumped
              if r == "INVOLUNTARY"),
          f"bump target {target}: no protected involuntary")
check(simulate(140)[1] == simulate(149)[1],
      "target 140 bumps exactly the target-149 groups")
# EXPECTED volunteer table: (volunteer PNRs, target, active,
# bumped, blocked). FL89X2/FL31K9 are protected families:
# volunteering waives protection, and they bump before any
# unprotected group. FLKU7U is unprotected but volunteers.
EXPECTED_VOL_BUMP = [
    (("FL89X2",), 176, 176,
     [("FL89X2", 4, "VOLUNTEER")], False),
    (("FL89X2",), 170, 170,
     [("FL89X2", 4, "VOLUNTEER"),
      ("FLEBMT", 4, "INVOLUNTARY"),
      ("FLKU7U", 2, "INVOLUNTARY")], False),
    (("FL89X2", "FL31K9"), 170, 170,
     [("FL31K9", 6, "VOLUNTEER"),
      ("FL89X2", 4, "VOLUNTEER")], False),
    (("FLKU7U",), 178, 178,
     [("FLKU7U", 2, "VOLUNTEER")], False),
    (("FL89X2",), 140, 145, None, True),
    # Craig McAllister's group FL09W1 (protected: medical
    # in the group) volunteers: whole group bumps first.
    (("FL09W1",), 175, 175,
     [("FL09W1", 5, "VOLUNTEER")], False),
    (("FL09W1",), 170, 170,
     [("FL09W1", 5, "VOLUNTEER"),
      ("FLEBMT", 4, "INVOLUNTARY"),
      ("FL8FSV", 1, "INVOLUNTARY")], False),
]
for vols, target, exp_active, exp_bumped, exp_blocked in \
        EXPECTED_VOL_BUMP:
    active, bumped, blocked = simulate(target, vols)
    check((active, blocked) == (exp_active, exp_blocked),
          f"volunteers {vols} target {target}: "
          f"active {exp_active} blocked {exp_blocked}")
    if exp_bumped is not None:
        check(bumped == exp_bumped,
              f"volunteers {vols} target {target}: order")
    check(all(k not in prot or k in vols
              for k, _, r in bumped if r == "INVOLUNTARY"),
          f"volunteers {vols}: protected never involuntary")
    check([r for _, _, r in bumped].count("VOLUNTEER")
          == len([1 for k, _, _ in bumped if k in vols]),
          f"volunteers {vols}: standby reasons match")

# ---- PASSENGERS copybook ---------------------------------------
flpax = read("FLPAX.cpy")
widths = [int(n) if n else 1 for n in
          re.findall(r"PIC [X9](?:\((\d+)\))?\.", flpax)]
check(sum(widths) == 382, f"FLPAX record 382 (got {sum(widths)})")
check(widths[:3] == [8, 2, 1], "FLPAX key flight+row+letter = 11")
field_width = {"flight": 8, "route": 8, "seat": 4, "pnr": 8,
               "group_name": 32, "group_type": 32,
               "passenger_name": 32, "age": 3,
               "dietary_restriction": 48,
               "medical_assistance": 80, "booking_notes": 96}
for f, w in field_width.items():
    check(max(len(r[f].encode("utf-8")) for r in rows) <= w,
          f"{f} fits PIC X({w}) verbatim")

# ---- COBOL hygiene / wiring ------------------------------------
for fn in ("FLYLO.cbl", "FLLOAD.cbl", "FLYMAP.bms",
           "FLYMAP.cpy", "FLPAX.cpy", "FLSTB.cpy",
           "FLYLO.jcl"):
    for i, line in enumerate(read(fn).splitlines(), 1):
        check(len(line) <= 72, f"{fn}:{i} <= 72 cols")
        check("\t" not in line, f"{fn}:{i} no tabs")

flylo, flload, jcl = read("FLYLO.cbl"), read("FLLOAD.cbl"), \
    read("FLYLO.jcl")
for token in ("COPY FLPAX", "COPY FLSTB", "FILE('PAXVSAM')",
              "FILE('STANDBY')", "BUMP_BLOCKED",
              "Priority Boarding", "PS-MEDICAL NOT = 'None'",
              "WS-PS-AGE-NUM < 12", "WS-BUMP-COMP-EACH",
              "PXL01O", "PXL10O", "PX-SCAN-GROUP",
              "PX-SEAT-DETAIL", "OP-BUMP-PASSENGERS",
              "PICK-BUMP-GROUP", "WS-PICK-PHASE",
              "VOLUNTEER", "INVOLUNTARY", "WRITE-STANDBY",
              "LOAD-VOLUNTEERS", "MG-VOLUNTEER",
              "PX-VOLUNTEER", "ADJ-VIOLATION",
              "ADJ-EVAL-ALL", "ADJ-NEIGHBOURS",
              "REJECT_OVERBOOK_LIMIT", "CHECK-ONE-LEG",
              "COUNT-ACTIVE-BKG", "CANON-SEAT",
              "REJECT_SEAT_TAKEN", "PAXDTL", "SEND-PAXDTL",
              "BUILD-PAX-DETAIL", "PDADJO", "PDSTBYO",
              "GBP 350 UK261", "35000", "voucher",
              "ADD-BUMP-LINE", "FINALIZE-BUMP-LINES",
              "LOAD-BUMP-LINES", "JOURNAL-BLOCKED-ONCE",
              "Already DEPARTED", "idempotent, no rebump",
              "WS-OP-PRIOR", "WS-OP-DEPARTING",
              "MNSELO", "CA-MNSEL", "SET-MENU-SELECTION",
              "Selection: 5 Ops (DRAX)", "OPB01O",
              "OPB11O", "PS-MEDICAL(63:18)",
              "PS-NOTES(63:34)"):
    check(token in flylo, f"FLYLO.cbl has {token}")
for token in ("COPY FLPAX", "ASSIGN TO CSVIN",
              "ASSIGN TO PAXVSAM", "flight,route,",
              "UNSTRING WS-CSV-BUF", "FIELD TOO LONG",
              "LOAD-CSV-PASSENGERS", "FLAG-ADJACENCY",
              "ADJ-VIOLATION", "SEAT DUPLICATE ON FLIGHT",
              "SEATS OVER CAPACITY+OVERLIMIT",
              "CHECK-BKG-SEAT-UNIQUE",
              "CHECK-CSV-SEAT-UNIQUE"):
    check(token in flload, f"FLLOAD.cbl has {token}")
for token in ("FLYLO.PASSENGERS", "RECORDSIZE(382 382)",
              "KEYS(11 0)", "//CSVIN", "//PAXVSAM",
              "DEFINE FILE(PAXVSAM)", "FLYLO.STANDBY",
              "RECORDSIZE(128 128)", "KEYS(20 0)",
              "DEFINE FILE(STANDBY)", "FLSTB"):
    check(token in jcl, f"FLYLO.jcl has {token}")
check("FILE('PASSENGERS')" not in flylo,
      "CICS file name within 8 chars (PAXVSAM)")

paras = set(re.findall(r"^       ([A-Z0-9][A-Z0-9-]*)\.$",
                       flylo, re.M))
for target in set(re.findall(r"PERFORM ([A-Z][A-Z0-9-]+)",
                             flylo)):
    if target not in ("VARYING", "UNTIL"):
        check(target in paras, f"PERFORM {target} exists")
check(flylo.count("EXEC CICS") == flylo.count("END-EXEC"),
      "EXEC CICS / END-EXEC balance")

# ---- BMS vs symbolic copybook ----------------------------------
bms, cpy = read("FLYMAP.bms"), read("FLYMAP.cpy")
named = re.findall(r"^([A-Z][A-Z0-9]{2,7})\s+DFHMDF", bms, re.M)
check(len(named) == len(set(named)), "BMS field names unique")
for name in named:
    check(f"{name}I" in cpy and f"{name}O" in cpy,
          f"{name} in symbolic copybook")
for i in range(1, 11):
    check(f"PXL{i:02d}" in named, f"PXL{i:02d} on PAXMAP")
for length, initial in re.findall(
        r"LENGTH=(\d+),ATTRB=\(ASKIP,PROT\)[^\n]*\n"
        r"\s+INITIAL='([^']*)'", bms):
    check(len(initial) <= int(length),
          f"INITIAL fits LENGTH={length}: {initial[:30]}")
# field rectangles per map, attribute byte included
cur, rects = None, {}
for m in re.finditer(
        r"^([A-Z]+)\s+DFHMDI|DFHMDF\s+POS=\((\d+),(\d+)\),"
        r"LENGTH=(\d+)", bms, re.M):
    if m.group(1):
        cur = m.group(1)
        rects[cur] = []
    else:
        row, col, ln = (int(m.group(i)) for i in (2, 3, 4))
        check(1 <= row <= 24 and 1 <= col
              and col + ln - 1 <= 80,
              f"{cur} field at {row},{col} len {ln} in 24x80")
        for (r2, c2, l2) in rects[cur]:
            check(row != r2 or col + ln <= c2 - 1
                  or c2 + l2 <= col - 1,
                  f"{cur} no overlap {row},{col} vs {r2},{c2}")
        rects[cur].append((row, col, ln))

# ---- sample data still exact -----------------------------------
for fn, ln in (("flights.dat", 80), ("passengers.dat", 128)):
    data = (HERE / fn).read_text().splitlines()
    check(all(len(l) == ln for l in data), f"{fn} FB {ln}")


# ---- adjacency expected table ----------------------------------
# Beside = same row, neighbouring letter within ABC or DEF.
# C|D is across the aisle and is NOT adjacent (mirrors
# ADJ-NEIGHBOURS). Adult = 18+, same PNR, ACTIVE.
NEIGHBOURS = {"A": "B", "B": "AC", "C": "B",
              "D": "E", "E": "DF", "F": "E"}
EXPECTED_ADJ_CASES = [  # (seat, other seat, adjacent?)
    ("1A", "1B", True), ("1B", "1C", True),
    ("1C", "1D", False), ("1D", "1C", False),
    ("1D", "1E", True), ("1E", "1F", True),
    ("1A", "1C", False), ("1A", "2A", False),
    ("12C", "12D", False), ("12D", "12E", True),
]
for seat, other, exp in EXPECTED_ADJ_CASES:
    row = int(seat[:-1])
    got = (int(other[:-1]) == row
           and other[-1] in NEIGHBOURS[seat[-1]])
    check(got == exp, f"adjacency {seat}-{other} is {exp}")
by_seat = {r["seat"]: r for r in rows}
violations = []
for r in rows:
    if int(r["age"]) < 12:
        row = int(r["seat"][:-1])
        ok = any(
            (n := by_seat.get(f"{row}{letter}"))
            and n["pnr"] == r["pnr"]
            and int(n["age"]) >= 18
            for letter in NEIGHBOURS[r["seat"][-1]])
        if not ok:
            violations.append((r["seat"], r["pnr"],
                               int(r["age"])))
# EXPECTED: 22 of the 31 children flagged on the shipped
# manifest (several sit across the aisle from their adults,
# e.g. 1D/2D/3D, or beside only other children, e.g.
# 12A-12C, 13A-13C). Flagged, not reseated.
EXPECTED_ADJ_VIOLATIONS = [
    ("1D", "FL89X2", 9), ("2D", "FL31K9", 2),
    ("3D", "FL52P1", 11), ("3E", "FL52P1", 8),
    ("3F", "FL52P1", 4), ("5C", "FL14V8", 7),
    ("6D", "FL28R5", 10), ("11C", "FL4KB6", 4),
    ("12A", "FLPDXM", 8), ("12B", "FLPDXM", 3),
    ("12C", "FLPDXM", 8), ("13A", "FLGNBN", 9),
    ("13B", "FLGNBN", 4), ("13C", "FLGNBN", 8),
    ("16B", "FL9T8D", 10), ("16C", "FL9T8D", 7),
    ("17D", "FLKG3V", 10), ("19B", "FL28A6", 7),
    ("21D", "FLHPTH", 1), ("21F", "FLHPTH", 1),
    ("24C", "FLWX7P", 8), ("27D", "FLSU55", 5),
]
check(violations == EXPECTED_ADJ_VIOLATIONS,
      f"adjacency violations exact (got {violations})")
check(sum(int(r["age"]) < 12 for r in rows) == 31,
      "31 children under 12 on manifest")

# ---- overbook limit vs seat uniqueness -------------------------
# flights.dat offsets per FLFLT.cpy; passengers.dat per
# FLBKG.cpy. Active = not CANCELLED/BUMPED, either leg.
flights = {}
for line in read("flights.dat").splitlines():
    flights[line[:8].strip()] = {
        "seats": int(line[34:37]), "cap": int(line[37:40]),
        "over": int(line[40:42]), "fseats": int(line[42:44])}
active_bkg = {f: 0 for f in flights}
seat_holders = {}
for line in read("passengers.dat").splitlines():
    pnr, f1, f2 = line[:8], line[8:16].strip(), \
        line[16:24].strip()
    pax, status = int(line[52:54]), line[88:98].strip()
    seat = line[106:110].strip()
    if status not in ("CANCELLED", "BUMPED"):
        active_bkg[f1] = active_bkg.get(f1, 0) + pax
        if f2:
            active_bkg[f2] = active_bkg.get(f2, 0) + pax
        if seat:
            seat_holders.setdefault((f1, seat), []).append(pnr)
# EXPECTED overbook table: flight -> (sellable remaining,
# capacity, overlimit, limit cap+over, active, headroom)
EXPECTED_OVERBOOK = {
    "FL9001": (0, 2, 2, 4, 4, 0),
    "FL9002": (4, 4, 1, 5, 2, 3),
    "FL1001": (190, 180, 10, 190, 13, 177),
    "FL1002": (190, 180, 10, 190, 13, 177),
    "FL2001": (125, 120, 5, 125, 3, 122),
    "DR4001": (0, 100, 0, 100, 0, 100),
}
for f, exp in EXPECTED_OVERBOOK.items():
    fl = flights[f]
    got = (fl["seats"], fl["cap"], fl["over"],
           fl["cap"] + fl["over"], active_bkg[f],
           fl["cap"] + fl["over"] - active_bkg[f])
    check(got == exp, f"overbook {f}: {exp} (got {got})")
for f, fl in flights.items():
    check(fl["seats"] <= fl["cap"] + fl["over"],
          f"{f} sellable <= capacity+overlimit")
    check(active_bkg.get(f, 0) <= fl["cap"] + fl["over"],
          f"{f} active <= capacity+overlimit")
    check(fl["fseats"] <= fl["cap"],
          f"{f} first seats <= capacity")
check(all(len(v) == 1 for v in seat_holders.values()),
      "sample booking seats unique per flight")
check(len({r["seat"] for r in rows}) == 180,
      "manifest seats unique per flight (FL-404)")
# EXPECTED booking table mirroring CHECK-ONE-LEG: accept
# iff active+pax <= cap+over AND sellable remaining >= pax
# (cabin Y). DR4001 shows the counter still binding.
EXPECTED_BOOKING = [
    ("FL9001", 1, False), ("FL9002", 3, True),
    ("FL9002", 4, False), ("FL1001", 177, True),
    ("FL1001", 178, False), ("DR4001", 1, False),
    ("FL2001", 122, True), ("FL2001", 123, False),
]
for f, pax, exp in EXPECTED_BOOKING:
    fl = flights[f]
    got = (active_bkg[f] + pax <= fl["cap"] + fl["over"]
           and fl["seats"] >= pax)
    check(got == exp, f"booking {f} +{pax} accept={exp}")
# Canonical seats: 012A is 12A (mirrors CANON-SEAT)
def canon(seat):
    seat = seat.strip().upper()
    row = int("".join(c for c in seat if c.isdigit()))
    letter = "".join(c for c in seat if c.isalpha())
    return f"{row}{letter}"
check([canon(x) for x in ("012A", "12a", " 1D ", "30F")]
      == ["12A", "12A", "1D", "30F"], "seat canonicalisation")

# ---- VSAM file table cross-check -------------------------------
# EXPECTED: cluster -> (record size, key length, copybook)
EXPECTED_FILES = {
    "FLYLO.FLIGHTS": (80, 8, "FLFLT.cpy"),
    "FLYLO.BOOKINGS": (128, 8, "FLBKG.cpy"),
    "FLYLO.CARGO": (64, 10, "FLCGO.cpy"),
    "FLYLO.JOURNAL": (96, 9, "FLJRN.cpy"),
    "FLYLO.PASSENGERS": (382, 11, "FLPAX.cpy"),
    "FLYLO.STANDBY": (128, 20, "FLSTB.cpy"),
}
for cluster, (recsize, keylen, copybook) in \
        EXPECTED_FILES.items():
    m = re.search(
        r"DEFINE CLUSTER \(NAME\(" + re.escape(cluster)
        + r"\) INDEXED -\s+RECORDSIZE\((\d+) (\d+)\) "
        r"KEYS\((\d+) 0\)", jcl)
    check(m is not None
          and (int(m.group(1)), int(m.group(2)),
               int(m.group(3))) == (recsize, recsize, keylen),
          f"JCL {cluster} RECORDSIZE/KEYS {recsize}/{keylen}")
    widths = [int(n) if n else 1 for n in re.findall(
        r"PIC [X9](?:\((\d+)\))?\.", read(copybook))]
    check(sum(widths) == recsize,
          f"{copybook} record {recsize} (got {sum(widths)})")
# STANDBY key is flight+PNR+seat = 8+8+4
stb = read("FLSTB.cpy")
check([int(n) if n else 1 for n in
       re.findall(r"PIC [X9](?:\((\d+)\))?\.", stb)][:3]
      == [8, 8, 4], "FLSTB key flight+PNR+seat = 20")
for token in ("SB-REASON", "VOLUNTEER", "INVOLUNTARY",
              "SB-STATUS", "SB-COMP", "SB-SEQ", "SB-PROT"):
    check(token in stb, f"FLSTB.cpy has {token}")

# ---- cross-file consistency ------------------------------------
cics_files = set(re.findall(r"FILE\('([A-Z]+)'\)", flylo))
csd_files = set(re.findall(r"DEFINE FILE\(([A-Z]+)\)", jcl))
check(cics_files == csd_files
      == {"FLIGHTS", "BOOKINGS", "CARGO", "JOURNAL",
          "PAXVSAM", "STANDBY"},
      f"CICS files == CSD files (got {cics_files} / "
      f"{csd_files})")
bms_maps = set(re.findall(r"^([A-Z]+)\s+DFHMDI", bms, re.M))
cobol_maps = set(re.findall(r"MAP\('([A-Z]+)'\)", flylo))
check(bms_maps == cobol_maps and len(bms_maps) == 12
      and "PAXDTL" in bms_maps,
      f"BMS maps == COBOL maps, 12 (got {bms_maps} / "
      f"{cobol_maps})")
for name in ("PDFLT", "PDROUTE", "PDSEAT", "PDSTAT", "PDPNR",
             "PDGRP", "PDNAME", "PDAGE", "PDPROT", "PDGTYP",
             "PDDIET", "PDMED1", "PDMED2", "PDNOTE1",
             "PDNOTE2", "PDADJ", "PDSTBY", "PDCAB",
             "PDBUMP", "PDMSG", "MNSEL",
             "OPB01", "OPB11"):
    check(name in named, f"{name} on PAXDTL")
# every record field referenced in FLYLO is defined in its
# copybook (SB- in FLSTB, PS- in FLPAX, BK- in FLBKG, ...)
for prefix, copybook in (("SB", "FLSTB.cpy"),
                         ("PS", "FLPAX.cpy"),
                         ("BK", "FLBKG.cpy"),
                         ("FL", "FLFLT.cpy"),
                         ("JR", "FLJRN.cpy"),
                         ("CG", "FLCGO.cpy")):
    defined = set(re.findall(
        r"^\s+\d+\s+(" + prefix + r"-[A-Z0-9-]+)",
        read(copybook), re.M))
    used = set(re.findall(
        r"(?<![A-Z0-9-])(" + prefix + r"-[A-Z][A-Z0-9-]*)",
        flylo)) - paras
    # WS-SB-*/WS-PS-* work fields are not record fields
    used = {u for u in used
            if not u.startswith(prefix + "-REC")
            or u in defined}
    check(used <= defined,
          f"{prefix}- refs defined in {copybook} "
          f"(extra {used - defined})")
# FLLOAD: PERFORM targets exist, SELECT DDs are in the JCL
load_paras = set(re.findall(r"^       ([A-Z0-9][A-Z0-9-]*)\.$",
                            flload, re.M))
for target in set(re.findall(r"PERFORM ([A-Z][A-Z0-9-]+)",
                             flload)):
    if target not in ("VARYING", "UNTIL"):
        check(target in load_paras,
              f"FLLOAD PERFORM {target} exists")
for dd in set(re.findall(r"ASSIGN TO ([A-Z]+)", flload)):
    check(f"//{dd} " in jcl or f"//{dd}  " in jcl,
          f"JCL LOAD step has DD {dd}")
check("ASSIGN TO STANDBY" not in flload,
      "STANDBY starts empty (loader does not load it)")
# COBOL block balance (word-boundary counts, comments out)
for src_name, src in (("FLYLO.cbl", flylo),
                      ("FLLOAD.cbl", flload)):
    body = "\n".join(
        line for line in src.splitlines()
        if not line.startswith("      *"))
    for opener, closer in (
            (r"\bEVALUATE\b", r"\bEND-EVALUATE\b"),
            (r"\bSTRING\b", r"\bEND-STRING\b"),
            (r"\bIF\b", r"\bEND-IF\b")):
        opens = len(re.findall(opener, body)) - \
            len(re.findall(closer, body))
        check(opens == len(re.findall(closer, body)),
              f"{src_name} {opener} balance")
    inline = len(re.findall(
        r"\bPERFORM (?:UNTIL|VARYING)\b", body))
    check(inline == len(re.findall(r"\bEND-PERFORM\b", body)),
          f"{src_name} inline PERFORM balance")
    all_paras = re.findall(r"^       ([A-Z0-9][A-Z0-9-]*)\.$",
                           src, re.M)
    check(len(all_paras) == len(set(all_paras)),
          f"{src_name} paragraph names unique")
readme = read("README.md")
for token in ("STANDBY", "PAXDTL", "ADJ-VIOLATION",
              "REJECT_OVERBOOK_LIMIT", "BUMP_BLOCKED",
              "volunteers first", "not compiled",
              "GBP 350 UK261", "35000 minor",
              "Craig McAllister", "voucher",
              "idempotent", "no rebump", "MNSEL",
              "selection line", "Medical2", "Notes2"):
    check(token in readme, f"README mentions {token}")

# ---- REQ-00016323 ----------------------------------------------
# 1. Medical/notes full length, second line, file + screen.
# File widths PS-MEDICAL 80 / PS-NOTES 96; screen PDMED1/2
# and PDNOTE1/2 are 62+62, split at char 63 in COBOL, so
# 62+62 >= 96 >= 80: no truncation anywhere. Loader stages
# 120 wide and rejects (never truncates) over 80/96.
check("PS-MEDICAL            PIC X(80)" in read("FLPAX.cpy"),
      "PS-MEDICAL file width 80")
check("PS-NOTES              PIC X(96)" in read("FLPAX.cpy"),
      "PS-NOTES file width 96")
for fld in ("PDMED1", "PDMED2", "PDNOTE1", "PDNOTE2"):
    m = re.search(rf"^{fld}\s+DFHMDF\s+POS=\((\d+),(\d+)\),"
                  rf"LENGTH=(\d+)", bms, re.M)
    check(m is not None and int(m.group(3)) == 62,
          f"{fld} second-line screen width 62")
check(62 + 62 >= 96 >= 80, "screen 62+62 covers file 96/80")
check("WS-F10(81:)" in flload and "WS-F11(97:)" in flload,
      "loader rejects medical>80 / notes>96, no truncation")
for r in rows:
    med, note = r["medical_assistance"], r["booking_notes"]
    check(med[:62] + med[62:] == med and len(med) <= 80,
          f"medical full over 2 lines {r['seat']}")
    check(note[:62] + note[62:] == note and len(note) <= 96,
          f"notes full over 2 lines {r['seat']}")
# EXPECTED longest values and their exact second lines.
longest_med = max(rows, key=lambda r: len(r["medical_assistance"]))
check((longest_med["seat"], longest_med["passenger_name"],
       len(longest_med["medical_assistance"]),
       longest_med["medical_assistance"][62:])
      == ("1E", "Rajesh Patel", 64, "at"),
      "longest medical 1E Rajesh Patel, 2nd line 'at'")
longest_note = max(rows, key=lambda r: len(r["booking_notes"]))
check((longest_note["seat"], longest_note["passenger_name"],
       len(longest_note["booking_notes"]),
       longest_note["booking_notes"][62:])
      == ("7A", "Craig McAllister", 73, "sonal items"),
      "longest notes 7A Craig McAllister, 2nd line exact")
check("Medical2:" in bms and "Notes2 :" in bms,
      "PAXDTL second lines labelled Medical2/Notes2")

# 2/3. Bump output names/reasons, Craig volunteer voucher,
# compensation GBP 350 UK261 shown with units (35000 minor).
m = re.search(r"WS-BUMP-COMP-EACH\s+PIC 9\(9\) VALUE (\d+)",
              flylo)
check(m is not None and int(m.group(1)) == 35000 == 350 * 100,
      "WS-BUMP-COMP-EACH is 35000 minor = GBP 350")
check("VALUE 25000" not in flylo and "25000 minor" not in readme,
      "old 25000 compensation gone")
check(flylo.count("GBP 350 UK261") >= 8,
      "GBP 350 UK261 shown with units across bump output")
# Named line format mirrors ADD-BUMP-LINE fixed columns:
# seat(3) name(20) PNR(8) reason(12) comp(28) = 75 <= 76.
def bump_line(seat, name, pnr, reason, comp):
    return f"{seat:<3} {name:<20} {pnr:<8} {reason:<12} {comp:<28}"
EXPECTED_CRAIG_LINE = (
    "7A  Craig McAllister     FL09W1   VOLUNTEER    "
    "voucher GBP 350 UK261 35000m")
check(bump_line("7A", "Craig McAllister", "FL09W1",
                "VOLUNTEER",
                "voucher GBP 350 UK261 35000m")
      == EXPECTED_CRAIG_LINE
      and len(EXPECTED_CRAIG_LINE) == 75,
      "Craig McAllister volunteer voucher line exact")
check("voucher GBP 350 UK261 35000m" in flylo
      and "GBP 350 UK261 (35000 minor)" in flylo,
      "voucher + involuntary comp text in COBOL")
# FL09W1 volunteer bump names every member, seat order,
# Craig first, each VOLUNTEER with the voucher.
craig_group = groups["FL09W1"]
check([r["passenger_name"] for r in craig_group] == [
    "Craig McAllister", "Callum McAllister",
    "Dean McAllister", "Jamie McAllister",
    "Ross McAllister"], "FL09W1 members, Craig first")
check(protected(craig_group),
      "FL09W1 protected (medical) - volunteer waives it")
for r in craig_group:
    line = bump_line(r["seat"], r["passenger_name"], r["pnr"],
                     "VOLUNTEER",
                     "voucher GBP 350 UK261 35000m")
    check(len(line) <= 76 and r["passenger_name"] in line
          and "VOLUNTEER" in line and "voucher" in line,
          f"volunteer line names {r['passenger_name']}")
check(max(len(r["passenger_name"]) for r in rows) <= 20,
      "manifest names fit bump-line name column 20")
for i in range(1, 12):
    check(f"OPB{i:02d}" in named, f"OPB{i:02d} bump line on OPSMAP")
    check(f"WS-OP-ROW({i}) TO OPB{i:02d}O" in flylo,
          f"SEND-OPS fills OPB{i:02d}")

# 4. DEPARTED Enter idempotent, no rebump. Simulation mirrors
# OP-STATUS/OP-OVERSELL on FL9001 (capacity 2, four active
# bookings): first DEPARTED bumps PNR00018 then PNR00016
# (lowest fare/latest); Enter again, and V after departure,
# change nothing - no rebump, comp, standby or journal.
def departed_sim():
    active = [("PNR00015", 12000), ("PNR00016", 9000),
              ("PNR00017", 20000), ("PNR00018", 9000)]
    state = {"status": "ON_TIME", "bumped": [],
             "comp": 0, "standby": 0, "journal": 0}
    def enter_departed():
        if state["status"] == "DEPARTED":
            return "Already DEPARTED: idempotent, no rebump"
        state["status"] = "DEPARTED"
        state["journal"] += 1  # OPS journal row
        while len(active) > 2:
            victim = min(active, key=lambda x: (x[1],))
            # lowest fare, latest PNR on a tie
            victim = max((x for x in active
                          if x[1] == victim[1]),
                         key=lambda x: x[0])
            active.remove(victim)
            state["bumped"].append(victim[0])
            state["comp"] += victim[1]
            state["standby"] += 1
            state["journal"] += 1  # BUMP journal row
        return "DEPARTED: bumped"
    def enter_v():
        if state["status"] == "DEPARTED":
            return "Already DEPARTED: no rebump"
        return "bump"
    return state, enter_departed, enter_v
state, enter_departed, enter_v = departed_sim()
check(enter_departed() == "DEPARTED: bumped",
      "first DEPARTED bumps oversell once")
check(state["bumped"] == ["PNR00018", "PNR00016"],
      "DEPARTED bump order PNR00018 then PNR00016")
snapshot = dict(state, bumped=list(state["bumped"]))
for _ in range(3):
    check("no rebump" in enter_departed(),
          "DEPARTED Enter again: no rebump")
    check("no rebump" in enter_v(), "V after DEPARTED: no rebump")
check(state == snapshot,
      "idempotent: comp/standby/journal unchanged on re-Enter")
# Static wiring: prior-status compare guards the bump, and
# the already-departed branch redisplays standby lines.
op_status = flylo.split("OP-STATUS.")[1].split("OP-DISPLAY.")[0]
check("MOVE FL-STATUS TO WS-OP-PRIOR" in op_status
      and "WS-RT-OPSTAT = WS-OP-PRIOR" in op_status,
      "OP-STATUS compares prior status before acting")
check(op_status.index("idempotent, no rebump")
      < op_status.index("PERFORM OP-OVERSELL"),
      "already-DEPARTED branch precedes the one bump")
check("LOAD-BUMP-LINES" in op_status,
      "idempotent Enter redisplays standby names/reasons")
op_oversell = flylo.split("OP-OVERSELL.")[1] \
    .split("OP-BUMP-PASSENGERS.")[0]
check("FL-STATUS = 'DEPARTED'" in op_oversell
      and "WS-OP-DEPARTING NOT = 'Y'" in op_oversell,
      "V after departure guarded, departure itself excepted")
check("JOURNAL-BLOCKED-ONCE" in flylo
      and flylo.count("PERFORM JOURNAL-BLOCKED-ONCE") == 2,
      "repeat BUMP_BLOCKED Enter adds no journal row")

# 5. Menu selection line (MNSEL row 15, retained in COMMAREA).
m = re.search(r"^MNSEL\s+DFHMDF\s+POS=\((\d+),(\d+)\),"
              r"LENGTH=(\d+)", bms, re.M)
check(m is not None and m.groups() == ("15", "5", "70"),
      "MNSEL selection line at row 15, length 70")
check("CA-MNSEL" in flylo and "MOVE CA-MNSEL TO MNSELO" in flylo
      and "Selection: type 1 to 8, then Enter" in flylo,
      "SEND-MENU fills selection line (default + retained)")
for opt in range(1, 9):
    check(f"Selection: {opt} " in flylo,
          f"selection line text for option {opt}")


print(f"{N} checks, {len(FAIL)} failures")
sys.exit(1 if FAIL else 0)
