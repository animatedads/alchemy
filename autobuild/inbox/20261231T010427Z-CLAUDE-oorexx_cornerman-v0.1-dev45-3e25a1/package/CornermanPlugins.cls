/* CornermanPlugins.cls -- dev23: channel products as plugins
 *
 *  Architecture: Tom Dyer (21 Dec 2026 07:57: "a plugin architecture out of
 *                the box", the management UI a Wire application, a solid
 *                cross-platform MCP interface; 15:05 continue: the v0.1 seal
 *                list; 15:11: plugins.book signed with the same book key as
 *                zone.book; 15:42 continue: core dev23)
 *  Code:         Claude (Opus 5.5), 2026-12-21
 *  Design:       sphere cornerman-plugins (DESIGN.md, sections 2, 3 and 6)
 *  Expectations: tests/plugins/expected.txt: PL01-PL10, PL12-PL15, PM01-PM04,
 *                PM08, PM09 of the sealed v0.1 list (REQ-00013633, REQ-00013667)
 *
 *  A channel product is a package with a data manifest (cornerman.plugin.json),
 *  one surface class of PROTECTED methods, its files pinned by SHA-256, and
 *  sealed tests. The core loads it only when Tom's signed plugins.book lists
 *  it, at the manifest's exact SHA-256 (PL01, PL02). The manifest is read and
 *  checked before any plugin code is loaded (PL03); a plugin file with an
 *  executable prologue is refused, because ooRexx runs a package's prologue
 *  when it creates the package, before a Security Manager can be attached.
 *
 *  Every plugin tool runs through the core's doors: gateway, dispatcher, the
 *  sealed policy (built here from the admitted manifests) and the Security
 *  Manager, to one PROTECTED method (PL06; CornermanAuthority.cls).
 *
 *  CORE_MI plugins run in Cornerman's own process. Their packages carry
 *  CmPluginGuard, which refuses COMMAND, external routine calls and .local /
 *  .environment lookups. That stops a shell call and the discovery of the
 *  service's objects; it is not a sandbox against hostile code, because
 *  ooRexx cannot stop .Stream from opening a file. A CORE_MI plugin is
 *  trusted code admitted by Tom's signature; untrusted code belongs in an
 *  OWN_MI plugin, which this core (dev23) does not run yet and refuses.
 */

::requires "CornermanFault.cls"
::requires "CornermanSurfaces.cls"
::requires "CornermanFs.cls"
::requires "WireUIProtocol.cls"
::requires "crypto.cls"
::requires "json.cls"

/* ------------------------------------------------------------------ */
::class CmJsonBool public
::method module_version class
  return "0.1-dev23"
::method module_lastChanged class
  return "2026-12-21"
::attribute value get
::method init
  expose value
  use strict arg value
::method true class
  expose t
  if \var("t") then t = self~new(.true)
  return t
::method false class
  expose f
  if \var("f") then f = self~new(.false)
  return f

::class CmJsonNum public
::method module_version class
  return "0.1-dev23"
::method module_lastChanged class
  return "2026-12-21"
::attribute text get
::method init
  expose text
  use strict arg text
::method string
  /* dev25: a number read back from an answer prints as its digits */
  expose text
  return text
::method makeString
  expose text
  return text

::class CmJsonRaw public
/* canonical JSON text, embedded as it is */
::method module_version class
  return "0.1-dev23"
::method module_lastChanged class
  return "2026-12-21"
::attribute text get
::method init
  expose text
  use strict arg text

::class CmJson public
/* Canonical JSON: object keys sorted (byte order), no spaces, so the same
   data gives the same bytes (PM01). In parsed mode a plain String that
   reads as a JSON number is written as a number, since json.cls returns
   numbers as plain Strings and strings as JsonString.
   dev26 (Claude (Fable 5.2), 2026-12-22; JT01-JT08, REQ-00013829): parse
   reads only well-formed UTF-8 and turns \uXXXX escapes of U+0080 and above
   into UTF-8 before json.cls sees them. json.cls (ooRexx's own, unchanged)
   keeps such an escape as six characters, or as one byte that is not UTF-8. */
::method module_version class
  return "0.1-dev26"
::method module_lastChanged class
  return "2026-12-22"

::method parse class
  use strict arg text
  if \self~utf8(text) then raise syntax 93.900 array("the text is not well-formed UTF-8")
  return .json~fromJson(self~unescaped(text))

::method unescaped class
  /* the same JSON with each \uXXXX of U+0080 and above written as UTF-8.
     Escapes below U+0080 stay for json.cls (a quote, a backslash and the
     control characters must stay escaped). Refused: \u0000, and a
     surrogate without its partner.                                        */
  use strict arg text
  p = text~pos("\u")
  if p = 0 then return text
  out = .MutableBuffer~new
  from = 1
  p = text~pos("\", from)
  do while p > 0
    c = text~subchar(p + 1)
    if c \== "u" then do            /* \\ and the other two-character escapes */
      p = text~pos("\", p + 2)
      iterate
    end
    hex = text~substr(p + 2, 4)
    if hex~length \= 4 | \hex~datatype("X") | hex~pos(" ") > 0 then do
      p = text~pos("\", p + 2)      /* json.cls refuses it */
      iterate
    end
    cp = hex~x2d
    size = 6
    select
      when cp = 0 then raise syntax 93.900 array("\u0000 is not accepted")
      when cp < 128 then do
        p = text~pos("\", p + 6)
        iterate
      end
      when cp >= 56320 & cp <= 57343 then raise syntax 93.900 array("a low surrogate escape without a high one")
      when cp >= 55296 & cp <= 56319 then do
        low = text~substr(p + 8, 4)
        ok = text~substr(p + 6, 2) == "\u" & low~length = 4 & low~datatype("X") & low~pos(" ") = 0
        if ok then ok = low~x2d >= 56320 & low~x2d <= 57343
        if \ok then raise syntax 93.900 array("a high surrogate escape without a low one")
        cp = 65536 + (cp - 55296) * 1024 + (low~x2d - 56320)
        size = 12
      end
      otherwise nop
    end
    out~append(text~substr(from, p - from), self~encoded(cp))
    from = p + size
    p = text~pos("\", from)
  end
  out~append(text~substr(from))
  return out~string

::method encoded class
  /* one code point, U+0080 to U+10FFFF, as UTF-8 */
  use strict arg cp
  select
    when cp < 2048 then return d2c(192 + cp % 64) || d2c(128 + cp // 64)
    when cp < 65536 then return d2c(224 + cp % 4096) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64)
    otherwise return d2c(240 + cp % 262144) || d2c(128 + cp % 4096 // 64) || d2c(128 + cp % 64 // 64) || d2c(128 + cp // 64)
  end

::method cut class
  /* the first bytes of UTF-8 text, at most max, ending on a character */
  use strict arg text, max
  if text~length <= max then return text
  n = max
  do while n > 0
    b = text~subchar(n + 1)~c2d      /* the first byte left out */
    if b < 128 | b > 191 then leave
    n = n - 1
  end
  return text~left(n)

::method canon class
  use strict arg obj, parsed = .false
  numeric digits 20
  if obj == .nil then return "null"
  if obj~isA(.CmJsonRaw) then return obj~text
  if obj~isA(.CmJsonNum) then return obj~text
  if obj~isA(.CmJsonBool) then do
    if obj~value then return "true"
    return "false"
  end
  if obj~isA(.JSONBoolean) then do
    if obj~value then return "true"
    return "false"
  end
  if obj~isA(.Array) then do
    out = .MutableBuffer~new("[")
    first = .true
    do v over obj
      if \first then out~append(",")
      first = .false
      out~append(.CmJson~canon(v, parsed))
    end
    out~append("]")
    return out~string
  end
  if obj~isA(.MapCollection) then do
    keys = obj~allIndexes~sort
    out = .MutableBuffer~new("{")
    first = .true
    do k over keys
      if \first then out~append(",")
      first = .false
      out~append(.CmJson~quote(k), ":", .CmJson~canon(obj[k], parsed))
    end
    out~append("}")
    return out~string
  end
  s = obj~string
  if parsed & \obj~isA(.JsonString) then if .CmJson~isNumber(s) then return s
  return .CmJson~quote(s)

::method isNumber class
  use strict arg s
  if s == "" then return .false
  t = s
  if t~left(1) == "-" then t = t~substr(2)
  if t == "" then return .false
  if t~verify("0123456789.eE+-") > 0 then return .false
  if \datatype(s, "N") then return .false
  if t~left(1) == "0" & t~length > 1 then if t~substr(2, 1) \== "." then return .false
  return t~left(1)~verify("0123456789") = 0

::method quote class
  /* dev25: whole-string changes; one character at a time took a time that
     grew with the square of the length                                   */
  use strict arg s
  if s~verify('"\' || xrange("00"x, "1f"x), "M") = 0 then return '"' || s || '"'
  t = s~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0a"x, "\n")~changeStr("0d"x, "\r")~changeStr("09"x, "\t")
  if t~verify(xrange("00"x, "1f"x), "M") > 0 then do i = 0 to 31
    c = d2c(i)
    if t~pos(c) > 0 then t = t~changeStr(c, "\u00" || c~c2x~lower)
  end
  return '"' || t || '"'

::method utf8 class
  /* is s well-formed UTF-8? dev26: no overlong form, no surrogate, nothing
     above U+10FFFF; runs of ASCII are skipped in one step                 */
  use strict arg s
  high = xrange("80"x, "ff"x)
  n = s~length
  i = s~verify(high, "M")
  do while i > 0
    b = s~subchar(i)~c2d
    lo = 128
    hi = 191
    select
      when b >= 194 & b <= 223 then k = 1
      when b >= 224 & b <= 239 then do
        k = 2
        if b = 224 then lo = 160
        if b = 237 then hi = 159
      end
      when b >= 240 & b <= 244 then do
        k = 3
        if b = 240 then lo = 144
        if b = 244 then hi = 143
      end
      otherwise return .false
    end
    if i + k > n then return .false
    c = s~subchar(i + 1)~c2d
    if c < lo | c > hi then return .false
    do j = 2 to k
      c = s~subchar(i + j)~c2d
      if c < 128 | c > 191 then return .false
    end
    if i + k + 1 > n then return .true
    i = s~verify(high, "M", i + k + 1)
  end
  return .true

/* ------------------------------------------------------------------ */
::class CmPluginSchema public
/* The JSON Schema subset this core checks (PM03), so a plugin never sees
   invalid input. An object with named scalar properties, each string,
   integer, number or boolean, with enum, minLength, maxLength, minimum and
   maximum; additionalProperties must be false. Any other keyword refuses
   the manifest at load, so nothing a schema says goes unchecked. Scalars
   only: the doors carry named text fields (CornermanGateway.cls).         */
::method module_version class
  return "0.1-dev43"
::method module_lastChanged class
  return "2026-12-27"
::attribute ok get
::attribute problem get
::attribute fields get          /* property names, sorted */
::attribute canonical get       /* CmJsonRaw: the schema as the model sees it */

::constant TOP_KEYS "type properties required additionalProperties title description"
::constant PROP_KEYS "type title description enum minLength maxLength minimum maximum"
::constant RESERVED "requestId caller purpose overrideRef"

::method init
  expose ok problem fields props required canonical
  use strict arg raw
  numeric digits 20
  ok = .false
  problem = ""
  fields = .array~new
  props = .directory~new
  required = .directory~new
  canonical = .nil
  if \raw~isA(.MapCollection) then return self~bad("inputSchema is not an object")
  do k over raw~allIndexes
    if wordpos(k, .CmPluginSchema~TOP_KEYS) = 0 then return self~bad("inputSchema keyword not supported by this core:" k)
  end
  if raw["type"] \== "object" then return self~bad("inputSchema type must be object")
  ap = raw["additionalProperties"]
  if ap == .nil then return self~bad("inputSchema must say additionalProperties: false")
  if \ap~isA(.JSONBoolean) then return self~bad("inputSchema additionalProperties must be false")
  if ap~value then return self~bad("inputSchema additionalProperties must be false")
  p = raw["properties"]
  if p == .nil then p = .directory~new
  if \p~isA(.MapCollection) then return self~bad("inputSchema properties is not an object")
  out = .directory~new
  do name over p~allIndexes~sort
    if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") > 0 | name == "" | name~length > 64 then return self~bad("property name not allowed:" name)
    do r over .CmPluginSchema~RESERVED~makeArray(" ")
      if name~upper == r~upper then return self~bad("property name is reserved by the core:" name)
    end
    s = p[name]
    if \s~isA(.MapCollection) then return self~bad("property" name "is not an object")
    d = .directory~new
    do k over s~allIndexes
      if wordpos(k, .CmPluginSchema~PROP_KEYS) = 0 then return self~bad("property" name "keyword not supported by this core:" k)
    end
    t = s["type"]
    if wordpos(t, "string integer number boolean") = 0 then return self~bad("property" name "type must be string, integer, number or boolean")
    d["type"] = t
    pc = .directory~new
    pc["type"] = .JsonString~new(t)
    if s["title"] \== .nil then pc["title"] = .JsonString~new(s["title"]~string)
    if s["description"] \== .nil then pc["description"] = .JsonString~new(s["description"]~string)
    if s["enum"] \== .nil then do
      if \s["enum"]~isA(.Array) then return self~bad("property" name "enum is not an array")
      e = .array~new
      ec = .array~new
      do v over s["enum"]
        if v~isA(.Collection) | v == .nil then return self~bad("property" name "enum holds a non-scalar")
        e~append(v~string)
        ec~append(.JsonString~new(v~string))
      end
      d["enum"] = e
      pc["enum"] = ec
    end
    do k over .array~of("minLength", "maxLength", "minimum", "maximum")
      if s[k] == .nil then iterate
      v = s[k]~string
      if \datatype(v, "N") then return self~bad("property" name k "is not a number")
      if (k == "minLength" | k == "maxLength") & (\datatype(v, "W") | v < 0) then return self~bad("property" name k "must be a whole number")
      d[k] = v
      pc[k] = .CmJsonNum~new(v)
    end
    props[name] = d
    out[name] = pc
    fields~append(name)
  end
  req = raw["required"]
  reqOut = .array~new
  if req \== .nil then do
    if \req~isA(.Array) then return self~bad("required is not an array")
    do r over req
      if \props~hasIndex(r~string) then return self~bad("required names an undeclared property:" r)
      required[r~string] = .true
    end
    do r over required~allIndexes~sort
      reqOut~append(.JsonString~new(r))
    end
  end
  c = .directory~new
  c["type"] = .JsonString~new("object")
  c["properties"] = out
  c["required"] = reqOut
  c["additionalProperties"] = .CmJsonBool~false
  canonical = .CmJsonRaw~new(.CmJson~canon(c))
  ok = .true

::method bad private
  expose ok problem
  use strict arg why
  ok = .false
  problem = why
  return .false

::method typed
  /* dev42: arguments from a plugin, whose text is plain strings, as the MCP door would hand them over */
  expose props
  use strict arg args
  out = .directory~new
  do k over args~allIndexes
    v = args[k]
    if v \== .nil then if props~hasIndex(k) then select
      when props[k]["type"] == "string" then if v~isA(.String) then v = .JsonString~new(v~string)
      when props[k]["type"] == "boolean" then do
        if v~isA(.CmJsonBool) then v = v~value
        if v~isA(.String) then if wordpos(v~string, "1 0 true false") > 0 then v = .JSONBoolean~new(wordpos(v~string, "1 true") > 0)
      end
      otherwise if v~isA(.CmJsonNum) then v = v~text~string
    end
    out[k] = v
  end
  return out

::method validate
  /* "" when args satisfy the schema, else the reason (PM03). args: the
     MCP call's arguments (a map), or .nil                                 */
  expose props required
  use strict arg args
  numeric digits 20
  if args == .nil then args = .directory~new
  if \args~isA(.MapCollection) then return "arguments must be an object"
  do k over args~allIndexes
    if \props~hasIndex(k) then return "unknown argument:" k
  end
  do r over required~allIndexes
    if \args~hasIndex(r) then return "missing required argument:" r
    if args[r] == .nil then return "missing required argument:" r
  end
  do k over args~allIndexes
    v = args[k]
    d = props[k]
    if v == .nil then return k "is null"
    if v~isA(.Collection) then return k "must be a" d["type"]
    isBool = v~isA(.JSONBoolean)
    s = v~string
    select
      when d["type"] == "boolean" then if \isBool then return k "must be a boolean"
      when isBool then return k "must be a" d["type"]
      when d["type"] == "integer" then if \datatype(s, "W") | v~isA(.JsonString) then return k "must be an integer"
      when d["type"] == "number" then if \datatype(s, "N") | v~isA(.JsonString) then return k "must be a number"
      otherwise if \v~isA(.JsonString) & .CmJson~isNumber(s) then return k "must be a string"
    end
    if d["enum"] \== .nil then if d["enum"]~index(s) == .nil then return k "must be one of" d["enum"]~makeString("L", ", ")
    if d["minLength"] \== .nil then if s~length < d["minLength"] then return k "is shorter than" d["minLength"]
    if d["maxLength"] \== .nil then if s~length > d["maxLength"] then return k "is longer than" d["maxLength"]
    if d["minimum"] \== .nil then if s < d["minimum"] then return k "is below" d["minimum"]
    if d["maximum"] \== .nil then if s > d["maximum"] then return k "is above" d["maximum"]
  end
  return ""

/* ------------------------------------------------------------------ */
::class CmPluginManifest public
/* A plugin's cornerman.plugin.json, read and checked as data: no plugin
   code is loaded here (PL03). Unknown fields are refused: a mistyped field
   name fails closed.                                                     */
::method module_version class
  return "0.1-dev45"
::method module_lastChanged class
  return "2026-12-31"
::attribute ok get
::attribute problem get
::attribute sha256 get
::attribute dir get
::attribute id get
::attribute version get
::attribute title get
::attribute summary get
::attribute architect get
::attribute coder get
::attribute lane get
::attribute files get           /* array of .array~of(relative path, sha256) */
::attribute main get            /* relative path of the surface's file */
::attribute surface get         /* surface class name */
::attribute placement get
::attribute uses get            /* array of .array~of(capability, major) */
::attribute exports get         /* table: capability -> .array~of(major, method) */
::attribute takes get           /* dev42: names of tools of other plugins that this one uses */
::attribute mayTake get         /* dev45 (PT11): and of those that it uses only when they are there */
::method usesTools; expose takes mayTake; return takes~items + mayTake~items > 0
::attribute scopes get          /* directory: scope -> role (USER or READONLY) */
::attribute tools get           /* array of directories */
::attribute actions get         /* array of directories */
::attribute stores get          /* directory: store -> residency */
::attribute meters get          /* set of meter ids */
::attribute events get          /* set of event types */
::attribute otherDoors get      /* dev34: doors of a kind this core does not open: "AUTH path" */
::attribute page get            /* dev43 (PG01): .nil, or html, files (path -> sha256) and tools (name -> tool) */
::attribute doors get           /* dev34: checked doors, each a directory like a tool's */
::attribute coreRange get
::attribute approvals get       /* dev40: none, or the two calls of the person's page: list, answer */

::constant KEYS "schema id version title summary credits package surface placement requires scopes tools actions doors approvals data meters events inbound console settings seals sphere page"
::constant RESERVED "cornerman hold slot opinion policy fronted service oauth admin account console plugin job"
::constant ROLES "USER READONLY"

::method init
  expose ok problem sha256 dir id version title summary architect coder lane files main surface placement uses exports scopes tools actions stores meters events doors otherDoors coreRange approvals takes mayTake page
  use strict arg file
  numeric digits 20
  ok = .false
  problem = ""
  sha256 = ""
  dir = filespec("location", file)
  files = .array~new
  uses = .array~new
  takes = .array~new
  mayTake = .array~new
  exports = .table~new
  scopes = .directory~new
  tools = .array~new
  actions = .array~new
  stores = .directory~new
  meters = .set~new
  events = .set~new
  doors = .array~new
  otherDoors = .array~new
  approvals = .array~new
  page = .nil
  id = ""
  version = ""
  if \.File~new(file)~exists then return self~bad("no cornerman.plugin.json")
  s = .stream~new(file)
  s~open("read")
  text = s~charIn(1, s~chars)
  s~close
  sha256 = .SHA256~new(text)~digest~lower
  if \.CmJson~utf8(text) then return self~bad("the manifest is not UTF-8 text")
  signal on syntax name unparsable
  m = .CmJson~parse(text)
  signal off syntax
  if \m~isA(.MapCollection) then return self~bad("the manifest is not a JSON object")
  do k over m~allIndexes
    if wordpos(k, .CmPluginManifest~KEYS) = 0 then return self~bad("unknown manifest field:" k)
  end
  if self~str(m, "schema") \== "cornerman.plugin/1" then return self~bad("schema must be cornerman.plugin/1")
  id = self~str(m, "id")
  if \.CmPluginManifest~goodId(id) then return self~bad("id outside [a-z][a-z0-9]{1,15}:" id)
  if wordpos(id, .CmPluginManifest~RESERVED) > 0 then return self~bad("id is a reserved core namespace:" id)
  version = self~str(m, "version")
  if \.CmPluginManifest~goodVersion(version) then return self~bad("version must be MAJOR.MINOR or MAJOR.MINOR-devN:" version)
  title = self~str(m, "title")
  summary = self~str(m, "summary")
  if title == "" | summary == "" then return self~bad("title and summary are required")
  c = m["credits"]
  if \self~isMap(c) then return self~bad("credits must name architect, coder and lane")
  architect = self~str(c, "architect")
  coder = self~str(c, "coder")
  lane = self~str(c, "lane")
  if architect == "" | coder == "" | lane == "" then return self~bad("credits must name architect, coder and lane")
  /* package: every file pinned */
  p = m["package"]
  if \self~isMap(p) then return self~bad("package must list its files")
  if \p["files"]~isA(.Array) then return self~bad("package.files must be an array")
  do f over p["files"]
    if \self~isMap(f) then return self~bad("a package file entry is not an object")
    path = self~str(f, "path")
    h = self~str(f, "sha256")~lower
    if \.CmPluginManifest~goodPath(path) then return self~bad("package file path not allowed:" path)
    if h~length \= 64 | h~verify("0123456789abcdef") > 0 then return self~bad("package file sha256 is not 64 hex:" path)
    files~append(.array~of(path, h))
  end
  main = self~str(p, "main")
  if self~fileIndex(main) = 0 then return self~bad("package.main is not one of package.files:" main)
  surface = self~str(m, "surface")
  if surface == "" | surface~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") > 0 | surface~left(1)~verify("0123456789") = 0 then return self~bad("surface must be a class name")
  placement = self~str(m, "placement")
  if wordpos(placement, "CORE_MI OWN_MI") = 0 then return self~bad("placement must be CORE_MI or OWN_MI")
  /* requires: the core range and the capabilities used */
  r = m["requires"]
  if \self~isMap(r) then return self~bad("requires must give core and uses")
  coreRange = self~str(r, "core")
  if coreRange == "" then return self~bad("requires.core is required")
  if r["uses"] \== .nil then do
    if \r["uses"]~isA(.Array) then return self~bad("requires.uses must be an array")
    do u over r["uses"]
      parse value u~string with cap "@" major
      if cap == "" | \datatype(major, "W") then return self~bad("a uses entry must be capability@major:" u)
      uses~append(.array~of(cap, major))
    end
  end
  if r["exports"] \== .nil then do
    if \r["exports"]~isA(.Array) then return self~bad("requires.exports must be an array")
    do x over r["exports"]
      if \self~isMap(x) then return self~bad("an exports entry is not an object")
      parse value self~str(x, "capability") with cap "@" major
      if cap~left(id~length + 1) \== id || "." | \datatype(major, "W") then return self~bad("an export must be" id || ".<name>@<major>")
      exports[cap] = .array~of(major, self~str(x, "method")~upper)
    end
  end
  do k over r~allIndexes
    if wordpos(k, "core uses exports tools tools_optional") = 0 then return self~bad("unknown requires field:" k)
  end
  /* dev42 (PT01): tools of other plugins */
  if r["tools"] \== .nil then do
    if \r["tools"]~isA(.Array) then return self~bad("requires.tools must be an array")
    if r["tools"]~items > 20 then return self~bad("requires.tools names more than 20 tools")
    do x over r["tools"]
      if x == .nil then return self~bad("requires.tools holds something that is not a name")
      if \x~isA(.String) then return self~bad("requires.tools holds something that is not a name")
      n = x~string
      parse var n other "." verb
      if \.CmPluginManifest~goodId(other) | verb == "" | verb~verify("abcdefghijklmnopqrstuvwxyz0123456789_") > 0 then return self~bad("requires.tools must name tools as ID.VERB:" n~left(60))
      if other == id then return self~bad("requires.tools names a tool of the plugin itself:" n)
      if takes~hasItem(n) then return self~bad("requires.tools names a tool twice:" n)
      takes~append(n)
    end
  end
  /* dev45 (PT11): tools of other plugins that are used only when they are there */
  if r["tools_optional"] \== .nil then do
    if \r["tools_optional"]~isA(.Array) then return self~bad("requires.tools_optional must be an array")
    if r["tools_optional"]~items + takes~items > 20 then return self~bad("requires.tools and requires.tools_optional name more than 20 tools")
    do x over r["tools_optional"]
      if x == .nil then return self~bad("requires.tools_optional holds something that is not a name")
      if \x~isA(.String) then return self~bad("requires.tools_optional holds something that is not a name")
      n = x~string
      parse var n other "." verb
      if \.CmPluginManifest~goodId(other) | verb == "" | verb~verify("abcdefghijklmnopqrstuvwxyz0123456789_") > 0 then return self~bad("requires.tools_optional must name tools as ID.VERB:" n~left(60))
      if other == id then return self~bad("requires.tools_optional names a tool of the plugin itself:" n)
      if takes~hasItem(n) | mayTake~hasItem(n) then return self~bad("requires.tools_optional names a tool twice:" n)
      mayTake~append(n)
    end
  end
  /* scopes */
  sc = m["scopes"]
  if \self~isMap(sc) then return self~bad("scopes must map each scope to a role")
  do k over sc~allIndexes
    if k~left(id~length + 1) \== id || "." then return self~bad("a scope must be" id || ".<name>:" k)
    role = sc[k]~string~upper
    if wordpos(role, .CmPluginManifest~ROLES) = 0 then return self~bad("scope" k "maps to an unknown role:" role)
    scopes[k] = role
  end
  /* data: stores, their residency */
  if m["data"] \== .nil then do
    dd = m["data"]
    if \self~isMap(dd) then return self~bad("data must be an object")
    if dd["stores"] \== .nil then do
      if \dd["stores"]~isA(.Array) then return self~bad("data.stores must be an array")
      do st over dd["stores"]
        if \self~isMap(st) then return self~bad("a store entry is not an object")
        n = self~str(st, "name")
        res = self~str(st, "residency")
        if \.CmPluginStore~goodName(n) then return self~bad("store name not allowed:" n)
        if wordpos(res, "ZONED NONE") = 0 then return self~bad("store residency must be ZONED or NONE:" n)
        stores[n] = res
      end
    end
  end
  if m["meters"] \== .nil then do
    if \m["meters"]~isA(.Array) then return self~bad("meters must be an array")
    do x over m["meters"]
      if self~isMap(x) then meters~put(self~str(x, "id"))
      else meters~put(x~string)
    end
  end
  if m["events"] \== .nil then do
    if \m["events"]~isA(.Array) then return self~bad("events must be an array")
    do x over m["events"]
      events~put(x~string)
    end
  end
  if m["doors"] \== .nil then do
    if \m["doors"]~isA(.Array) then return self~bad("doors must be an array")
  end
  /* tools */
  if \m["tools"]~isA(.Array) then return self~bad("tools must be an array")
  seen = .set~new
  do t over m["tools"]
    why = self~tool(t, seen)
    if why \== "" then return self~bad(why)
  end
  /* dev34 (DR01): the HTTP doors, after the tools, whose names they must not take */
  if m["doors"] \== .nil then do x over m["doors"]
    why = self~door(x, seen)
    if why \== "" then return self~bad(why)
  end
  /* dev40 (YN01): what waits for a person's yes */
  if m~hasIndex("approvals") then do
    why = self~approval(m["approvals"], seen)
    if why \== "" then return self~bad(why)
  end
  /* dev43 (PG01): a page for the person */
  if m~hasIndex("page") then do
    why = self~pageOf(m["page"])
    if why \== "" then return self~bad(why)
  end
  /* actions (the user channel) */
  if m["actions"] \== .nil then do
    if \m["actions"]~isA(.Array) then return self~bad("actions must be an array")
    do a over m["actions"]
      if \self~isMap(a) then return self~bad("an action entry is not an object")
      n = self~str(a, "name")
      if n~left(id~length + 1) \== id || "." then return self~bad("an action must be named" id || ".<verb>:" n)
      if seen~hasIndex(n) then return self~bad("action name used twice:" n)
      seen~put(n)
      d = .directory~new
      d["name"] = n
      d["method"] = self~str(a, "method")~upper
      d["scope"] = self~str(a, "scope")
      d["ticket"] = self~flag(a, "ticket")
      if \scopes~hasIndex(d["scope"]) then return self~bad("action" n "uses an undeclared scope:" d["scope"])
      if \.CmPluginManifest~goodMethod(d["method"]) then return self~bad("action" n "method must be a method name")
      actions~append(d)
    end
  end
  ok = .true
  return
unparsable:
  return self~bad("the manifest is not valid JSON")

::method calls
  /* dev34: what the gateway may call: the tools, then the doors */
  expose tools doors
  out = tools~section(1)
  out~appendAll(doors)
  return out

::method everyCall
  /* dev40: calls, and those of the person's page, which are on the web door only */
  expose approvals
  out = self~calls
  out~appendAll(approvals)
  return out

::method webCalls
  /* dev43 (PG09): what the web door may call: the approvals, and the tools that the plugin's page names */
  expose approvals page
  out = approvals~section(1)
  if page \== .nil then do n over page["tools"]~allIndexes~sort
    out~append(page["tools"][n])
  end
  return out

::constant PAGE_BYTES 1048576
::method pageOf private
  /* PG01: "" and the page is kept, or why the plugin is refused */
  expose files tools page
  use strict arg x
  if x == .nil then return "page must be an object"
  if \self~isMap(x) then return "page must be an object"
  do k over x~allIndexes
    if wordpos(k, "html files tools") = 0 then return "page field not known:" k
  end
  d = .directory~new
  d["files"] = .directory~new
  html = self~str(x, "html")
  if html~right(5) \== ".html" then return "page.html must name one .html file"
  names = .array~of(html)
  if x["files"] \== .nil then do
    if \x["files"]~isA(.Array) then return "page.files must be an array"
    if x["files"]~items > 32 then return "page.files names more than 32 files"
    do f over x["files"]
      if f == .nil then return "page.files holds something that is not a name"
      if \f~isA(.String) then return "page.files holds something that is not a name"
      n = f~string
      if n~right(4) \== ".css" & n~right(3) \== ".js" then return "page.files may name .css and .js files:" n~left(60)
      names~append(n)
    end
  end
  do n over names
    if d["files"]~hasIndex(n) then return "the page names a file twice:" n
    i = self~fileIndex(n)
    if i = 0 then return "a file of the page is not one of package.files:" n~left(60)
    d["files"][n] = files[i][2]
  end
  d["html"] = html
  if \x["tools"]~isA(.Array) then return "page.tools must be an array"
  if x["tools"]~items = 0 | x["tools"]~items > 64 then return "page.tools must name 1 to 64 tools"
  d["tools"] = .directory~new
  do n over x["tools"]
    if n == .nil then return "page.tools holds something that is not a name"
    if \n~isA(.String) then return "page.tools holds something that is not a name"
    t = .nil
    do y over tools
      if y["name"] == n~string then t = y
    end
    if t == .nil then return "page.tools names a tool that the plugin does not have:" n~string~left(60)
    if d["tools"]~hasIndex(n~string) then return "page.tools names a tool twice:" n
    d["tools"][n~string] = t
  end
  page = d
  return ""

::method approval private
  /* YN01: "" and the two calls are kept, or why the plugin is refused */
  expose id scopes approvals
  use strict arg x, seen
  if x == .nil then return "approvals must be an object"
  if \self~isMap(x) then return "approvals must be an object"
  do k over x~allIndexes
    if wordpos(k, "scope list answer") = 0 then return "approvals field not known:" k
  end
  scope = self~str(x, "scope")
  if \scopes~hasIndex(scope) then return "approvals uses an undeclared scope:" scope
  if scopes[scope] \== "USER" then return "approvals needs a scope for USER"
  taken = .set~new
  do t over self~calls
    taken~put(t["method"])
  end
  do pair over .array~of(.array~of("list", '{"type":"object","properties":{},"additionalProperties":false}', "READ"), -
                         .array~of("answer", '{"type":"object","properties":{"id":{"type":"string"},"answer":{"type":"string"}},"required":["id","answer"],"additionalProperties":false}', "WRITE"))
    d = .directory~new
    d["method"] = self~str(x, pair[1])~upper
    if \.CmPluginManifest~goodMethod(d["method"]) then return "approvals" pair[1] "must be a method name"
    if taken~hasIndex(d["method"]) then return "approvals" pair[1] "needs a method of its own:" d["method"]
    taken~put(d["method"])
    d["verb"] = "approval_" || pair[1]
    d["name"] = id || "." || d["verb"]
    if seen~hasIndex(d["name"]) then return "the name" d["name"] "is taken by a tool"
    seen~put(d["name"])
    d["scope"] = scope
    d["effect"] = pair[3]
    d["outside"] = .true      /* YN15: never charged */
    d["asks"] = .false
    d["untrusted"] = .true
    d["schema"] = .CmPluginSchema~new(.json~fromJson(pair[2]))
    if \d["schema"]~ok then return "approvals" pair[1] || ":" d["schema"]~problem
    if pair[1] == "list" then d["most"] = 15      /* YN11 */
    approvals~append(d)
  end
  return ""

::method outside private
  /* dev35 (EX01): work that goes on when the allowance is used up, and is never charged.  Tom decides: he signs
     the manifest's digest in plugins.book                                                                     */
  use strict arg x, d
  d["outside"] = .false
  d["asks"] = .false
  v = x["asks"]      /* dev36 (QA01): it may ask an LLM, on the customer's own key and within the customer's cap */
  if v \== .nil then do
    if \v~isA(.String) then return "asks must be LLM"
    if v \== "LLM" then return "asks must be LLM:" v~left(20)
    d["asks"] = .true
  end
  d["untrusted"] = .false
  v = x["content"]      /* dev38 (UC01): its answers hold text written by strangers */
  if v \== .nil then do
    if \v~isA(.String) then return "content must be UNTRUSTED"
    if v \== "UNTRUSTED" then return "content must be UNTRUSTED:" v~left(20)
    d["untrusted"] = .true
  end
  v = x["allowance"]
  if v == .nil then return ""
  if \v~isA(.String) then return "allowance must be OUTSIDE"
  if v \== "OUTSIDE" then return "allowance must be OUTSIDE:" v~left(20)
  d["outside"] = .true
  if d["asks"] then return "cannot ask an LLM and be outside the allowance"
  return ""

::constant DOOR_VERBS "GET POST PUT PATCH DELETE"
::constant DOOR_FORBIDDEN "authorization proxy-authorization cookie set-cookie host connection keep-alive transfer-encoding te trailer upgrade content-length content-type expect origin referer strict-transport-security content-security-policy x-content-type-options www-authenticate proxy-authenticate server date idempotency-key"
::constant DOOR_SCHEMA '{"type":"object","properties":{"verb":{"type":"string"},"path":{"type":"string"},"query":{"type":"string"},"headers":{"type":"string"},"body":{"type":"string"}},"required":["verb","path","query","headers","body"],"additionalProperties":false}'

::method door private
  /* DR01: "" and the door is kept, or why the plugin is refused */
  expose id scopes doors otherDoors
  use strict arg x, seen
  if \self~isMap(x) then return "a door entry is not an object"
  auth = self~str(x, "auth")
  if wordpos(auth, "SESSION BEARER INDEXED NONE") > 0 then do
    otherDoors~append(auth self~str(x, "path"))      /* the contract's other kinds: recorded, not opened yet */
    return ""
  end
  if auth \== "PROGRAM" then return "door auth must be PROGRAM, SESSION, BEARER, INDEXED or NONE:" auth
  do k over x~allIndexes
    if wordpos(k, "auth name path method handler maxBytes scope effect requestHeaders responseHeaders allowance asks content") = 0 then return "door field not known:" k
  end
  n = self~str(x, "name")
  if n == "" | n~length > 32 | n~verify("abcdefghijklmnopqrstuvwxyz0123456789_") > 0 then return "a door name is 1 to 32 lower-case letters, digits or _:" n
  d = .directory~new
  d["name"] = id || ".door_" || n
  d["verb"] = "door_" || n
  if seen~hasIndex(d["name"]) then return "door name used twice, or taken by a tool:" n
  seen~put(d["name"])
  p = self~str(x, "path")
  parse var p "/api/" word "/" rest
  if p \== "/api/" || word || "/" | rest \== "" | word~length < 2 | word~length > 32 | word~verify("abcdefghijklmnopqrstuvwxyz0123456789-") > 0 then return "door" n "path must be /api/WORD/:" p
  do o over doors
    if o["path"] == p then return "door" n "path is used twice:" p
  end
  d["path"] = p
  many = x["method"]
  if many == .nil then return "door" n "has no HTTP method"
  if \many~isA(.Array) then many = .array~of(many)
  v = ""
  do w over many
    if wordpos(w~string, self~DOOR_VERBS) = 0 | wordpos(w~string, v) > 0 then return "door" n "HTTP method not allowed:" w~string
    v = v w~string
  end
  if v == "" then return "door" n "has no HTTP method"
  d["verbs"] = v~strip
  d["method"] = self~str(x, "handler")~upper
  if \.CmPluginManifest~goodMethod(d["method"]) then return "door" n "handler must be a method name"
  d["maxBytes"] = 65536
  if x["maxBytes"] \== .nil then do
    b = x["maxBytes"]~string
    if \datatype(b, "W") then return "door" n "maxBytes must be a whole number"
    if b < 0 | b > 65536 then return "door" n "maxBytes must be from 0 to 65536"
    d["maxBytes"] = b + 0
  end
  d["scope"] = self~str(x, "scope")
  if \scopes~hasIndex(d["scope"]) then return "door" n "uses an undeclared scope:" d["scope"]
  d["effect"] = self~str(x, "effect")
  if wordpos(d["effect"], "READ WRITE DESTRUCTIVE") = 0 then return "door" n "effect must be READ, WRITE or DESTRUCTIVE"
  if scopes[d["scope"]] == "READONLY" & d["effect"] \== "READ" then return "door" n "is not READ but its scope maps to READONLY"
  do k over .array~of("requestHeaders", "responseHeaders")
    names = .array~new
    if x[k] \== .nil then do
      if \x[k]~isA(.Array) then return "door" n k "must be an array"
      do h over x[k]
        h = h~string
        if h == "" | h~length > 64 | h~verify("abcdefghijklmnopqrstuvwxyz0123456789-") > 0 then return "door" n "header must be a lower-case name:" h
        if wordpos(h, self~DOOR_FORBIDDEN) > 0 | h~left(15) == "access-control-" | h~left(12) == "x-cornerman-" then return "door" n "header not allowed:" h
        if names~index(h) == .nil then names~append(h)
      end
    end
    if names~items > 16 then return "door" n "names more than 16 headers"
    d[k] = names
  end
  why = self~outside(x, d)
  if why \== "" then return "door" n why
  d["schema"] = .CmPluginSchema~new(.json~fromJson(self~DOOR_SCHEMA))
  doors~append(d)
  return ""

::method tool private
  expose id scopes tools
  use strict arg t, seen
  if \self~isMap(t) then return "a tool entry is not an object"
  do k over t~allIndexes
    if wordpos(k, "name title description inputSchema outputSchema method scope effect idempotent long asOf ticket allowance asks content") = 0 then return "tool field not known:" k
  end
  n = self~str(t, "name")
  if n~left(id~length + 1) \== id || "." then return "a tool must be named" id || ".<verb>:" n
  verb = n~substr(id~length + 2)
  if verb == "" | verb~verify("abcdefghijklmnopqrstuvwxyz0123456789_") > 0 | verb~left(1)~verify("abcdefghijklmnopqrstuvwxyz") > 0 then return "tool verb must be lower-case letters, digits and _:" n
  if seen~hasIndex(n) then return "tool name used twice:" n
  seen~put(n)
  /* PL12: a tool never needs the user's own hand; that is an action */
  if self~flag(t, "ticket") then return "tool" n "declares ticket: true; a ticketed step is an action, not a tool"
  d = .directory~new
  d["name"] = n
  d["verb"] = verb
  d["title"] = self~str(t, "title")
  d["description"] = self~str(t, "description")
  if d["title"] == "" | d["description"] == "" then return "tool" n "needs a title and a description"
  d["method"] = self~str(t, "method")~upper
  if \.CmPluginManifest~goodMethod(d["method"]) then return "tool" n "method must be a method name"
  d["scope"] = self~str(t, "scope")
  if \scopes~hasIndex(d["scope"]) then return "tool" n "uses an undeclared scope:" d["scope"]
  d["effect"] = self~str(t, "effect")
  if wordpos(d["effect"], "READ WRITE DESTRUCTIVE") = 0 then return "tool" n "effect must be READ, WRITE or DESTRUCTIVE"
  if scopes[d["scope"]] == "READONLY" & d["effect"] \== "READ" then return "tool" n "is not READ but its scope maps to READONLY"
  if t["idempotent"] == .nil then return "tool" n "must say idempotent: true or false"
  d["idempotent"] = self~flag(t, "idempotent")
  d["long"] = self~flag(t, "long")
  if d["long"] then return "tool" n "is long; jobs are not in this core yet (dev24)"
  d["asOf"] = self~flag(t, "asOf")
  why = self~outside(t, d)
  if why \== "" then return "tool" n why
  sch = .CmPluginSchema~new(t["inputSchema"])
  if \sch~ok then return "tool" n || ":" sch~problem
  d["schema"] = sch
  d["outputSchema"] = .nil
  if d["untrusted"] & t["outputSchema"] \== .nil then return "tool" n "cannot have an outputSchema and UNTRUSTED content: the core adds its mark to the answer"
  if t["outputSchema"] \== .nil then d["outputSchema"] = .CmJsonRaw~new(.CmJson~canon(t["outputSchema"], .true))
  tools~append(d)
  return ""

::method bad private
  expose ok problem
  use strict arg why
  ok = .false
  problem = why
  return .false

::method str private
  use strict arg m, k
  v = m[k]
  if v == .nil then return ""
  if v~isA(.Collection) then return ""
  return v~string

::method isMap private
  use strict arg v
  if v == .nil then return .false
  return v~isA(.MapCollection)

::method flag private
  use strict arg m, k
  v = m[k]
  if v == .nil then return .false
  if v~isA(.JSONBoolean) then return v~value
  return .false

::method fileIndex
  expose files
  use strict arg path
  do i = 1 to files~items
    if files[i][1] == path then return i
  end
  return 0

::method goodId class
  use strict arg id
  if id~length < 2 | id~length > 16 then return .false
  if id~left(1)~verify("abcdefghijklmnopqrstuvwxyz") > 0 then return .false
  return id~verify("abcdefghijklmnopqrstuvwxyz0123456789") = 0

::method goodVersion class
  use strict arg v
  parse var v base "-dev" n
  if v~pos("-") > 0 & \datatype(n, "W") then return .false
  parse var base a "." b
  return datatype(a, "W") & datatype(b, "W") & base == a || "." || b

::method goodPath class
  /* a plain relative path inside the plugin's folder */
  use strict arg p
  if p == "" | p~length > 128 then return .false
  if p~left(1) == "/" | p~pos("\") > 0 | p~pos("..") > 0 | p~pos("//") > 0 then return .false
  return p~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-./") = 0

::method goodMethod class
  use strict arg m
  if m == "" | m~length > 40 then return .false
  if m~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ") > 0 then return .false
  return m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") = 0

/* ------------------------------------------------------------------ */
::class CmPluginBook public
/* Tom's plugins.book, signed with zone.key like zone.book and
   services.book (Tom, 21 Dec 2026 15:11: the same book key):
     CORNERMAN-PLUGIN-BOOK 1
     PLUGIN id=echo version=0.1 manifest=<sha256> dir=echo default=ON
     MAC <HMAC-SHA-512 of the lines above, LF-joined, under zone.key>    */
::method module_version class
  return "0.1-dev23"
::method module_lastChanged class
  return "2026-12-21"
::attribute ok get
::attribute problem get
::attribute entries get         /* array of directories, in id order */
::attribute digest get

::method init
  expose ok problem entries digest
  use strict arg file, keyFile
  numeric digits 20
  ok = .false
  problem = ""
  entries = .array~new
  digest = ""
  signal on syntax name broken
  if \.File~new(keyFile)~exists then return self~fail("no zone.key")
  if \.File~new(file)~exists then return self~fail("no plugins.book")
  key = linein(keyFile)~strip
  call stream keyFile, "c", "close"
  lines = .stream~new(file)~arrayIn
  do while lines~items > 0
    if lines[lines~items]~strip <> "" then leave
    lines~delete(lines~items)
  end
  if lines~items < 2 then return self~fail("plugins.book is empty")
  last = lines[lines~items]
  if last~word(1) \== "MAC" then return self~fail("plugins.book has no MAC line")
  body = lines~section(1, lines~items - 1)~makeString("L", "0a"x)
  if \.HMACSHA512~verify(key, body, last~word(2)~lower) then return self~fail("plugins.book MAC does not verify")
  if lines[1]~space \== "CORNERMAN-PLUGIN-BOOK 1" then return self~fail("plugins.book header")
  digest = .SHA256~new(body)~digest~lower
  ids = .directory~new
  do i = 2 to lines~items - 1
    l = lines[i]~strip
    if l == "" | l~left(1) == "#" then iterate
    if l~word(1) \== "PLUGIN" then return self~fail("line" i || ": unknown kind" l~word(1))
    d = .directory~new
    do w over l~subword(2)~makeArray(" ")
      parse var w k "=" v
      d[k] = v
    end
    do k over .array~of("id", "version", "manifest", "dir", "default")
      if d[k] == .nil then return self~fail("line" i || ": no" k)
    end
    if ids~hasIndex(d["id"]) then return self~fail("line" i || ": plugin listed twice:" d["id"])
    if wordpos(d["default"], "ON OFF") = 0 then return self~fail("line" i || ": default must be ON or OFF")
    if \.CmPluginManifest~goodPath(d["dir"]) then return self~fail("line" i || ": dir not allowed")
    ids[d["id"]] = .true
    entries~append(d)
  end
  ok = .true
  return
broken:
  return self~fail("plugins.book does not parse:" condition("O")["MESSAGE"])

::method fail private
  expose ok problem
  use strict arg why
  ok = .false
  problem = why
  return .false

::method signText class
  /* the signed book's text for body lines (the operator tool and tests) */
  use strict arg bodyLines, keyHex
  body = bodyLines~makeString("L", "0a"x)
  return body || "0a"x || "MAC" .HMACSHA512~digest(keyHex, body) || "0a"x

/* ------------------------------------------------------------------ */
::class CmPluginSource public
/* PL03 and the guard: a plugin file is directives only. Its first token
   past comments and blank lines must be a directive, and its ::requires
   may name only its own pinned files or an estate class by bare name.   */
::method module_version class
  return "0.1-dev23"
::method module_lastChanged class
  return "2026-12-21"

::method problem class
  use strict arg text, manifest
  inBlock = 0
  first = .true
  do line over text~makeArray("0a"x)
    line = line~strip("T", "0d"x)
    rest = line
    /* strip comments, nesting as ooRexx nests them */
    out = ""
    i = 1
    do while i <= rest~length
      two = rest~substr(i, 2)
      if inBlock > 0 then do
        if two == "*/" then do
          inBlock = inBlock - 1
          i = i + 2
          iterate
        end
        if two == "/*" then do
          inBlock = inBlock + 1
          i = i + 2
          iterate
        end
        i = i + 1
        iterate
      end
      if two == "/*" then do
        inBlock = inBlock + 1
        i = i + 2
        iterate
      end
      if two == "--" then leave
      out = out || rest~subchar(i)
      i = i + 1
    end
    t = out~strip
    if t == "" then iterate
    if first then do
      first = .false
      if t~left(2) \== "::" then return "a plugin file must hold directives only; it begins with:" t~left(40)
    end
    if t~left(2) == "::" & t~word(1)~upper == "::REQUIRES" then do
      parse var t . target rest2
      target = target~strip~strip("B", '"')~strip("B", "'")
      if rest2~upper~pos("LIBRARY") > 0 then return "a plugin may not load a native library:" target
      if target~pos("/") > 0 | target~pos("\") > 0 then do
        if manifest~fileIndex(target) = 0 then return "::requires names a path that is not one of the plugin's files:" target
      end
    end
  end
  return ""

/* ------------------------------------------------------------------ */
::class CmPluginGuard public
/* The Security Manager on a CORE_MI plugin's packages: no shell (PL10), no
   external routine, no dynamic ::requires, no .local or .environment
   lookup (the service's objects are not discoverable). Not a sandbox:
   see the file header.                                                  */
::method module_version class
  return "0.1-dev44"
::method module_lastChanged class
  return "2026-12-28"
::attribute refused get
::method init
  expose refused
  refused = .array~new
::method command
  expose refused
  use arg info
  refused~append("COMMAND" info~command)
  raise syntax 98.948 array("COMMAND refused: a Cornerman plugin runs no shell", .CmFault~fixed("98.948 COMMAND refused: a Cornerman plugin runs no shell"))      /* dev44: the log may say this */
::method call
  expose refused
  use arg info
  refused~append("CALL" info~name)
  raise syntax 98.948 array("external call refused in a Cornerman plugin:" info~name)
::method requires
  expose refused
  use arg info
  refused~append("REQUIRES" info~name)
  raise syntax 98.948 array("a Cornerman plugin loads no package at run time")
::method local
  use arg info
  if info~name == "ENDOFLINE" then return 0
  raise syntax 98.948 array(".local is not open to a Cornerman plugin:" info~name)
::method environment
  use arg info
  if info~name == "ENDOFLINE" then return 0
  raise syntax 98.948 array(".environment is not open to a Cornerman plugin:" info~name)
::method unknown
  return 0

/* ------------------------------------------------------------------ */
::class CmPluginStore public
/* One plugin's named store for one tenant: key -> text. Files under
   <root>/<tenant>/<plugin>/<store>/, one per key, named by the key's
   SHA-256. A plugin reaches it only through its context (PL08).          */
::method module_version class
  return "0.1-dev36"
::method module_lastChanged class
  return "2026-12-24"
::attribute name get
::method init
  expose dir name clock registry
  use strict arg dir, name, clock, registry = .nil
  if dir~right(1) \== .File~separator then dir = dir || .File~separator

::method safeTenant class
  /* a tenant id as the core's brokers accept one */
  use strict arg id
  if id == "" | id~length > 64 then return .false
  return id~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0

::method goodName class
  use strict arg n
  if n == "" | n~length > 32 then return .false
  if n~left(1)~verify("abcdefghijklmnopqrstuvwxyz") > 0 then return .false
  return n~verify("abcdefghijklmnopqrstuvwxyz0123456789_") = 0

::method fileOf private
  expose dir
  use strict arg key
  return dir || .SHA256~new(key)~digest~lower || ".e"

::method put
  expose dir clock
  use strict arg key, text
  if self~waits then return .false      /* dev36 (QA07): this pass is thrown away */
  if key~length = 0 | key~length > 512 then return .false
  if \.CmJson~utf8(key) | \.CmJson~utf8(text) then return .false
  if \.CmFs~makeDirs(dir~strip("T", .File~separator)) then return .false
  f = self~fileOf(key)
  tmp = f || ".tmp"
  call SysFileDelete tmp
  s = .stream~new(tmp)
  s~open("write replace")
  s~charOut("CMSTORE/1" key~c2x .CmPluginContext~rfc3339(clock~now) || "0a"x || text)
  s~close
  call SysFileDelete f
  return .File~new(tmp)~renameTo(.File~new(f))

::method get
  use strict arg key
  f = self~fileOf(key)
  e = self~read(f)
  if e == .nil then return .nil
  return e["value"]

::method waits private
  expose registry
  if registry == .nil then return .false
  return registry~waits

::method remove
  use strict arg key
  if self~waits then return .false
  return SysFileDelete(self~fileOf(key)) = 0

::method entries
  /* every entry: directories with key, value, written (RFC 3339 UTC) */
  expose dir
  out = .array~new
  call SysFileTree dir || "*.e", "f.", "FO"
  do i = 1 to f.0
    e = self~read(f.i)
    if e \== .nil then out~append(e)
  end
  return out~sortWith(.CmEntryOrder~new)

::method read private
  use strict arg f
  if \.File~new(f)~exists then return .nil
  s = .stream~new(f)
  s~open("read")
  all = s~charIn(1, s~chars)
  s~close
  parse var all head "0a"x value
  parse var head magic khex written
  if magic \== "CMSTORE/1" then return .nil
  d = .directory~new
  d["key"] = khex~x2c
  d["value"] = value
  d["written"] = written
  return d

::class CmEntryOrder
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-21"
::method compare
  use strict arg a, b
  if a["key"] << b["key"] then return -1
  if a["key"] >> b["key"] then return 1
  return 0

/* ------------------------------------------------------------------ */
::class CmPluginContext public
/* What a plugin method gets (design 2.5): who is calling, the request's own
   identifier, the clock, a log, its own stores for this tenant, meters,
   Record events and declared capabilities. No gateway, raw request, key,
   other plugin's store, other tenant or shell.                           */
::method module_version class
  return "0.1-dev45"
::method module_lastChanged class
  return "2026-12-31"
::attribute pluginId get
::attribute tenant get
::attribute account get
::attribute requestId get
::method init
  expose registry manifest pluginId tenant account requestId clock root acc
  use strict arg registry, manifest, acc, requestId, clock, root
  pluginId = manifest~id
  tenant = acc~TENANT
  account = acc~ACCOUNT

::method rfc3339 class
  use strict arg dt
  return dt~toTimeZone(0)~isoDate~left(19) || "Z"

::method now
  expose clock
  return .CmPluginContext~rfc3339(clock~now)

::method log
  expose registry pluginId
  use strict arg text
  registry~logLine("[cornerman." || pluginId || "]" text)
  return .true

::method store
  /* PL08: only a store this plugin declared, only for this tenant */
  expose manifest root tenant pluginId clock registry
  use strict arg name
  if \manifest~stores~hasIndex(name) then return .nil
  if \.CmPluginStore~safeTenant(tenant) then return .nil
  sep = .File~separator
  return .CmPluginStore~new(root || sep || tenant || sep || pluginId || sep || name, name, clock, registry)

::method meter
  expose manifest registry pluginId tenant requestId
  use strict arg meterId, quantity
  return registry~metered(tenant, manifest, meterId, quantity, requestId)

::method record
  expose manifest registry pluginId tenant requestId
  use strict arg eventType, digestText = ""
  if \manifest~events~hasIndex(eventType) then return .false
  /* Record carries digests, never content */
  return registry~journal(tenant, "EVENT" pluginId eventType .SHA256~new(digestText)~digest~lower requestId)

::method limits
  /* dev38: the operator's numbers for this plugin and tenant, by name; the plugin counts, the operator decides */
  expose registry pluginId tenant
  return registry~limitsFor(pluginId, tenant)

::method ask
  /* dev36: a question to an LLM: question, prompt, and if wanted provider, model, maxOutputTokens.
     Answers a directory with state ANSWERED (text, by), NONE (why, detail) or WAIT: see CornermanAsk.cls   */
  expose registry
  use strict arg q
  a = registry~asker
  if a == .nil then do
    d = .directory~new
    d["state"] = "NONE"
    d["why"] = "OFF"
    d["detail"] = "nothing here asks questions"
    d["text"] = ""
    d["by"] = ""
    return d
  end
  return a~ask(q)

::method call
  /* dev43 (EX01): the provider gets a context of its own, made by the registry; this one is never handed over */
  expose registry manifest acc requestId
  use strict arg capability, args = (.directory~new)
  return registry~callCapability(manifest, capability, args, acc, requestId)

::method tool
  /* dev42 (PT03): a tool that requires.tools names, for the same person.  The same key again is the same call.  On WAIT the
     plugin asks for whatever else it needs and answers anything: the core throws that pass away and runs it again */
  expose registry manifest acc requestId
  use strict arg name, args, key
  return registry~useTool(manifest, acc, requestId, name, args, key)

::method hasTool
  /* dev45 (PT14): .true when a tool of requires.tools or requires.tools_optional could be used now */
  expose registry manifest
  use strict arg name
  return registry~toolThere(manifest, name)

::method seal
  /* dev42 (SL01): the core's mark for a text of this plugin and tenant; "" where the core is not here */
  expose registry pluginId tenant
  use strict arg text
  return registry~sealMark(pluginId, tenant, text)
::method sealHolds
  expose registry pluginId tenant
  use strict arg text, mark
  return registry~sealHolds(pluginId, tenant, text, mark)

/* ------------------------------------------------------------------ */
::class CmPluginBinding public
/* Built by the trusted factory per account and plugin; the surface holds
   it. It never holds a credential.                                       */
::method module_version class
  return "0.1-dev40"
::method module_lastChanged class
  return "2026-12-25"
::attribute manifest get
::attribute account get
::method init
  expose registry manifest account
  use strict arg registry, manifest, account
::method contextFor
  /* values: the tool's fields, then requestId, then caller */
  expose registry manifest account
  use strict arg values
  rid = ""
  if values~items >= 2 then rid = values[values~items - 1]
  if rid == .nil then rid = ""
  return registry~contextFor(manifest, account, rid)
::method remoteCall
  /* dev38: this surface's plugin runs in its own MI */
  expose registry manifest account
  use strict arg method, requestId, values
  return registry~remoteCall(manifest, account, method, requestId, values)
::method argsFor
  expose manifest
  use strict arg toolName, values
  out = .directory~new
  do t over manifest~everyCall
    if t["name"] \== toolName then iterate
    f = t["schema"]~fields
    do i = 1 to f~items
      if i > values~items then leave
      v = values[i]
      if v == .nil then iterate
      if v \== "" | t~hasIndex("verbs") then out[f[i]] = v      /* dev34: a door gets each of its fields, also an empty one */
    end
  end
  return out

/* ------------------------------------------------------------------ */
::class CmPluginAnswer public
/* dev25 (Claude (Opus 5.6); TV01, TV02): a plugin's answer as canonical JSON
   text and back. Only data goes in: strings, CmJsonNum, CmJsonBool,
   JSONBoolean, CmJsonRaw, .nil, arrays and maps of them.                 */
::method module_version class
  return "0.1-dev25"
::method module_lastChanged class
  return "2026-12-21"
::constant LIMIT 1048576

::method encode class
  use strict arg value
  self~checkData(value, 0)
  text = .CmJson~canon(value)
  if \.CmJson~utf8(text) then raise syntax 88.900 array("the answer holds text that is not UTF-8")
  if text~length > self~LIMIT then raise syntax 88.900 array("the answer is" text~length "bytes of JSON; the limit is" self~LIMIT)
  return text

::method checkData class private
  use strict arg v, depth
  if depth > 16 then raise syntax 88.900 array("the answer is nested more than 16 deep")
  if v == .nil then return
  if v~isA(.String) | v~isA(.CmJsonBool) | v~isA(.JSONBoolean) | v~isA(.CmJsonRaw) then return
  if v~isA(.CmJsonNum) then do
    if \.CmJson~isNumber(v~text~string) then raise syntax 88.900 array("a CmJsonNum does not hold a JSON number")
    return
  end
  if v~isA(.Array) then do
    do x over v
      self~checkData(x, depth + 1)
    end
    return
  end
  if v~isA(.MapCollection) then do
    do k over v~allIndexes
      if \k~isA(.String) then raise syntax 88.900 array("a map in the answer has a key that is not text")
      self~checkData(v[k], depth + 1)
    end
    return
  end
  raise syntax 88.900 array("the answer holds an object that is not data:" v~class~id)

::method decode class
  use strict arg text
  return self~typed(.CmJson~parse(text))

::method typed class private
  /* json.cls gives a number as a plain String and a string as JsonString */
  use strict arg v
  if v == .nil then return .nil
  if v~isA(.Array) then do
    out = .array~new
    do i = 1 to v~items
      if v[i] == .nil then out[i] = .nil
      else out[i] = self~typed(v[i])
    end
    return out
  end
  if v~isA(.MapCollection) then do
    out = .directory~new
    do k over v~allIndexes
      out[k] = self~typed(v[k])
    end
    return out
  end
  if v~class == .String then return .CmJsonNum~new(v)
  return v

/* ------------------------------------------------------------------ */
::class CmPluginSurface public subclass AlchemyObject
/* The superclass of every plugin surface. Its business methods are
   PROTECTED and are reached only through the doors (PL06). module_version
   and module_lastChanged are class methods: the surface registry refuses
   any public instance method.                                            */
::method module_version class
  return "0.1-dev25"
::method module_lastChanged class
  return "2026-12-21"
::method init
  expose binding
  use strict arg sealer, capabilities, binding
  self~init:super(surfaceMetadata("Cornerman plugin" binding~manifest~id binding~manifest~version), sealer, capabilities)

::method context private
  expose binding
  use strict arg values
  return binding~contextFor(values)

::method toolArgs private
  expose binding
  use strict arg toolName, values
  return binding~argsFor(toolName, values)

::method ok private
  /* dev25: as one JSON text, so numbers, true and false and long lists
     cross the dispatcher, which passes plain strings and 4096 values     */
  use strict arg value = .nil, code = "OK"
  signal on syntax name refused
  d = .directory~new
  d["cornerman/json"] = .CmPluginAnswer~encode(value)
  return projected(.WireUIResult~success(d, code))
refused:
  return projected(.WireUIResult~failure("INTERNAL", "ANSWER_REFUSED" condition("A")~makeString("L", " ")))

::method failed private
  use strict arg code, detail = ""
  return projected(.WireUIResult~failure(code, detail))

/* ------------------------------------------------------------------ */
::class CmPluginErrors public
/* The core's fixed error codes (design 6.3; PM08). Plugins may add detail,
   never codes.                                                           */
::method module_version class
  return "0.1-dev33"
::method module_lastChanged class
  return "2026-12-23"
::constant CODES "INVALID_ARGUMENT NOT_ENTITLED NOT_ENABLED REFUSED_SCOPE REFUSED_ZONE NEEDS_WEB CONFLICT NOT_FOUND RATE_LIMITED PLUGIN_UNAVAILABLE SUSPENDED INTERRUPTED ALLOWANCE_USED ALLOWANCE_UNAVAILABLE INTERNAL"
::constant RETRYABLE "RATE_LIMITED PLUGIN_UNAVAILABLE INTERRUPTED"

::method map class
  /* a door's or a method's code into the core's list; the original code is
     kept in the detail when it is not in the list                         */
  use strict arg code
  c = code~string~upper
  if wordpos(c, .CmPluginErrors~CODES) > 0 then return c
  select
    when wordpos(c, "METHOD_DENIED ACCESS_DENIED UNAUTHENTICATED AUTHENTICATION_REQUIRED") > 0 then return "REFUSED_SCOPE"
    when c == "ZONE_DENIED" then return "REFUSED_ZONE"
    when wordpos(c, "UNKNOWN_ACTION UNKNOWN_OPERATION UNKNOWN_TOOL") > 0 then return "NOT_FOUND"
    when wordpos(c, "INVALID_ARGUMENTS BAD_ARGUMENTS") > 0 then return "INVALID_ARGUMENT"
    when wordpos(c, "DRAINING STANDBY FENCED BUSY_SNAPSHOT AUTHORITY_UNAVAILABLE BUSY") > 0 then return "PLUGIN_UNAVAILABLE"
    otherwise return "INTERNAL"
  end

::method body class
  use strict arg code, plugin, detail, requestId
  c = .CmPluginErrors~map(code)
  d = .directory~new
  d["code"] = .JsonString~new(c)
  d["plugin"] = .JsonString~new(plugin)
  if wordpos(c, .CmPluginErrors~RETRYABLE) > 0 then d["retryable"] = .CmJsonBool~true
  else d["retryable"] = .CmJsonBool~false
  det = detail~string
  if c \== code~string~upper then det = code~string~upper || ":" det
  d["detail"] = .JsonString~new(det~strip)
  d["requestId"] = .JsonString~new(requestId)
  return d

/* ------------------------------------------------------------------ */
::class CmPluginRegistry public
/* The core's plugin registry (design 3): Tom's book, the manifests checked
   as data, the packages loaded under the guard, their states, company
   enablement, entitlement, client tool profiles, the catalogue, export and
   erase.                                                                 */
::method module_version class
  return "0.1-dev45"
::method module_lastChanged class
  return "2026-12-31"
::attribute problem get
::attribute stateRoot get
::method book
  expose bookObj
  return bookObj

::method init
  expose root stateRoot clock logSink states reasons manifests classes defaults order bookObj problem guards
  use strict arg root, clock, logSink
  sep = .File~separator
  stateRoot = root || sep || "plugins_state"
  states = .directory~new
  reasons = .directory~new
  manifests = .directory~new
  classes = .directory~new
  defaults = .directory~new
  order = .array~new
  bookObj = .nil
  problem = ""
  guards = .array~new

::method logLine
  expose logSink
  use strict arg text
  if logSink \== .nil then logSink~logLine(text)
  return .true

::method load
  /* bookFile, keyFile: <secrets>/plugins.book and zone.key; pluginsRoot:
     the folder holding each plugin's dir. Answers the number loaded.      */
  expose states reasons manifests classes defaults order bookObj problem
  use strict arg bookFile, keyFile, pluginsRoot
  numeric digits 20
  sep = .File~separator
  if pluginsRoot~right(1) \== sep then pluginsRoot = pluginsRoot || sep
  if \.File~new(bookFile)~exists then do
    problem = "no plugins.book: no plugins"
    self~refuseStrays(pluginsRoot, .set~new, "not loaded: there is no plugins.book")
    return 0
  end
  bookObj = .CmPluginBook~new(bookFile, keyFile)
  if \bookObj~ok then do
    /* PL01: nothing in a book that does not verify is loaded */
    problem = bookObj~problem
    self~logLine("plugins BOOK_REFUSED:" problem)
    self~refuseStrays(pluginsRoot, .set~new, "not loaded:" problem)
    return 0
  end
  listed = .set~new
  do e over bookObj~entries
    listed~put(e["dir"])
  end
  /* PL01: a plugin folder the signed book does not list is shown REFUSED */
  ids = .set~new
  do e over bookObj~entries
    ids~put(e["id"])
  end
  self~refuseStrays(pluginsRoot, listed, "not in plugins.book", ids)
  self~logLine("plugins: book" bookObj~digest~left(16) "entries" bookObj~entries~items)
  /* pass 1: every manifest, as data only (PL02, PL03, PL04, PL12) */
  do e over bookObj~entries
    id = e["id"]
    order~append(id)
    defaults[id] = e["default"]
    m = .CmPluginManifest~new(pluginsRoot || e["dir"] || sep || "cornerman.plugin.json")
    if m~sha256 \== e["manifest"]~lower then do
      self~refuse(id, "the manifest's sha256" m~sha256~left(16) "differs from plugins.book's" e["manifest"]~left(16))
      iterate
    end
    if \m~ok then do
      self~refuse(id, m~problem)
      iterate
    end
    if m~id \== id then do
      self~refuse(id, "the manifest's id is" m~id)
      iterate
    end
    if m~version \== e["version"] then do
      self~refuse(id, "the manifest's version" m~version "is not the book's" e["version"])
      iterate
    end
    why = self~ownMiProblem(m)      /* dev38 (OM11) */
    if why \== "" then do
      self~refuse(id, why)
      iterate
    end
    why = self~checkFiles(m)
    if why \== "" then do
      self~refuse(id, why)
      iterate
    end
    /* dev34 (DR01): a path under /api/ belongs to one plugin */
    do d over m~doors
      other = self~doorByPath(d["path"])
      if other \== .nil then why = "door path" d["path"] "is already plugin" other[1]~id || "'s"
    end
    if why == "" then why = self~keepPage(m)      /* dev43 (PG02) */
    if why \== "" then do
      self~refuse(id, why)
      iterate
    end
    manifests[id] = m
    states[id] = "CHECKED"
  end
  /* pass 2: uses against exports (PL09); repeated until nothing changes */
  changed = .true
  do while changed
    changed = .false
    do id over order
      if states[id] \== "CHECKED" then iterate
      do u over manifests[id]~uses
        why = self~usesProblem(u[1], u[2])
        if why \== "" then do
          self~refuse(id, why)
          changed = .true
          leave
        end
      end
      if states[id] \== "CHECKED" then iterate
      do n over manifests[id]~takes      /* dev42 (PT02) */
        why = self~takesProblem(n)
        if why \== "" then do
          self~refuse(id, why)
          changed = .true
          leave
        end
      end
    end
  end
  /* pass 3: the code, under the guard; the surface's methods (PL05) */
  n = 0
  do id over order
    if states[id] \== "CHECKED" then iterate
    why = self~loadCode(manifests[id])
    if why \== "" then do
      self~refuse(id, why)
      iterate
    end
    states[id] = "AVAILABLE"
    reasons[id] = ""
    n = n + 1
    m = manifests[id]
    if m~placement == "OWN_MI" then do      /* dev38 (OM03) */
      why = self~remote~problemOf(id)
      if why \== "" then do
        states[id] = "DEGRADED"
        reasons[id] = why
        self~logLine("plugins:" id "is not available:" why)
      end
      else self~logLine("plugins:" id "runs in its own MI; none of its code is loaded here")
    end
    self~logLine("plugins: loaded" id m~version "tools" m~tools~items "architect" m~architect "coder" m~coder)
    do d over m~doors
      self~logLine("plugins: door" id d["path"] d["verbs"])
    end
    do t over m~calls
      if t["outside"] then self~logLine("plugins:" t["name"] "is outside the allowance: never charged, and it goes on when nothing is left")
      if t["asks"] then self~logLine("plugins:" t["name"] "may ask an LLM, on the person's own key and within the person's cap")
    end
    do o over m~otherDoors
      self~logLine("plugins: door" id o "is recorded; this core does not open doors of that kind")
    end
  end
  return n

/* ---- dev38: plugins in their own MI (CornermanRemote.cls, CornermanHost.cls) ---- */
::attribute links set             /* a CmPluginLinks, or .nil: the operator's limits */
::method remote
  expose remote
  if \var("REMOTE") then return .nil
  return remote
::method "remote="
  expose remote
  use strict arg remote

::method ownMiProblem private
  use strict arg m
  if m~placement \== "OWN_MI" then return ""
  if self~remote == .nil then return "placement OWN_MI is not run by this program"
  if m~uses~items > 0 | m~exports~items > 0 then return "a plugin in its own MI cannot have uses or exports yet"
  if m~usesTools then return "a plugin in its own MI cannot use another plugin's tools yet"
  do t over m~calls
    if t["asks"] then return t["name"] "asks an LLM; a plugin in its own MI cannot do that yet"
  end
  return ""

::method ownMi
  /* the ids of the admitted plugins that run in their own MI */
  out = .array~new
  do m over self~available
    if m~placement == "OWN_MI" then out~append(m~id)
  end
  return out

::method remoteCall
  /* what became of the call so far: state ANSWERED, NONE (detail) or WAIT */
  use strict arg m, acc, method, requestId, values
  a = self~asker
  if a == .nil | self~remote == .nil then do
    d = .directory~new
    d["state"] = "NONE"
    d["detail"] = "this node cannot call the plugin now"
    return d
  end
  return a~remote(self~remote, m, method, requestId, values)

::method limitsFor
  expose links hostLimits
  use strict arg id, tenant
  if var("HOSTLIMITS") then if hostLimits~hasIndex(tenant) then return hostLimits[tenant]~copy
  if var("LINKS") then if links \== .nil then return links~limitsOf(id, tenant)
  return .directory~new

::method setLimits
  /* the host: the numbers that came with the call */
  expose hostLimits
  use strict arg id, tenant, d
  if \var("HOSTLIMITS") then hostLimits = .directory~new
  if hostLimits~items > 4096 then hostLimits~empty
  hostLimits[tenant] = d

::method loadPinned
  /* the host (OH01): one plugin whose manifest hash the operator gave; the same checks and the same guard as in the core.
     "" or why not */
  expose states reasons manifests defaults order
  use strict arg pluginsRoot, dir, id, sha
  sep = .File~separator
  if pluginsRoot~right(1) \== sep then pluginsRoot = pluginsRoot || sep
  if dir~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") > 0 | dir~left(1) == "." then return "dir is not a folder name"
  m = .CmPluginManifest~new(pluginsRoot || dir || sep || "cornerman.plugin.json")
  if m~sha256 \== sha~lower then return "the manifest's sha256 is not the one in the config"
  if \m~ok then return m~problem
  if m~id \== id then return "the manifest's id is" m~id
  if m~placement \== "OWN_MI" then return "the manifest's placement is not OWN_MI"
  if m~uses~items > 0 | m~exports~items > 0 then return "a plugin in its own MI cannot have uses or exports yet"
  if m~usesTools then return "a plugin in its own MI cannot use another plugin's tools yet"
  why = self~checkFiles(m)
  if why \== "" then return why
  order~append(id)
  defaults[id] = "ON"
  manifests[id] = m
  states[id] = "CHECKED"
  why = self~loadCode(m, .true)
  if why \== "" then do
    self~refuse(id, why)
    return why
  end
  states[id] = "AVAILABLE"
  reasons[id] = ""
  return ""

::method refuseStrays private
  /* every folder under the plugins root that the book does not list */
  expose order
  use strict arg pluginsRoot, listed, why, ids = (.set~new)
  sep = .File~separator
  if \.File~new(pluginsRoot)~exists then return
  call SysFileTree pluginsRoot || "*", "d.", "DO"
  names = .array~new
  do i = 1 to d.0
    names~append(filespec("name", d.i))
  end
  do n over names~sort
    if listed~hasIndex(n) then iterate
    if ids~hasIndex(n) then do
      /* dev38: a folder left over, named like a plugin that the book loads from another folder.  Shown as a plugin of
         its own it was there twice, and the front doors could not be assembled */
      self~logLine("plugins: the folder" n "is not in plugins.book and is not used; plugin" n "is in another folder")
      iterate
    end
    order~append(n)
    self~refuse(n, why)
  end

::method refuse private
  expose states reasons manifests
  use strict arg id, why
  states[id] = "REFUSED"
  reasons[id] = why
  manifests~remove(id)
  self~logLine("plugins: REFUSED" id || ":" why)

::method checkFiles private
  use strict arg m
  return self~class~packageProblem(m)

::method keepPage private
  /* dev43 (PG02): the bytes of the page as they were checked; the disk is not read again */
  expose pageBytes
  use strict arg m
  if m~page == .nil then return ""
  if \var("PAGEBYTES") then pageBytes = .directory~new
  sep = .File~separator
  kept = .directory~new
  sum = 0
  do n over m~page["files"]~allIndexes
    s = .stream~new(m~dir || n~changeStr("/", sep))
    s~open("read")
    text = s~charIn(1, s~chars)
    s~close
    if .SHA256~new(text)~digest~lower \== m~page["files"][n] then return "a package file's sha256 differs from the manifest:" n
    if \.CmJson~utf8(text) then return "a file of the page is not UTF-8 text:" n
    sum = sum + text~length
    kept[n] = text
  end
  if sum > .CmPluginManifest~PAGE_BYTES then return "the page is over" .CmPluginManifest~PAGE_BYTES "bytes"
  pageBytes[m~id] = kept
  return ""

::method pageFile
  /* the bytes, or .nil: only of a plugin that runs here */
  expose pageBytes states
  use strict arg id, name
  if \var("PAGEBYTES") then return .nil
  if states[id] \== "AVAILABLE" then return .nil
  if \pageBytes~hasIndex(id) then return .nil
  return pageBytes[id][name]

::method packageProblem class
  /* dev24: "" when every file the manifest pins is there, unlinked, of the
     pinned sha256 and directives only; the loader and the operator's book
     tool (BP04) read the same check                                      */
  use strict arg m
  sep = .File~separator
  do f over m~files
    path = m~dir || f[1]~changeStr("/", sep)
    if \.File~new(path)~exists then return "a package file is missing:" f[1]
    if SysIsFileLink(path) then return "a package file is a link:" f[1]
    s = .stream~new(path)
    s~open("read")
    text = s~charIn(1, s~chars)
    s~close
    if .SHA256~new(text)~digest~lower \== f[2] then return "a package file's sha256 differs from the manifest:" f[1]
    if f[1]~right(4)~lower == ".cls" | f[1]~right(4)~lower == ".rex" then do
      why = .CmPluginSource~problem(text, m)
      if why \== "" then return f[1] || ":" why
    end
  end
  return ""

::method toolThere
  /* dev45 (PT14): could a use of this tool be carried now?  It carries nothing */
  use strict arg userManifest, name
  name = name~string
  if self~asker == .nil | self~remote == .nil then return .false
  if \userManifest~takes~hasItem(name) & \userManifest~mayTake~hasItem(name) then return .false
  if self~takesProblem(name) \== "" then return .false
  return self~stateOf(name~makeArray(".")[1]) == "AVAILABLE"

::method takesProblem private
  /* dev42 (PT02): a tool that this plugin uses must be there, in a plugin with its own MI, and ask no LLM */
  expose states manifests
  use strict arg name
  parse var name provider "." .
  if states[provider] \== "CHECKED" & states[provider] \== "AVAILABLE" & states[provider] \== "DEGRADED" then return "uses the tool" name "but plugin" provider "is not loaded"
  m = manifests[provider]
  if m~placement \== "OWN_MI" then return "uses the tool" name "but" provider "does not run in its own MI; a plugin in the core exports instead"
  do t over m~tools
    if t["name"] \== name then iterate
    if t["asks"] then return "uses the tool" name "which asks an LLM"
    return ""
  end
  return "uses the tool" name "which" provider "does not have"

::method usesProblem private
  expose states manifests
  use strict arg cap, major
  parse var cap provider "." .
  if states[provider] \== "CHECKED" & states[provider] \== "AVAILABLE" then return "uses" cap || "@" || major "but plugin" provider "is not loaded"
  x = manifests[provider]~exports[cap]
  if x == .nil then return "uses" cap || "@" || major "but" provider "does not export it"
  if x[1] \= major then return "uses" cap || "@" || major "but" provider "exports major" x[1]
  return ""

::method loadCode private
  expose classes guards
  use strict arg m, here = .false
  if m~placement == "OWN_MI" & \here then do      /* dev38 (OM01): a surface made from the manifest, and no code */
    classes[m~id] = self~remote~surfaceFor(m)
    return ""
  end
  sep = .File~separator
  signal on syntax name broken
  pkg = .Package~new(m~dir || m~main~changeStr("/", sep))
  g = .CmPluginGuard~new
  guards~append(g)
  do p over self~pluginPackages(pkg, m)
    p~setSecurityManager(g)
  end
  cls = pkg~findClass(m~surface)
  if cls == .nil then return "the surface class" m~surface "is not in" m~main
  if \cls~isSubclassOf(.CmPluginSurface) then return "the surface class must subclass CmPluginSurface"
  do t over m~everyCall
    meth = self~methodOf(cls, t["method"])
    if meth == .nil then return "tool" t["name"] || ": no method" t["method"] "on" m~surface
    if \meth~isProtected then return "tool" t["name"] || ": method" t["method"] "is not PROTECTED"
  end
  /* an export is a class method of the surface: it serves the capability
     for whichever account's context it is given                          */
  do x over m~exports~allIndexes
    if \cls~hasMethod(m~exports[x][2]) then return "export" x || ": no class method" m~exports[x][2]
  end
  classes[m~id] = cls
  return ""
broken:
  return "the package does not load:" condition("O")["MESSAGE"]

::method methodOf private
  /* the surface's own instance method, or .nil */
  use strict arg cls, name
  signal on syntax name none
  return cls~method(name)
none:
  return .nil

::method pluginPackages private
  /* the main package and every package it loaded from the plugin's folder */
  use strict arg pkg, m
  out = .array~of(pkg)
  do p over pkg~importedPackages
    if p~name~pos(m~dir) = 1 then out~append(p)
  end
  return out

::method guardRefusals
  expose guards
  n = 0
  do g over guards
    n = n + g~refused~items
  end
  return n

/* ---- what the core reads ---- */
::method available
  /* the manifests of the plugins that load, in book order */
  expose order states manifests
  out = .array~new
  do id over order
    if states[id] == "AVAILABLE" | states[id] == "DEGRADED" then out~append(manifests[id])
  end
  return out

::method surfaceClass
  expose classes
  use strict arg id
  return classes[id]

::method stateOf
  expose states
  use strict arg id
  s = states[id]
  if s == .nil then return "UNKNOWN"
  return s

::method reasonOf
  expose reasons
  use strict arg id
  r = reasons[id]
  if r == .nil then return ""
  return r

::method list
  /* the operator's view: id version state reason credits */
  expose order states reasons manifests
  out = .array~new
  do id over order
    d = .directory~new
    d["id"] = id
    d["state"] = states[id]
    d["reason"] = reasons[id]
    m = manifests[id]
    if m \== .nil then do
      d["version"] = m~version
      d["architect"] = m~architect
      d["coder"] = m~coder
    end
    out~append(d)
  end
  return out

::method setState
  /* operator: DEGRADED with a reason, or back to AVAILABLE (PL13) */
  expose states reasons
  use strict arg id, state, why = ""
  if states[id] \== "AVAILABLE" & states[id] \== "DEGRADED" then return .false
  if wordpos(state, "AVAILABLE DEGRADED") = 0 then return .false
  states[id] = state
  reasons[id] = why
  self~logLine("plugins:" id state why)
  return .true

::method withPage
  /* dev43 (PG11): the plugins that have a page and run now */
  expose manifests order states
  out = .array~new
  do id over order
    if states[id] \== "AVAILABLE" then iterate
    if manifests[id]~page \== .nil then out~append(manifests[id])
  end
  return out

::method opOf class
  use strict arg pluginId, verb
  return "PLUGIN." || pluginId~upper || "." || verb~upper

::method toolByOp
  /* .array~of(manifest, tool) for a PLUGIN.<ID>.<VERB> operation, or .nil */
  expose manifests
  use strict arg op
  parse value op~upper with "PLUGIN." pid "." verb
  if pid == "" | verb == "" then return .nil
  m = manifests[pid~lower]
  if m == .nil then return .nil
  do t over m~tools
    if t["verb"]~upper == verb then return .array~of(m, t)
  end
  return .nil

::method doorByPath
  /* dev34 (DR06): .array~of(manifest, door) for a request path, or .nil */
  expose manifests order states
  use strict arg path
  parse var path "/api/" word "/" .
  if path~left(5) \== "/api/" | word == "" then return .nil
  want = "/api/" || word || "/"
  if path~left(want~length) \== want then return .nil
  do pid over order
    m = manifests[pid]
    if m == .nil then iterate
    if states[pid] == "REFUSED" then iterate
    do d over m~doors
      if d["path"] == want then return .array~of(m, d)
    end
  end
  return .nil

::method asking
  /* dev36: the plugins with a tool or a door that may ask an LLM */
  out = .array~new
  do m over self~available
    do t over m~calls
      if t["asks"] then do
        out~append(m)
        leave
      end
    end
  end
  return out

/* dev36: the question desk of the service, and what a pass that waits may not do (QA07) */
::method asker
  expose asker
  if \var("ASKER") then return .nil
  return asker
::method "asker="
  expose asker
  use strict arg asker
::method waits
  a = self~asker
  if a == .nil then return .false
  return a~pending

::method withApprovals
  /* dev40: the available plugins in which something can wait for a person */
  out = .array~new
  do m over self~available
    if m~approvals~items > 0 then out~append(m)
  end
  return out

::method withDoors
  /* the ids of the available plugins that have a door */
  out = .array~new
  do m over self~available
    if m~doors~items > 0 then out~append(m~id)
  end
  return out

::method toolByName
  expose manifests
  use strict arg name
  parse var name pid "." .
  m = manifests[pid]
  if m == .nil then return .nil
  do t over m~tools
    if t["name"] == name then return .array~of(m, t)
  end
  return .nil

::method actionByName
  expose manifests
  use strict arg name
  parse var name pid "." .
  m = manifests[pid]
  if m == .nil then return .nil
  do a over m~actions
    if a["name"] == name then return .array~of(m, a)
  end
  return .nil

/* ---- company enablement (PL14), entitlement and tool profiles (PM01) ---- */
::method fileText private
  use strict arg f
  if \.File~new(f)~exists then return .nil
  s = .stream~new(f)
  s~open("read")
  t = s~charIn(1, s~chars)
  s~close
  return t~strip

::method writeFileText private
  use strict arg f, text
  d = filespec("location", f)
  if \.CmFs~makeDirs(d~strip("T", .File~separator)) then return .false
  call SysFileDelete f
  s = .stream~new(f)
  s~open("write replace")
  s~charOut(text)
  s~close
  return .true

::method enabledFor
  /* a company's choice, or the book's default; "" for no company */
  expose defaults stateRoot
  use strict arg companyId, id
  if defaults[id] == .nil then return .false
  if companyId == "" then return defaults[id] == "ON"
  sep = .File~separator
  t = self~fileText(stateRoot || sep || "company" || sep || companyId~c2x || sep || id)
  if t == .nil then return defaults[id] == "ON"
  return t == "ON"

::method setEnabled
  /* the company admin's switch: off always; on only for a plugin the book
     loads on this node (PL14)                                            */
  expose stateRoot states
  use strict arg companyId, id, on
  if companyId == "" then return .false
  if \.CmPluginManifest~goodId(id) then return .false
  if on & states[id] \== "AVAILABLE" & states[id] \== "DEGRADED" then return .false
  sep = .File~separator
  v = "OFF"
  if on then v = "ON"
  ok = self~writeFileText(stateRoot || sep || "company" || sep || companyId~c2x || sep || id, v)
  self~logLine("plugins: company" companyId~c2x~left(16) id v)
  return ok

::method entitled
  /* no billing yet: entitled unless the operator has said otherwise */
  expose stateRoot
  use strict arg tenant, id
  sep = .File~separator
  t = self~fileText(stateRoot || sep || "entitlement" || sep || tenant || sep || id)
  if t == .nil then return .true
  return t == "YES"

::method setEntitled
  expose stateRoot
  use strict arg tenant, id, yes
  if \.CmPluginStore~safeTenant(tenant) | \.CmPluginManifest~goodId(id) then return .false
  sep = .File~separator
  v = "NO"
  if yes then v = "YES"
  return self~writeFileText(stateRoot || sep || "entitlement" || sep || tenant || sep || id, v)

::method profileOf
  /* the plugins a client sees: "*" or ids */
  expose stateRoot
  use strict arg tenant, clientId
  if clientId == "" then return "*"
  sep = .File~separator
  t = self~fileText(stateRoot || sep || "profiles" || sep || tenant || sep || .SHA256~new(clientId)~digest~lower)
  if t == .nil then return "*"
  return t

::method setProfile
  expose stateRoot
  use strict arg tenant, clientId, ids
  if \.CmPluginStore~safeTenant(tenant) | clientId == "" then return .false
  if ids \== "*" then do w over ids~makeArray(" ")
    if \.CmPluginManifest~goodId(w) then return .false
  end
  sep = .File~separator
  return self~writeFileText(stateRoot || sep || "profiles" || sep || tenant || sep || .SHA256~new(clientId)~digest~lower, ids~space)

::method visible
  /* PM01, PM02: may this caller see and call plugin id? "" or the code */
  expose states
  use strict arg view, id
  if states[id] \== "AVAILABLE" & states[id] \== "DEGRADED" then return "NOT_FOUND"
  if \self~entitled(view["tenant"], id) then return "NOT_ENTITLED"
  if \self~enabledFor(view["company"], id) then return "NOT_ENABLED"
  p = self~profileOf(view["tenant"], view["client"])
  if p \== "*" then if wordpos(id, p) = 0 then return "NOT_FOUND"
  return ""

::method toolVisible
  /* a tool by its scope's role: READONLY callers see READONLY scopes only */
  use strict arg view, m, t
  why = self~visible(view, m~id)
  if why \== "" then return why
  if view["role"] == "READONLY" & m~scopes[t["scope"]] \== "READONLY" then return "REFUSED_SCOPE"
  return ""

::method toolRecord
  /* the MCP tool object (canonical keys); annotations from effect (PM04) */
  use strict arg m, t
  d = .directory~new
  d["name"] = .JsonString~new(t["name"])
  d["title"] = .JsonString~new(t["title"])
  d["description"] = .JsonString~new(t["description"])
  d["inputSchema"] = t["schema"]~canonical
  if t["outputSchema"] \== .nil then d["outputSchema"] = t["outputSchema"]
  d["annotations"] = .CmPluginRegistry~annotations(t["effect"], t["idempotent"])
  if t["untrusted"] then d["annotations"]["openWorldHint"] = .CmJsonBool~true      /* dev38 (UC03) */
  meta = .directory~new
  meta["cornerman/plugin"] = .JsonString~new(m~id || "@" || m~version)
  meta["cornerman/asOf"] = .CmPluginRegistry~bool(t["asOf"])
  d["_meta"] = meta
  return d

::method annotations class
  use strict arg effect, idempotent
  a = .directory~new
  a["readOnlyHint"] = .CmPluginRegistry~bool(effect == "READ")
  a["destructiveHint"] = .CmPluginRegistry~bool(effect == "DESTRUCTIVE")
  a["idempotentHint"] = .CmPluginRegistry~bool(idempotent)
  return a

::method bool class
  use strict arg v
  if v then return .CmJsonBool~true
  return .CmJsonBool~false

/* ---- the context, the journal, capabilities ---- */
/* ---- dev42: a plugin uses a tool of another plugin, in its own MI (PT03-PT09) ---- */
::method useTool
  /* a directory: state ANSWERED with ok and value, or with ok, code and detail; WAIT; or NONE with why and detail */
  expose logSink
  use strict arg userManifest, acc, requestId, name, args, key
  out = .directory~new
  out["state"] = "NONE"
  out["ok"] = .false
  do k over .array~of("why", "code", "detail")
    out[k] = ""
  end
  out["value"] = .nil
  if self~asker == .nil | self~remote == .nil then return self~notUsed(out, "OFF", "no tool of another plugin can be used here")
  name = name~string
  if \userManifest~takes~hasItem(name) then do      /* dev45 (PT13): a tool that is used only when it is there */
    if \userManifest~mayTake~hasItem(name) then return self~notUsed(out, "NOT_DECLARED", "requires.tools does not name" name~left(60))
    why = self~takesProblem(name)
    if why \== "" then return self~notUsed(out, "NOT_THERE", why)
  end
  key = key~string
  if key == "" | key~length > 200 then return self~notUsed(out, "INVALID_ARGUMENT", "a use of a tool needs a key of 1 to 200 characters")
  if \args~isA(.MapCollection) then return self~notUsed(out, "INVALID_ARGUMENT", "arguments must be an object")
  tt = self~toolByName(name)
  m = tt[1]
  t = tt[2]
  if self~stateOf(m~id) \== "AVAILABLE" then return self~notUsed(out, "PLUGIN_UNAVAILABLE", "plugin" m~id "is" self~stateOf(m~id) || ":" self~reasonOf(m~id))
  why = self~toolVisible(logSink~viewFor(acc, ""), m, t)
  if why \== "" then return self~notUsed(out, why, "tool" name "is not open to this account")
  given = t["schema"]~typed(args)
  why = t["schema"]~validate(given)
  if why \== "" then return self~notUsed(out, "INVALID_ARGUMENT", why)
  values = .array~new
  do f over t["schema"]~fields
    v = given[f]
    if v == .nil then values~append("")
    else if v~isA(.JSONBoolean) then do
      if v~value then values~append("true")
      else values~append("false")
    end
    else values~append(v~string)
  end
  nl = "0a"x
  inner = "U" || .SHA256~new(acc~TENANT || nl || acc~ACCOUNT || nl || userManifest~id || nl || key)~digest~upper~left(32)
  values~append(inner)
  values~append("")
  d = self~asker~remote(self~remote, m, t["method"], inner, values, name)
  if d["state"] == "WAIT" then do
    out["state"] = "WAIT"
    return out
  end
  if d["state"] \== "ANSWERED" then return self~notUsed(out, "PLUGIN_UNAVAILABLE", d["detail"])
  out["state"] = "ANSWERED"
  if \d["ok"] then do
    out["code"] = d["code"]
    out["detail"] = d["text"]
    return out
  end
  signal on syntax name refused
  v = .CmPluginAnswer~decode(d["value"])
  text = .CmPluginAnswer~encode(v)
  signal off syntax
  if self~asker~firstUse(d) then do x over d["meters"]
    if \self~metered(acc~TENANT, m, x[1], x[2], requestId) then self~logLine("plugins:" m~id "a meter that the manifest does not have was not counted:" x[1]~left(40))
  end
  out["ok"] = .true
  out["value"] = v
  return out
refused:
  self~logLine("plugins:" m~id "an answer to" userManifest~id "was not in order")
  out["code"] = "INTERNAL"
  out["detail"] = "the other plugin's answer could not be used"
  return out

::method notUsed private
  use strict arg out, why, detail
  out["why"] = why
  out["detail"] = detail
  return out

/* ---- dev42: the core's mark under a plugin's record (SL01-SL04) ---- */
::method "sealer="
  expose sealer
  use strict arg sealer
::method sealMark
  expose sealer
  use strict arg pluginId, tenant, text
  if \var("SEALER") then return ""
  return sealer~pluginMark(pluginId, tenant, text)
::method sealHolds
  expose sealer
  use strict arg pluginId, tenant, text, mark
  if \var("SEALER") then return .false
  return sealer~pluginMarkHolds(pluginId, tenant, text, mark)

::method contextFor
  expose root clock
  use strict arg m, acc, requestId
  sep = .File~separator
  return .CmPluginContext~new(self, m, acc, requestId, clock, root || sep || "plugins_data")

::method journal
  /* per tenant, hash-chained, digests and counts only (until Record) */
  expose root clock keptLines
  use strict arg tenant, text
  if \.CmPluginStore~safeTenant(tenant) then return .false
  if var("KEPTLINES") then if keptLines \== .nil then do      /* dev36 (QA07): written when the pass stands */
    keptLines~append(.array~of(tenant, text))
    return .true
  end
  sep = .File~separator
  f = root || sep || "plugins_data" || sep || tenant || sep || "_journal.log"
  prev = copies("0", 64)
  if .File~new(f)~exists then do
    s = .stream~new(f)
    lines = s~arrayIn
    s~close
    if lines~items > 0 then prev = lines[lines~items]~word(1)
  end
  line = .CmPluginContext~rfc3339(clock~now) text
  h = .SHA256~new(prev || "0a"x || line)~digest~lower
  if \.CmFs~makeDirs(filespec("location", f)~strip("T", sep)) then return .false
  return .CmFs~appendLine(f, h line)

::method keepLines
  /* dev36: from now on journal lines wait for endLines */
  expose keptLines
  keptLines = .array~new
::method endLines
  /* stands: write them, else forget them */
  expose keptLines
  use strict arg stands
  if \var("KEPTLINES") then return
  k = keptLines
  keptLines = .nil
  if k == .nil | \stands then return
  do l over k
    x = self~journal(l[1], l[2])
  end

/* ---- dev33 (AL09-AL11): the facts of one request, for the core's allowance ---- */
::method beginFacts
  expose facts
  use strict arg requestId
  if \var("FACTS") then facts = .directory~new
  facts[requestId] = .array~new

::method manifestOf
  expose manifests
  use strict arg id
  return manifests[id]

::method takeFacts
  /* the facts of a request, once */
  expose facts
  use strict arg requestId
  if \var("FACTS") then return .array~new
  a = facts~remove(requestId)
  if a == .nil then return .array~new
  return a

::method metered
  /* a plugin's meter: a journal line, and a fact when the core counts this request */
  expose facts callees
  use strict arg tenant, m, meterId, quantity, requestId
  who = m
  if \who~meters~hasIndex(meterId) then do
    /* a provider's export method runs with its user's context: its own meters count too */
    if \var("CALLEES") then return .false
    if callees~items = 0 then return .false
    who = callees[callees~items]
    if \who~meters~hasIndex(meterId) then return .false
  end
  if \datatype(quantity, "W") then return .false
  if quantity < 0 then return .false
  if var("FACTS") then if facts~hasIndex(requestId) then facts[requestId]~append(.array~of(.CmPluginRegistry~factName(who~id, meterId), quantity + 0))
  return self~journal(tenant, "METER" who~id meterId quantity requestId)

::method factName class
  /* the fact's name in the rate card: the meter id, with the plugin's id before it when it is not there */
  use strict arg id, meterId
  n = meterId~upper
  if n~left(id~length + 1) \== id~upper || "." then n = id~upper || "." || n
  return n

::method callCapability
  /* a declared use only; the provider's export method, for the same account
     and request, with the provider's own context (dev43: EX01-EX03)      */
  expose manifests classes callees
  use strict arg userManifest, capability, args, acc, requestId
  ok = .false
  do u over userManifest~uses
    if u[1] == capability then ok = .true
  end
  if \ok then return .WireUIResult~failure("REFUSED_SCOPE", "capability not declared in uses:" capability)
  parse var capability provider "." .
  m = manifests[provider]
  if m == .nil then return .WireUIResult~failure("PLUGIN_UNAVAILABLE", "provider not loaded:" provider)
  x = m~exports[capability]
  if x == .nil then return .WireUIResult~failure("NOT_FOUND", "not exported:" capability)
  if \var("CALLEES") then callees = .array~new
  depth = callees~items
  if depth >= 8 then return .WireUIResult~failure("CONFLICT", "exports call each other more than 8 deep:" capability)
  callees~append(m)
  signal on syntax name broken
  r = classes[provider]~send(x[2], self~contextFor(m, acc, requestId), args)
  call unwind callees, depth
  return r
broken:
  call unwind callees, depth
  raise propagate

/* ---- export and erase (PL15) ---- */
::method export
  /* every plugin store of a tenant, as UTF-8 JSON in one ZIP */
  expose root clock order manifests
  use strict arg tenant, zipFile
  numeric digits 20
  if \.CmPluginStore~safeTenant(tenant) then return "INVALID_ARGUMENT"
  sep = .File~separator
  work = zipFile || ".work"
  x = .CmFs~removeTree(work)
  if \.CmFs~makeDirs(work) then return "EXPORT_WRITE"
  now = .CmPluginContext~rfc3339(clock~now)
  do id over order
    m = manifests[id]
    if m == .nil then iterate
    do name over m~stores~allIndexes~sort
      st = .CmPluginStore~new(root || sep || "plugins_data" || sep || tenant || sep || id || sep || name, name, clock)
      entries = .array~new
      do e over st~entries
        d = .directory~new
        d["key"] = .JsonString~new(e["key"])
        d["value"] = .JsonString~new(e["value"])
        d["written"] = .JsonString~new(e["written"])
        entries~append(d)
      end
      doc = .directory~new
      doc["plugin"] = .JsonString~new(id || "@" || m~version)
      doc["store"] = .JsonString~new(name)
      doc["tenant"] = .JsonString~new(tenant)
      doc["exportedAt"] = .JsonString~new(now)
      doc["entries"] = entries
      if \.CmFs~makeDirs(work || sep || id) then return "EXPORT_WRITE"
      f = work || sep || id || sep || name || ".json"
      s = .stream~new(f)
      s~open("write replace")
      s~charOut(.CmJson~canon(doc) || "0a"x)
      s~close
    end
  end
  code = .CmArchive~write(work, zipFile)
  x = .CmFs~removeTree(work)
  self~logLine("plugins: export tenant" tenant code)
  return code

::method erase
  /* every plugin store of a tenant; answers the number of stores removed */
  expose root stateRoot order
  use strict arg tenant
  if \.CmPluginStore~safeTenant(tenant) then return -1
  sep = .File~separator
  d = root || sep || "plugins_data" || sep || tenant
  n = 0
  if .File~new(d)~exists then do
    call SysFileTree d || sep || "*", "s.", "DO"
    n = s.0
    x = .CmFs~removeTree(d)
  end
  do k over .array~of("entitlement", "profiles")
    x = .CmFs~removeTree(stateRoot || sep || k || sep || tenant)
  end
  self~logLine("plugins: erase tenant" tenant "plugin folders" n)
  do id over self~ownMi      /* dev42 (PD03) */
    self~logLine("WARN plugins:" id "runs in its own MI: what it keeps for tenant" tenant "is not erased by this")
  end
  return n

::routine unwind
  /* dev33: back to the depth before a capability call */
  use strict arg stack, depth
  do while stack~items > depth
    stack~delete(stack~items)
  end
  return
