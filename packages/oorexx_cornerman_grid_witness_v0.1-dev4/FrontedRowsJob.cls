/* FrontedRowsJob.cls -- Cornerman's Sovereign Fronted step as a grid job in process mode (GW14).
 *  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), Cornerman chat, 10 Dec 2026.
 *  oorexx_cornerman_grid_witness v0.1-dev2; expectations GW12-GW16, sealed in REQ-00009741.
 *
 *  In process mode each MI is its own OS process, so the host witness of FrontedGridJob cannot answer it, and
 *  Memory Fabric's core cannot yet hand an MU-made block to a second process.  This job therefore carries the
 *  sheet in its data, as the emulator's jobs do; the hub labels it UK-RESIDENT and audits it.  Per row it does
 *  Cornerman's work: ShFronted~coarsen for dob and postcode, ShFronted~mustWithhold for notes and spend, and an
 *  HMAC-SHA-512 keyhash of the identifier tuple (the work of ShFronted~handleFor) with a fixed TEST key written
 *  here (not a production key, not a handle map).  A step returns counts and a digest, never row data.
 *  Every HMAC and SHA-256 must be answered by foreign.openssl.crypto (GW04).
 */
::requires "crypto.cls"
::requires "CornermanFronted.cls"

::class FrontedRowsJob public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-10"
::constant WITHHELD "[withheld]"
::constant TESTKEY "74657374206b6579206f6e6c793a20636f726e65726d616e20677269642077697468657373"   /* hex of a plain test phrase */
::constant MAPPING "M-TEST-GRID"

::method init
  expose lines rows
  use strict arg data, rows
  lines = .array~new
  do line over data~makeArray("0a"x)
    if line~strip == "" then iterate
    lines~append(line)
  end

::method steps
  expose lines rows
  return (lines~items + rows - 1) % rows

::method zero
  return "0 0 0 0 0"

::method add
  use strict arg a, b
  numeric digits 40
  out = ""
  do i = 1 to 5
    out = out (a~word(i) + b~word(i))
  end
  return out~strip

::method compute
  expose lines rows
  use strict arg k
  numeric digits 40
  jobDate = .DateTime~new(2026, 12, 10)
  total = self~zero
  do i = (k - 1) * rows + 1 to min(k * rows, lines~items)
    f = lines[i]~makeArray("1f"x)          /* name email dob postcode notes spend */
    tuple = f[1]~strip || "1f"x || f[2]~strip || "1f"x
    kh = .HMACSHA512~digest(self~TESTKEY, self~MAPPING || "|" || tuple)~lower
    self~mustBeForeign("HMAC")
    idents = .array~of(f[1]~strip, f[2]~strip)
    withheld = 0
    dob = .ShFronted~coarsen("AGEBAND", f[3], jobDate)
    if dob == "" then do; dob = self~WITHHELD; withheld += 1; end
    pc = .ShFronted~coarsen("OUTWARD", f[4], jobDate)
    if pc == "" then do; pc = self~WITHHELD; withheld += 1; end
    notes = f[5]
    if .ShFronted~mustWithhold(notes, idents) then do; notes = self~WITHHELD; withheld += 1; end
    spend = f[6]
    if .ShFronted~mustWithhold(spend, idents) then do; spend = self~WITHHELD; withheld += 1; end
    out = kh~left(16) || "1f"x || dob || "1f"x || pc || "1f"x || notes || "1f"x || spend
    s = .SHA256~new
    s~update(out)
    d = s~digest                             /* 64 hex digits */
    self~mustBeForeign("SHA256")
    /* rows, keyhashes, missing (none: no map in this mode), withheld, digest */
    total = self~add(total, "1 1 0" withheld x2d(d~left(12)))
  end
  return total

::method mustBeForeign private
  use strict arg what
  ev = .RuntimeImplementationSwitch~broker~lastEvidence
  p = ""; op = ""
  if ev \== .nil then do; p = ev~providerId; op = ev~operationId; end
  want = "crypto.hmac.sha512.digest/1"
  if what == "SHA256" then want = "crypto.sha256.digest/1"
  if op \== want then raise syntax 88.900 array("CRYPTO_NOT_FOREIGN" what "evidence for" op)
  if p \== "foreign.openssl.crypto" then raise syntax 88.900 array("CRYPTO_NOT_FOREIGN" what "answered by" p)

::method report
  use strict arg v
  return "rows="v~word(1) "keyhashes="v~word(2) "withheld="v~word(4) "digest="v~word(5)
