/* RepairXml.cls -- fix the XML an LLM wrote, and prove the fix.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Written: 2026-12-21.
 *
 *  XmlStrict    XML 1.0 well-formedness (the parts a writer gets wrong):
 *               one root element; tags nested and matched; attribute values
 *               quoted, no '<' in them, each attribute once; '&' only as
 *               &amp; &lt; &gt; &quot; &apos;, &#N; or &#xH; (or an entity the
 *               document's DOCTYPE declares); no ']]>' in text; comments,
 *               CDATA and processing instructions closed; the XML
 *               declaration only at the very start. check(text) -> "" or the
 *               first error with its line.
 *  XmlRepair    repair(text) -> Directory text, edits, hang_on, valid, as
 *               JsonRepair. Layout and untouched text are kept as written.
 *
 *  Edit codes: FENCE_REMOVED PROSE_REMOVED DECLARATION_MOVED AMP_ESCAPED
 *  LT_ESCAPED HTML_ENTITY_NUMERIC UNKNOWN_ENTITY_ESCAPED* ATTR_QUOTED
 *  ATTR_NO_VALUE* ATTR_DUPLICATE* ATTR_LT_ESCAPED END_TAG_CASE
 *  END_TAG_INSERTED STRAY_END_TAG VOID_SELF_CLOSED CONTROL_REMOVED
 *  CDATA_END_ESCAPED COMMENT_DASHES SEVERAL_ROOTS* CLOSED_AT_END+
 *  (* sets AMBIGUOUS, + sets INCOMPLETE)
 */
::requires "RepairJson.cls"

::class XmlStrict public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method check class
  use strict arg text
  return .XmlStrictWalk~new(text)~run

::class XmlStrictWalk
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method init
  expose t n i err stack roots declared
  use strict arg t
  n = t~length; i = 1; err = ""; stack = .array~new; roots = 0
  declared = .directory~new

::method fail
  expose t i err
  use strict arg why
  if err == "" then err = "line" (t~left(max(0, i - 1))~countStr("0a"x) + 1) || ":" why
  return err

::method run
  expose t n i err stack roots declared
  if t~left(3) == "efbbbf"x then i = 4
  if t~substr(i, 5) == "<?xml" then do
    e = t~pos("?>", i)
    if e = 0 then return self~fail("XML declaration not closed")
    i = e + 2
  end
  do while i <= n & err == ""
    c = t~substr(i, 1)
    if c == "<" then do
      select
        when t~substr(i, 4) == "<!--" then self~comment
        when t~substr(i, 9) == "<![CDATA[" then do
          if stack~items = 0 then return self~fail("CDATA outside the root element")
          e = t~pos("]]>", i)
          if e = 0 then return self~fail("CDATA not closed")
          i = e + 3
        end
        when t~substr(i, 9)~upper == "<!DOCTYPE" then self~doctype
        when t~substr(i, 2) == "<?" then do
          if t~substr(i, 5)~lower == "<?xml" & pos(t~substr(i + 5, 1), " " || "090a0d"x || "?") > 0 then return self~fail("XML declaration not at the start")
          e = t~pos("?>", i)
          if e = 0 then return self~fail("processing instruction not closed")
          i = e + 2
        end
        when t~substr(i, 2) == "</" then self~endTag
        otherwise self~startTag
      end
      iterate
    end
    /* text */
    e = t~pos("<", i)
    if e = 0 then e = n + 1
    seg = t~substr(i, e - i)
    if stack~items = 0 & seg~strip(, " " || "090a0d"x) \== "" then return self~fail("text outside the root element")
    self~text(seg)
    i = e
  end
  if err \== "" then return err
  if stack~items > 0 then return self~fail("element <" || stack[stack~items] || "> not closed")
  if roots = 0 then return self~fail("no root element")
  return ""

::method comment
  expose t i
  e = t~pos("-->", i + 4)
  if e = 0 then return self~fail("comment not closed")
  body = t~substr(i + 4, e - i - 4)
  if body~pos("--") > 0 | body~right(1) == "-" then return self~fail("'--' inside a comment")
  i = e + 3

::method doctype
  expose t n i declared
  depth = 0
  j = i + 9
  do while j <= n
    c = t~substr(j, 1)
    if c == "[" then depth = depth + 1
    if c == "]" then depth = depth - 1
    if c == ">" & depth = 0 then leave
    j = j + 1
  end
  if j > n then return self~fail("DOCTYPE not closed")
  body = t~substr(i, j - i)
  p = 1
  do forever
    p = body~pos("<!ENTITY", p)
    if p = 0 then leave
    parse value body~substr(p + 8) with nm .
    declared[nm] = 1
    p = p + 8
  end
  i = j + 1

::method name
  expose t n i
  s = i
  c = t~substr(i, 1)
  if \(datatype(c, "M") | c == "_" | c == ":" | c~c2x >= "C0") then return ""
  do while i <= n
    c = t~substr(i, 1)
    if datatype(c, "A") | pos(c, "_:-.") > 0 | c~c2x >= "80" then i = i + 1
    else leave
  end
  return t~substr(s, i - s)

::method ws
  expose t n i
  do while i <= n & pos(t~substr(i, 1), " " || "090a0d"x) > 0
    i = i + 1
  end

::method startTag
  expose t n i stack roots
  i = i + 1
  nm = self~name
  if nm == "" then return self~fail("'<' not starting a tag")
  if stack~items = 0 then do
    roots = roots + 1
    if roots > 1 then return self~fail("a second root element <" || nm || ">")
  end
  seen = .directory~new
  do forever
    before = i
    self~ws
    if i > n then return self~fail("start tag <" || nm || "> not closed")
    c = t~substr(i, 1)
    if c == ">" then do
      i = i + 1
      stack~append(nm)
      return
    end
    if t~substr(i, 2) == "/>" then do
      i = i + 2
      return
    end
    if i = before then return self~fail("attributes of <" || nm || "> need space between them")
    an = self~name
    if an == "" then return self~fail("bad attribute in <" || nm || ">")
    if seen~hasIndex(an) then return self~fail("attribute" an "twice in <" || nm || ">")
    seen[an] = 1
    self~ws
    if t~substr(i, 1) \== "=" then return self~fail("attribute" an "has no value")
    i = i + 1
    self~ws
    q = t~substr(i, 1)
    if q \== '"' & q \== "'" then return self~fail("attribute" an "not quoted")
    e = t~pos(q, i + 1)
    if e = 0 then return self~fail("attribute" an "not closed")
    v = t~substr(i + 1, e - i - 1)
    if v~pos("<") > 0 then return self~fail("'<' inside attribute" an)
    i = i + 1
    self~refs(v)
    i = e + 1
  end

::method endTag
  expose t n i stack
  i = i + 2
  nm = self~name
  self~ws
  if t~substr(i, 1) \== ">" then return self~fail("end tag </" || nm || "> not closed")
  i = i + 1
  if stack~items = 0 then return self~fail("end tag </" || nm || "> with nothing open")
  if stack[stack~items] \== nm then return self~fail("</" || nm || "> closes <" || stack[stack~items] || ">")
  stack~delete(stack~items)

::method text
  expose t
  use strict arg seg
  if seg~pos("]]>") > 0 then return self~fail("']]>' in text")
  self~refs(seg)

/* every '&' must start a known reference */
::method refs
  expose declared
  use strict arg s
  p = 1
  do forever
    p = s~pos("&", p)
    if p = 0 then leave
    e = s~pos(";", p)
    if e = 0 then return self~fail("'&' not starting a reference")
    r = s~substr(p + 1, e - p - 1)
    ok = wordpos(r, "amp lt gt quot apos") > 0 | declared~hasIndex(r)
    if \ok & r~left(2)~lower == "#x" then ok = r~substr(3) \== "" & r~substr(3)~verify("0123456789abcdefABCDEF") = 0
    else if \ok & r~left(1) == "#" then ok = r~substr(2) \== "" & datatype(r~substr(2), "W")
    if \ok then return self~fail("'&" || r~left(20) || "' is not a reference XML knows")
    p = e + 1
  end
  do k = 1 to s~length
    c = s~substr(k, 1)
    if c~c2x < "20" & pos(c, "090a0d"x) = 0 then return self~fail("control character" c~c2x)
  end


/* ---------------- the repair ---------------- */

::class XmlRepair public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method htmlEntities class
  return "nbsp 160 copy 169 reg 174 trade 8482 mdash 8212 ndash 8211 hellip 8230" -
         "lsquo 8216 rsquo 8217 ldquo 8220 rdquo 8221 euro 8364 pound 163 yen 165" -
         "times 215 divide 247 deg 176 middot 183 laquo 171 raquo 187 bull 8226" -
         "sect 167 para 182 plusmn 177 frac12 189 eacute 233 egrave 232 uuml 252 ouml 246 auml 228"

::method voidNames class
  return "br hr img input meta link area base col embed param source track wbr"

::method repair class
  use strict arg text
  out = .directory~new
  out["edits"] = .array~new
  if .XmlStrict~check(text) == "" then do
    out["text"] = text; out["hang_on"] = ""; out["valid"] = 1
    return out
  end
  out["valid"] = 0
  edits = out["edits"]
  body = .XmlRepair~extract(text, edits)
  fx = .XmlFixer~new(body, edits)
  fixed = fx~run
  hang = ""
  do e over edits
    if e["code"]~right(1) == "*" then do
      if hang == "" then hang = "AMBIGUOUS"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
    else if e["code"]~right(1) == "+" then do
      hang = "INCOMPLETE"
      e["code"] = e["code"]~left(e["code"]~length - 1)
    end
  end
  why = .XmlStrict~check(fixed)
  if why \== "" then do
    edits~append(.RepairEdit~make("NO_FIX", 1, "no repair found:" why))
    out["text"] = text; out["hang_on"] = "REFUSED"
    return out
  end
  out["text"] = fixed; out["hang_on"] = hang
  return out

/* the XML inside a reply: a fenced block, or from the first tag that starts
   a line to the end of the last tag */
::method extract class
  use strict arg text, edits
  t = text
  if t~left(3) == "efbbbf"x then t = t~substr(4)
  f = t~pos("```")
  if f > 0 then do
    nl = t~pos("0a"x, f)
    close = 0
    if nl > 0 then close = t~pos("```", nl)
    if nl > 0 & close > 0 then do
      if \isBlank(t~left(f - 1)) | \isBlank(t~substr(close + 3)) then -
        edits~append(.RepairEdit~make("PROSE_REMOVED", 1, "text outside the code fence"))
      edits~append(.RepairEdit~make("FENCE_REMOVED", 1, "code fence" t~substr(f + 3, nl - f - 3)~strip))
      t = t~substr(nl + 1, close - nl - 1)~strip("T", "0a"x)~strip("T", "0d"x)
    end
  end
  s = 0
  do k = 1 to t~length
    if t~substr(k, 1) \== "<" then iterate
    nx = t~substr(k + 1, 1)
    if \(datatype(nx, "M") | nx == "?" | nx == "!" | nx == "_") then iterate
    before = t~left(k - 1)
    lastnl = before~lastPos("0a"x)
    if isBlank(before~substr(lastnl + 1)) | before~right(1) == ":" | before~right(2) == ": " then do
      s = k
      leave
    end
  end
  if s > 1 then do
    if \isBlank(t~left(s - 1)) then edits~append(.RepairEdit~make("PROSE_REMOVED", 1, "text before the XML:" t~left(s - 1)~strip~left(40)))
    t = t~substr(s)
  end
  return t


/* walks the text once: tags kept as written unless something is wrong */
::class XmlFixer
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method init
  expose t n i edits out stack roots rootStart rootsWrapped declared trailing kids
  use strict arg t, edits
  n = t~length; i = 1; out = .array~new; stack = .array~new; roots = 0; rootStart = 0
  rootsWrapped = .false; declared = .directory~new; trailing = .false
  kids = .array~new

::method line
  expose t i
  return t~left(max(0, i - 1))~countStr("0a"x) + 1

::method note
  expose edits
  use strict arg code, what
  edits~append(.RepairEdit~make(code, self~line, what))

::method run
  expose t n i out stack roots rootStart trailing
  /* the XML declaration: only at the very start */
  lead = 0
  do while i <= n & pos(t~substr(i, 1), " " || "090a0d"x) > 0
    i = i + 1; lead = lead + 1
  end
  if lead > 0 & t~substr(i, 5) == "<?xml" then self~note("DECLARATION_MOVED", "space before the XML declaration removed")
  else i = 1
  do while i <= n
    c = t~substr(i, 1)
    if c == "<" then do
      select
        when t~substr(i, 4) == "<!--" then self~comment
        when t~substr(i, 9) == "<![CDATA[" then self~cdata
        when t~substr(i, 9)~upper == "<!DOCTYPE" then self~doctype
        when t~substr(i, 2) == "<?" then self~pi
        when t~substr(i, 2) == "</" then self~endTag
        when datatype(t~substr(i + 1, 1), "M") | t~substr(i + 1, 1) == "_" | t~substr(i + 1, 1) == ":" then self~startTag
        otherwise do
          self~note("LT_ESCAPED", "'<' not starting a tag written as &lt;")
          out~append("&lt;")
          i = i + 1
        end
      end
      iterate
    end
    e = t~pos("<", i)
    if e = 0 then e = n + 1
    seg = t~substr(i, e - i)
    if stack~items = 0 & seg~strip(, " " || "090a0d"x) \== "" then do
      self~note("PROSE_REMOVED", "text outside the root element:" seg~strip~left(40))
      trailing = .true
    end
    else out~append(self~fixText(seg))
    i = e
  end
  if stack~items > 0 then do
    self~note("CLOSED_AT_END+", "the input ends with" stack~items "element(s) open: closed")
    do j = stack~items to 1 by -1
      out~append("</" || stack[j] || ">")
    end
  end
  res = out~makeString("L", "")
  if trailing then res = res~strip("T")
  if roots > 1 then do
    self~note("SEVERAL_ROOTS*", roots "root elements: wrapped in <root> (or were several documents meant?)")
    res = res~left(rootStart - 1) || "<root>" || res~substr(rootStart) || "</root>"
  end
  return res

::method comment
  expose t n i out
  e = t~pos("-->", i + 4)
  if e = 0 then do
    self~note("CLOSED_AT_END+", "a comment not closed")
    e = n + 1
    body = t~substr(i + 4)
  end
  else body = t~substr(i + 4, e - i - 4)
  if body~pos("--") > 0 | body~right(1) == "-" then do
    self~note("COMMENT_DASHES", "'--' inside a comment written as '- -'")
    do while body~pos("--") > 0
      body = body~changeStr("--", "- -")
    end
    if body~right(1) == "-" then body = body || " "
  end
  out~append("<!--" || body || "-->")
  i = e + 3

::method cdata
  expose t n i out
  e = t~pos("]]>", i)
  if e = 0 then do
    self~note("CLOSED_AT_END+", "a CDATA section not closed")
    out~append(t~substr(i) || "]]>")
    i = n + 1
    return
  end
  out~append(t~substr(i, e + 3 - i))
  i = e + 3

::method doctype
  expose t n i out declared
  depth = 0
  j = i + 9
  do while j <= n
    c = t~substr(j, 1)
    if c == "[" then depth = depth + 1
    if c == "]" then depth = depth - 1
    if c == ">" & depth = 0 then leave
    j = j + 1
  end
  body = t~substr(i, j + 1 - i)
  p = 1
  do forever
    p = body~pos("<!ENTITY", p)
    if p = 0 then leave
    parse value body~substr(p + 8) with nm .
    declared[nm] = 1
    p = p + 8
  end
  out~append(body)
  i = j + 1

::method pi
  expose t n i out
  e = t~pos("?>", i)
  if e = 0 then do
    self~note("CLOSED_AT_END+", "a processing instruction not closed")
    out~append(t~substr(i) || "?>")
    i = n + 1
    return
  end
  piText = t~substr(i, e + 2 - i)
  if piText~left(5)~lower == "<?xml" & pos(piText~substr(6, 1), " ?" || "090a0d"x) > 0 & out~items > 0 then do
    self~note("DECLARATION_MOVED", "an XML declaration after the start removed")
    i = e + 2
    return
  end
  out~append(piText)
  i = e + 2

::method name
  expose t n i
  s = i
  do while i <= n
    c = t~substr(i, 1)
    if datatype(c, "A") | pos(c, "_:-.") > 0 | c~c2x >= "80" then i = i + 1
    else leave
  end
  return t~substr(s, i - s)

::method startTag
  expose t n i out stack roots rootStart kids
  i = i + 1
  nm = self~name
  if stack~items = 0 then do
    roots = roots + 1
    if roots = 1 then rootStart = out~makeString("L", "")~length + 1
  end
  tag = "<" || nm
  seen = .directory~new
  selfClose = .false
  closed = .false
  do while i <= n
    sp = ""
    do while i <= n & pos(t~substr(i, 1), " " || "090a0d"x) > 0
      sp = sp || t~substr(i, 1); i = i + 1
    end
    if i > n then leave
    c = t~substr(i, 1)
    if c == ">" then do
      i = i + 1; closed = .true
      tag = tag || sp
      leave
    end
    if t~substr(i, 2) == "/>" then do
      i = i + 2; closed = .true; selfClose = .true
      tag = tag || sp
      leave
    end
    if c == "<" then leave
    an = self~name
    if an == "" then do
      self~note("JUNK_REMOVED", "'" || c || "' inside <" || nm || ">")
      i = i + 1
      iterate
    end
    if sp == "" then sp = " "
    /* the value */
    k = i
    do while k <= n & pos(t~substr(k, 1), " " || "09"x) > 0; k = k + 1; end
    if t~substr(k, 1) \== "=" then do
      self~note("ATTR_NO_VALUE*", an "has no value: written as" an || '="' || an || '"')
      v = an
    end
    else do
      i = k + 1
      do while i <= n & pos(t~substr(i, 1), " " || "09"x) > 0; i = i + 1; end
      q = t~substr(i, 1)
      if q == '"' | q == "'" then do
        e = t~pos(q, i + 1)
        if e = 0 then do
          e = n + 1
          self~note("CLOSED_AT_END+", "attribute" an "not closed")
        end
        v = t~substr(i + 1, e - i - 1)
        i = e + 1
      end
      else do
        s = i
        do while i <= n & pos(t~substr(i, 1), " " || "090a0d"x || ">") = 0
          if t~substr(i, 2) == "/>" then leave
          i = i + 1
        end
        v = t~substr(s, i - s)
        self~note("ATTR_QUOTED", an || "=" || v "written with quotes")
      end
    end
    if seen~hasIndex(an) then do
      self~note("ATTR_DUPLICATE*", an "given twice in <" || nm || ">: the first kept")
      iterate
    end
    seen[an] = 1
    if v~pos("<") > 0 then do
      self~note("ATTR_LT_ESCAPED", "'<' in attribute" an "written as &lt;")
      v = v~changeStr("<", "&lt;")
    end
    v = self~fixRefs(v)
    if v~pos('"') > 0 then v = v~changeStr('"', "&quot;")
    tag = tag || sp || an || '="' || v || '"'
  end
  if \closed then self~note("CLOSED_AT_END+", "start tag <" || nm || "> not closed")
  if \selfClose & wordpos(nm~lower, .XmlRepair~voidNames) > 0 then do
    if \self~closedLater(nm) then do
      self~note("VOID_SELF_CLOSED", "<" || nm || "> written as <" || nm || "/>")
      selfClose = .true
    end
  end
  /* the parent now has a child element */
  if kids~items > 0 then kids[kids~items] = 1
  if selfClose then out~append(tag || "/>")
  else do
    out~append(tag || ">")
    stack~append(nm)
    kids~append(0)
  end

/* is there an end tag for this name before its parent ends? */
::method closedLater
  expose t i
  use strict arg nm
  e = t~pos("</" || nm || ">", i)
  if e = 0 then return .false
  s2 = 0
  p = i
  do forever
    p = t~pos("<" || nm, p)
    if p = 0 then leave
    nx = t~substr(p + 1 + nm~length, 1)
    if pos(nx, " />" || "090a0d"x) > 0 then do
      s2 = p
      leave
    end
    p = p + 1
  end
  if s2 = 0 then return .true
  return e < s2

::method endTag
  expose t n i out stack kids
  i = i + 2
  nm = self~name
  do while i <= n & pos(t~substr(i, 1), " " || "090a0d"x) > 0; i = i + 1; end
  if t~substr(i, 1) == ">" then i = i + 1
  else self~note("CLOSED_AT_END+", "end tag </" || nm || "> not closed")
  if stack~items = 0 then do
    self~note("STRAY_END_TAG", "</" || nm || "> with nothing open: removed")
    return
  end
  top = stack[stack~items]
  if top == nm then do
    out~append("</" || nm || ">")
    stack~delete(stack~items); kids~delete(kids~items)
    return
  end
  if top~lower == nm~lower then do
    self~note("END_TAG_CASE", "</" || nm || "> written as </" || top || ">")
    out~append("</" || top || ">")
    stack~delete(stack~items); kids~delete(kids~items)
    return
  end
  deeper = 0
  do j = stack~items - 1 to 1 by -1
    if stack[j] == nm then do
      deeper = j
      leave
    end
  end
  if deeper = 0 then do
    self~note("STRAY_END_TAG", "</" || nm || "> matches nothing open: removed")
    return
  end
  do j = stack~items to deeper + 1 by -1
    if kids[j] = 1 then self~note("END_TAG_INSERTED*", "</" || stack[j] || "> added before </" || nm || ">; elements after its start may belong outside it")
    else self~note("END_TAG_INSERTED", "</" || stack[j] || "> added before </" || nm || ">")
    out~append("</" || stack[j] || ">")
    stack~delete(j); kids~delete(j)
  end
  out~append("</" || nm || ">")
  stack~delete(stack~items); kids~delete(kids~items)

::method fixText
  use strict arg seg
  s = seg
  if s~pos("]]>") > 0 then do
    self~note("CDATA_END_ESCAPED", "']]>' in text written as ']]&gt;'")
    s = s~changeStr("]]>", "]]&gt;")
  end
  return self~fixRefs(s)

/* '&' kept where it starts a known reference; HTML entities become numeric
   references; anything else becomes &amp; */
::method fixRefs
  expose declared
  use strict arg s
  if s~pos("&") = 0 then return self~noControls(s)
  r = ""
  p = 1
  do forever
    a = s~pos("&", p)
    if a = 0 then do
      r = r || s~substr(p)
      leave
    end
    r = r || s~substr(p, a - p)
    e = s~pos(";", a)
    ref = ""
    if e > 0 & e - a <= 12 then ref = s~substr(a + 1, e - a - 1)
    known = ref \== "" & (wordpos(ref, "amp lt gt quot apos") > 0 | declared~hasIndex(ref))
    if \known & ref~left(2)~lower == "#x" then known = ref~substr(3) \== "" & ref~substr(3)~verify("0123456789abcdefABCDEF") = 0
    else if \known & ref~left(1) == "#" then known = ref~substr(2) \== "" & datatype(ref~substr(2), "W")
    if known then do
      r = r || "&" || ref || ";"
      p = e + 1
      iterate
    end
    h = wordpos(ref, .XmlRepair~htmlEntities)
    if ref \== "" & h > 0 & h // 2 = 1 then do
      self~note("HTML_ENTITY_NUMERIC", "&" || ref || "; written as &#" || .XmlRepair~htmlEntities~word(h + 1) || ";")
      r = r || "&#" || .XmlRepair~htmlEntities~word(h + 1) || ";"
      p = e + 1
      iterate
    end
    if ref \== "" & ref~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") = 0 then -
      self~note("UNKNOWN_ENTITY_ESCAPED*", "&" || ref || "; is not an XML entity: written as text")
    else self~note("AMP_ESCAPED", "'&' written as &amp;")
    r = r || "&amp;"
    p = a + 1
  end
  return self~noControls(r)

::method noControls
  use strict arg s
  bad = ""
  do k = 0 to 31
    if k = 9 | k = 10 | k = 13 then iterate
    bad = bad || d2c(k)
  end
  if s~verify(bad, "M") = 0 then return s
  self~note("CONTROL_REMOVED", "control characters removed")
  return self~drop(s, bad)

::method drop
  use strict arg s, bad
  r = ""
  do k = 1 to s~length
    if bad~pos(s~substr(k, 1)) = 0 then r = r || s~substr(k, 1)
  end
  return r
