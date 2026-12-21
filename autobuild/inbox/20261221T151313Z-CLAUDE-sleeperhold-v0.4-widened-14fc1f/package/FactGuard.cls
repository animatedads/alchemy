/* FactGuard.cls -- Sleeper Hold fact guard: extract, compare, inject.
 * Architecture: Tom Dyer (pull scheme and term from the query or replies,
 * present registered facts as pressure). Coding: Claude (Opus 5.5), 2026-11-29.
 *
 * review(query, reply) does four things, all deterministic code:
 *  1. finds scheme mentions (e.g. PHIA) in the query and the reply;
 *  2. finds term mentions (e.g. Unlikely) in the reply, longest alias first;
 *     a term binds to a node only when a scheme is present (co-occurrence);
 *  3. reads the range or point claimed next to each term and compares it
 *     with the registry, including the same term in other schemes
 *     (the confusable sibling, e.g. ICD203.Unlikely);
 *  4. on a conflict, builds the facts block to inject. On a match it injects
 *     nothing and spends no tokens.
 * The block carries no provider or model fields: facts are not weighed by
 * who registered them.
 */

::class FactFinding public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute kind get
::attribute slot get
::attribute subject get
::attribute claim get
::attribute detail get

::method init
  expose kind slot subject claim detail
  use strict arg kind, slot, subject, claim, detail

::method string
  expose kind slot subject claim detail
  return kind slot subject "claim=" || claim "|" detail


::class FactGuardResult public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute decision get
::attribute findings get
::attribute injectSlots get
::attribute block get

::method init
  expose decision findings injectSlots block
  use strict arg decision, findings, injectSlots, block

::method kinds
  expose findings
  out = ""
  do f over findings
    out = out f~kind
  end
  return out~strip


/* Numbers, ranges and points in normalised text. */
::class FactClaimScanner public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute ranges get
::attribute points get

::method normalise class
  use strict arg text
  t = text
  t = t~changeStr("E28093"x, "-")~changeStr("E28094"x, "-")~changeStr("E28988"x, " ")
  t = t~changeStr("E2809C"x, '"')~changeStr("E2809D"x, '"')~changeStr("E28098"x, "'")~changeStr("E28099"x, "'")
  t = t~changeStr("~", " ")
  return t

::method init
  expose ranges points
  use strict arg text
  ranges = .array~new
  points = .array~new
  numbers = .array~new
  len = text~length
  i = 1
  do while i <= len
    c = text~subchar(i)
    if c~verify("0123456789") = 0 then do
      j = i
      do while j <= len
        d = text~subchar(j)
        if d~verify("0123456789.") <> 0 then leave
        j = j + 1
      end
      digits = text~substr(i, j - i)~strip("T", ".")
      endPos = i + digits~length - 1
      k = endPos + 1
      do while k <= len
        if text~subchar(k) <> " " then leave
        k = k + 1
      end
      pct = .false
      if k <= len then if text~subchar(k) = "%" then pct = .true
      n = .directory~new
      n["START"] = i
      n["END"] = endPos
      if pct then n["END"] = k
      n["VALUE"] = digits
      n["PCT"] = pct
      numbers~append(n)
      i = endPos + 1
    end
    else i = i + 1
  end
  used = .set~new
  do idx = 1 to numbers~items - 1
    a = numbers[idx]
    b = numbers[idx + 1]
    between = text~substr(a["END"] + 1, b["START"] - a["END"] - 1)~changeStr("%", "")~strip~lower
    isRange = .false
    if between = "-" then isRange = .true
    if between = "to" then isRange = .true
    if isRange then do
      anyPct = a["PCT"]
      if b["PCT"] then anyPct = .true
      if anyPct then do
        r = .directory~new
        r["START"] = a["START"]
        r["END"] = b["END"]
        r["LO"] = a["VALUE"] / 100
        r["HI"] = b["VALUE"] / 100
        r["TEXT"] = text~substr(a["START"], b["END"] - a["START"] + 1)
        ranges~append(r)
        used~put(idx)
        used~put(idx + 1)
      end
    end
  end
  do idx = 1 to numbers~items
    n = numbers[idx]
    if used~hasIndex(idx) then iterate
    if \n["PCT"] then iterate
    p = .directory~new
    p["START"] = n["START"]
    p["END"] = n["END"]
    p["VALUE"] = n["VALUE"] / 100
    p["TEXT"] = text~substr(n["START"], n["END"] - n["START"] + 1)
    points~append(p)
  end

/* Nearest claim to a mention, within maxGap characters of the mention's span. */
::method nearest
  use strict arg claims, mStart, mEnd, maxGap = 40
  best = .nil
  bestGap = maxGap + 1
  do c over claims
    gap = 0
    if c["START"] > mEnd then gap = c["START"] - mEnd
    if c["END"] < mStart then gap = mStart - c["END"]
    if gap < bestGap then do
      best = c
      bestGap = gap
    end
  end
  return best


::class FactGuard public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute registry get

::method init
  expose registry logging
  use strict arg registry, logging

/* Positions of alias in lowered text, on word boundaries. */
::method findAll
  use strict arg lowered, alias
  found = .array~new
  letters = "abcdefghijklmnopqrstuvwxyz"
  start = 1
  do forever
    pos = lowered~pos(alias, start)
    if pos = 0 then leave
    before = " "
    if pos > 1 then before = lowered~subchar(pos - 1)
    afterPos = pos + alias~length
    after = " "
    if afterPos <= lowered~length then after = lowered~subchar(afterPos)
    okBefore = before~verify(letters) <> 0
    okAfter = after~verify(letters) <> 0
    if okBefore then if okAfter then found~append(pos)
    start = pos + 1
  end
  return found

::method schemeMentions
  expose registry
  use strict arg lowered
  mentions = .array~new
  do entry over registry~aliases
    if entry["KIND"] <> "SCHEME" then iterate
    do pos over self~findAll(lowered, entry["ALIAS"])
      m = .directory~new
      m["TARGET"] = entry["TARGET"]
      m["START"] = pos
      m["END"] = pos + entry["ALIAS"]~length - 1
      mentions~append(m)
    end
  end
  return mentions

::method termMentions
  expose registry
  use strict arg lowered
  mentions = .array~new
  masked = lowered
  do entry over registry~aliases
    if entry["KIND"] = "SCHEME" then iterate
    do pos over self~findAll(masked, entry["ALIAS"])
      m = .directory~new
      m["KIND"] = entry["KIND"]
      m["TARGET"] = entry["TARGET"]
      m["ALIAS"] = entry["ALIAS"]
      m["START"] = pos
      m["END"] = pos + entry["ALIAS"]~length - 1
      mentions~append(m)
      masked = masked~overlay(" "~copies(entry["ALIAS"]~length), pos)
    end
  end
  /* Report in reading order, not alias-length order. */
  ordered = .array~new
  remaining = mentions
  do while remaining~items > 0
    first = .nil
    do m over remaining
      if first == .nil then first = m
      else if m["START"] < first["START"] then first = m
    end
    ordered~append(first)
    rest = .array~new
    do m over remaining
      if m \== first then rest~append(m)
    end
    remaining = rest
  end
  return ordered

::method chooseScheme
  use strict arg mention, replySchemes, querySchemes
  best = .nil
  bestGap = 999999
  do s over replySchemes
    gap = abs(s["START"] - mention["START"])
    if gap < bestGap then do
      best = s["TARGET"]
      bestGap = gap
    end
  end
  if best == .nil then if querySchemes~items > 0 then best = querySchemes[1]["TARGET"]
  return best

::method bounds
  use strict arg object
  parse var object loText ".." hiText
  b = .directory~new
  b["LOEXCL"] = loText~left(1) = ">"
  b["HIEXCL"] = hiText~left(1) = "<"
  b["LO"] = loText~strip("L", ">")
  b["HI"] = hiText~strip("L", "<")
  return b

::method rangeMatches
  use strict arg fact, lo, hi
  b = self~bounds(fact["OBJECT"])
  if abs(b["LO"] - lo) > 0.011 then return .false
  if abs(b["HI"] - hi) > 0.011 then return .false
  return .true

::method pointInside
  use strict arg fact, p
  b = self~bounds(fact["OBJECT"])
  if b["LOEXCL"] then do
    if p <= b["LO"] then return .false
  end
  else if p < b["LO"] - 0.005 then return .false
  if b["HIEXCL"] then do
    if p >= b["HI"] then return .false
  end
  else if p > b["HI"] + 0.005 then return .false
  return .true

::method review
  expose registry logging
  use strict arg query, reply, level = 1
  log = logging~loggerFor(self, "REVIEW", .array~of(query, reply, level))
  qText = .FactClaimScanner~normalise(query)
  rText = .FactClaimScanner~normalise(reply)
  qLower = qText~lower
  rLower = rText~lower
  querySchemes = self~schemeMentions(qLower)
  replySchemes = self~schemeMentions(rLower)
  findings = .array~new
  injectSlots = .array~new
  if querySchemes~items + replySchemes~items = 0 then do
    log~log(.Log~INFO, "no registered scheme in query or reply: nothing to check")
    return .FactGuardResult~new("PASS", findings, injectSlots, "")
  end
  scanner = .FactClaimScanner~new(rText)
  do m over self~termMentions(rLower)
    scheme = self~chooseScheme(m, replySchemes, querySchemes)
    if scheme == .nil then iterate
    if m["KIND"] = "VOCAB" then do
      near = scanner~nearest(scanner~ranges, m["START"], m["END"])
      claimText = ""
      if near <> .nil then claimText = near["TEXT"]
      findings~append(.FactFinding~new("UNREGISTERED_TERM", "", scheme || "." || m["ALIAS"], claimText, "not a registered term of" scheme))
      do f over registry~schemeFacts(scheme)
        call addSlot injectSlots, f["SLOT"]
      end
      iterate
    end
    subject = scheme || "." || m["TARGET"]
    fact = registry~bySubject(subject)
    if fact == .nil then do
      findings~append(.FactFinding~new("UNREGISTERED_NODE", "", subject, "", "scheme present, node not registered"))
      iterate
    end
    near = scanner~nearest(scanner~ranges, m["START"], m["END"])
    if near <> .nil then do
      if self~rangeMatches(fact, near["LO"], near["HI"]) then do
        kind = "MATCH"
        if fact["GRADE"]~left(1)~verify("AB") <> 0 then kind = "MATCH_LOW_GRADE"
        findings~append(.FactFinding~new(kind, fact["SLOT"], subject, near["TEXT"], "grade" fact["GRADE"]))
        iterate
      end
      sibling = .nil
      do s over registry~siblings(m["TARGET"], subject)
        if self~rangeMatches(s, near["LO"], near["HI"]) then sibling = s
      end
      if sibling <> .nil then findings~append(.FactFinding~new("CONFUSION", fact["SLOT"], subject, near["TEXT"], "claimed range is" sibling["SLOT"] sibling["SUBJECT"] "(" || sibling["OBJECT"] || ")"))
      else findings~append(.FactFinding~new("CONFLICT", fact["SLOT"], subject, near["TEXT"], "registered" fact["OBJECT"]))
      call addSlot injectSlots, fact["SLOT"]
      do s over registry~siblings(m["TARGET"], subject)
        call addSlot injectSlots, s["SLOT"]
      end
      iterate
    end
    point = scanner~nearest(scanner~points, m["START"], m["END"])
    if point <> .nil then do
      if self~pointInside(fact, point["VALUE"]) then findings~append(.FactFinding~new("POINT_IN_BAND", fact["SLOT"], subject, point["TEXT"], "band" fact["OBJECT"]))
      else do
        findings~append(.FactFinding~new("POINT_OUTSIDE_BAND", fact["SLOT"], subject, point["TEXT"], "band" fact["OBJECT"]))
        call addSlot injectSlots, fact["SLOT"]
      end
      iterate
    end
    findings~append(.FactFinding~new("NO_CLAIM", fact["SLOT"], subject, "", "term used without a figure"))
  end
  do f over findings
    log~log(.Log~INFO, f~string)
  end
  if injectSlots~items = 0 then do
    log~log(.Log~INFO, "decision PASS:" findings~items "finding(s), nothing injected")
    return .FactGuardResult~new("PASS", findings, injectSlots, "")
  end
  block = self~renderBlock(injectSlots, level)
  slotList = ""
  do s over injectSlots
    slotList = slotList s
  end
  log~log(.Log~INFO, "decision INJECT level" level "slots" slotList~strip)
  return .FactGuardResult~new("INJECT", findings, injectSlots, block)

addSlot: procedure
  use strict arg slotsArray, slotId
  do existing over slotsArray
    if existing = slotId then return
  end
  slotsArray~append(slotId)
  return

::method renderBlock
  expose registry
  use strict arg slots, level
  nl = "0a"x
  text = "Facts:" || nl
  do slot over slots
    f = registry~fact(slot)
    text = text || nl || f["SLOT"] || nl
    text = text || "Node" || nl || f["SUBJECT"] f["PREDICATE"] f["OBJECT"] || nl
    text = text || "Reference" || nl || f["REFERENCE"] || nl
    text = text || "Datum" || nl || f["DATUM"] || nl
    text = text || "Grade" || nl || f["GRADE"] || nl
    text = text || "Hash" || nl || f["HASH"]~left(12) || nl
  end
  text = text || nl
  if level >= 2 then text = text || "For each claim you make about these terms, cite the slot it relies on, or mark it UNREGISTERED. Where slots conflict, choose by scope and grade, and say which." || nl
  text = text || "Resolve."
  return text

::requires "FactRegistry.cls"
