/* AdExchange.cls - ldifde and csvde: the directory as a file, out and in.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.

   What scripts stumble over is kept:
   - an export as it is cannot be read in again: it holds attributes that only
     the directory itself writes. -m leaves those out
   - a file comes in one entry after the other. At the first error it stops,
     and what came before stays. -k goes on after the harmless ones
   - csvde only adds: it changes nothing and deletes nothing
   - no password travels without protection; ldifde has -h for that
   - a modify in an LDIF file ends with a line "-"
   What the programs print is after the real ones. The name of a refusal is
   that of LDAP; the numbers of the server are not made up here. */
::options digits 20

::class AdExchange subclass AdDsTools public
::constant module_version "0.1-dev46"
::constant module_lastChanged "2027-01-01"
::method natives; return "ldifde csvde"
::method cmdlets; return .directory~new
::method unmodelled; return ""
::method refuses; return .false
::method family; return "adds"
::method text; use strict arg shell, o; return .nil
/* what only the directory writes: -m leaves it out */
::constant OWN "objectguid objectsid pwdlastset samaccounttype primarygroupid memberof badpwdcount lastlogon lastlogontimestamp logoncount lockouttime usncreated usnchanged whencreated whenchanged distinguishedname name cn ou objectcategory instancetype accountexpires iscriticalsystemobject admincount"
/* worked out when they are asked for, or no attribute of the directory at all:
   the guard against deletion is a right, and no file has the rights */
::constant WORKEDOUT "msds-userpasswordexpirytimecomputed msds-resultantpso msds-principalname msds-sitename msds-isgc msds-isrodc protectedfromaccidentaldeletion tokengroups"
::constant BINARY "objectguid objectsid"
::constant HARMLESS "19 20 32 65 68"        /* the results that -k goes past */
::method runPiped; use strict arg shell, exe, words, input; return self~runNative(shell, exe, words)
::method runNative
  use strict arg shell, exe, words
  shell~exitOf(0); o = .directory~new; o["c"] = .array~new; i = 1
  do while i <= words~items
    w = words[i]; i = i + 1; k = w~substr(2)~lower
    if wordpos(w~left(1), "- /") = 0 then return self~syntax(shell, "Bad argument '"w"'")
    if wordpos(k, "i k m n g v u h x y e") > 0 then do; o[k] = .true; iterate; end
    if wordpos(k, "a b j q") > 0 then shell~nm(exe "-"k)
    if wordpos(k, "f s t d r p l o c") = 0 then return self~syntax(shell, "Bad argument '"w"'")
    if i > words~items then return self~syntax(shell, "A value is missing for '"w"'")
    v = words[i]; i = i + 1
    if k <> "c" then do; o[k] = v; iterate; end
    if exe = "csvde" then shell~nm("csvde -c")
    if i > words~items then return self~syntax(shell, "-c takes two texts")
    o["c"]~append(.array~of(v, words[i])); i = i + 1
  end
  if \o~hasIndex("f") then return self~syntax(shell, "-f is missing: the name of the file")
  if exe = "csvde", o~hasIndex("h") then return self~syntax(shell, "Bad argument '-h'")
  server = ""; if o~hasIndex("s") then server = o["s"]; port = 389; if o~hasIndex("h") then port = 9389
  if o~hasIndex("t") then do; if wordpos(o["t"], "389 3268") = 0 then shell~nm(exe "-t" o["t"]); if o["t"] = 3268 then server = server":3268"; end
  link = self~client~directory(port, server); name = server~changeStr(":3268", "")
  if link~isA(.String) then do
    if name = "" then name = "(null)"
    shell~fail("Connecting to """name""""); shell~fail("The connection cannot be established"); shell~fail("The error code is 8224"); shell~exitOf(1); return .array~new
  end
  if name = "" then do; c = self~client~controller~word(1); name = c; if c = "" then name = self~client~computer; if name~pos(".") = 0 then name = name"."self~client~dnsName; end
  out = .array~of("Connecting to """name"""", "Logging in as current user using SSPI")
  if o~hasIndex("i") then out~appendAll(self~comesIn(shell, exe, link, o)); else out~appendAll(self~goesOut(shell, exe, link, o))
  link~unbind; return out
::method syntax private
  use strict arg shell, why
  shell~fail("Invalid Parameters:" why); shell~exitOf(1); return .array~new
/* -c FROM TO: a text in place of another, everywhere. These words stand for the
   names of this directory */
::method swapped private
  use strict arg link, text, pairs
  if pairs~items = 0 then return text
  root = link~search("", "BASE")~value[1]~attributes
  do p over pairs
    do x = 1 to 2
      v = p[x]
      do n over .array~of("defaultNamingContext", "rootDomainNamingContext", "configurationNamingContext", "schemaNamingContext"); if v~caselessEquals("#"n) then v = root~first(n); end
      p[x] = v
    end
    text = text~caselessChangeStr(p[1], p[2])
  end
  return text

/* ------------------------------------------------------------ out */
::method goesOut private
  use strict arg shell, exe, link, o
  out = .array~of("Exporting directory to file" o["f"], "Searching for entries...")
  base = self~base; if o~hasIndex("t") then base = link~search("", "BASE")~value[1]~attributes~first("rootDomainNamingContext"); if o~hasIndex("d") then base = o["d"]
  f = "(objectClass=*)"; if o~hasIndex("r") then f = o["r"]; if f~left(1) <> "(" then f = "("f")"
  scope = "SUB"; if o~hasIndex("p") then do; at = wordpos(o["p"]~lower, "subtree onelevel base"); if at = 0 then do; out~append("The search scope '"o["p"]"' is not known."); shell~exitOf(1); return out; end; scope = word("SUB ONE BASE", at); end
  r = link~search(base, scope, f)
  if \r~ok then do; out~append("Search Failed"); out~append(self~named(r)); shell~exitOf(1); return out~~append("An error has occurred in the program"); end
  if r~value~items = 0 then return out~~append("No Entries found")~~append("")~~append("The command has completed successfully")
  /* an object after the one that holds it */
  rows = .array~new; do i = 1 to r~value~items; rows~append(right(.LdapDn~parse(r~value[i]~dn)~value~depth, 4) || right(i, 7)); end
  list = .array~new; do x over rows~sort; list~append(r~value[x~right(7)~strip]); end
  only = ""; if o~hasIndex("l") then only = o["l"]~translate(" ", ",")~lower~space; not = ""; if o~hasIndex("o") then not = o["o"]~translate(" ", ",")~lower~space; not = not self~WORKEDOUT
  if o~hasIndex("m") then not = not self~OWN; if o~hasIndex("n") then not = not self~BINARY
  keep = .array~new
  do e over list
    names = .array~new
    do n over e~attributes~names~sort
      if n = "objectclass" then iterate; if only <> "" then if wordpos(n, only) = 0 then iterate
      if wordpos(n, not) > 0 then iterate; names~append(n)
    end
    if only = "" | wordpos("objectclass", only) > 0 then if wordpos("objectclass", not) = 0 then names~insert("objectclass", .nil)
    keep~append(names)
  end
  if exe = "ldifde" then text = self~swapped(link, self~ldif(list, keep, o~hasIndex("m")), o["c"]); else text = self~csv(list, keep)
  shell~writeFile(o["f"], text~makeArray("0a"x), .false, "outfile", .nil)
  out~append("Writing out entries" || copies(".", min(60, list~items))); if exe = "csvde" then out~append("Export Completed. Post-processing in progress...")
  return out~~append(list~items "entries exported")~~append("")~~append("The command has completed successfully")
::method ldif private
  use strict arg list, keep, sam
  t = .mutableBuffer~new; last = .array~new; lf = "0a"x
  do i = 1 to list~items
    e = list[i]; t~append(self~folded("dn", e~dn)); t~append("changetype: add" || lf)
    do n over keep[i]
      /* with -m the members of a group come at the end: by then everybody is there */
      if sam, n = "member" then do; last~append(e); iterate; end
      do v over e~attributes~get(n); t~append(self~folded(.AdSchema~spelled(n), self~packed(n, v))); end
    end
    t~append(lf)
  end
  do e over last
    t~append(self~folded("dn", e~dn)); t~append("changetype: modify" || lf || "add: member" || lf)
    do v over e~attributes~get("member"); t~append(self~folded("member", v)); end; t~append("-" || lf || lf)
  end
  return t~string
/* what the directory holds as bytes */
::method packed private
  use strict arg n, v
  if n = "objectsid" then do
    parse var v "S-" one "-" two "-" rest; rest = rest~changeStr("-", " "); b = one~d2c || words(rest)~d2c || two~d2c(6)
    do j = 1 to words(rest); b = b || word(rest, j)~d2c(4)~reverse; end; return b
  end
  if n = "objectguid" then do; parse var v a "-" b "-" c "-" d "-" e; if (a || b || c || d || e)~datatype("X"), v~length = 36 then return a~x2c~reverse || b~x2c~reverse || c~x2c~reverse || (d || e)~x2c; end
  return v
/* name: value, in base64 when it needs that, and no line longer than 76 */
::method folded private
  use strict arg n, v
  plain = v~verify(xrange("20"x, "7e"x)) = 0; if plain, v <> "" then plain = pos(v~left(1), " :<") = 0 & v~right(1) <> " "
  if plain then line = n":" v; else line = n"::" v~encodeBase64
  out = line~left(min(76, line~length)) || "0a"x; line = line~substr(77)
  do while line <> ""; out = out || " " || line~left(min(75, line~length)) || "0a"x; line = line~substr(76); end
  return out
::method csv private
  use strict arg list, keep
  seen = .set~new; heads = .array~new; do names over keep; do n over names; if seen~hasIndex(n) then iterate; seen~put(n); heads~append(n); end; end
  t = .mutableBuffer~new; line = "DN"; do n over heads; if n <> "distinguishedname" then line = line || "," || .AdSchema~spelled(n); end; t~append(line || "0a"x)
  do i = 1 to list~items
    e = list[i]; line = self~cell(e~dn)
    do n over heads
      if n = "distinguishedname" then iterate; v = ""
      if keep[i]~hasItem(n) then do
        a = e~attributes~get(n); if n = "objectclass" then a = .array~of(a[a~items])          /* only the last */
        do x over a; if wordpos(n, self~BINARY) > 0 then x = "X'" || self~packed(n, x)~c2x~lower"'"; v = v || ";" || x~changeStr(";", "\;"); end; v = v~substr(2)
      end
      line = line || "," || self~cell(v)
    end
    t~append(line || "0a"x)
  end
  return t~string
::method cell private
  use strict arg v
  if v~verify(',"' || "0a"x, "M") = 0 then return v
  return '"' || v~changeStr('"', '""') || '"'

/* ------------------------------------------------------------ in */
/* a result by its name in LDAP */
::method named private
  use strict arg r
  d = r~detail; n = self~number(r)
  names = "1 Operations Error,10 Referral,16 No Such Attribute,17 Undefined Type,18 Inappropriate Matching,19 Constraint Violation,20 Attribute Or Value Exists,21 Invalid Syntax,32 No Such Object,34 Invalid DN Syntax,50 Insufficient Rights,53 Unwilling To Perform,64 Naming Violation,65 Object Class Violation,66 Not Allowed On Non-leaf,68 Already Exists"
  do x over names~makeArray(","); if x~word(1) = n then return x~subword(2); end
  return "Unwilling To Perform"
::method number private
  use strict arg r
  c = r~code; if c~abbrev("LDAP_RESULT_") then return c~substr(13)
  select
    when c~pos("NO_SUCH_OBJECT") > 0 then return 32
    when c~pos("EXISTS") > 0 then return 68
    when c~pos("ACCESS") > 0 then return 50
    when c~pos("SYNTAX") > 0 then return 21
    when c~pos("FILTER") > 0 then return 18
    otherwise return 53
  end
::method comesIn private
  use strict arg shell, exe, link, o
  out = .array~of("Importing directory from file """o["f"]""""); n = shell~pc~node(o["f"])
  if n == .nil then do; out~append("Unable to open the input file."); shell~exitOf(1); return out~~append("")~~append("An error has occurred in the program"); end
  text = n["data"]~changeStr("0d0a"x, "0a"x); good = 0; out~append("Loading entries."); passed = 0; code = 0
  if exe = "ldifde" then jobs = self~records(self~swapped(link, text, o["c"])); else jobs = self~rows(text)
  do j over jobs
    if j["wrong"] \== .nil then do; out~append(j["wrong"]); code = 1; leave; end
    r = self~load(link, j)
    if r~ok then do; good = good + 1; iterate; end
    if o~hasIndex("k") then if wordpos(self~number(r), self~HARMLESS) > 0 then do; passed = passed + 1; iterate; end
    out~append(word("Add Modify Delete Rename", wordpos(j["kind"], "add modify delete modrdn")) "error on entry starting on line" j["line"]":" self~named(r))
    out~append("The server side error is:" self~saying(r)); code = 1; leave
  end
  out~append(good word("entry entries", 1 + (good <> 1)) "modified successfully."); if passed > 0 & o~hasIndex("v") then out~append(passed "skipped because of -k.")
  shell~exitOf(code); out~append(""); if code = 0 then return out~~append("The command has completed successfully"); return out~~append("An error has occurred in the program")
/* one entry of the file, done */
::method load private
  use strict arg link, j
  select
    when j["kind"] = "add" then return link~add(.LdapEntry~new(j["dn"], j["set"]))
    when j["kind"] = "delete" then return link~delete(j["dn"])
    when j["kind"] = "modrdn" then do; up = j["up"]; if up = "" then up = .LdapDn~parse(j["dn"])~value~parentText; return link~modifyDn(j["dn"], j["rdn"], up); end
    otherwise return link~modify(j["dn"], j["mods"])
  end
/* a password is the text in quotation marks, in two bytes for each letter.
   Anything else is no password, and the server would say so */
::method secret private
  use strict arg v
  if v~length // 2 = 1 | v~length < 4 then return .nil; t = ""; do i = 1 to v~length by 2; if v~subchar(i + 1) <> "00"x then return .nil; t = t || v~subchar(i); end
  if t~left(1) <> '"' | t~right(1) <> '"' then return .nil; return t~substr(2, t~length - 2)
::method wrong private
  use strict arg line, why
  j = .directory~new; j["wrong"] = "There is a syntax error in the input file. Failed on line" line"." why; return j
/* LDIF, entry for entry. What stands before a wrong one is still loaded */
::method records private
  use strict arg text
  out = .array~new; lines = text~makeArray("0a"x); block = .array~new; begins = 0
  do i = 1 to lines~items + 1
    l = ""; if i <= lines~items then l = lines[i]
    if l~left(1) = "#" then iterate
    if l \== "", l~left(1) == " ", block~items > 0 then do; block[block~items][2] = block[block~items][2] || l~substr(2); iterate; end
    if l~strip <> "" then do; if block~items = 0 then begins = i; block~append(.array~of(i, l)); iterate; end
    if block~items = 0 then iterate
    if block~items = 1 then if block[1][2]~caselessAbbrev("version:") then do; block = .array~new; iterate; end
    if block[1][2]~caselessAbbrev("version:") then do; block~delete(1); begins = block[1][1]; end
    j = self~record(block, begins); out~append(j); if j["wrong"] \== .nil then return out
    block = .array~new
  end
  return out
::method record private
  use strict arg block, begins
  j = .directory~new; j["line"] = begins; rows = .array~new
  do b over block
    parse value b[2] with n ":" v; if b[2] = "-" then do; rows~append(.array~of(b[1], "-", "")); iterate; end
    if b[2]~pos(":") = 0 then return self~wrong(b[1], "The last token starts with '" || b[2]~left(1) || "'.")
    if v~left(1) = ":" then do; v = v~substr(2)~strip; if v~verify(xrange("A", "Z") || xrange("a", "z") || xrange("0", "9") || "+/=") > 0 then return self~wrong(b[1], "This is no base64."); v = v~decodeBase64; end
    else if v~left(1) = "<" then return self~wrong(b[1], "A value from another file is not modelled here.")
    else v = v~strip
    if n~caselessEquals("unicodePwd") then do; v = self~secret(v); if v == .nil then return self~wrong(b[1], "unicodePwd has to be the password in quotation marks, in UTF-16, and that in base64."); end
    rows~append(.array~of(b[1], n~strip, v))
  end
  if \rows[1][2]~caselessEquals("dn") then return self~wrong(begins, "An entry begins with dn:.")
  j["dn"] = rows[1][3]; kind = "add"; at = 2
  if rows~items > 1 then if rows[2][2]~caselessEquals("changetype") then do; kind = rows[2][3]~lower; at = 3; end
  if kind = "moddn" then kind = "modrdn"; if wordpos(kind, "add modify delete modrdn") = 0 then return self~wrong(rows[2][1], "changetype" kind "is not known.")
  j["kind"] = kind
  select
    when kind = "add" then do; a = .LdapAttributeSet~new; do i = at to rows~items; if rows[i][2] = "-" then return self~wrong(rows[i][1], "The last token starts with '-'."); a~add(rows[i][2], rows[i][3]); end; j["set"] = a; end
    when kind = "delete" then if rows~items >= at then return self~wrong(rows[at][1], "Nothing comes after changetype: delete.")
    when kind = "modrdn" then do
      j["rdn"] = ""; j["up"] = ""
      do i = at to rows~items; k = rows[i][2]~lower; if k = "newrdn" then j["rdn"] = rows[i][3]; else if k = "newsuperior" then j["up"] = rows[i][3]; else if k <> "deleteoldrdn" then return self~wrong(rows[i][1], k "has no place here."); end
      if j["rdn"] = "" then return self~wrong(begins, "newrdn is missing.")
    end
    otherwise do
      mods = .array~new; i = at
      do while i <= rows~items
        op = rows[i][2]~upper; attr = rows[i][3]; if wordpos(op, "ADD DELETE REPLACE") = 0 then return self~wrong(rows[i][1], "add:, delete: or replace: is wanted here.")
        vals = .array~new; i = i + 1
        do while i <= rows~items; if rows[i][2] = "-" then leave; if \rows[i][2]~caselessEquals(attr) then return self~wrong(rows[i][1], "This line is not about" attr"; a line with ""-"" is missing before it."); vals~append(rows[i][3]); i = i + 1; end
        if i > rows~items then return self~wrong(rows[rows~items][1] + 1, "A modify ends with a line ""-"".")
        i = i + 1; mods~append(.LdapModification~new(op, attr, vals))
      end
      if mods~items = 0 then return self~wrong(begins, "There is nothing to modify."); j["mods"] = mods
    end
  end
  return j
/* a table: the names in the first line, then one new object in each */
::method rows private
  use strict arg text
  out = .array~new; lines = text~makeArray("0a"x); if lines~items = 0 then return .array~of(self~wrong(1, "The file is empty."))
  heads = self~cells(lines[1]); at = 0; do i = 1 to heads~items; if heads[i]~strip~caselessEquals("dn") | heads[i]~strip~caselessEquals("distinguishedName") then at = i; end
  if at = 0 then return .array~of(self~wrong(1, "There is no column DN."))
  do n = 2 to lines~items
    if lines[n]~strip = "" then iterate
    c = self~cells(lines[n]); if c == .nil then return out~~append(self~wrong(n, "A quotation mark is not closed."))
    if c~items > heads~items then return out~~append(self~wrong(n, "There are more values than names. A DN needs quotation marks."))
    a = .LdapAttributeSet~new; j = .directory~new; j["kind"] = "add"; j["line"] = n; j["dn"] = c[at]~strip
    do i = 1 to c~items
      if i = at | c[i] == "" then iterate; h = heads[i]~strip
      if h~caselessEquals("distinguishedName") then iterate
      do v over c[i]~changeStr("\;", "00"x)~makeArray(";"); a~add(h, v~changeStr("00"x, ";")); end
    end
    j["set"] = a; out~append(j)
  end
  return out
::method cells private
  use strict arg line
  out = .array~new; t = ""; open = .false; i = 1
  do while i <= line~length
    c = line~subchar(i)
    select
      when open, c = '"', line~substr(i + 1, 1) = '"' then do; t = t || '"'; i = i + 1; end
      when c = '"' then open = \open
      when c = ",", \open then do; out~append(t); t = ""; end
      otherwise t = t || c
    end
    i = i + 1
  end
  if open then return .nil; out~append(t); return out
::requires "AdDsTools.cls"
