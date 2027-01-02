/* one_text.rex [FILE] -- the interpreter as one source text without a file beside it, for a µMI. Run as a program it takes a
 *  request as its argument and answers the recording; as a package it has the routine ocRun.
 *  Two things are done to it for the room in a µMI; the classes themselves stay as they are:
 *  1. The chain of classes from OcFoundation to OcEngine becomes one class, for every class of a chain has a copy of the
 *     method table of all below it. What is overridden and still called by :super is named name__OcClass; a variable that
 *     two of the classes expose, each its own, is named name__OcClass in one of them.
 *  2. A method that exposes nothing stays text until it is called for the first time (the resource ocLater, a line for each
 *     method, its lines parted by 01x). UNKNOWN makes the method then. Most programs call a few hundred of five thousand.
 *  tests/faults.rex and tests/native.rex compare what this text answers with what the classes answer.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24, 2026-12-30. */
parse arg file; if file == "" then file = "umi/objc_run.rex"
parse source . . me; here = me~left(me~lastPos("/tools/")); nl = "0a"x
b = .array~of("/* objc_run.rex -- made by tools/one_text.rex: change the classes, not this.", " *  Architecture: Tom Dyer. Code: Claude (Opus 5.6). */", "return ocRun(arg(1))", "::options digits 60")
order = .array~new; members = .directory~new                                  /* the chain, from below; the pieces of each */
do n over .array~of("OcProject", "OcLex", "OcParse", "OcRuntime", "OcFoundation", "OcMore", "OcEvery", "OcRegex", "OcEveryNS", "OcMirror", "OcReal", "OcUnicode", "OcText", "OcLib", "OcLang", "OcOwn", "OcZones", "OcDate", "OcFlow", "OcRest", "OcMeasure", "OcWide", "OcKeep", "OcGcd", "OcCore", "OcClib", "OcCrew", "OcOld", "OcTables", "OcChild", "OcWeb", "OcSundry", "OcXml", "OcUnder", "OcShare", "OcRecord", "OcEngine", "OcRun")
  f = here || n".cls"; t = charin(f, 1, chars(f)); call stream f, "c", "close"
  inside = .false; piece = .nil; owner = ""
  do l over t~makeArray(nl)
    if l~upper~left(10) == "::REQUIRES" | l~upper~left(9) == "::OPTIONS" then do
      if l~upper~left(9) == "::OPTIONS" & l \== "::options digits 60" then do; say "another ::options in" n; exit 1; end
      iterate
    end
    /* what only a reader needs stays in the classes: the µMI has little room */
    k = l~strip; if inside then do; if k~right(2) == "*/" then inside = .false; iterate; end
    if k == "" then iterate
    if k~left(2) == "/*" then if k~pos("*/") = 0 then do; inside = .true; iterate; end; else if k~pos("*/") = k~length - 1 then iterate
    if k~left(8) == "::class " then do
      parse var k . c . "subclass" up .; owner = ""
      if c == "OcFoundation" then owner = c; else if order~items > 0 then if up == order~lastItem then owner = c
      if owner \== "" then do; order~append(c); members[c] = .array~new; piece = .nil; iterate; end
    end
    if owner == "" then do; b~append(k); iterate; end
    if k~left(2) == "::" then do; piece = .array~of(k); members[owner]~append(piece); end; else piece~append(k)
  end
end
if order~lastItem \== "OcEngine" then do; say "the chain ends with" order~lastItem; exit 1; end

/* who defines what: the names from below, and the variables */
defs = .directory~new; vars = .directory~new; attrs = .directory~new
do c over order; do p over members[c]
  parse value p[1]~translate(" ", '"') with kind name .; name = name~upper; if kind == "::attribute" then do; attrs[name] = c; if \vars~hasIndex(name) then vars[name] = .array~new; if \vars[name]~hasItem(c) then vars[name]~append(c); if wordpos("set", p[1]) = 0 then call define name, c; if wordpos("get", p[1]) = 0 then call define name"=", c; iterate; end
  call define name, c; do v over exposed(p); if \vars~hasIndex(v) then vars[v] = .array~new; if \vars[v]~hasItem(c) then vars[v]~append(c); end
end; end

/* one class of it */
supers = .directory~new; out = .array~new; later = .array~new; dropped = 0
do i = order~items to 1 by -1; c = order[i]; do p over members[c]
  parse value p[1]~translate(" ", '"') with kind name .; name = name~upper; if kind == "::attribute" then do; out~append(p); iterate; end
  if defs[name]~lastItem \== c then if \supers~hasIndex(name"/"c) then do; dropped = dropped + 1; iterate; end      /* nobody can reach it */
  q = p~copy; if defs[name]~lastItem \== c then q[1] = q[1]~changeStr(.array~of("::method" word(p[1]~translate(" ", '"'), 2))[1], "::method" word(p[1], 2) || "__" || c)
  if kind == "::method" then do
    ex = exposed(p); mine = .array~new; do v over ex; if vars[v]~items > 1 then do; keeps = vars[v]~lastItem; if attrs~hasIndex(v) then keeps = attrs[v]; if keeps \== c then mine~append(v); end; end
    do j = 2 to q~items
      l = q[j]; do v over mine; l = renamed(l, v, v~lower || "__" || c); end
      do forever; k = l~pos(":super"); if k = 0 then leave; a = l~lastPos("~", k); m = l~substr(a + 1, k - a - 1); low = below(m~upper, c); if low == "" then do; l = l~left(k - 1) || "01"x || l~substr(k + 1); iterate; end; supers[m~upper"/"low] = 1; l = l~left(k - 1) || "__" || low || l~substr(k + 6); end
      q[j] = l~changeStr("01"x, ":")~changeStr("self~hasMethod(", "self~hasMethodNow(")
    end
    plain = ex~items = 0; do l over q; if l~pos(".context") > 0 | l~pos(":super") > 0 then plain = .false; end
    if plain then do; h = word(q[1]~translate(" ", '"'), 2)~upper; s = h; do j = 2 to q~items; s = s || "01"x || q[j]; end; if s~pos("01"x || "::") > 0 then do; say "a method cannot wait:" h; exit 1; end; later~append(s); iterate; end
  end
  out~append(q)
end; end
/* a class of the chain that the code names, as a key and nothing more, stays as an empty one */
do c over order; if c == "OcEngine" then iterate; seen = .false
  do q over out until seen; do l over q until seen; seen = named(l, c); end; end
  if \seen then do l over later until seen; seen = named(l, c); end
  if seen then b~append("::class" c)
end
b~append("::class OcEngine public")
do q over out; do l over q; b~append(l); end; end
b~appendAll(.array~of("::method laterOnes class unguarded", "expose table", 'if \var("table") then do; t = .stringTable~new; do l over .resources~ocLater; t[l~left(l~pos("01"x) - 1)] = l; end; table = t; end; return table', "::method hasMethodNow unguarded", "use strict arg n", "if self~class~laterOnes~hasIndex(n~upper) then return .true; return self~hasMethod(n)", "::method unknown unguarded", "use strict arg n, a", "t = self~class~laterOnes; if \t~hasIndex(n) then raise syntax 97.001 array(self, n); m = t[n]", 'if m~isA(.string) then do; m = .Method~new(n, ("numeric digits 60" || m~substr(m~pos("01"x)))~makeArray("01"x), .context~package); m~setUnguarded; t[n] = m; end', "self~setMethod(n, m); forward message (n) arguments (a)", "::resource ocLater"))
b~appendAll(later); b~append("::END")
t = b~toString("L", nl) || nl
call SysFileDelete file; call charout file, t; call stream file, "c", "close"
say file t~length "bytes," later~items "methods wait as text," dropped "that nothing can reach left out"
exit
named: procedure; parse arg l, c; k = l~caselessPos("."c); if k = 0 then return .false; return \l~substr(k + c~length + 1, 1)~matchChar(1, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.")
define: use arg n, c; if \defs~hasIndex(n) then defs[n] = .array~new; if \defs[n]~hasItem(c) then defs[n]~append(c); return
below: procedure expose defs order              /* the next class below c that defines n */
  use arg n, c; r = ""; if defs~hasIndex(n) then do x over defs[n]; if x == c then leave; r = x; end; return r
exposed: procedure                              /* the variables behind expose, in capitals */
  use arg p; r = .array~new; do i = 2 to min(3, p~items); if p[i]~word(1)~lower \== "expose" then iterate; parse value p[i] with . w ";" .; if w~pos("/*") > 0 then w = w~left(w~pos("/*") - 1); do v over w~space~makeArray(" "); r~append(v~upper); end; leave; end; return r
renamed: procedure                              /* a variable by another name, outside of quotes, messages and calls */
  use arg l, v, new; r = ""; i = 1; w = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_!?."; bv = v~lower
  do while i <= l~length; c = l~subchar(i)
    if c == '"' | c == "'" then do; k = l~pos(c, i + 1); if k = 0 then k = l~length; s = l~substr(i, k - i + 1); if s~substr(2, max(0, s~length - 2))~lower == bv & r~right(4)~lower == "var(" then s = c || new || c; r = r || s; i = k + 1; iterate; end
    if l~substr(i, 2) == "/*" then do; k = l~pos("*/", i); if k = 0 then k = l~length; r = r || l~substr(i, k - i + 2); i = k + 2; iterate; end
    if w~pos(c) = 0 then do; r = r || c; i = i + 1; iterate; end
    k = l~verify(w, , i); if k = 0 then k = l~length + 1; s = l~substr(i, k - i); if s~lower == bv & r~strip("T")~right(1) \== "~" & l~substr(k, 1) \== "(" then s = new; r = r || s; i = k
  end; return r
