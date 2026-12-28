/* RepairEdi.cls -- fix X12 and EDIFACT envelopes an LLM (or a hand edit) broke.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Written: 2026-12-21.
 *  The envelope rules are the standards' own; ChatGPT's envelope validators
 *  (structured_relation_plugin v0.9) judge the repairs in the tests.
 *
 *  EdiRepair~repair(text) -> Directory text, edits, hang_on, valid, standard
 *  (X12 or EDIFACT). The header is taken as right and the trailer is fixed to
 *  it: SE02 to ST02, GE02 to GS06, IEA02 to ISA13, UNT02 to UNH01, UNE02 to
 *  UNG05, UNZ02 to UNB05. Counts are recomputed. Data segments are never
 *  changed, only separators, terminators, ISA field widths and trailers.
 *  EdiRepair~check(text) -> "" or the first envelope error.
 *
 *  Edit codes: FENCE_REMOVED PROSE_REMOVED TERMINATOR_ADDED ISA_WIDTH_FIXED
 *  SEGMENT_ID_UPPERCASED EMPTY_SEGMENT_REMOVED COUNT_FIXED CONTROL_FIXED
 *  TRAILER_INSERTED TRAILER_ADDED+ (+ sets INCOMPLETE)
 */
::requires "RepairJson.cls"

::class EdiRepair public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method isaWidths class
  return "2 10 2 10 2 15 2 15 6 4 1 5 9 1 1"

::method repair class
  use strict arg text
  out = .directory~new
  out["edits"] = .array~new
  edits = out["edits"]
  body = self~extract(text, edits)
  std = self~standard(body)
  out["standard"] = std
  if std == "" then do
    edits~append(.RepairEdit~make("NO_FIX", 1, "neither ISA (X12) nor UNA/UNB (EDIFACT) found"))
    out["text"] = text; out["hang_on"] = "REFUSED"; out["valid"] = 0
    return out
  end
  if self~check(text) == "" then do
    out["text"] = text; out["hang_on"] = ""; out["valid"] = 1; out["edits"] = .array~new
    return out
  end
  out["valid"] = 0
  if std == "X12" then fixed = .X12Fixer~new(body, edits)~run
  else fixed = .EdifactFixer~new(body, edits)~run
  hang = ""
  do e over edits
    if e["code"]~right(1) == "+" then do
      hang = "INCOMPLETE"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
  end
  if fixed == .nil then do
    out["text"] = text; out["hang_on"] = "REFUSED"
    return out
  end
  why = self~check(fixed)
  if why \== "" then do
    edits~append(.RepairEdit~make("NO_FIX", 1, "no repair found:" why))
    out["text"] = text; out["hang_on"] = "REFUSED"
    return out
  end
  out["text"] = fixed; out["hang_on"] = hang
  return out

::method standard class
  use strict arg t
  s = t~strip("L")
  if s~left(3) == "ISA" then return "X12"
  if s~left(3) == "UNA" | s~left(3) == "UNB" then return "EDIFACT"
  return ""

/* the EDI inside a reply: a fenced block, or from ISA / UNA / UNB at a line
   start; text after the last trailer (IEA or UNZ) is prose */
::method extract class
  use strict arg text, edits
  t = text
  f = t~pos("```")
  if f > 0 then do
    nl = t~pos("0a"x, f)
    close = 0
    if nl > 0 then close = t~pos("```", nl)
    if nl > 0 & close > 0 then do
      edits~append(.RepairEdit~make("FENCE_REMOVED", 1, "code fence" t~substr(f + 3, nl - f - 3)~strip))
      t = t~substr(nl + 1, close - nl - 1)~strip("T", "0a"x)
    end
  end
  s = 0
  do k = 1 to t~length
    w = t~substr(k, 3)
    if wordpos(w, "ISA UNA UNB") = 0 then iterate
    if k = 1 then do; s = 1; leave; end
    if pos(t~substr(k - 1, 1), "0a0d"x) > 0 then do; s = k; leave; end
  end
  if s > 1 then do
    edits~append(.RepairEdit~make("PROSE_REMOVED", 1, "text before the EDI:" t~left(s - 1)~strip~left(40)))
    t = t~substr(s)
  end
  /* prose after the last trailer: a line after IEA or UNZ */
  do tr over .array~of("IEA", "UNZ")
    p = t~lastPos(tr)
    if p = 0 then iterate
    e = t~pos("0a"x, p)
    if e > 0 then if \isBlank(t~substr(e)) then do
      edits~append(.RepairEdit~make("PROSE_REMOVED", t~left(e)~countStr("0a"x) + 1, "text after the EDI:" t~substr(e)~strip~left(40)))
      t = t~left(e - 1)
    end
  end
  return t

/* "" when every envelope count and control reference agrees */
::method check class
  use strict arg text
  body = text~strip("L", " ")
  std = self~standard(body)
  if std == "X12" then return .X12Fixer~new(body, .array~new)~audit
  if std == "EDIFACT" then return .EdifactFixer~new(body, .array~new)~audit
  return "not EDI"


::class X12Fixer
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method init
  expose t edits es cs rs term lines segs missing
  use strict arg t, edits
  segs = .array~new; missing = .false

::method note
  expose edits
  use strict arg code, line, what
  edits~append(.RepairEdit~make(code, line, what))

/* the separators and the segments, as written */
::method read
  expose t es cs rs term lines segs missing
  s = t~strip("L")
  es = s~substr(4, 1)
  /* ISA: 16 elements; the 16th is one character, the component separator */
  p = 4
  fields = .array~new
  do 15
    e = s~pos(es, p + 1)
    if e = 0 then return "ISA has fewer than 16 elements"
    fields~append(s~substr(p + 1, e - p - 1))
    p = e
  end
  cs = s~substr(p + 1, 1)
  after = p + 2
  tc = s~substr(after, 1)
  lines = (s~pos("0a"x) > 0)
  if tc == "0a"x | tc == "0d"x | tc == "" then do
    term = ""
    if s~pos("~") > 0 then term = "~"
  end
  else term = tc
  rs = fields[11]
  isa = fields
  rest = s~substr(after)
  if term \== "" then rest = rest~substr(2)
  /* the segments: by the terminator, or by lines when it is missing */
  segs = .array~new
  segs~append(isa)
  missing = .false
  if term == "" then do
    list = rest~changeStr("0d"x, "")~makeArray("0a"x)
    missing = .true
  end
  else list = rest~makeArray(term)
  do sg over list
    /* a line break before a segment tag, where a terminator should be */
    parts = sg~changeStr("0d"x, "")~makeArray("0a"x)
    cur = ""
    do pc over parts
      if cur \== "" & self~startsSegment(pc) then do
        segs~append(cur~strip(, " " || "09"x))
        missing = .true
        cur = pc
      end
      else if cur == "" then cur = pc
      else cur = cur || "0a"x || pc
    end
    segs~append(cur~strip(, " " || "090a0d"x))
  end
  return ""

/* a segment tag (two or three capitals or digits, then the element separator) */
::method startsSegment
  expose es
  use strict arg line
  l = line~strip("L")
  p = l~pos(es)
  if p < 3 | p > 4 then return .false
  return l~left(p - 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") = 0

::method run
  expose t es cs rs term lines segs missing
  why = self~read
  if why \== "" then do
    self~note("NO_FIX", 1, why)
    return .nil
  end
  if missing then self~note("TERMINATOR_ADDED", 1, "segments ended by a line break only: '~' added")
  if term == "" then term = "~"
  /* ISA widths */
  isa = segs[1]
  widths = .EdiRepair~isaWidths
  fixedIsa = .array~new
  changed = .false
  do j = 1 to 15
    v = isa[j]
    w = widths~word(j)
    if v~length \= w then do
      changed = .true
      if j = 13 & datatype(v~strip, "W") then v = v~strip~right(w, "0")
      else if v~strip~length > w then do
        self~note("NO_FIX", 1, "ISA" || right(j, 2, "0") "is longer than" w "characters")
        return .nil
      end
      else v = v~strip("T")~left(w)
    end
    fixedIsa~append(v)
  end
  if changed then self~note("ISA_WIDTH_FIXED", 1, "ISA fields padded to their fixed widths")
  isa13 = fixedIsa[13]
  outSegs = .array~new
  isaText = "ISA"
  do v over fixedIsa
    isaText = isaText || es || v
  end
  isaText = isaText || es || cs
  outSegs~append(isaText)
  /* the envelope walk */
  gsOpen = .false; stOpen = .false
  groups = 0; txInGroup = 0; stCount = 0; st02 = ""; gs06 = ""
  ln = 1
  do k = 2 to segs~items
    sg = segs[k]
    ln = ln + 1
    if sg == "" then do
      if k < segs~items then self~note("EMPTY_SEGMENT_REMOVED", ln, "an empty segment")
      iterate
    end
    id = sg~left(max(0, sg~pos(es) - 1))
    if sg~pos(es) = 0 then id = sg
    if id \== id~upper then do
      self~note("SEGMENT_ID_UPPERCASED", ln, id "written as" id~upper)
      sg = id~upper || sg~substr(id~length + 1)
      id = id~upper
    end
    el = sg~makeArray(es)
    select
      when id == "GS" then do
        if stOpen then do
          outSegs~append(self~trailer("SE", stCount + 1, st02, ln, "inserted"))
          stOpen = .false
        end
        if gsOpen then do
          outSegs~append(self~trailer("GE", txInGroup, gs06, ln, "inserted"))
        end
        gsOpen = .true; groups = groups + 1; txInGroup = 0
        gs06 = el~at(7)
        if gs06 == .nil then gs06 = ""
        outSegs~append(sg)
      end
      when id == "ST" then do
        if stOpen then outSegs~append(self~trailer("SE", stCount + 1, st02, ln, "inserted"))
        stOpen = .true; stCount = 1; txInGroup = txInGroup + 1
        st02 = el~at(3)
        if st02 == .nil then st02 = ""
        outSegs~append(sg)
      end
      when id == "SE" then do
        if \stOpen then do
          self~note("EMPTY_SEGMENT_REMOVED", ln, "SE with no ST open: removed")
          iterate
        end
        stCount = stCount + 1
        outSegs~append(self~fixed("SE", el, stCount, st02, ln))
        stOpen = .false
      end
      when id == "GE" then do
        if stOpen then do
          outSegs~append(self~trailer("SE", stCount + 1, st02, ln, "inserted"))
          stOpen = .false
        end
        outSegs~append(self~fixed("GE", el, txInGroup, gs06, ln))
        gsOpen = .false
      end
      when id == "IEA" then do
        if stOpen then do
          outSegs~append(self~trailer("SE", stCount + 1, st02, ln, "inserted"))
          stOpen = .false
        end
        if gsOpen then do
          outSegs~append(self~trailer("GE", txInGroup, gs06, ln, "inserted"))
          gsOpen = .false
        end
        outSegs~append(self~fixed("IEA", el, groups, isa13, ln))
        iea = .true
      end
      otherwise do
        if stOpen then stCount = stCount + 1
        outSegs~append(sg)
      end
    end
  end
  if stOpen then outSegs~append(self~trailer("SE", stCount + 1, st02, ln, "added"))
  if gsOpen then outSegs~append(self~trailer("GE", txInGroup, gs06, ln, "added"))
  if \var("iea") then outSegs~append(self~trailer("IEA", groups, isa13, ln, "added"))
  sep = term
  if lines then sep = term || "0a"x
  return outSegs~makeString("L", sep) || term

/* a trailer segment written from the counts */
::method trailer
  expose es
  use strict arg id, count, ref, ln, how
  if how == "added" then self~note("TRAILER_ADDED+", ln, id "added at the end (the input ends inside it)")
  else self~note("TRAILER_INSERTED", ln, id "inserted: the next header began without it")
  return id || es || count || es || ref

/* a trailer as written, with its count and reference set to what they are */
::method fixed
  expose es
  use strict arg id, el, count, ref, ln
  c1 = el~at(2)
  c2 = el~at(3)
  if c1 == .nil then c1 = ""
  if c2 == .nil then c2 = ""
  if c1 \= count then self~note("COUNT_FIXED", ln, id || "01" c1 "written as" count)
  if c2 \== ref then self~note("CONTROL_FIXED", ln, id || "02" c2 "written as" ref "(from the header)")
  return id || es || count || es || ref

/* "" when the counts and references agree and ISA has its widths */
::method audit
  expose es cs rs term lines segs missing
  why = self~read
  if why \== "" then return why
  if term == "" | missing then return "a segment without its terminator"
  widths = .EdiRepair~isaWidths
  do j = 1 to 15
    if segs[1][j]~length \= widths~word(j) then return "ISA" || right(j, 2, "0") "is not" widths~word(j) "characters wide"
  end
  isa13 = segs[1][13]
  groups = 0; stOpen = .false; gsOpen = .false; seen = .false
  do k = 2 to segs~items
    sg = segs[k]
    if sg == "" then do
      if k < segs~items then return "an empty segment"
      iterate
    end
    el = sg~makeArray(es)
    id = el[1]
    select
      when id == "GS" then do
        if gsOpen | stOpen then return "GS before the last group closed"
        gsOpen = .true; groups = groups + 1; tx = 0; gs06 = el~at(7)
      end
      when id == "ST" then do
        if stOpen | \gsOpen then return "ST out of place"
        stOpen = .true; n = 1; tx = tx + 1; st02 = el~at(3)
      end
      when id == "SE" then do
        if \stOpen then return "SE with no ST"
        n = n + 1
        if el~at(2) \= n then return "SE01 is" el~at(2) "but the transaction has" n "segments"
        if el~at(3) \== st02 then return "SE02 does not match ST02"
        stOpen = .false
      end
      when id == "GE" then do
        if stOpen | \gsOpen then return "GE out of place"
        if el~at(2) \= tx then return "GE01 is" el~at(2) "but the group has" tx "transactions"
        if el~at(3) \== gs06 then return "GE02 does not match GS06"
        gsOpen = .false
      end
      when id == "IEA" then do
        if gsOpen | stOpen then return "IEA before the group closed"
        if el~at(2) \= groups then return "IEA01 is" el~at(2) "but there are" groups "groups"
        if el~at(3) \== isa13 then return "IEA02 does not match ISA13"
        seen = .true
      end
      otherwise if stOpen then n = n + 1
    end
  end
  if \seen then return "no IEA"
  return ""


::class EdifactFixer
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method init
  expose t edits cs es dm rc st una segs lines
  use strict arg t, edits
  cs = ":"; es = "+"; dm = "."; rc = "?"; st = "'"; una = ""
  segs = .array~new

::method note
  expose edits
  use strict arg code, line, what
  edits~append(.RepairEdit~make(code, line, what))

/* separators from UNA, then segments split on the terminator, honouring
   the release character */
::method read
  expose t cs es dm rc st una segs lines missing
  s = t~strip("L")
  if s~left(3) == "UNA" then do
    una = s~left(9)
    cs = una~substr(4, 1); es = una~substr(5, 1); dm = una~substr(6, 1)
    rc = una~substr(7, 1); st = una~substr(9, 1)
    s = s~substr(10)
  end
  lines = (s~pos("0a"x) > 0)
  missing = .false
  segs = .array~new
  cur = ""
  k = 1
  do while k <= s~length
    c = s~substr(k, 1)
    if c == rc & rc \== " " then do
      cur = cur || c || s~substr(k + 1, 1)
      k = k + 2
      iterate
    end
    if c == st then do
      segs~append(cur~strip(, " " || "090a0d"x))
      cur = ""
      k = k + 1
      iterate
    end
    if c == "0a"x & cur~strip(, " " || "090d"x) \== "" & self~startsSegment(s, k + 1) then do
      /* a line break where a terminator should be */
      segs~append(cur~strip(, " " || "090a0d"x))
      cur = ""
      missing = .true
      k = k + 1
      iterate
    end
    cur = cur || c
    k = k + 1
  end
  if cur~strip(, " " || "090a0d"x) \== "" then do
    segs~append(cur~strip(, " " || "090a0d"x))
    missing = .true
  end
  return ""

/* does a segment tag (three capitals, then an element separator) start at k? */
::method startsSegment
  expose es
  use strict arg s, k
  tag = s~substr(k, 3)
  return tag~length = 3 & tag~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ") = 0 & s~substr(k + 3, 1) == es

/* the elements of a segment, split on the element separator, releases kept */
::method elements
  expose es rc
  use strict arg sg
  out = .array~new
  cur = ""
  k = 1
  do while k <= sg~length
    c = sg~substr(k, 1)
    if c == rc then do
      cur = cur || c || sg~substr(k + 1, 1)
      k = k + 2
      iterate
    end
    if c == es then do
      out~append(cur)
      cur = ""
      k = k + 1
      iterate
    end
    cur = cur || c
    k = k + 1
  end
  out~append(cur)
  return out

::method run
  expose t cs es dm rc st una segs lines missing
  self~read
  if missing then self~note("TERMINATOR_ADDED", 1, "segments ended by lines only: '" || st || "' added")
  outSegs = .array~new
  unb = ""; ung = ""; ungOpen = .false; unhOpen = .false
  msgs = 0; groups = 0; msgInGroup = 0; n = 0; unh01 = ""; seenUnz = .false
  ln = 0
  do sg over segs
    ln = ln + 1
    if sg == "" then iterate
    el = self~elements(sg)
    id = el[1]
    select
      when id == "UNB" then do
        unb = el~at(6)
        if unb == .nil then unb = ""
        outSegs~append(sg)
      end
      when id == "UNG" then do
        if unhOpen then do
          outSegs~append(self~trailer("UNT", n + 1, unh01, ln, "inserted"))
          unhOpen = .false
        end
        if ungOpen then outSegs~append(self~trailer("UNE", msgInGroup, ung, ln, "inserted"))
        ungOpen = .true; groups = groups + 1; msgInGroup = 0
        ung = el~at(6)
        if ung == .nil then ung = ""
        outSegs~append(sg)
      end
      when id == "UNH" then do
        if unhOpen then outSegs~append(self~trailer("UNT", n + 1, unh01, ln, "inserted"))
        unhOpen = .true; n = 1; msgs = msgs + 1; msgInGroup = msgInGroup + 1
        unh01 = el~at(2)
        if unh01 == .nil then unh01 = ""
        outSegs~append(sg)
      end
      when id == "UNT" then do
        if \unhOpen then iterate
        n = n + 1
        outSegs~append(self~fixed("UNT", el, n, unh01, ln))
        unhOpen = .false
      end
      when id == "UNE" then do
        if unhOpen then do
          outSegs~append(self~trailer("UNT", n + 1, unh01, ln, "inserted"))
          unhOpen = .false
        end
        outSegs~append(self~fixed("UNE", el, msgInGroup, ung, ln))
        ungOpen = .false
      end
      when id == "UNZ" then do
        if unhOpen then do
          outSegs~append(self~trailer("UNT", n + 1, unh01, ln, "inserted"))
          unhOpen = .false
        end
        if ungOpen then do
          outSegs~append(self~trailer("UNE", msgInGroup, ung, ln, "inserted"))
          ungOpen = .false
        end
        c = msgs
        if groups > 0 then c = groups
        outSegs~append(self~fixed("UNZ", el, c, unb, ln))
        seenUnz = .true
      end
      otherwise do
        if unhOpen then n = n + 1
        outSegs~append(sg)
      end
    end
  end
  if unhOpen then outSegs~append(self~trailer("UNT", n + 1, unh01, ln, "added"))
  if ungOpen then outSegs~append(self~trailer("UNE", msgInGroup, ung, ln, "added"))
  if \seenUnz & unb \== "" then do
    c = msgs
    if groups > 0 then c = groups
    outSegs~append(self~trailer("UNZ", c, unb, ln, "added"))
  end
  sep = st
  if lines then sep = st || "0a"x
  head = ""
  if una \== "" then do
    head = una
    if lines then head = head || "0a"x
  end
  return head || outSegs~makeString("L", sep) || st

::method trailer
  expose es
  use strict arg id, count, ref, ln, how
  if how == "added" then self~note("TRAILER_ADDED+", ln, id "added at the end (the input ends inside it)")
  else self~note("TRAILER_INSERTED", ln, id "inserted: the next header began without it")
  return id || es || count || es || ref

::method fixed
  expose es
  use strict arg id, el, count, ref, ln
  c1 = el~at(2)
  c2 = el~at(3)
  if c1 == .nil then c1 = ""
  if c2 == .nil then c2 = ""
  if c1 \= count then self~note("COUNT_FIXED", ln, id || "01" c1 "written as" count)
  if c2 \== ref then self~note("CONTROL_FIXED", ln, id || "02" c2 "written as" ref "(from the header)")
  return id || es || count || es || ref

::method audit
  expose segs missing
  self~read
  if missing then return "a segment without its terminator"
  unb = ""; ung = ""; ungOpen = .false; unhOpen = .false
  msgs = 0; groups = 0; seen = .false
  do sg over segs
    if sg == "" then iterate
    el = self~elements(sg)
    id = el[1]
    select
      when id == "UNB" then unb = el~at(6)
      when id == "UNG" then do
        if ungOpen | unhOpen then return "UNG before the last group closed"
        ungOpen = .true; groups = groups + 1; mg = 0; ung = el~at(6)
      end
      when id == "UNH" then do
        if unhOpen then return "UNH before the last message closed"
        unhOpen = .true; n = 1; msgs = msgs + 1; unh01 = el~at(2)
        if ungOpen then mg = mg + 1
      end
      when id == "UNT" then do
        if \unhOpen then return "UNT with no UNH"
        n = n + 1
        if el~at(2) \= n then return "UNT01 is" el~at(2) "but the message has" n "segments"
        if el~at(3) \== unh01 then return "UNT02 does not match UNH01"
        unhOpen = .false
      end
      when id == "UNE" then do
        if \ungOpen | unhOpen then return "UNE out of place"
        if el~at(2) \= mg then return "UNE01 is" el~at(2) "but the group has" mg "messages"
        if el~at(3) \== ung then return "UNE02 does not match UNG"
        ungOpen = .false
      end
      when id == "UNZ" then do
        if unhOpen | ungOpen then return "UNZ before the message closed"
        c = msgs
        if groups > 0 then c = groups
        if el~at(2) \= c then return "UNZ01 is" el~at(2) "but there are" c
        if el~at(3) \== unb then return "UNZ02 does not match UNB"
        seen = .true
      end
      otherwise if unhOpen then n = n + 1
    end
  end
  if \seen then return "no UNZ"
  return ""
