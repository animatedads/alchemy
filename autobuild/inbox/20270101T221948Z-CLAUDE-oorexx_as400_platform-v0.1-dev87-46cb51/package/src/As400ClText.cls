/* As400ClText.cls - a CL source taken apart: its statements, its variables, and the values in a command that was made of a statement.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Objects.cls"

/* a CL source as statements, also those in THEN(), CMD() and EXEC(); and its variables -> .Array of (.Array of texts, .Directory &NAME -> length, 0 for a number) */
::routine as400ClStatements public
  use strict arg lines
  text = ""; open = .false; hides = .false
  do l over lines
    out = ""; i = 1
    do while i <= l~length
      c = l~substr(i, 1); if hides then do; if l~substr(i, 2) == "*/" then do; hides = .false; i += 1; end; i += 1; iterate; end
      if c == "'" then open = \open; if \open & l~substr(i, 2) == "/*" then do; hides = .true; i += 2; iterate; end; out = out || c; i += 1; end
    out = out~strip("T"); if out~right(1) == "+" then do; text = text || out~left(out~length - 1); joined = "+"; end; else if out~right(1) == "-" then do; text = text || out~left(out~length - 1); joined = "-"; end
    else do; text = text || out || "0A"x; joined = ""; end; if joined == "+" then text = text || "00"x
  end
  do while text~pos("00"x) > 0; at = text~pos("00"x); text = text~left(at - 1) || text~substr(at + 1)~strip("L"); end                     /* + takes the blanks before the next line away */
  todo = .queue~new; do l over text~makeArray("0A"x); if l~strip \== "" then todo~queue(l~strip); end; out = .array~new; vars = .directory~new
  do while \todo~isEmpty
    s = todo~pull; if s~word(1)~right(1) == ":" then s = s~subWord(2); if s == "" then iterate; out~append(s)
    if s~word(1)~upper == "DCL" then do; w = s~upper~translate("  ", "()")~space; n = ""; type = ""; long = ""; do x over w~makeArray(" "); if x~left(1) == "&" & n == "" then n = x; else if x~left(1) == "*" & type == "" then type = x; else if x~datatype("W") & type \== "" & long == "" then long = x; end
      if type == "*CHAR" then do; if long == "" then long = 32; vars[n] = long + 0; end; else vars[n] = 0; end
    do k over .array~of("THEN(", "CMD(", "EXEC("); at = as400Bare(s)~pos(k); if at = 0 then iterate; b = as400Bare(s); depth = 0; from = at + k~length; do i = from - 1 to b~length; c = b~substr(i, 1); if c == "(" then depth += 1; if c == ")" then depth -= 1; if depth = 0 then leave; end; todo~queue(s~substr(from, i - from)~strip); end
    if s~word(1)~upper == "ELSE" then todo~queue(s~subWord(2))
  end
  return .array~of(out, vars)
::routine as400Bare public                   /* large letters, and what is in quotes made dots: the places stay */
  use strict arg s
  o = ""; q = .false; do c over s~upper~makeArray(""); if c == "'" then do; q = \q; o = o"."; end; else if q then o = o"."; else o = o || c; end; return o
/* a statement -> its fixed pieces and its variables, or .nil when one is not declared */
::routine as400ClParts public
  use strict arg statement, vars
  bare = as400Bare(statement); parts = .array~new; at = 1
  do forever
    n = bare~pos("&", at); if n = 0 then leave; parts~append(.array~of("L", statement~substr(at, n - at))); e = n + 1; do while e <= bare~length; if " /().'"~pos(bare~substr(e, 1)) > 0 then leave; e += 1; end
    v = bare~substr(n, e - n); if vars[v] == .nil then return .nil; before = bare~substr(max(1, n - 1), 1); alone = before == "(" & bare~substr(e, 1) == ")"; key = ""; if alone then do; k = bare~left(n - 2); key = k~substr(k~lastPos(" ") + 1); end
    free = pos(before, " ") > 0 & pos(bare~substr(e, 1), " ") > 0 & bare~left(n)~countStr("(") = bare~left(n)~countStr(")")      /* without its keyword: CHGDTAARA A &T */
    parts~append(.array~of("V", vars[v], alone, key, free)); at = e
  end
  parts~append(.array~of("L", statement~substr(at))); return parts
/* a statement and the command that was made of it -> the command with its values in quotes, or .nil when they do not belong together */
::routine as400ClValues public
  use strict arg job, statement, vars, text
  parts = as400ClParts(statement, vars); if parts == .nil then return .nil
  r = as400ClMatch(text, 1, parts, 1); if r~items = 0 then return .nil
  if r~items > 1 then call as400Escape "ALC0077", "The values in" statement~word(1) "can be read in two ways. FORMAT(*HEX) avoids that."
  c = job~search(statement~word(1)~upper, "*CMD"); out = ""; i = 0
  do x over parts
    if x[1] == "L" then do; out = out || x[2]; iterate; end; i += 1; v = r[1][i]
    if \x[3] then do; if x[5] then if v~verify(" ()'", "M") > 0 & \(v~length > 1 & v~left(1) == "'" & v~right(1) == "'") then v = "'"v~changeStr("'", "''")"'"; out = out || v; iterate; end
    kind = "C"; if c \== .nil then do; d = .nil; if x[4] \== "" then d = c~parameter(x[4]); if d \== .nil then kind = d~kind; end
    if kind == "C" & x[2] > 0 | v~verify(" ()'", "M") > 0 | kind == "L" & x[2] > 10 then out = out"'"v~changeStr("'", "''")"'"; else out = out || v
  end
  return out
/* -> .Array of all ways to read it, each an .Array of values.  A blank of the source is one or more there */
::routine as400ClMatch public
  use strict arg text, at, parts, i
  out = .array~new; if i > parts~items then do; if text~substr(at) = "" then out~append(.array~new); return out; end
  p = parts[i]
  if p[1] == "L" then do; e = as400ClLiteral(text, at, p[2]); if e = 0 then return out; return as400ClMatch(text, e, parts, i + 1); end
  long = p[3] & p[2] > 10; if long then do; if text~substr(at, 1) \== "'" then return out; at += 1; end; most = p[2]; if most = 0 then most = 32
  do n = 0 to min(most, text~length - at + 1)
    v = text~substr(at, n); if n > 0 & v~right(1) == " " then iterate                    /* the blanks at the end of a variable are gone already */
    e = at + n; if long then do; if text~substr(e, 1) \== "'" then iterate; e += 1; end
    if as400ClLiteral(text, e, parts[i + 1][2]) = 0 then iterate
    do r over as400ClMatch(text, e, parts, i + 1); a = .array~of(v); a~appendAll(r); out~append(a); end
  end
  return out
::routine as400ClLiteral                   /* -> the place behind it, or 0 */
  use strict arg text, at, literal
  i = 1; do while i <= literal~length
    c = literal~substr(i, 1); if c \== " " then do; if text~substr(at, 1)~upper \== c~upper then return 0; at += 1; i += 1; iterate; end
    i = literal~verify(" ", , i); if i = 0 then i = literal~length + 1; if at <= text~length then do; if text~substr(at, 1) \== " " then return 0; at = text~verify(" ", , at); if at = 0 then at = text~length + 1; end
  end
  return at
/* how many things stand there, at blanks outside of brackets and quotes */
::routine as400ClItems public
  use strict arg text
  n = 0; depth = 0; inside = .false
  do c over as400Bare(text)~makeArray(""); if c == "(" then depth += 1; if c == ")" then depth -= 1; if c == " " & depth = 0 then do; inside = .false; iterate; end; if \inside then do; n += 1; inside = .true; end; end
  return n
