/* FrontedGridJob.cls -- Cornerman's Sovereign Fronted step as a grid job.
 *  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), Cornerman chat, 10 Dec 2026.
 *  oorexx_cornerman_grid_witness v0.1-dev1; expectations GW01-GW11, sealed in REQ-00009565.
 *
 *  The job is handed page ordinals only (GW03).  Its working data is in Memory Fabric: it reads one row page
 *  a step, and the map pages it needs, through the host witness, which attaches to the native bag as the
 *  calling MI.  For each row it builds Cornerman's model-facing row with Cornerman's own rules: the handle
 *  for the IDENTIFIER tuple (HMAC-SHA-512 keyhash, as ShFronted~handleFor), QUASI columns coarsened by
 *  ShFronted~coarsen, KEEP columns withheld by ShFronted~mustWithhold.  A step returns counts and a digest,
 *  never row data (GW10).  Job interface of the grid emulator: init(data, rows), steps, zero, add,
 *  compute(k), report(total), and context= for where it runs.
 */
::requires "crypto.cls"
::requires "CornermanFronted.cls"

::class FrontedGridJob public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-10"
::constant WITHHELD "[withheld]"

::method init
  expose pages rows ctx
  use strict arg data, rows
  ctx = .nil
  pages = .array~new
  do line over data~makeArray("0a"x)
    line = line~strip
    if line == "" then iterate
    if \datatype(line, "W") then raise syntax 88.900 array("INVALID_PAGE_ORDINAL")
    if line < 1 | line > 32 then raise syntax 88.900 array("INVALID_PAGE_ORDINAL")
    pages~append(line + 0)
  end

::method "context="
  expose ctx
  use strict arg ctx

::method steps
  expose pages rows
  return (pages~items + rows - 1) % rows

::method zero
  /* rows mapped missing withheld digest */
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
  expose pages rows ctx
  use strict arg k
  numeric digits 40
  w = .local["CM_GRID_WITNESS"]
  if w == .nil then raise syntax 88.900 array("NO_WITNESS")
  c = ctx
  if c == .nil then c = w~referenceContext      /* the emulator's unsplit reference run, in the host */
  key = w~macKey(c)
  mapping = w~mappingId
  jobDate = w~jobDate
  total = self~zero
  do i = (k - 1) * rows + 1 to min(k * rows, pages~items)
    text = w~readRows(c, pages[i])
    do line over text~makeArray("0a"x)
      line = line~strip("T")
      if line == "" then iterate
      f = line~makeArray("1f"x)            /* name email dob postcode notes spend */
      tuple = f[1]~strip || "1f"x || f[2]~strip || "1f"x
      kh = .HMACSHA512~digest(key, mapping || "|" || tuple)~lower
      self~mustBeForeign("HMAC")
      h = self~lookup(w, c, kh)
      mapped = 1; missing = 0
      if h == "" then do; mapped = 0; missing = 1; h = "?"; end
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
      out = h || "1f"x || dob || "1f"x || pc || "1f"x || notes || "1f"x || spend
      s = .SHA256~new
      s~update(out)
      d = s~digest                         /* 64 hex digits */
      self~mustBeForeign("SHA256")
      total = self~add(total, "1" mapped missing withheld x2d(d~left(12)))
    end
  end
  return total

::method lookup private
  /* the handle for a keyhash, from the map bucket page in Memory Fabric; "" when absent */
  use strict arg w, c, kh
  page = w~readMap(c, x2d(kh~left(2)) + 1)
  do line over page~makeArray("0a"x)
    parse var line hk hv .
    if hk == kh then return hv
  end
  return ""

::method mustBeForeign private
  /* GW04: the crypto that answered must be the Foreign Runtime provider */
  use strict arg what
  /* the evidence must be for this very operation, so a stale answer from an earlier call cannot pass */
  ev = .RuntimeImplementationSwitch~broker~lastEvidence
  p = ""; op = ""
  if ev \== .nil then do; p = ev~providerId; op = ev~operationId; end
  want = "crypto.hmac.sha512.digest/1"
  if what == "SHA256" then want = "crypto.sha256.digest/1"
  if op \== want then raise syntax 88.900 array("CRYPTO_NOT_FOREIGN" what "evidence for" op)
  if p \== "foreign.openssl.crypto" then raise syntax 88.900 array("CRYPTO_NOT_FOREIGN" what "answered by" p)

::method report
  use strict arg v
  return "rows="v~word(1) "mapped="v~word(2) "missing="v~word(3) "withheld="v~word(4) "digest="v~word(5)
