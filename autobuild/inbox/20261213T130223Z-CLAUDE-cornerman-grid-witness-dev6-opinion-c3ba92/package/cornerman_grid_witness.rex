/* cornerman_grid_witness.rex -- host bootstrap for oorexx_cornerman_grid_witness v0.1-dev1.
 *  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), Cornerman chat, 10 Dec 2026.  Expectations GW01-GW11
 *  (EXPECTATIONS.txt, sealed in REQ-00009565).  Pattern after ChatGPT's memory_fabric_grid_witness dev2.
 *
 *  Trusted test code in the host interpreter, not a service, an emulator change or a memory provider.  It
 *  builds a synthetic UK sheet (GW01), puts the rows and the handle map in one native MemoryBlockBag of
 *  Memory Fabric's core, unchanged (GW02), and answers the job's reads, attaching to the bag as the calling
 *  MI each time (GW03).  It refuses a non-UK reader (GW05) and audits who read what (GW08).
 *
 *    rexx cornerman_grid_witness.rex SMOKE bagFile
 *    rexx cornerman_grid_witness.rex GRID  bagFile gridProgram scenario
 *    rexx cornerman_grid_witness.rex SHEET file      (dev2: the same sheet as a job data file, for process mode)
 */
parse arg mode bagPath gridProgram scenario
numeric digits 30
signal on syntax name failed
if mode == "SHEET" then do                 /* GW14: header line (the driver skips it), then one row per line */
  out = .stream~new(bagPath); out~open("write replace")
  out~lineout("name" || "1f"x || "email" || "1f"x || "dob" || "1f"x || "postcode" || "1f"x || "notes" || "1f"x || "spend")
  do row over .CmGridWitness~sheet; out~lineout(row~makeString("L", "1f"x)); end
  out~close
  exit 0
end
provider = gridInstallCrypto()
w = .CmGridWitness~new(bagPath)
.local["CM_GRID_WITNESS"] = w
w~note("crypto provider" provider)
rc = 0
select
  when mode == "SMOKE" then rc = smoke(w)
  when mode == "GRID" then do
    call (gridProgram) scenario          /* CALL, not a child interpreter: the published emulator runs MIs as threads */
    rc = result
    w~note("grid scenario exit" rc)
  end
  otherwise rc = 2
end
if rc = 0 then rc = w~audit(mode)
ignore = w~close
.local~remove("CM_GRID_WITNESS")
exit rc

failed:
  c = condition("O")
  say "FAIL witness" c["CODE"] c["MESSAGE"]
  if symbol("w") == "VAR" then ignore = w~close
  .local~remove("CM_GRID_WITNESS")
  exit 1

/* GW06: two UK contexts over the two halves equal one reference run; a US reader is refused before any
   attachment.  The job class is compiled from its source, as the emulator does. */
smoke: procedure
  use strict arg w
  s = .stream~new("FrontedGridJob.cls"); s~open("read"); src = s~charin(1, s~chars); s~close
  cls = .Package~new("FrontedGridJob", src~makeArray("0a"x))~findClass("FrontedGridJob")
  all = ""; half1 = ""; half2 = ""
  do i = 1 to 32
    all = all || i || "0a"x
    if i <= 16 then half1 = half1 || i || "0a"x; else half2 = half2 || i || "0a"x
  end
  ref = cls~new(all, 1)
  rt = ref~zero
  do k = 1 to ref~steps; rt = ref~add(rt, ref~compute(k)); end
  w~note("SMOKE reference" ref~report(rt))
  st = ref~zero
  n = 0
  do data over .array~of(half1, half2)
    n += 1
    job = cls~new(data, 1)
    c = .directory~new; c["mi"] = "SMOKE-"n; c["mu"] = "MU-TEST"; c["incarnation"] = 1
    c["location"] = "uk-london"; c["zone"] = "UK"; c["service"] = "MI.SMOKE-"n
    if n = 2 then c["zone"] = "uk"         /* the dev1 witness lesson: zone case must not matter */
    job~context = c
    do k = 1 to job~steps; st = job~add(st, job~compute(k)); end
  end
  w~note("SMOKE two readers" ref~report(st))
  if st \== rt then do; w~note("FAIL SMOKE totals differ"); return 1; end
  us = .directory~new; us["mi"] = "SMOKE-US"; us["mu"] = "MU-US"; us["incarnation"] = 1
  us["location"] = "us-newyork"; us["zone"] = "US"; us["service"] = "MI.SMOKE-US"
  signal on syntax name usDenied
  ignore = w~readRows(us, 1)
  signal off syntax
  w~note("FAIL SMOKE a US reader was not refused")
  return 1
usDenied:
  c = condition("O")
  if c["CODE"] \== "88.900" | c["ADDITIONAL"][1] \== "FAIL_NON_UK_READER" then raise propagate
  w~note("PASS SMOKE US reader refused before any attachment")
  if w~attachmentsOf("SMOKE-US") \= 0 then return 1
  return 0

::requires "GridEmulator.cls"
::requires "MemoryFabricMemoryBlock.cls"
::requires "CornermanFronted.cls"
::requires "FactGuardLog.cls"

::class CmGridWitness public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-10"
::constant PAGE 4096
::constant ROWPAGES 32
::constant ROWSPERPAGE 16
::constant BUCKETS 256
::attribute mappingId get
::attribute jobDate get

::method init
  expose bag rowsH mapH macKeyHex mappingId jobDate reads readers attaches denied log logSvc expectedHandles
  use strict arg path
  numeric digits 30
  logSvc = .LogService~new("cornerman-grid-witness")
  target = .FactGuardProgressTarget~new("progress", "", .true)
  logSvc~addTarget(target)
  logSvc~addRule(.LogRule~new("cgw-1", "cornerman-grid-witness", "CMGRIDWITNESS", "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("progress"), .nil))
  log = logSvc~loggerFor(self, "NOTE")
  reads = .directory~new; readers = .directory~new; attaches = .directory~new; denied = 0
  jobDate = .DateTime~new(2026, 12, 10)
  macKeyHex = .ShKeyVault~randomHex(64)      /* GW02: a scratch key, made per run; never logged */
  mappingId = "M" || .ShKeyVault~randomHex(8)
  rowsBytes = self~PAGE * self~ROWPAGES
  mapBytes = self~PAGE * self~BUCKETS
  bag = .MemoryBlockBag~new("CM-GRID-WITNESS", "MU-TEST", path, 8388608, 2097152, 1, .true)
  rowsH = bag~allocate(rowsBytes)
  mapH = bag~allocate(mapBytes)
  if rowsH == .nil | mapH == .nil then raise syntax 88.900 array("BAG_ALLOCATION_FAILED")
  owner = bag~attachMI("OWNER", 1)
  sheet = .CmGridWitness~sheet
  buckets = .array~new(self~BUCKETS)
  do b = 1 to self~BUCKETS; buckets[b] = ""; end
  expectedHandles = 0
  do p = 1 to self~ROWPAGES
    page = ""
    do r = (p - 1) * self~ROWSPERPAGE + 1 to p * self~ROWSPERPAGE
      row = sheet[r]
      page = page || row~makeString("L", "1f"x) || "0a"x
      tuple = row[1] || "1f"x || row[2] || "1f"x
      kh = .HMACSHA512~digest(macKeyHex, mappingId || "|" || tuple)~lower
      b = x2d(kh~left(2)) + 1
      if buckets[b]~pos(kh) = 0 then do
        buckets[b] = buckets[b] || kh .ShFronted~handle || "0a"x
        expectedHandles += 1
      end
    end
    if page~length > self~PAGE then raise syntax 88.900 array("ROW_PAGE_OVERFLOW" p)
    if bag~writeBytesFor(owner, rowsH, page~left(self~PAGE), (p - 1) * self~PAGE) \== self~PAGE then raise syntax 88.900 array("OWNER_WRITE_FAILED")
  end
  do b = 1 to self~BUCKETS
    if buckets[b]~length > self~PAGE then raise syntax 88.900 array("MAP_PAGE_OVERFLOW" b)
    if bag~writeBytesFor(owner, mapH, buckets[b]~left(self~PAGE), (b - 1) * self~PAGE) \== self~PAGE then raise syntax 88.900 array("OWNER_WRITE_FAILED")
  end
  if \bag~detachMI(owner) then raise syntax 88.900 array("OWNER_DETACH_FAILED")
  self~note("MF owner wrote" self~ROWPAGES "row pages and" self~BUCKETS "map pages; handles" expectedHandles "; allocated" bag~allocatedBytes)

::method note
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

/* GW01: a synthetic UK sheet, the same every run; no real person.  Every 5th row's notes carry the row's own
   email, every 7th its name: those must be withheld.  Every 11th row has a postcode that cannot be coarsened. */
::method sheet class
  numeric digits 30
  firsts = .array~of("Ailsa", "Brodie", "Callum", "Darcy", "Eilidh", "Fraser", "Gregor", "Hamish", "Isla", "Jamie", "Kirsty", "Lachlan", "Morven", "Niall", "Orla", "Rory")
  lasts = .array~of("Abernethy", "Baird", "Cowie", "Dunbar", "Erskine", "Forbes", "Gillies", "Hendry", "Imrie", "Jardine", "Kinnear", "Lennox", "Moffat", "Nairn", "Ogilvie", "Pringle")
  outward = .array~of("PA1", "PA2", "G1", "G12", "EH1", "EH3", "AB10", "DD1", "KY16", "IV2", "M1", "LS6", "CF10", "BT9", "NE1", "B15")
  inward = .array~of("1JS", "2AB", "3NG", "4QX", "5HD", "6PL", "7RT", "8WZ")
  rows = .array~new
  seed = 20261210
  do r = 1 to 512
    seed = (seed * 1103515245 + 12345) // 2147483648
    a = seed // 16 + 1; b = (seed % 16) // 16 + 1
    name = firsts[a] lasts[b] || r
    email = firsts[a]~lower || "." || lasts[b]~lower || r || "@example.co.uk"
    y = 1940 + seed // 66; m = (seed % 7) // 12 + 1; d = (seed % 13) // 28 + 1
    dob = y || "-" || m~right(2, "0") || "-" || d~right(2, "0")
    pc = outward[(seed % 3) // 16 + 1] inward[(seed % 5) // 8 + 1]
    if r // 11 = 0 then pc = "unknown"
    notes = "prefers phone calls in the afternoon"
    if r // 5 = 0 then notes = "send the statement to" email
    if r // 7 = 0 then notes = "spoke to" name "about the renewal"
    spend = (seed // 900) + 100
    rows~append(.array~of(name, email, dob, pc, notes, spend))
  end
  return rows

::method uk private
  /* GW05: the witness's own check; not the canonical zone book */
  expose denied
  use strict arg c
  z = c["zone"]
  if z == .nil then z = ""
  if z~upper \== "UK" then do
    denied += 1
    raise syntax 88.900 array("FAIL_NON_UK_READER")
  end

::method referenceContext
  c = .directory~new; c["mi"] = "REFERENCE"; c["mu"] = "HOST"; c["incarnation"] = 1
  c["location"] = "uk-london"; c["zone"] = "UK"; c["service"] = "HOST"
  return c

::method macKey
  expose macKeyHex
  use strict arg c
  self~uk(c)
  return macKeyHex

::method readRows
  expose bag rowsH
  use strict arg c, p
  self~uk(c)
  if \datatype(p, "W") | p < 1 | p > self~ROWPAGES then raise syntax 88.900 array("BAD_ROW_PAGE")
  return self~readFor(c, rowsH, p, "rows")~strip("T")

::method readMap
  expose bag mapH
  use strict arg c, b
  self~uk(c)
  if \datatype(b, "W") | b < 1 | b > self~BUCKETS then raise syntax 88.900 array("BAD_MAP_PAGE")
  return self~readFor(c, mapH, b, "map")~strip("T")

::method readFor private
  /* attach as the calling MI, read one page, detach; count it */
  expose bag reads readers attaches
  use strict arg c, h, p, what
  mi = c["mi"]
  a = bag~attachMI(mi, c["incarnation"])
  if a == .nil then raise syntax 88.900 array("ATTACH_FAILED")
  if \attaches~hasIndex(mi) then attaches[mi] = 0
  attaches[mi] += 1
  bytes = bag~readBytesFor(a, h, self~PAGE, (p - 1) * self~PAGE)
  if \bag~detachMI(a) then raise syntax 88.900 array("DETACH_FAILED")
  if bytes == .nil then raise syntax 88.900 array("NATIVE_READ_FAILED")
  k = what || "." || mi
  if \reads~hasIndex(k) then reads[k] = .directory~new
  reads[k][p] = .true
  readers[mi] = .true
  return bytes

::method attachmentsOf
  expose attaches
  use strict arg mi
  if attaches~hasIndex(mi) then return attaches[mi]
  return 0

/* GW08 */
::method audit
  expose bag rowsH mapH reads readers denied
  use strict arg mode
  numeric digits 30
  ok = 1
  gridMis = .array~new
  do mi over readers~allIndexes~sort
    if mi == "REFERENCE" | mi~left(6) == "SMOKE-" then iterate
    gridMis~append(mi)
  end
  pagesSeen = .directory~new
  rowReaders = 0; mapReaders = 0
  do mi over gridMis
    nr = 0; nm = 0
    if reads~hasIndex("rows." || mi) then nr = reads["rows." || mi]~items
    if reads~hasIndex("map." || mi) then nm = reads["map." || mi]~items
    if nr > 0 then do
      rowReaders += 1
      do p over reads["rows." || mi]~allIndexes; pagesSeen[p] = .true; end
    end
    if nm > 0 then mapReaders += 1
    self~note("MF reads" mi "row pages" nr "map pages" nm)
  end
  self~note("MF audit mode" mode "distinct row pages" pagesSeen~items "row readers" rowReaders "map readers" mapReaders "non-UK refusals" denied)
  if mode == "GRID" then do
    if pagesSeen~items \= self~ROWPAGES then do; self~note("FAIL GW08 not every row page was read by a grid MI"); ok = 0; end
    if rowReaders < 2 then do; self~note("FAIL GW08 fewer than two grid MIs read rows"); ok = 0; end
    if mapReaders < 2 then do; self~note("FAIL GW08 fewer than two grid MIs read the map"); ok = 0; end
    lon = 0
    if reads~hasIndex("rows.MI-LON") then lon = reads["rows.MI-LON"]~items
    if lon < 9 | lon >= self~ROWPAGES then do; self~note("FAIL GW08 MI-LON read" lon "row pages, want 9 to 31"); ok = 0; end
    do mi over gridMis
      if mi~left(6) == "MI-NYC" then do; self~note("FAIL GW08 a US MI read data"); ok = 0; end
    end
    if denied \= 0 then do; self~note("FAIL GW08 the witness refused" denied "non-UK reads during the grid run"); ok = 0; end
  end
  if \bag~release(rowsH) | \bag~release(mapH) then do; self~note("FAIL release"); return 1; end
  self~note("MF release allocated" bag~allocatedBytes)
  if bag~allocatedBytes \= 0 then ok = 0
  if ok then do; self~note("PASS witness audit" mode); return 0; end
  return 1

::method close
  expose bag
  return bag~close
