/* CaptchaDocuments.cls -- the captcha's own little data manager.
 *
 * Architecture: Tom Dyer (14 Dec 2026: "permit the captcha system to collect
 * the file locally, with its own little data manager so after it's done a
 * file completely, it can get the next one from a queue and get rid of the
 * original pdf"). Coding: Claude (Opus 5.5).
 *
 * STATE/documents/queue.txt   one source per line ('#' comments):
 *                             an https URL on an allowed host, or the name of
 *                             a file the operator put in STATE/documents/incoming
 * STATE/documents/ledger.txt  DONE / SKIPPED / FAILED per source, never retried
 *
 * One document is worked at a time:
 *   fetch (curl; https only; allowed hosts; size cap; must start %PDF-)
 *   -> convert IN THE JAIL (poppler: pdftoppm pages, pdftotext word boxes)
 *   -> cut one crop per text line, text known from the text layer
 *   -> crops are issued as stroke tasks until each has enough stroke sets
 *   -> then the PDF, page images and text layer are deleted, the crops are
 *      forgotten (their samples stay) and the next source is taken.
 * Skipped on intake: court-record attachments (exhibits often reproduce
 * third-party works), indented block quotes, lines under 4 characters.
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaStrokes.cls"

::class CaptchaDocumentManager public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"
::constant DPI 150
::constant MAX_BYTES 20000000
::constant MAX_PAGES 60
::attribute current get
::attribute allowedHosts

::method init
  expose root material sandbox entropy log current allowedHosts
  use strict arg root, material, sandbox, entropy, log, allowedHosts = "archive.org"
  current = .nil
  call SysMkDir root
  call SysMkDir root || "/incoming"
  call SysMkDir root || "/work"

/* One step of the manager: finish the current document if all its crops
 * are complete, otherwise start the next one if none is active. */
::method tick
  expose root material current log
  if current \== .nil then do
    if \material~allComplete(current["crops"]) then return "working"
    self~finish
  end
  do forever
    entry = self~nextEntry
    if entry == "" then return "idle"
    outcome = self~start(entry)
    if outcome = "started" | outcome = "nojail" then return outcome
  end

::method nextEntry
  expose root
  done = .set~new
  ledger = root || "/ledger.txt"
  if SysFileExists(ledger) then do
    s = .stream~new(ledger)
    s~open("read")
    do while s~lines > 0
      parse value s~linein with . source "|" .
      done~put(source~strip)
    end
    s~close
  end
  queue = root || "/queue.txt"
  if \SysFileExists(queue) then return ""
  s = .stream~new(queue)
  s~open("read")
  next = ""
  do while s~lines > 0
    line = s~linein~strip
    if line = "" then iterate
    if line~left(1) = "#" then iterate
    if \done~hasIndex(line) then do
      next = line
      leave
    end
  end
  s~close
  return next

::method record
  expose root log
  use strict arg verdict, source, reason = ""
  s = .stream~new(root || "/ledger.txt")
  s~open("write append")
  s~lineout(verdict source "|" .DateTime~new~toTimeZone(0)~isoDate || "Z" reason)
  s~close
  if verdict = "DONE" then log~info(self, "tick", "document done:" source reason)
  else log~warn(self, "tick", "document" verdict~lower || ":" source reason)
  return .true

/* Court records: only main documents (".N.0.pdf"), never attachments. */
::method refusal
  use strict arg source
  name = source~substr(source~lastPos("/") + 1)
  if name~pos("gov.uscourts.") > 0 then do
    parts = name~makeArray(".")
    if parts~items >= 3 then if parts[parts~items - 1] \= "0" then return "court-record attachment (exhibits often reproduce third-party works)"
  end
  if source~left(8) = "https://" then do
    if \self~hostAllowed(self~hostOf(source)) then return "host not allowed"
  end
  else if source~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") > 0 then return "local entries are plain file names in documents/incoming"
  return ""

::method hostOf
  use strict arg url
  parse var url "://" host "/" .
  parse var host host ":" .
  return host~lower

::method hostAllowed
  expose allowedHosts
  use strict arg host
  do allowed over allowedHosts~makeArray(",")
    allowed = allowed~strip~lower
    if allowed = "" then iterate
    if host == allowed then return .true
    if host~right(allowed~length + 1) == "." || allowed then return .true
  end
  return .false

::method start
  expose root material sandbox entropy log current
  use strict arg source
  refusal = self~refusal(source)
  if refusal \= "" then do
    self~record("SKIPPED", source, refusal)
    return "skipped"
  end
  if \sandbox~available then return "nojail"
  docId = entropy~hex(6)
  work = root || "/work/" || docId
  call SysMkDir work
  pdf = work || "/doc.pdf"
  if source~left(8) = "https://" then do
    problem = self~fetch(source, pdf)
    if problem \= "" then do
      self~record("FAILED", source, problem)
      call SysFileDelete pdf
      call SysRmDir work
      return "failed"
    end
  end
  else do
    incoming = root || "/incoming/" || source
    if \SysFileExists(incoming) then do
      self~record("FAILED", source, "not found in documents/incoming")
      call SysRmDir work
      return "failed"
    end
    call SysFileCopy incoming, pdf
    call SysFileDelete incoming
  end
  probe = .stream~new(pdf)
  head = probe~charin(1, 5)
  probe~close
  if head \== "%PDF-" then do
    self~record("FAILED", source, "not a PDF")
    self~clean(work)
    return "failed"
  end
  log~info(self, "tick", "document" docId "fetched:" source "-- converting in the jail")
  rcPages = sandbox~runTool(work, "pdftoppm -r" self~DPI "-gray -l" self~MAX_PAGES "doc.pdf page")
  rcText = sandbox~runTool(work, "pdftotext -bbox-layout -l" self~MAX_PAGES "doc.pdf text.html")
  if rcText \= 0 | \SysFileExists(work || "/text.html") then do
    self~record("FAILED", source, "conversion failed (pdftotext rc" rcText || ")")
    self~clean(work)
    return "failed"
  end
  crops = self~cut(work, source, docId)
  if crops~items = 0 then do
    self~record("SKIPPED", source, "no usable text lines (scanned without a text layer, or all filtered)")
    self~clean(work)
    return "skipped"
  end
  current = .directory~new
  current["id"] = docId
  current["source"] = source
  current["work"] = work
  current["crops"] = crops
  log~info(self, "tick", "document" docId "ready:" crops~items "line crops")
  return "started"

::method fetch
  use strict arg url, file
  out = .array~new
  command = "curl -sS --proto =https --proto-redir =https -L --max-redirs 3 --max-filesize" self~MAX_BYTES "--max-time 120 -o '" || file || "' -w '%{url_effective}' '" || url || "'"
  address system command with output using (out)
  if rc \= 0 then return "download failed (curl rc" rc || ")"
  effective = out~makeString("L", "")
  if \self~hostAllowed(self~hostOf(effective)) then return "redirected to a host that is not allowed:" self~hostOf(effective)
  return ""

/* Parse the text layer and cut one crop per usable line, page by page. */
::method cut
  expose material
  use strict arg work, source, docId
  call SysFileTree work || "/page-*.pgm", "pages.", "FO"
  pageFiles = .array~new
  do i = 1 to pages.0
    pageFiles~append(pages.i)
  end
  pageFiles = pageFiles~sortWith(.CaptchaPageOrder~new)
  html = self~readAll(work || "/text.html")
  layout = .CaptchaTextLayer~parse(html)
  scale = self~DPI / 72
  crops = .array~new
  do p = 1 to min(layout~items, pageFiles~items)
    page = layout[p]
    raster = .CaptchaRaster~fromPgm(self~readAll(pageFiles[p]))
    lines = .CaptchaTextLayer~usableLines(page)
    boxes = .array~new
    texts = .array~new
    do line over lines
      x0 = max(0, trunc(line["xMin"] * scale) - 4)
      y0 = max(0, trunc(line["yMin"] * scale) - 4)
      x1 = min(raster~width - 1, trunc(line["xMax"] * scale) + 5)
      y1 = min(raster~height - 1, trunc(line["yMax"] * scale) + 5)
      w = x1 - x0 + 1
      h = y1 - y0 + 1
      if w > 1200 | h > 400 | w < 8 | h < 8 then iterate
      boxes~append(x0 || "," || y0 || "," || w || "," || h)
      texts~append(line["text"])
    end
    if boxes~items = 0 then iterate
    note = source "page" p
    r = material~post("documents", "yes", raster, boxes~makeString("L", ";"), note, texts)
    if r["ok"]~text = "true" then do id over r["crops"]
      crops~append(id)
    end
  end
  return crops

::method finish
  expose material current
  self~record("DONE", current["source"], current["crops"]~items "crops complete; original deleted")
  material~forget(current["crops"])
  self~clean(current["work"])
  current = .nil
  return .true

/* Delete the original PDF, page images and text layer. */
::method clean
  use strict arg work
  call SysFileTree work || "/*", "files.", "FO"
  do i = 1 to files.0
    call SysFileDelete files.i
  end
  call SysRmDir work
  return .true

::method readAll
  use strict arg file
  s = .stream~new(file)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  return text

::method status
  expose current
  out = .directory~new
  if current == .nil then out["current"] = ""
  else do
    out["current"] = current["source"]
    out["crops"] = current["crops"]~items
  end
  return out


/* Sort page-1.pgm, page-2.pgm ... page-10.pgm by number. */
::class CaptchaPageOrder public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"
::method compare
  use strict arg a, b
  na = self~number(a)
  nb = self~number(b)
  if na < nb then return -1
  if na > nb then return 1
  return 0
::method number
  use strict arg path
  name = path~substr(path~lastPos("-") + 1)
  parse var name n "." .
  if \n~datatype("W") then return 0
  return n


/* pdftotext -bbox-layout output: pages of lines of words, in PDF points. */
::class CaptchaTextLayer public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"

::method parse class
  use strict arg html
  pages = .array~new
  page = .nil
  line = .nil
  pos = 1
  do forever
    lt = html~pos("<", pos)
    if lt = 0 then leave
    gt = html~pos(">", lt)
    if gt = 0 then leave
    tag = html~substr(lt + 1, gt - lt - 1)
    name = tag~word(1)~lower
    select
      when name = "page" then do
        page = .array~new
        pages~append(page)
      end
      when name = "line" then do
        line = .directory~new
        do key over .array~of("xMin", "yMin", "xMax", "yMax")
          line[key] = self~attr(tag, key)
        end
        line["words"] = .array~new
        if page \== .nil then page~append(line)
      end
      when name = "word" then do
        close = html~pos("</word>", gt)
        if close > 0 then if line \== .nil then line["words"]~append(self~unescape(html~substr(gt + 1, close - gt - 1)))
      end
      otherwise nop
    end
    pos = gt + 1
  end
  do page over pages
    do line over page
      line["text"] = line["words"]~makeString("L", " ")
    end
  end
  return pages

::method attr class
  use strict arg tag, key
  parse var tag (key) '="' value '"'
  if \value~datatype("N") then return 0
  return value

::method unescape class
  use strict arg text
  return text~changeStr("&lt;", "<")~changeStr("&gt;", ">")~changeStr("&quot;", '"')~changeStr("&apos;", "'")~changeStr("&#39;", "'")~changeStr("&amp;", "&")

/* Drop short lines and indented block quotes (runs of 2+ lines indented
 * more than 30 pt past the page's body margin): quotations are where filings
 * reproduce other people's text. */
::method usableLines class
  use strict arg page
  counts = .directory~new
  do line over page
    key = (line["xMin"] % 6) * 6
    if counts~hasIndex(key) then counts[key] = counts[key] + 1
    else counts[key] = 1
  end
  margin = 0
  best = 0
  do key over counts~allIndexes
    if counts[key] > best then do
      best = counts[key]
      margin = key
    end
  end
  indented = .array~new
  do line over page
    indented~append(line["xMin"] > margin + 30)
  end
  out = .array~new
  do i = 1 to page~items
    line = page[i]
    if line["text"]~space(0)~length < 4 then iterate
    if indented[i] then do
      before = .false
      after = .false
      if i > 1 then before = indented[i - 1]
      if i < page~items then after = indented[i + 1]
      if before | after then iterate
    end
    out~append(line)
  end
  return out
