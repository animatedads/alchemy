/* As400Logical.cls - logical files: other ways to the records of physical files.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Rules and examples: IBM i 7.2, "DDS for Physical and Logical files".
 * A logical file has no records of its own.  Three kinds: simple, one format over one file; several formats or files, whose records are merged
 * by their keys; join, which puts fields of several files into one record and is read only. */
::requires "As400Characters.cls"
::requires "As400Database.cls"
::options digits 40

/* a field of a format, and where its value comes from */
::class As400Column public inherit As400Module
::attribute field                          /* DdsField: name, type, digits, decimals */
::attribute usage
::attribute way                            /* FIELD, CONCAT, SST */
::attribute base                           /* which file of the format, from 1 */
::attribute parts                          /* the physical fields; of SST one, or a column before it */
::attribute start
::method init
  use strict arg field, usage, way, base, parts, start = 1
  self~field = field; self~usage = usage; self~way = way; self~base = base; self~parts = parts; self~start = start

::class As400Format public inherit As400Module
::attribute name
::attribute line
::attribute files                          /* .Array of the places of its files in the list of the logical file */
::attribute columns
::attribute names                          /* directory: column, or .Array(base, physical field), under the names that keys and selections may use */
::attribute keys                           /* .Array of .Array(DdsField, keywords, name), .nil as the field for *NONE */
::attribute selects
::attribute joins                          /* .Array of .Array(from, to, .Array of .Array(from source, to source), .Array of .Array(source, keywords)) */
::method init
  use strict arg name, line
  self~name = name; self~line = line; self~files = .array~new; self~columns = .array~new; self~names = .directory~new; self~keys = .array~new; self~selects = .array~new; self~joins = .array~new
::method seen                              /* the columns that a program gets */
  out = .array~new; do c over self~columns; if c~usage \== "N" then out~append(c); end; return out

::class As400LogicalFile public subclass As400PhysicalFile
::attribute baseNames get                  /* LIB/NAME of the physical files, in the order of PFILE and JFILE */
::method fromDds class
  use strict arg name, lines, text = "", finder = .nil
  r = .As400File~judge("L", name, lines)
  if finder == .nil then call as400Escape "CPF7302", "File" name "not created: PFILE cannot be looked up here."
  l = self~new(name, text); l~dds = lines; l~flat = .false; l~make(r, finder); return l
::method init
  expose baseNames formats looked
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "LF"; baseNames = .array~new; formats = .nil; looked = .array~new
::method isView
  return .true
::method isOver
  expose baseNames
  use strict arg qualified
  return baseNames~hasItem(qualified)
::method faulty private
  use strict arg line, text
  call as400Escape "CPF7302", "File" self~name "not created: line" line"," text
/* ---- making it: what refers to other files is looked up once, and the text that is kept has everything in it ---- */
::method make
  expose baseNames formats looked given
  use strict arg r, finder
  files = .array~new; given = .directory~new
  do f over r~formats
    list = f~keyword("PFILE"); if list == .nil then list = f~keyword("JFILE")
    do w over list~makeArray(" ")
      if w == "" then iterate; g = finder~fileNamed(w~upper)
      if \g~isA(.As400PhysicalFile) then self~faulty(f~line, g~qualified "in PFILE or JFILE is no physical file.")
      if g~isView then self~faulty(f~line, g~qualified "in PFILE or JFILE is a logical file; it takes physical files.")
      if g~library~library == .nil then self~faulty(f~line, "a logical file over a file in QTEMP is not modelled.")
      files~append(g); baseNames~append(g~qualified); given[g~qualified] = g
    end
  end
  whole = .array~new; x = r~file~keyword("REFACCPTH"); order = .nil
  if x \== .nil then do                                                        /* keys, selections and their order from another file */
    g = finder~fileNamed(x~upper); if \g~isA(.As400PhysicalFile) then self~faulty(r~file~keywords[1][3], g~qualified "in REFACCPTH is no database file.")
    order = .As400DdsReferee~new(word("P L", 1 + g~isView), g~full); names = g~qualified; if g~isView then names = g~baseNames~toString("L", " ")
    if g~isView then if g~isJoin then do; if baseNames~items > 1 | g~baseNames[1] \== baseNames[1] | order~selects~items > 0 | order~keys~items = 0 then self~faulty(r~file~keywords[1][3], "REFACCPTH takes a join logical file with keys and without select and omit, whose first file is that of PFILE."); names = baseNames[1]; end
    if names \== baseNames~toString("L", " ") then self~faulty(r~file~keywords[1][3], g~qualified "in REFACCPTH is over" names", and this file over" baseNames~toString("L", " ")".")
    if order~formats~items \= r~formats~items then self~faulty(r~file~keywords[1][3], g~qualified "in REFACCPTH has" order~formats~items "formats.")
    do k over order~file~keywords; if wordPos(k[1], "JDFTVAL REFACCPTH") > 0 then iterate; whole~appendAll(ddsLines("     A", k[1] || copies("("k[2]")", k[2] \== ""))); end
  end
  do k over r~file~keywords; if k[1] \== "REFACCPTH" then whole~appendAll(ddsLines("     A", k[1] || copies("("k[2]")", k[2] \== ""))); end
  i = 0
  do f over r~formats
    i += 1; whole~appendAll(ddsOf(f, "FORMAT")); do j over f~joins; whole~appendAll(ddsOf(j)); end; x = f~keyword("FORMAT")
    if x \== .nil then do
      g = finder~fileNamed(x~upper); if \g~isA(.As400PhysicalFile) then self~faulty(f~line, g~qualified "in FORMAT is no database file.")
      if g~isView then if g~isJoin then self~faulty(f~line, "FORMAT does not take the join logical file" g~qualified".")
      found = .nil; do y over .As400DdsReferee~new(word("P L", 1 + g~isView), g~full)~formats; if y~name == f~name then found = y; end
      if found == .nil then self~faulty(f~line, g~qualified "has no format" f~name", and with FORMAT the name is the same.")
      if found~fields~items = 0 then found = .As400DdsReferee~new("P", g~physical~full)~formats[1]
      do y over found~fields; y~refers = .false; if g~isView then whole~appendAll(ddsOf(y)); else whole~append(ddsLine(" ", y~name, y~length, y~type, y~decimals)); end
    end
    do y over f~fields; whole~appendAll(ddsOf(y)); end
    if order \== .nil then f = order~formats[i]
    do y over f~keys; whole~appendAll(ddsOf(y)); end; do y over f~selects; whole~appendAll(ddsOf(y)); end
  end
  looked = whole; self~understand(files); d = self~doubleWith(.nil, .nil); if self~isUnique & d \== "" then call as400Escape "CPF7302", "File" self~name "not created: it is UNIQUE, and there are two records with the key"d"."
/* the text that is kept -> the formats.  files: the physical files, when they are known */
::method understand private
  expose baseNames formats looked file
  use strict arg files = .nil
  if files == .nil then do; files = .array~new; do n over baseNames; files~append(self~baseOf(n)); end; end
  r = .As400DdsReferee~new("L", looked); if \r~ok then call as400Escape "CPF7302", "File" self~name "not created:" r~errors
  file = .directory~new; do w over .array~of("UNIQUE", "LIFO", "DYNSLT", "JDFTVAL"); file[w] = r~file~keyword(w) \== .nil; end
  all = .array~new; at = 0; owner = .nil; names = .set~new
  do e over r~formats
    f = .As400Format~new(e~name, e~line); join = e~keyword("JFILE") \== .nil; list = e~keyword("PFILE"); if join then list = e~keyword("JFILE")
    mine = .array~new; do w over list~makeArray(" "); if w == "" then iterate; at += 1; f~files~append(at); mine~append(files[at]); end
    if e~fields~items = 0 then do x over mine[1]~definition~fields; f~columns~append(.As400Column~new(self~copied(x, x~name), "", "FIELD", 1, .array~of(x))); end
    do x over e~fields; f~columns~append(self~column(f, x, mine, list, join)); end
    do c over f~columns                                                        /* first the names of the format, then what CONCAT and RENAME speak of */
      f~names[c~field~name] = c; end
    if \join then do c over f~columns; if c~way \== "SST" then do p over c~parts; if f~names[p~name] == .nil then f~names[p~name] = .array~of(c~base, p); end; end
    if join then do; n = 0; do x over e~joins; n += 1; f~joins~append(self~joining(f, x, n, mine, list)); end; end
    if \join & mine~items > 1 then do g over mine; do x over f~columns; do p over x~parts; if p~isA(.As400Column) then iterate; y = self~fieldOf(g, p~name); if y == .nil then self~faulty(e~line, "the field" p~name "is not in every file of PFILE: not in" g~qualified"."); if as400Shape(y) \== as400Shape(p) then self~faulty(e~line, "the field" p~name "is not the same in every file of PFILE."); end; end; end
    self~keying(f, e, join); f~selects = e~selects; self~selecting(f, e, join); all~append(f)
  end
  longest = 0; do f over all; longest = max(longest, f~keys~items); end        /* the same place in the key: the same kind of field */
  do i = 1 to longest; first = .nil; do f over all
    if i > f~keys~items then do; f~keys~append(.array~of(.nil, "", "*NONE")); iterate; end; k = f~keys[i]; if k[1] == .nil then iterate
    if first == .nil then first = k; else if as400Shape(k[1]) k[2] \== as400Shape(first[1]) first[2] then self~faulty(f~line, "the key" k[3] "stands in place" i "beside" first[3]", which has another length, type or keywords; *NONE keeps them apart.")
  end; end
  formats = all; plain = .array~new; f = all[1]; odd = self~oddKey
  if odd == "" & file["UNIQUE"] then plain~append("     A" || copies(" ", 38) || "UNIQUE")
  plain~append(ddsLine("R", f~name, "", "", "")); do c over f~seen; plain~append(ddsLine(" ", c~field~name, c~field~digits, c~field~type, c~field~decimals)); end
  if odd == "" then do k over f~keys; plain~append((ddsLine("K", k[3], "", "", "")~left(44) || k[2])~strip("T")); end
  if f~seen~items = 0 then self~faulty(f~line, "the record format" f~name "has no field that a program gets."); self~define(plain)
::method known private                     /* the formats, looked at when they are first needed */
  expose formats
  if formats == .nil then self~understand; return formats
::method copied private
  use strict arg x, name
  f = .DdsField~new; f~name = name; f~type = x~type; f~digits = x~digits; f~decimals = x~decimals; f~from = 1; return f
::method fieldOf private
  use strict arg g, name
  do x over g~definition~fields; if x~name == name then return x; end; return .nil
/* which file does a name or a number of JOIN and JREF mean? */
::method fileNumber private
  use strict arg word, list, line
  if word~datatype("W") then do; if word < 1 | word > list~words then self~faulty(line, "there is no file" word "on JFILE."); return word + 0; end
  n = 0; i = 0; do w over list~makeArray(" "); if w == "" then iterate; i += 1; if w~upper == word~upper | w~upper~substr(w~pos("/") + 1) == word~upper then do; if n > 0 then self~faulty(line, word "stands twice on JFILE; its number is needed."); n = i; end; end
  if n = 0 then self~faulty(line, word "is not on JFILE."); return n
/* the file and the physical field that a name means */
::method origin private
  use strict arg name, e, mine, list, join
  x = e~keyword("JREF"); n = 1
  if join then do
    if x \== .nil then n = self~fileNumber(x~strip, list, e~line)
    else do; n = 0; do i = 1 to mine~items; if self~fieldOf(mine[i], name) == .nil then iterate; if n > 0 then self~faulty(e~line, name "is in" mine[n]~qualified "and in" mine[i]~qualified"; JREF says which."); n = i; end; if n = 0 then n = 1; end
  end
  p = self~fieldOf(mine[n], name); if p == .nil then self~faulty(e~line, mine[n]~qualified "has no field" name"."); return .array~of(n, p)
::method column private
  use strict arg f, e, mine, list, join
  do w over .array~of("CONCAT", "SST", "RENAME"); x = e~keyword(w); if x \== .nil then leave; w = ""; end
  if w == "CONCAT" then do
    parts = .array~new; first = .nil
    do n over x~upper~makeArray(" "); if n == "" then iterate
      if first == .nil then do; s = self~origin(n, e, mine, list, join); first = s[1]; end; else do; p = self~fieldOf(mine[first], n); if p == .nil then self~faulty(e~line, mine[first]~qualified "has no field" n"."); s = .array~of(first, p); end
      if s[2]~type \== "A" & s[2]~decimals \= 0 then self~faulty(e~line, n "has decimal positions, and CONCAT takes no such field."); parts~append(s[2])
    end
    if parts~items < 2 then self~faulty(e~line, "CONCAT needs two fields at least.")
    y = .DdsField~new; y~name = e~name; y~type = "S"; y~decimals = 0; y~digits = 0; y~from = 1; do p over parts; y~digits += p~digits; if p~type == "A" then y~type = "A"; end
    if y~type == "S" & y~digits > 31 then self~faulty(e~line, e~name "gets" y~digits "digits; 31 at most here.")
    return .As400Column~new(y, e~usage, "CONCAT", first, parts)
  end
  if w == "SST" then do
    parse upper var x n from size rest; p = .nil; base = 1
    if n == "" | \from~datatype("W") | rest \== "" | size \== "" & \size~datatype("W") then self~faulty(e~line, "SST(" || x || ") is not understood: SST(FIELD START LENGTH).")
    do c over f~columns; if c~field~name \== n then iterate; if e~keyword("JREF") \== .nil & join then if self~fileNumber(e~keyword("JREF")~strip, list, e~line) \= c~base then iterate; if c~way \== "FIELD" then self~faulty(e~line, n "is made with" c~way", and SST does not take it."); p = c; base = c~base; end
    if p == .nil then do; s = self~origin(n, e, mine, list, join); base = s[1]; p = s[2]; o = p; end; else o = p~field
    if "AS"~pos(o~type) = 0 then self~faulty(e~line, "SST takes characters and zoned numbers;" n "is type" o~type".")
    if e~length \== "" & size \== "" then if e~length \= size then self~faulty(e~line, "the length" e~length "and the length" size "in SST are different."); if size == "" then size = e~length
    if size == "" then self~faulty(e~line, "SST needs a length, there or in positions 30 to 34.")
    if from < 1 | size < 1 | from + size - 1 > o~digits then self~faulty(e~line, "the piece" from "to" from + size - 1 "is not inside of" n", which has" o~digits".")
    y = .DdsField~new; y~name = e~name; y~type = "A"; y~digits = size + 0; y~decimals = 0; y~from = 1; u = e~usage; if u == "" then u = "I"; return .As400Column~new(y, u, "SST", base, .array~of(p), from + 0)
  end
  n = e~name; if w == "RENAME" then n = x~upper~strip; s = self~origin(n, e, mine, list, join); p = s[2]; y = self~copied(p, e~name)
  if e~length \== "" then do; if "+-"~pos(e~length~left(1)) > 0 then y~digits = p~digits + e~length; else y~digits = e~length + 0; end
  if e~decimals \== "" then do; if "+-"~pos(e~decimals~left(1)) > 0 then y~decimals = p~decimals + e~decimals; else y~decimals = e~decimals + 0; end
  if e~type~strip \== "" then y~type = e~type; if y~type == "A" then y~decimals = 0
  if as400Shape(y) \== as400Shape(p) then do
    text = y~type == "A"; if text \= (p~type == "A") & ("S"~pos(y~type) + "S"~pos(p~type) = 0 | y~digits \= p~digits) then self~faulty(e~line, e~name": characters and zoned numbers of the same length can stand for each other; type" p~type p~digits "and type" y~type y~digits "cannot.")
    if p~type == "B" & p~decimals > 0 then self~faulty(e~line, e~name": a binary field with decimals keeps its form.")
    top = word("32766 31 31 9", "ASPB"~pos(y~type)); if y~digits < 1 | y~digits > top | y~decimals < 0 | y~decimals > y~digits | y~type == "B" & y~decimals > 0 then self~faulty(e~line, e~name "would have" y~digits "digits and" y~decimals "decimals as type" y~type".")
  end
  return .As400Column~new(y, e~usage, "FIELD", s[1], .array~of(p))
/* J: from which file to which, and the fields that have to be equal */
::method joining private
  use strict arg f, e, n, mine, list
  x = e~keyword("JOIN"); from = 1; to = 2; if x \== .nil then do; from = self~fileNumber(x~word(1), list, e~line); to = self~fileNumber(x~word(2), list, e~line); end
  if to \= n + 1 then self~faulty(e~line, "the to file of join" n "is number" n + 1 "of JFILE: the joins follow the order of the secondary files.")
  if from >= to then self~faulty(e~line, "the from file stands before the to file on JFILE.")
  pairs = .array~new
  do y over e~all("JFLD")
    a = self~joinField(f, y~word(1)~upper, from, mine, e~line); b = self~joinField(f, y~word(2)~upper, to, mine, e~line); s = self~shapeOf(a); t = self~shapeOf(b)
    if s \== t & \(s~left(1) == "A" & t~left(1) == "A") then self~faulty(e~line, y~word(1) "("s") and" y~word(2) "("t") have not the same length, type and decimals; a field with usage N can give one of them another form."); pairs~append(.array~of(a, b))
  end
  order = .array~new
  do y over e~all("JDUPSEQ")
    parse upper var y m how; how = how~strip; if how \== "" & how \== "*DESCEND" then self~faulty(e~line, "JDUPSEQ("y") is not understood: JDUPSEQ(FIELD *DESCEND).")
    do z over e~all("JFLD"); if z~word(2)~upper == m then self~faulty(e~line, m "is a to field of JFLD and says nothing about equal records."); end
    order~append(.array~of(self~joinField(f, m, to, mine, e~line), word("_ DESCEND", 1 + (how \== ""))~strip("L", "_")))
  end
  return .array~of(from, to, pairs, order)
::method joinField private                 /* a column of this file with that name, else its physical field */
  use strict arg f, name, base, mine, line
  do c over f~columns; if c~field~name == name & c~base = base then return c; end
  p = self~fieldOf(mine[base], name); if p == .nil then self~faulty(line, mine[base]~qualified "has no field" name"."); return .array~of(base, p)
::method shapeOf private
  use strict arg s
  if s~isA(.As400Column) then return as400Shape(s~field); return as400Shape(s[2])
::method keying private
  use strict arg f, e, join
  do k over e~keys
    if k~name == "*NONE" then do; f~keys~append(.array~of(.nil, "", "*NONE")); iterate; end
    s = f~names[k~name]; if s == .nil then self~faulty(k~line, "the key" k~name "is no field of this format.")
    if s~isA(.As400Column) then do; if s~usage == "N" then self~faulty(k~line, k~name "is neither input nor output, and no key."); if join & s~base \= 1 then self~faulty(k~line, "the key" k~name "is not from the first file of JFILE."); x = s~field; end; else x = s[2]
    f~keys~append(.array~of(x, self~sequence(k, x), k~name))
  end
/* select and omit: the fields, the values, and when DYNSLT is needed */
::method selecting private
  expose file
  use strict arg f, e, join
  if e~selects~items = 0 then return
  fields = self~kinds(f); bases = .set~new; groups = .array~new; across = .false
  do s over e~selects
    if s~kind \== "AND" then groups~append(s~kind); else groups[groups~items] = groups~lastItem || "+"
    if s~name == "" then do; groups~remove(groups~last); iterate; end
    if fields[s~name] == .nil then self~faulty(s~line, s~name "is no field of this format; select and omit speak of its fields.")
    ignore = self~meets(s, fields, .nil); if join then do; bases~put(f~names[s~name]~base); w = s~keyword("COMP"); if w \== .nil then do; x = f~names[w~word(2)~upper]; if x \== .nil then do; bases~put(x~base); if x~base \= f~names[s~name]~base then across = .true; end; end; end
  end
  if bases~items < 2 | file["DYNSLT"] then return
  t = groups~toString("L", " "); if \across then if t~verify("O ") = 0 then return; if \across & groups~items = 1 & t~left(1) == "S" then return
  self~faulty(e~selects[1]~line, "select and omit with fields of several files need DYNSLT here.")
::method kinds private
  use strict arg f
  d = .directory~new; do n over f~names~allIndexes; s = f~names[n]; if s~isA(.As400Column) then do; if s~usage \== "N" then d[n] = s~field; end; else d[n] = s[2]; end; return d
/* ---- what it is ---- */
::method over                              /* another library's files: RSTOBJ */
  expose baseNames formats
  use strict arg baseNames
  formats = .nil
::method isJoin
  expose looked
  do l over looked; if l~substr(17, 1) == "R" then return .As400DdsReferee~new("L", looked)~formats[1]~keyword("JFILE") \== .nil; end; return .false
::method isUnique
  expose looked
  do l over looked; if l~substr(17, 1) == "R" then return .false; if l~substr(45, 6) == "UNIQUE" then return .true; end; return .false
::method several                           /* several formats or files, and no join: no program here can open it */
  return self~known~items > 1 | (self~known[1]~files~items > 1 & self~known[1]~joins~items = 0)
::method readOnly
  return self~several | self~known[1]~joins~items > 0
::method oddKey private                    /* why the programs here do not get its key */
  expose file formats
  f = formats[1]; t = ""; if file["LIFO"] then t = "LIFO"
  do k over f~keys
    if k[1] == .nil then do; t = t "*NONE"; iterate; end
    s = f~names[k[3]]; if \s~isA(.As400Column) then t = t k[3] "which is not in the format"
    if self~strange(k[2]) \== "" & \(k[2] == "UNSIGNED" & k[1]~type == "A") then t = t k[2]
  end
  return t~strip
::method odd
  ignore = self~known; return self~oddKey
::method full
  expose looked
  return looked
::method source                            /* for a program */
  if self~several then call as400Escape "ALC0063", self~qualified "has several record formats or files; the programs of this machine take a file with one."
  out = .array~new; do l over self~source:super; out~append(l); end; return out
::method lines                             /* its records as a physical file would describe them */
  ignore = self~known; return self~source:super
::method levels
  if self~known~items = 1 then return self~levels:super
  t = ""; do f over self~known; p = .array~of(ddsLine("R", f~name, "", "", "")); do c over f~seen; p~append(ddsLine(" ", c~field~name, c~field~digits, c~field~type, c~field~decimals)); end; d = .DdsFile~new(self~name, p); t = t d~format"="as400LevelOf(d~format, d~length, d~fields); end; return t~strip
::method physicals
  expose baseNames
  out = .array~new; do n over baseNames; f = self~baseOf(n); if \out~hasItem(f) then out~append(f); end; return out
::method physical
  expose baseNames
  return self~baseOf(baseNames[1])
::method baseOf private
  expose given
  use strict arg base
  if self~library == .nil then return given[base]                             /* it is just being made */
  parse var base l "/" n; l = self~library; f = .nil; if l \== .nil then do; l = l~library~find(base~left(base~pos("/") - 1), "*LIB"); if l \== .nil then f = l~find(n, "*FILE"); end
  if f == .nil then call as400Escape "CPF9801", "The physical file" base "of" self~name "is not there."
  return f
::method createTable
  return
::method destroyed
  return
::method alone
  use strict arg what
::method dependents
  return .array~new
::method state
  expose baseNames looked
  d = self~state:super; d["BASE"] = baseNames~toString("L", " "); d["LOOKED"] = looked~makeString("L", "0A"x); return d
::method restore
  expose baseNames formats looked
  use strict arg d
  self~restore:super(d); baseNames = d["BASE"]~makeArray(" "); formats = .nil
  if d["LOOKED"] == .nil then looked = self~dds; else looked = d["LOOKED"]~makeArray("0A"x)          /* until 0.1-dev11 the DDS as it was given */
::method describe
  expose baseNames file
  out = self~describe:super; if self~several then out~remove(out~last); if self~several then out~remove(out~last)
  do f over self~known
    k = ""; do x over f~keys; k = k x[3]; if x[2] \== "" then k = k"(" || x[2] || ")"; end; if k == "" then k = " none: records stand as they came"
    if self~several | self~odd \== "" then out~append("Format . . . :" f~name", key"k)
    t = ""; do n over f~files; t = t baseNames[n]; end; if f~joins~items = 0 then out~append("Over . . . . :"t || copies(", with select and omit", f~selects~items > 0))
    else do; out~append("Join . . . . :"t || copies(", JDFTVAL", file["JDFTVAL"]) || copies(", with select and omit", f~selects~items > 0)); end
  end
  if self~isUnique then out~append("Unique . . . : *YES"); return out
/* ---- a value: from the physical file to the program, and back ---- */
::method zoned private                     /* the bytes of a field in a CONCAT or SST: numbers as zoned digits */
  use strict arg f, v
  if f~type \== "A" then do; z = self~copied(f, f~name); z~type = "S"; return self~toBytes(z, v); end
  return self~toBytes(f, v)
::method unzoned private
  use strict arg f, b
  if f~type \== "A" then do; z = self~copied(f, f~name); z~type = "S"; return self~fromBytes(z, b); end
  return self~fromBytes(f, b)
::method cast private                      /* another length, type or decimals.  What does not fit is no value: a mapping error */
  use strict arg from, to, v
  if as400Shape(from) == as400Shape(to) then return v
  if from~type == "A" & to~type == "A" then return as400Left(v, to~digits)~strip("T")
  if from~type == "A" | to~type == "A" then return self~fromBytes(to, self~toBytes(from, v))
  x = v~trunc(to~decimals); most = 10 ** (to~digits - to~decimals); if to~type == "B" & to~decimals = 0 then most = word("32768 2147483648 9223372036854775808", 1 + (to~digits > 4) + (to~digits > 9)) + (x < 0); if x~trunc~abs >= most then call as400Escape "CPF5035", v "of" from~name "does not fit" to~name "of" self~qualified"."
  return x
::method value private                     /* rows: for each file of the format a directory of its fields */
  use strict arg s, rows
  if \s~isA(.As400Column) then return rows[s[1]][s[2]~name]
  select case s~way
    when "FIELD" then return self~cast(s~parts[1], s~field, rows[s~base][s~parts[1]~name])
    when "CONCAT" then do; b = ""; do p over s~parts; b = b || self~zoned(p, rows[s~base][p~name]); end; return self~fromBytes(s~field, b); end
    otherwise do; p = s~parts[1]; if p~isA(.As400Column) then do; v = self~value(p, rows); p = p~field; end; else v = rows[s~base][p~name]; return as400From037(self~zoned(p, v)~substr(s~start, s~field~digits))~strip("T"); end
  end
/* ---- the records: all of them, each .Array(format, rows, values of the program, the row of the table, its place in the table, number of the file) ---- */
::method records private
  use strict arg instead = .nil, with = .nil                                  /* these records in place of those of that file */
  out = .array~new
  do f over self~known
    if f~joins~items > 0 then do rows over self~joined(f); self~taking(out, f, rows, .nil, out~items + 1, 1); end
    else do n over f~files; g = self~at(n); r = with; if g \== instead then r = g~rows; i = 0; do v over r; i += 1; self~taking(out, f, .array~of(self~named(g, v)), v, i, n); end; end
  end
  return out
::method at private
  expose baseNames
  use strict arg n
  return self~baseOf(baseNames[n])
::method named private
  use strict arg g, values
  d = .directory~new; i = 0; do x over g~definition~fields; i += 1; d[x~name] = values[i]; end; return d
::method taking private
  use strict arg out, f, rows, row, place, n
  if f~selects~items > 0 then if \self~taken(f, rows) then return
  v = .array~new; do c over f~seen; v~append(self~value(c, rows)); end; if row == .nil then row = v; out~append(.array~of(f, rows, v, row, place, n))
::method entries                           /* for a program, as they came */
  out = .array~new; do r over self~records; out~append(.array~of(r[3], r[4], r[5])); end; return out
::method rows                              /* in the order of the key */
  out = .array~new; do r over self~ordered; out~append(r[3]); end; return out
::method inOrder
  return self~rows
::method mixed                             /* .Array of .Array(format, values) */
  out = .array~new; do r over self~ordered; out~append(.array~of(r[1], r[3])); end; return out
::method keyOf private                     /* side: the number of the group in which this format stands at each place of the key */
  use strict arg r, sides
  f = r[1]; b = ""; i = 0; do k over f~keys; i += 1; if sides \== .nil then b = b || d2c(sides[f][i], 2); if k[1] \== .nil then b = b || self~keyBytes(k[1], k[2], self~value(f~names[k[3]], r[2])); end; return b
/* Several formats: at each place of the key, neighbours that have a field there are merged by its value, and so are neighbours that all have
   *NONE there; where one side has a field and the other has none they stand one after the other, as the formats do */
::method sides private
  f = self~known; if f~items = 1 then return .nil; s = .identityTable~new; do x over f; s[x] = .array~new; end
  do i = 1 to f[1]~keys~items; n = 1; do j = 1 to f~items; if j > 1 then if (f[j]~keys[i][1] == .nil) \= (f[j - 1]~keys[i][1] == .nil) then n += 1; s[f[j]][i] = n; end; end; return s
::method ordered private
  expose file
  all = self~records; keyed = .false; do k over self~known[1]~keys; if k[1] \== .nil then keyed = .true; end; if \keyed & self~known~items = 1 then return all
  sides = self~sides; list = .array~new; n = 0
  do r over all; n += 1; m = n; if file["LIFO"] then m = 999999999 - n; list~append(self~keyOf(r, sides) || r[6]~right(4, "0") || m~right(9, "0") || n~right(9, "0")); end
  list~sortWith(.As400ByteOrder~new); out = .array~new; do x over list; out~append(all[x~right(9)]); end; return out
::method doubleWith                        /* the key that would be there twice, or "" */
  use strict arg instead, with
  if \self~isUnique then return ""; seen = .set~new; sides = self~sides
  do r over self~records(instead, with); b = self~keyOf(r, sides); if seen~hasIndex(b) then do; t = ""; do k over r[1]~keys; if k[1] \== .nil then t = t self~value(r[1]~names[k[3]], r[2]); end; return t; end; seen~put(b); end; return ""
/* ---- join: the first file from its first record to its last, and to each what the others have for it ---- */
::method joined private
  expose file
  use strict arg f
  now = .array~new; do v over self~at(f~files[1])~rows; now~append(.array~of(self~named(self~at(f~files[1]), v))); end
  do j over f~joins
    g = self~at(f~files[j[2]]); index = .directory~new
    do v over g~rows; one = .array~new; one[j[2]] = self~named(g, v); k = self~meeting(j[3], 2, one); if index[k] == .nil then index[k] = .array~new; index[k]~append(one[j[2]]); end
    if j[4]~items > 0 then do k over index~allIndexes; index[k] = self~sequenced(index[k], j); end
    next = .array~new; none = .nil
    do rows over now
      k = self~meeting(j[3], 1, rows); a = index[k]
      if a == .nil then do; if \file["JDFTVAL"] then iterate; if none == .nil then none = self~named(g, g~defaults); a = .array~of(none); end
      do x over a; r = rows~section(1); r[j[2]] = x; next~append(r); end
    end
    now = next
  end
  return now
::method meeting private                   /* the values of the join fields; the shorter of two texts is filled with blanks */
  use strict arg pairs, side, rows
  t = "K"; do p over pairs; v = self~value(p[side], rows); s = p[side]; if s~isA(.As400Column) then s = s~field; else s = s[2]; if s~type \== "A" then v = v + 0; else v = v~strip("T"); t = t || v~length":"v; end; return t
::method sequenced private                 /* JDUPSEQ */
  use strict arg rows, j
  if rows~items < 2 then return rows; list = .array~new; n = 0
  do r over rows; n += 1; one = .array~new; one[j[2]] = r; b = ""; do o over j[4]; s = o[1]; if s~isA(.As400Column) then x = s~field; else x = s[2]; b = b || self~keyBytes(x, o[2], self~value(s, one)); end; list~append(b || n~right(9, "0")); end
  list~sortWith(.As400ByteOrder~new); out = .array~new; do x over list; out~append(rows[x~right(9)]); end; return out
/* ---- select and omit: the first group that is met decides; when none is, the opposite of the last one, or what ALL says ---- */
::method taken private
  use strict arg f, rows
  selects = f~selects; fields = self~kinds(f); row = .directory~new
  do s over selects; if s~name \== "" then row[s~name] = self~value(f~names[s~name], rows); do k over s~keywords; w = k[2]~word(2)~upper; if wordPos(k[1], "COMP CMP") > 0 & fields[w] \== .nil then row[w] = self~value(f~names[w], rows); end; end
  i = 1
  do while i <= selects~items
    s = selects[i]
    if s~keyword("ALL") \== .nil then return s~kind == "S"
    met = .true; last = s~kind
    do forever; if met then met = self~meets(selects[i], fields, row); i += 1; if i > selects~items then leave; if selects[i]~kind \== "AND" then leave; end
    if met then return s~kind == "S"
  end
  return last == "O"
::method meets private                     /* one comparison.  Without a row: only whether it can be made */
  use strict arg s, fields, row
  x = fields[s~name]; text = x~type == "A"; k = s~keywords[1]; w = self~operands(k[2])
  if row \== .nil then v = row[s~name]
  if k[1] == "VALUES" | k[1] == "RANGE" then do; from = 1; op = "" ; end; else do; from = 2; op = w[1]~upper; end
  if k[1] == "RANGE" & w~items \= 2 | wordPos(k[1], "COMP CMP") > 0 & (w~items \= 2 | wordPos(op, "EQ NE LT NL GT NG LE GE") = 0) | w~items = 0 then call as400Escape "CPF7302", "Line" s~line":" k[1]"("k[2]") is not understood: COMP(EQ value), RANGE(low high), VALUES(value ..)."
  list = .array~new
  do i = from to w~items
    y = w[i]
    if y~left(1) == "'" then do; if \text then call as400Escape "CPF7302", "Line" s~line":" s~name "is a number, and" y "is in quotes."; y = y~substr(2, y~length - 2)~changeStr("''", "'"); end
    else if y~datatype("N") then do; if text then call as400Escape "CPF7302", "Line" s~line":" s~name "is characters, and" y "is not in quotes."; end
    else if fields[y~upper] \== .nil & from = 2 then do; if (fields[y~upper]~type == "A") \= text then call as400Escape "CPF7302", "Line" s~line":" s~name "and" y~upper "are not both characters or both numbers."; if row \== .nil then y = row[y~upper]; end
    else call as400Escape "CPF7302", "Line" s~line": '"y"' in" k[1] "is no value and no field."
    if text then y = as400CharBytes(as400Left(y, x~digits), x~digits); list~append(y)
  end
  if row == .nil then return .false
  if text then v = as400CharBytes(as400Left(v, x~digits), x~digits)
  if k[1] == "VALUES" then do; do y over list; if text then do; if v == y then return .true; end; else if v = y then return .true; end; return .false; end
  if text then c = (v >> list[1]) - (v << list[1]); else c = (v > list[1]) - (v < list[1])
  if k[1] == "RANGE" then do; if c < 0 then return .false; if text then return v <<= list[2]; return v <= list[2]; end
  select case op
    when "EQ" then return c = 0
    when "NE" then return c \= 0
    when "LT" then return c < 0
    when "NL", "GE" then return c >= 0
    when "GT" then return c > 0
    otherwise return c <= 0
  end
::method operands private                  /* at blanks outside of quotes */
  use strict arg t
  out = .array~new; x = ""; quote = .false
  do c over (t" ")~makeArray(""); if c == "'" then quote = \quote; if c == " " & \quote then do; if x \== "" then out~append(x); x = ""; end; else x = x || c; end
  return out
/* ---- writing: into the one physical file under it ---- */
::method widened private                   /* the values of this format laid over those of the physical file, one field after the other */
  use strict arg p, base, values
  at = .directory~new; k = 0; do y over p~definition~fields; k += 1; at[y~name] = k; end
  out = base~section(1); i = 0
  do c over self~known[1]~seen
    i += 1; if c~usage == "I" then iterate
    if c~way == "FIELD" then do; x = c~parts[1]; out[at[x~name]] = self~cast(c~field, x, values[i]); iterate; end
    b = self~toBytes(c~field, values[i]); n = 1; do x over c~parts; out[at[x~name]] = self~unzoned(x, b~substr(n, x~digits)); n += x~digits; end
  end
  return out
::method apply
  use strict arg entries, changes, added
  self~canWrite; p = self~physical; blank = p~defaults
  c = .array~new; do i over changes~allIndexes; if changes[i]~isA(.String) then c[i] = "D"; else c[i] = self~widened(p, entries[i][2], changes[i]); end
  a = .array~new; do v over added; a~append(self~widened(p, blank, v)); end
  return p~apply(entries, c, a)
::method canWrite private
  if self~readOnly then call as400Escape "ALC0062", self~qualified "is" word("a_join_logical_file a_file_with_several_formats_or_files", 1 + self~several)~translate(" ", "_") "and only for reading."
::method add
  use strict arg records
  self~canWrite; p = self~physical; s = self~apply(.array~new, .array~new, records); p~library~database~commit(s); p~touched
::method clear
  call as400Escape "CPF3210", self~qualified "is a logical file; its records are cleared in" self~baseNames~toString("L", " ")"."

::routine as400Shape public
  use strict arg f
  if f~type == "A" then return "A" f~digits; return f~type f~digits f~decimals
