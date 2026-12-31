/* OcLex.cls -- Objective-C source to tokens.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Tokens: k (id num str ostr chr at op end), v, line. at: @interface,
 *  @"..." is ostr, @[ @{ @( and a lone @ are op. #define, with
 *  or without arguments, is carried out, and so are #ifdef, #ifndef, #else,
 *  #endif and the plainer kinds of #if. #import and #include read the file
 *  when it is among those given (OcProject.cls); in a text that is one file
 *  they are passed over; anything else is refused. A token knows how it was written
 *  and if there was a gap before it, for # in macros.
 */
::requires "OcProject.cls"
::options digits 60
::class OcTok public
::constant module_version "0.32"
::constant module_lastChanged "2026-12-26"
::attribute k get unguarded
::attribute v get unguarded
::attribute line get unguarded
::attribute m get unguarded          /* of a #define: its parameters or .nil, its tokens */
::attribute text unguarded           /* as it was written */
::attribute gap unguarded            /* blanks before it */
::attribute tags unguarded           /* the __attribute__ words before it that mean something */
::method init unguarded
  expose k v line m text gap tags
  use strict arg k, v, line, m = .nil
  text = v; gap = .false; tags = .nil
::method onLine unguarded                              /* the same, on another line */
  expose k v m text gap
  use strict arg line
  n = .OcTok~new(k, v, line, m); n~text = text; n~gap = gap
  return n

/* a refusal: code, line and words, through an ooRexx syntax condition */
::class OcRefusal public
::constant module_version "0.32"
::constant module_lastChanged "2026-12-26"
::method at class unguarded
  use strict arg code, line, what
  raise syntax 98.900 array("OCREFUSE" || "1f"x || code || "1f"x || line || "1f"x || what)

::class OcLex public
::constant module_version "0.32"
::constant module_lastChanged "2026-12-26"
::method scan class unguarded
  expose first shelf oneFile
  use strict arg src, shelf = (.directory~new)
  if \var("first") then do                                 /* what Apple's headers define as macros */
    n = "0a"x; first = self~raw("#define FOUNDATION_EXPORT extern" || n || "#define FOUNDATION_EXTERN extern" || n || "#define OBJC_EXTERN extern" || n || "#define OBJC_EXPORT extern" || n || "#define NS_INLINE static inline" || n || "#define NS_ERROR_ENUM(d, n) NS_ENUM(NSInteger, n)" || n || "#define NS_CLOSED_ENUM(t, n) NS_ENUM(t, n)" || n || "#define NSParameterAssert(c) NSAssert((c), @""Invalid parameter not satisfying: %s"", #c)" || n || "#define NSCParameterAssert(c) NSCAssert((c), @""Invalid parameter not satisfying: %s"", #c)" || n || "#define assert(c) __assert_here((c), #c)" || n || "#define NS_DURING @try {" || n || "#define NS_HANDLER } @catch (NSException *localException) {" || n || "#define NS_ENDHANDLER }" || n || "#define NS_VALUERETURN(v, t) return (v)" || n || "#define NS_VOIDRETURN return" || n || self~clibMacros~changeStr(";", n))
    first~delete(first~items)
    m = ""; do w over self~typeMacros~makeArray(" "); parse var w a "=" b; m = m || "#define __" || a || "_TYPE__" b~translate(" ", "+") || n; end
    m = self~raw(m); m~delete(m~items); first~appendAll(m)
  end
  files = .OcProject~files(src)
  oneFile = files~items = 0; if oneFile then do; l = self~begin(src); l~appendAll(self~raw(src)); return self~tagged(self~expand(l, .directory~new, .set~new)); end
  /* several files: each that is no header is compiled by itself */
  ctx = .directory~new; ctx["files"] = files; ctx["seen"] = .set~new; ctx["deep"] = 0; units = .array~new
  do f over files
    if self~header(f[1]) then iterate
    ctx["macros"] = .directory~new; ctx["once"] = .set~new; ctx["new"] = .set~new
    l = self~begin(src); r = self~raw(f[3], .false, ctx, f); r~delete(r~items); l~appendAll(r)
    ctx["seen"] = ctx["seen"]~union(ctx["new"])
    units~append(.array~of(f, self~tagged(self~expand(l, .directory~new, .set~new))))
  end
  if units~items = 0 then .OcRefusal~at("NO_MAIN", 1, "there are only headers here")
  do u over units; u~append(self~outer(u[2])); end                 /* its own names, and all outside of braces */
  out = .array~new
  do i = 1 to units~items
    u = units[i]; clash = .set~new
    do w over u[3][1]; do j = 1 to units~items; if j \= i then if units[j][3][2]~hasIndex(w) then clash~put(w); end; end
    out~append(.OcTok~new("unit", u[1][1], u[1][2] + 1, clash)); out~appendAll(u[2])
  end
  out~append(.OcTok~new("end", "", files~lastItem[2] + files~lastItem[3]~countStr("0a"x)))
  return out
::constant clibMacros "#define errno (*__error());#define st_atime st_atimespec.tv_sec;#define st_mtime st_mtimespec.tv_sec;#define st_ctime st_ctimespec.tv_sec;#define S_ISDIR(m) (((m) & 0170000) == 0040000);#define S_ISREG(m) (((m) & 0170000) == 0100000);#define S_ISLNK(m) (((m) & 0170000) == 0120000);#define SIG_DFL ((void (*)(int))0);#define SIG_IGN ((void (*)(int))1);#define SIG_ERR ((void (*)(int))-1);#define PTHREAD_MUTEX_INITIALIZER {850045863, {0}};#define PTHREAD_RECURSIVE_MUTEX_INITIALIZER {850045858, {0}};#define PTHREAD_ERRORCHECK_MUTEX_INITIALIZER {850045857, {0}};#define PTHREAD_COND_INITIALIZER {1018212795, {0}};#define PTHREAD_RWLOCK_INITIALIZER {766030772, {0}};#define PTHREAD_ONCE_INIT {816954554, {0}};#define OS_UNFAIR_LOCK_INIT ((os_unfair_lock){0});#define OS_SPINLOCK_INIT 0;#define timerclear(t) ((t)->tv_sec = (t)->tv_usec = 0)"
::constant typeMacros "SIZE=unsigned+long PTRDIFF=long WCHAR=int WINT=unsigned+int INTMAX=long UINTMAX=unsigned+long INTPTR=long UINTPTR=unsigned+long INT8=signed+char INT16=short INT32=int INT64=long UINT8=unsigned+char UINT16=unsigned+short UINT32=unsigned+int UINT64=unsigned+long INT_LEAST8=signed+char INT_LEAST16=short INT_LEAST32=int INT_LEAST64=long UINT_LEAST8=unsigned+char UINT_LEAST16=unsigned+short UINT_LEAST32=unsigned+int UINT_LEAST64=unsigned+long INT_FAST8=signed+char INT_FAST16=long INT_FAST32=long INT_FAST64=long CHAR16=unsigned+short CHAR32=unsigned+int"
::method begin class private unguarded                     /* the variables of getopt only where it is used: optarg may be anybody's name */
  expose first
  use strict arg src
  l = first~copy; if src~pos("getopt") > 0 then do; r = self~raw("#define optarg (*__optarg())" || "0a"x || "#define optind (*__optind())" || "0a"x || "#define opterr (*__opterr())" || "0a"x || "#define optopt (*__optopt())"); r~delete(r~items); l~appendAll(r); end; return l
::method header class unguarded
  use strict arg name
  return wordpos(name~substr(name~lastPos(".") + 1)~lower, "h hh hpp pch def inc inl") > 0 & name~pos(".") > 0

/* the names a unit has static outside of all braces, and all words there */
::method outer class private unguarded
  use strict arg l
  own = .set~new; all = .set~new; deep = 0; i = 0
  do while i < l~items
    i = i + 1; t = l[i]
    if t~k == "op" then do
      if "{([@{@[@("~pos(t~v) > 0 & t~v \== "@" then deep = deep + 1; if "})]"~pos(t~v) > 0 then deep = deep - 1
    end
    if deep > 0 | t~k \== "id" then iterate
    if t~v \== "static" then do; all~put(t~v); iterate; end
    last = ""; d = 0; skip = .false
    do j = i + 1 to l~items
      x = l[j]; v = x~v; if x~k \== "op" then do; if x~k == "id" & d = 0 & \skip then last = v; iterate; end
      if d = 0 & \skip & v == "(" & j + 2 <= l~items then if wordpos(l[j + 1]~v, "* ^") > 0 then do; last = l[j + 2]~v; if last \== "" then own~put(last); skip = .true; end
      if d = 0 & \skip & wordpos(v, "= ; ( [ ,") > 0 then do; if last \== "" then own~put(last); skip = .true; end
      if d = 0 & v == "," then skip = .false
      if d = 0 & v == ";" then leave
      if wordpos(v, "( [ { @[ @{ @(") > 0 then do; if v == "{" & l[j - 1]~v == ")" then leave; d = d + 1; end
      if wordpos(v, ") ] }") > 0 then d = d - 1
    end
  end
  return .array~of(own, all~union(own))

/* the file an #import names */
::method wanted class private unguarded
  use strict arg ctx, name, from, line
  hits = .array~new; dir = from~left(from~lastPos("/")); short = name~substr(name~lastPos("/") + 1)
  do f over ctx["files"]; if f[1] == dir || name | f[1] == name then return f; end
  do f over ctx["files"]; if f[1]~right(name~length + 1) == "/" || name then hits~append(f); end
  if hits~items = 0 then do f over ctx["files"]; if f[1]~substr(f[1]~lastPos("/") + 1) == short then hits~append(f); end
  if hits~items > 1 then .OcRefusal~at("MISSING_FILE", line, "more than one of the files given could be" name)
  if hits~items = 0 then return .nil
  return hits[1]

::method headName class private unguarded
  use strict arg d
  parse var d "<" n ">"; if d~pos("<") = 0 then parse var d '"' n '"'
  return n~strip
::method onShelf class private unguarded
  expose shelf
  use strict arg d, ctx, file, line
  if \var("shelf") then return .false
  if \shelf~hasIndex(self~headName(d)) then return .false
  if ctx \== .nil then if self~wanted(ctx, self~headName(d), file[1], line) \== .nil then return .false      /* the program brings one */
  return .true
::method fromShelf class private unguarded
  expose shelf
  use strict arg n
  return shelf[n]

/* macros carried out: busy holds those being carried out already */
::method expand class private unguarded
  expose oneFile
  use strict arg list, macros, busy
  out = .array~new; i = 0; shift = 0; told = ""         /* #line 100 "a.y" */
  do while i < list~items
    i = i + 1; t = list[i]
    if t~k == "define" then do; macros[t~v] = t~m; iterate; end
    if t~k == "undef" then do; macros~remove(t~v); iterate; end
    if t~k == "lines" then do; shift = t~v; if t~m \== "" then told = t~m; iterate; end
    if told \== "" & t~k == "id" then if t~v == "__FILE__" | t~v == "__FILE_NAME__" then do; w = told; if t~v == "__FILE_NAME__" then w = w~substr(w~lastPos("/") + 1); out~append(.OcTok~new("str", w, t~line)); iterate; end
    if t~v == "__LINE__" & t~k == "id" & shift \= 0 then do; out~append(.OcTok~new("num", t~line + shift, t~line)); iterate; end
    if t~k \== "id" then do; out~append(t); iterate; end
    if \macros~hasIndex(t~v) | busy~hasIndex(t~v) then do; if "_T"~pos(t~v~left(1)) > 0 then do; k = wordpos(t~v, .OcCondition~names3); if k > 0 then t = .OcTok~new("num", word(.OcCondition~values3, k), t~line); end; out~append(t); iterate; end
    m = macros[t~v]; inner = busy~union(.set~of(t~v)); body = m[2]
    if m[1] \== .nil then do
      if i = list~items then do; out~append(t); iterate; end
      if list[i + 1]~k \== "op" | list[i + 1]~v \== "(" then do; out~append(t); iterate; end
      args = .array~new; one = .array~new; depth = 1; i = i + 2
      do while i <= list~items
        x = list[i]
        if x~k == "end" then .OcRefusal~at("PARSE", t~line, "the macro" t~v "is not closed")
        if x~k == "op" then do
          if x~v == "(" | x~v == "[" | x~v == "{" | x~v == "@[" | x~v == "@{" | x~v == "@(" then depth = depth + 1
          if x~v == ")" | x~v == "]" | x~v == "}" then depth = depth - 1
          if depth = 0 then leave
          if x~v == "," & depth = 1 then do; args~append(one); one = .array~new; i = i + 1; iterate; end
        end
        one~append(x); i = i + 1
      end
      args~append(one)
      names = m[1]; rest = .false; alias = ""
      if names~items > 0 then if names~lastItem~right(3) == "..." then do; rest = .true; alias = names~lastItem~left(names~lastItem~length - 3); end
      fixed = names~items - rest
      if fixed = 0 & \rest & args~items = 1 & one~items = 0 then args = .array~new
      if args~items < fixed | (args~items > fixed & \rest) then .OcRefusal~at("PARSE", t~line, "the macro" t~v "takes" fixed "argument(s) and is given" args~items)
      by = .directory~new; as = .directory~new                /* carried out, and as they were given */
      do j = 1 to fixed; r = self~expand(args[j], macros, busy); if oneFile == .true then do k = 1 to r~items; if r[k]~k == "id" & r[k]~v == "__LINE__" then r[k] = .OcTok~new("num", t~line, t~line); end; by[names[j]] = r; as[names[j]] = args[j]; end
      if rest then do
        more = .array~new; plain = .array~new
        do j = fixed + 1 to args~items
          if j > fixed + 1 then plain~append(.OcTok~new("op", ",", t~line)); plain~appendAll(args[j])
          if j > fixed + 1 then more~append(.OcTok~new("op", ",", t~line))
          more~appendAll(self~expand(args[j], macros, busy))
        end
        by["__VA_ARGS__"] = more; as["__VA_ARGS__"] = plain; if alias \== "" then do; by[alias] = more; as[alias] = plain; end
      end
      body = self~filled(m[2], by, as, t~line)
    end
    else if m[3] then body = self~filled(m[2], .directory~new, .directory~new, t~line)
    r = self~expand(body, macros, inner)
    if r~items > 0 & i < list~items then do                 /* F(3) that ends in G, and (4) follows */
      z = r~lastItem
      if z~k == "id" then if macros~hasIndex(z~v) & \inner~hasIndex(z~v) then if macros[z~v][1] \== .nil & list[i + 1]~k == "op" & list[i + 1]~v == "(" then do
        r~delete(r~items); list = list~section(i + 1); list~insert(z~onLine(t~line), .nil); i = 0
      end
    end
    do x over r
      if (shift \= 0 | told \== "") & x~k == "id" then do
        if x~v == "__LINE__" then do; out~append(.OcTok~new("num", t~line + shift, t~line)); iterate; end
        if told \== "" & (x~v == "__FILE__" | x~v == "__FILE_NAME__") then do; w = told; if x~v == "__FILE_NAME__" then w = w~substr(w~lastPos("/") + 1); out~append(.OcTok~new("str", w, t~line)); iterate; end
      end
      out~append(x~onLine(t~line))
    end
  end
  return out

/* a macro's words with its arguments in them; # and ## */
::method filled class private unguarded
  use strict arg list, by, as, line
  out = .array~new; i = 0; join = .false
  do while i < list~items
    i = i + 1; x = list[i]; op = ""; if x~k == "op" then op = x~v
    if op == "##" then do
      if i < list~items & out~items > 0 then if out~lastItem~k == "op" & out~lastItem~v == "," then if by~hasIndex("__VA_ARGS__") & by~hasIndex(list[i + 1]~v) then if by[list[i + 1]~v] == by["__VA_ARGS__"] then do
        if by["__VA_ARGS__"]~items = 0 then do; out~delete(out~items); i = i + 1; end      /* , ## of nothing */
        iterate
      end
      join = out~items > 0 | join; iterate
    end
    if x~k == "id" & x~v == "__VA_OPT__" & i < list~items then do                          /* only when there are more */
      deep = 0; part = .array~new
      do i = i + 1 to list~items
        y = list[i]; if y~k == "op" then do; if y~v == "(" then deep = deep + 1; if y~v == ")" then deep = deep - 1; end
        if deep = 0 then leave; if deep > 1 | \(y~k == "op" & y~v == "(") then part~append(y)
      end
      if by~hasIndex("__VA_ARGS__") then if by["__VA_ARGS__"]~items > 0 then out~appendAll(self~filled(part, by, as, line))
      iterate
    end
    if op == "#" & as~items > 0 then do                     /* the argument as a text */
      i = i + 1; if i > list~items then .OcRefusal~at("PARSE", line, "# at the end of a macro")
      if \as~hasIndex(list[i]~v) then .OcRefusal~at("PARSE", line, "#" list[i]~v || ", which is no parameter of the macro")
      s = ""; do y over as[list[i]~v]; if y~gap & s \== "" then s = s || " "; s = s || y~text; end
      new = .array~of(.OcTok~new("str", s, line)); new[1]~text = '"' || s~changeStr("\", "\\")~changeStr('"', '\"') || '"'
    end
    else do
      next = ""; if i < list~items then if list[i + 1]~k == "op" then next = list[i + 1]~v
      if x~k == "id" & by~hasIndex(x~v) then do
        if as~hasIndex(x~v) & (join | next == "##") then new = as[x~v]~copy; else new = by[x~v]~copy
        if new~items > 0 then do; y = new[1]~onLine(line); y~gap = x~gap; new[1] = y; end
        else if next == "##" & \join then do; join = .false; i = i + 1; iterate; end          /* nothing ## b is b */
      end
      else new = .array~of(x)
    end
    if join & new~items > 0 & out~items > 0 then do
      a = out~lastItem; w = a~text || new[1]~text; g = a~gap; two = self~raw(w, .true); two~delete(two~items)
      if two~items \= 1 then .OcRefusal~at("PARSE", line, a~text "##" new[1]~text "makes no word of C")
      y = two[1]~onLine(line); y~gap = g; out[out~items] = y; new~delete(1)
    end
    out~appendAll(new); join = .false
  end
  return out

/* is the text after this #if to be read? */
::method holds class private unguarded
  use strict arg d, macros, line
  parse var d w x
  x = x~strip
  if w == "ifdef" | w == "ifndef" then return (macros~hasIndex(x~word(1)) | .OcCondition~standing(x~word(1)) \== "") = (w == "ifdef")
  toks = self~raw(x); toks~delete(toks~items)
  l = .array~new; i = 0                                    /* defined X and __has_..(..) before the macros are carried out */
  do while i < toks~items
    i = i + 1; t = toks[i]
    if t~k \== "id" then do; l~append(t); iterate; end
    if t~v == "__LINE__" then do; l~append(.OcTok~new("num", line, line)); iterate; end
    if t~v == "defined" & i < toks~items then do
      open = toks[i + 1]~v == "("; i = i + 1 + open
      l~append(.OcTok~new("num", macros~hasIndex(toks[i]~v) | .OcCondition~standing(toks[i]~v) \== "", line)); i = i + open; iterate
    end
    if wordpos(t~v, "__has_feature __has_include __has_include_next __has_extension __has_attribute __has_builtin __has_warning __has_cpp_attribute __has_c_attribute __has_objc_attribute __is_identifier") > 0 & i < toks~items then do
      n = ""; do i = i + 1 to toks~items; n = n || toks[i]~v; if toks[i]~v == ")" then leave; end
      yes = wordpos(n, "(objc_arc) (blocks) (objc_arc_weak) (objc_arr) (objc_generics) (objc_array_literals) (objc_dictionary_literals) (objc_boxed_expressions) (objc_subscripting) (objc_instancetype) (nullability) (objc_kindof) (c_static_assert) (c_generic_selections) (c_alignof) (c_alignas) (c_atomic) (attribute_deprecated_with_message) (objc_fixed_enum) (objc_property_explicit_atomic) (objc_class_property)") > 0
      if t~v~pos("include") > 0 then yes = n~pos("<Foundation/") > 0 | wordpos(n, "(<stdio.h>) (<stdlib.h>) (<string.h>) (<stdint.h>) (<stdbool.h>) (<math.h>) (<objc/runtime.h>) (<objc/message.h>) (<stdatomic.h>) (<dispatch/dispatch.h>)") > 0
      l~append(.OcTok~new("num", yes, line)); iterate
    end
    l~append(t)
  end
  toks = self~expand(l, macros, .set~new)
  if toks~items = 0 then .OcRefusal~at("PARSE", line, "#if without a condition")
  c = .OcCondition~new(toks, line); v = c~value
  return v \= 0

::method tokens class unguarded
  use strict arg src
  return self~raw(src)

::method raw class private unguarded
  use strict arg src, inMacro = .false, ctx = .nil, file = .nil, quiet = .false
  src = src~changeStr("0d"x, "") || "0a"x
  n = src~length; p = 1; line = 1; out = .array~new; macros = .directory~new; ifs = .array~new
  kept = .array~new; shift = 0
  if ctx \== .nil then do; macros = ctx["macros"]; line = file[2] + 1; end
  nl = "0a"x
  idc = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789$"
  fresh = \inMacro; gap = .false
  do while p <= n
    c = src~subchar(p); c2 = src~substr(p, 2)
    select
      when c == nl then do; line = line + 1; p = p + 1; fresh = \inMacro; gap = .true; iterate; end
      when c == " " | c == "09"x | c == "0c"x | c == "0b"x then do; p = p + 1; gap = .true; iterate; end
      when c2 == "\" || nl then do; line = line + 1; p = p + 2; iterate; end
      when c2 == "//" then do; p = src~pos(nl, p); iterate; end
      when c2 == "/*" then do
        q = src~pos("*/", p + 2)
        if q = 0 then .OcRefusal~at("PARSE", line, "a comment is not closed")
        line = line + src~substr(p, q - p)~countStr(nl); p = q + 2; gap = .true; iterate
      end
      when c == "#" & fresh then do
        q = src~pos(nl, p)
        do while src~substr(q - 1, 1) == "\"
          q = src~pos(nl, q + 1)
        end
        d = src~substr(p + 1, q - p - 1)~changeStr("\" || nl, " ")~strip
        w = d~word(1); i = w~verify("abcdefghijklmnopqrstuvwxyz_"); if i > 1 then do; w = w~left(i - 1); d = w d~strip~substr(i); end
        live = .true; do x over ifs; if \x[1] then live = .false; end
        select
          when wordpos(w, "if ifdef ifndef") > 0 then do
            if live then do; v = self~holds(d, macros, line + shift); ifs~append(.array~of(v, v)); end
            else ifs~append(.array~of(.false, .true))
          end
          when w == "else" | w == "endif" | w == "elif" then do
            if ifs~items = 0 then .OcRefusal~at("PARSE", line, "#" || w "without #if")
            if w == "endif" then ifs~delete(ifs~items)
            else if w == "elif" then do
              if ifs~lastItem[2] then ifs~lastItem[1] = .false
              else do; v = self~holds("if" d~subWord(2), macros, line + shift); ifs~lastItem[1] = v; ifs~lastItem[2] = v; end
            end
            else ifs~lastItem[1] = \ifs~lastItem[2]
          end
          when \live then nop
          when wordpos(w, "import include") > 0 & self~onShelf(d, ctx, file, line) then do      /* a library that the host added */
            q2 = self~headName(d); if macros~hasIndex("<" || q2) then nop
            else do; macros["<" || q2] = .array~new; r = self~raw(self~fromShelf(q2)); r~delete(r~items); do y over r; if y~k == "define" then macros[y~v] = y~m; out~append(y~onLine(line)); end; end
          end
          when wordpos(w, "import include") > 0 & ctx \== .nil then do
            parse value d~substr(w~length + 1)~strip with q1 2 name (q1) .; if q1 == "<" then parse var d "<" name ">"
            f = self~wanted(ctx, name~strip, file[1], line)
            if f == .nil then do; if q1 == '"' then .OcRefusal~at("MISSING_FILE", line, "the file" name "is imported, and is not among the files given"); end
            else if w == "import" & ctx["once"]~hasIndex(f[1]) then nop
            else do
              ctx["once"]~put(f[1]); outside = self~depth(out) + self~depth(kept) = 0
              if outside then ctx["new"]~put(f[1])
              if quiet & outside then do; self~sift(out, kept); out = .array~new; end      /* a file without a guard may be another text each time; in the midst of an enum or a table it belongs to that */
              ctx["deep"] = ctx["deep"] + 1; if ctx["deep"] > 60 then .OcRefusal~at("PARSE", line, name "includes itself without end")
              r = self~raw(f[3], .false, ctx, f, outside & ctx["seen"]~hasIndex(f[1]) & (w == "import" | self~guarded(f[1], f[3]))); r~delete(r~items); ctx["deep"] = ctx["deep"] - 1
              if quiet & outside then kept~appendAll(r); else out~appendAll(r)
            end
          end
          when wordpos(w, "import include") > 0 & d~pos("<iso646.h>") > 0 then do
            q2 = "0a"x; do y over "and=&& or=|| not=! and_eq=&= or_eq=|= xor=^ xor_eq=^= not_eq=!= bitand=& bitor=| compl=~"~makeArray(" "); q2 = q2 || "#define" y~translate(" ", "=")~word(1) y~substr(y~pos("=") + 1) || "0a"x; end
            q2 = self~raw(q2); q2~delete(q2~items); do y over q2; macros[y~v] = y~m; out~append(y); end
          end
          when w == "pragma" & (d~pos("push_macro") > 0 | d~pos("pop_macro") > 0) then do
            parse var d '"' q2 '"'; if \var("pushed") then pushed = .directory~new; if \pushed~hasIndex(q2) then pushed[q2] = .array~new
            if d~pos("push_macro") > 0 then do; y = .nil; if macros~hasIndex(q2) then y = macros[q2]; pushed[q2]~append(.array~of(y)); end
            else if pushed[q2]~items > 0 then do
              y = pushed[q2]~lastItem[1]; pushed[q2]~delete(pushed[q2]~items)
              if y == .nil then do; macros~remove(q2); out~append(.OcTok~new("undef", q2, line)); end
              else do; macros[q2] = y; out~append(.OcTok~new("define", q2, line, y)); end
            end
          end
          when w == "pragma" & d~word(2)~left(4) == "pack" then do
            parse value d~substr(d~pos("pack") + 4)~space(0) with "(" x ")"; q2 = .array~new; do y over x~makeArray(","); if y~datatype("W") then do; if wordpos(y, "1 2 4 8 16") = 0 then .OcRefusal~at("PARSE", line, "#pragma pack(" || y || "): 1, 2, 4, 8 and 16 are allowed"); end; q2~append(y); end; out~append(.OcTok~new("pack", q2, line))
          end
          when w == "line" | w~datatype("W") then do                /* #line 100: __LINE__ counts from there */
            x = d~substr(w~length + 1)~strip; if w \== "line" then x = d; q2 = self~raw(x); q2~delete(q2~items); q2 = self~expand(q2, macros, .set~new)
            if q2~items = 0 then .OcRefusal~at("PARSE", line, "#line without a number"); x = q2[1]~v~word(1); if \x~datatype("W") then .OcRefusal~at("PARSE", line, "#line without a number")
            shift = x - line - 1; x = ""; if q2~items > 1 then if q2[2]~k == "str" then x = q2[2]~v; out~append(.OcTok~new("lines", shift, line, x))
          end
          when wordpos(w, "import include pragma warning ident") > 0 | w == "" then nop
          when w == "error" then .OcRefusal~at("PARSE", line, "#error" d~subWord(2))
          when w == "define" then do
            x = d~substr(7)~strip; q2 = x~verify(idc); if q2 = 0 then q2 = x~length + 1
            name = x~left(q2 - 1); body = x~substr(q2); names = .nil
            if body~left(1) == "(" then do
              parse var body "(" n2 ")" body
              names = .array~new; do y over n2~makeArray(","); if y~strip \== "" then names~append(y~strip); end
            end
            m = self~raw(body, .true); m~delete(m~items); marks = .false
            do y over m; if y~k == "op" then if y~v == "##" then marks = .true; end
            macros[name] = .array~of(names, m, marks)
            out~append(.OcTok~new("define", name, line, macros[name]))
          end
          when w == "undef" then do; macros~remove(d~word(2)); out~append(.OcTok~new("undef", d~word(2), line)); end
          otherwise .OcRefusal~at("UNSUPPORTED", line, "the directive #" || w)
        end
        line = line + src~substr(p, q - p)~countStr(nl)
        p = q; iterate
      end
      otherwise nop
    end
    if ifs~items > 0 then do
      live = .true; do x over ifs; if \x[1] then live = .false; end
      if \live then do; p = src~pos(nl, p); iterate; end
    end
    fresh = .false; p0 = p; had = out~items
    select
      when c == '"' | c2 == '@"' then do
        k = "str"
        if c == "@" then do; k = "ostr"; p = p + 1; end
        v = ""; p = p + 1; more = 0
        do forever
          ch = src~subchar(p)
          if ch == nl | p > n then .OcRefusal~at("PARSE", line, "a string is not closed")
          if ch == '"' then leave
          if ch == "\" then do
            if src~subchar(p + 1) == "0a"x then more = more + 1; ch = self~escape(src, p, line); len = ch~left(1)~c2d; ch = ch~substr(2)
            v = v || ch; p = p + len; iterate
          end
          v = v || ch; p = p + 1
        end
        p = p + 1
        out~append(.OcTok~new(k, v, line)); line = line + more
      end
      when c == "'" then do
        ch = src~subchar(p + 1); len = 1
        v = ""; q = p + 1
        do while src~subchar(q) \== "'"
          ch = src~subchar(q); if ch == nl | q > n then .OcRefusal~at("PARSE", line, "a character constant is not closed")
          if ch == "\" then do; ch = self~escape(src, q, line); q = q + ch~left(1)~c2d; v = v || ch~substr(2); end
          else do; v = v || ch; q = q + 1; end
        end
        if v == "" then .OcRefusal~at("PARSE", line, "a character constant holds a character")
        if v~length = 1 then do; o = v~c2d; if o > 127 then o = o - 256; end
        else do; if v~length > 4 then .OcRefusal~at("PARSE", line, "a character constant holds one character, and an int four at most"); o = v~c2d; if o > 2147483647 then o = o - 4294967296; end
        out~append(.OcTok~new("chr", o, line)); p = q + 1
      end
      when c~datatype("W") | (c == "." & src~substr(p + 1, 1)~datatype("W")) then do
        if c2~lower == "0x" then do
          q = src~verify("0123456789abcdefABCDEF'", "N", p + 2)
          if ".pP"~pos(src~subchar(q)) > 0 then do            /* 0x1.8p3 */
            h = src~substr(p + 2, q - p - 2); f = ""
            if src~subchar(q) == "." then do; i = src~verify("0123456789abcdefABCDEF", "N", q + 1); f = src~substr(q + 1, i - q - 1); q = i; end
            if "pP"~pos(src~subchar(q)) = 0 then .OcRefusal~at("PARSE", line, "a hexadecimal number with a point needs a p")
            i = q + 1; if "+-"~pos(src~subchar(i)) > 0 then i = i + 1; i = src~verify("0123456789", "N", i); o = src~substr(q + 1, i - q - 1); q = i
            numeric digits 1100; v = (h || f)~x2d * 2 ** (o - 4 * f~length); numeric digits 60; if v~pos(".") = 0 then v = v || ".0"; if v~pos("E") > 0 then v = v~changeStr("E+", "E")
          end
          else v = src~substr(p + 2, q - p - 2)~changeStr("'", "")~x2d "x"
        end
        else if c2~lower == "0b" then do; q = src~verify("01'", "N", p + 2); v = src~substr(p + 2, q - p - 2)~changeStr("'", "")~b2x~x2d "x"; end
        else do
          q = src~verify("0123456789.", "N", p)
          if "eE"~pos(src~subchar(q)) > 0 then do
            q = q + 1
            if "+-"~pos(src~subchar(q)) > 0 then q = q + 1
            q = src~verify("0123456789", "N", q)
          end
          v = src~substr(p, q - p)
          if v~length > 1 & v~left(1) == "0" & v~verify("0123456789") = 0 then do
            if v~verify("01234567") > 0 then .OcRefusal~at("PARSE", line, v "begins with 0, so it is octal, and has a digit that octal does not have")
            o = 0; do i = 1 to v~length; o = o * 8 + v~subchar(i); end; v = o "x"
          end
        end
        parse var v v s
        do while "uUlLfF"~pos(src~subchar(q)) > 0
          s = s || src~subchar(q)~lower; q = q + 1
        end
        out~append(.OcTok~new("num", v s, line)); p = q
      end
      when idc~pos(c) > 0 then do
        q = src~verify(idc, "N", p); v = src~substr(p, q - p); p = q
        if wordpos(v, "L u U u8") > 0 & (src~subchar(p) == '"' | src~subchar(p) == "'") then do      /* L".." u'x' */
          e = src~subchar(p); w = ""; p = p + 1
          do while src~subchar(p) \== e
            ch = src~subchar(p); if ch == nl | p > n then .OcRefusal~at("PARSE", line, "a string is not closed")
            if ch == "\" then do; ch = self~escape(src, p, line); p = p + ch~left(1)~c2d; w = w || ch~substr(2); end
            else do; w = w || ch; p = p + 1; end
          end
          p = p + 1; of = word("int ushort uint char", wordpos(v, "L u U u8"))
          select
            when of == "char" & e == '"' then out~append(.OcTok~new("str", w, line))
            when e == '"' then out~append(.OcTok~new("wstr", w, line, of))
            otherwise do; w = self~points(w, line, of); if w~items \= 1 then .OcRefusal~at("PARSE", line, "a character constant holds one character"); out~append(.OcTok~new("chr", w[1], line)); end
          end
          iterate
        end
        if v == "NS_RETURNS_INNER_POINTER" | v == "CF_RETURNS_INNER_POINTER" then do; out~append(.OcTok~new("attr", "objc_returns_inner_pointer", line, "")); iterate; end
        if wordpos(v, .OcCondition~adviceWords) > 0 then iterate
        if v == "NS_VOIDRETURN" then v = "return"; if v == "__builtin_available" then do; out~append(.OcTok~new("at", "@available", line)); iterate; end
        if v == "IBAction" then v = "void"; if v == "FOUNDATION_STATIC_INLINE" | v == "CF_INLINE" then v = "NS_INLINE"
        if v == "NS_ROOT_CLASS" | v == "OBJC_ROOT_CLASS" then do; out~append(.OcTok~new("attr", "objc_root_class", line, "")); iterate; end
        if wordpos(v, .OcCondition~adviceCalls) > 0 & src~substr(p)~strip("L")~left(1) == "(" then do
          q = src~pos("(", p); deep = 0            /* advice for a compiler */
          do until deep = 0 | q > src~length; if src~subchar(q) == "(" then deep = deep + 1; if src~subchar(q) == ")" then deep = deep - 1; q = q + 1; end
          if v~left(11) == "__attribute" then do y over self~meant(src~substr(p, q - p), line); out~append(y); end
          p = q; iterate
        end
        out~append(.OcTok~new("id", v, line))
      end
      when c == "@" then do
        ch = src~subchar(p + 1)
        if ch~datatype("L") then do
          q = src~verify(idc, "N", p + 1); out~append(.OcTok~new("at", src~substr(p, q - p), line)); p = q
        end
        else if "[{("~pos(ch) > 0 then do; out~append(.OcTok~new("op", "@" || ch, line)); p = p + 2; end
        else do; out~append(.OcTok~new("op", "@", line)); p = p + 1; end
      end
      otherwise do
        op = c; c3 = src~substr(p, 3)
        if c2 == "[[" then do                              /* [[maybe_unused]] */
          q = src~pos("]]", p); if q > 0 then do; w = src~substr(p + 2, q - p - 2)~strip; h = w~translate(" ", "(:")~word(1)
            if w~length > 0 & (wordpos(h, "maybe_unused nodiscard noreturn deprecated fallthrough gnu clang _Noreturn unsequenced reproducible") > 0) & w~pos("[") = 0 then if w~words = 1 | w~pos("(") > 0 | w~pos(",") > 0 then do; p = q + 2; iterate; end; end
        end
        i = wordpos(c2, "<: :> <% %> %:")                    /* digraphs */
        if i > 0 & \(c2 == "<:" & c3 == "<::") then do
          op = "[]{}#"~subchar(i)
          if op == "#" then do; if \inMacro & out~items = had then do; src = src~overlay(" #", p); fresh = .true; iterate; end; out~append(.OcTok~new("op", copies("#", 1 + (src~substr(p, 4) == "%:%:")), line)); p = p + 2 + 2 * (src~substr(p, 4) == "%:%:"); end
          else do; out~append(.OcTok~new("op", op, line)); p = p + 2; end
        end
        else do
        if c == "#" & inMacro then do; if c2 == "##" then op = c2; out~append(.OcTok~new("op", op, line)); p = p + op~length; end
        else do
        if wordpos(c3, "<<= >>= ...") > 0 then op = c3
        else if wordpos(c2, "== != <= >= && || ++ -- += -= *= /= %= &= |= ^= -> << >>") > 0 then op = c2
        else if "+-*/%=<>!~&|^?:;,.()[]{}"~pos(c) = 0 then .OcRefusal~at("PARSE", line, "a character C does not have: '" || c || "'")
        out~append(.OcTok~new("op", op, line)); p = p + op~length
        end
        end
      end
    end
    if out~items > had then do; x = out~lastItem; x~text = src~substr(p0, p - p0); x~gap = gap; gap = .false; end
  end
  if quiet then do; self~sift(out, kept); out = kept; end
  out~append(.OcTok~new("end", "", line))
  return out
/* of a header an earlier file has read already, only the macros */
::method sift class private unguarded
  use strict arg from, into
  do x over from; if x~k == "define" | x~k == "undef" | x~k == "lines" then into~append(x); end
::method guarded class private unguarded                   /* #pragma once, or #ifndef and #define of one name */
  use strict arg name, t
  if wordpos(name~substr(name~lastPos(".") + 1)~lower, "inc def inl") > 0 then return .false
  g = ""
  do l over t~makeArray("0a"x)
    l = l~strip~changeStr("09"x, " "); if l~left(1) \== "#" then iterate
    l = l~substr(2)~strip; if l~word(1) == "pragma" & l~word(2) == "once" then return .true
    if l~word(1) == "ifndef" & g == "" then do; g = l~word(2); iterate; end
    if l~left(3) == "if " & g == "" & l~pos("!") > 0 & l~pos("defined") > 0 then do; parse var l "defined" g .; g = g~strip~strip("L", "(")~strip("T", ")")~strip; if g == "" then g = l~translate(" ", "()")~word(l~translate(" ", "()")~words); iterate; end
    if l~word(1) == "define" & g \== "" then return l~word(2) == g
  end
  return .false

::method depth class private unguarded
  use strict arg l
  d = 0; open = 0
  do i = 1 to l~items
    x = l[i]
    if x~k == "at" then do                                  /* between @implementation and @end is not outside */
      if x~v == "@end" then open = 0
      else if x~v == "@implementation" | x~v == "@interface" then open = 1
      else if x~v == "@protocol" & i + 2 <= l~items then if wordpos(l[i + 2]~v, "; ,") = 0 then open = 1
    end
    if x~k \== "op" then iterate; if wordpos(x~v, "( [ { @[ @{ @(") > 0 then d = d + 1; if wordpos(x~v, ") ] }") > 0 then d = d - 1
  end
  return d + open

/* what an __attribute__ says, as far as it changes what a program does */
::method meant class private unguarded
  use strict arg s, line
  r = .array~new; t = self~raw(s, .true); i = 1
  do while i <= t~items
    if t[i]~k == "id" then do
      w = t[i]~v~strip("B", "_"); x = ""
      if i < t~items then if t[i + 1]~v == "(" then do
        d = 0; do i = i + 1 to t~items; if t[i]~v == "(" then d = d + 1; if t[i]~v == ")" then d = d - 1; if d = 0 then leave; if d > 1 | t[i]~v \== "(" then x = x || t[i]~v~word(1); end
      end
      if wordpos(w, "cleanup constructor destructor packed aligned objc_root_class objc_returns_inner_pointer overloadable") > 0 then r~append(.OcTok~new("attr", w, line, x))
      if wordpos(w, "vector_size ext_vector_type mode alias") > 0 then .OcRefusal~at("UNSUPPORTED", line, "__attribute__((" || w || "))")
    end
    i = i + 1
  end
  return r
/* such words go to the word after them */
::method tagged class private unguarded
  use strict arg l
  any = .false; packs = .false; pk = ""; stack = .array~new; do t over l; if t~k == "attr" | t~k == "pack" then do; any = .true; leave; end; end
  if \any then return l
  out = .array~new; wait = .nil
  do t over l
    if t~k == "pack" then do                               /* #pragma pack(push, 1), (pop), (4), () */
      if t~v~items = 0 then pk = ""; do y over t~v; if y == "push" then stack~append(pk); else if y == "pop" then do; if stack~items > 0 then do; pk = stack~lastItem; stack~delete(stack~items); end; end; else if y~datatype("W") then pk = y; end; iterate
    end
    if packs then if t~k \== "attr" then do; packs = .false; if wait == .nil then wait = .array~new; wait~append(.array~of("packed", pk)); end
    if t~k == "attr" then do; if wait == .nil then wait = .array~new; wait~append(.array~of(t~v, t~m)); iterate; end
    if wait \== .nil then do; t = t~onLine(t~line); t~tags = wait; wait = .nil; end
    if pk \== "" then if t~k == "id" then packs = t~v == "struct" | t~v == "union"
    out~append(t)
  end
  return out
/* the characters of a UTF-8 text as numbers, for L".." and its like */
::method points class unguarded
  use strict arg s, line, of
  r = .array~new; i = 1
  do while i <= s~length
    b = s~subchar(i)~c2d; more = 0
    select
      when b < 128 then n = b
      when b >= 240 then do; n = b - 240; more = 3; end
      when b >= 224 then do; n = b - 224; more = 2; end
      when b >= 192 then do; n = b - 192; more = 1; end
      otherwise n = b
    end
    do j = 1 to more; n = n * 64 + s~substr(i + j, 1)~c2d // 64; end
    i = i + 1 + more
    if of == "ushort" & n > 65535 then do; n = n - 65536; r~append(55296 + n % 1024); n = 56320 + n // 1024; end
    r~append(n)
  end
  return r

/* the length read, as one byte, and the character an escape stands for */
::method escape class private unguarded
  use strict arg src, p, line
  e = src~subchar(p + 1)
  if "01234567"~pos(e) > 0 then do                      /* up to three octal digits */
    h = src~substr(p + 1, 3); q = h~verify("01234567"); if q > 0 then h = h~left(q - 1)
    o = 0; do i = 1 to h~length; o = o * 8 + h~subchar(i); end
    if o < 256 then return (h~length + 1)~d2c || o~d2c
    .OcRefusal~at("PARSE", line, "the escape \" || h "is more than a character holds")
  end
  if e == "0a"x then return "02"x                         /* the line goes on */
  i = "ntr\'""abvf?eE"~pos(e)
  if i > 0 then return "02"x || "0a090d5c272207080b0c3f1b1b"x~subchar(i)
  if e == "x" then do
    q = src~verify("0123456789abcdefABCDEF", "N", p + 2); h = src~substr(p + 2, q - p - 2)
    if h \== "" & h~length < 200 then if h~x2d < 256 then return (h~length + 2)~d2c || h~x2d~d2c
    if h \== "" then .OcRefusal~at("PARSE", line, "the escape \x" || h "is more than a character holds")
  end
  if e == "u" | e == "U" then do                        /* a character by its number, as UTF-8 */
    w = 4; if e == "U" then w = 8; h = src~substr(p + 2, w)
    if h~datatype("X") & h~pos(" ") = 0 then do
      n = h~x2d
      select
        when n < 128 then u = n~d2c
        when n < 2048 then u = (192 + n % 64)~d2c || (128 + n // 64)~d2c
        when n < 65536 then u = (224 + n % 4096)~d2c || (128 + n % 64 // 64)~d2c || (128 + n // 64)~d2c
        otherwise u = (240 + n % 262144)~d2c || (128 + n % 4096 // 64)~d2c || (128 + n % 64 // 64)~d2c || (128 + n // 64)~d2c
      end
      if n >= 55296 & n < 57344 then .OcRefusal~at("PARSE", line, "\" || e || h "is half of a pair and no character")
      return (w + 2)~d2c || u
    end
  end
  .OcRefusal~at("UNSUPPORTED", line, "the escape \" || e)

/* the arithmetic of #if: the macros are carried out already */
::class OcCondition public
::constant module_version "0.32"
::constant module_lastChanged "2026-12-26"
::method standing class unguarded                            /* what a compiler for a Mac has defined, "" for nothing */
  use strict arg w
  k = wordpos(w, self~names2)
  if k = 0 then do; k = wordpos(w, self~names3); if k > 0 then return word(self~values3, k); if wordpos(w, self~adviceWords) + wordpos(w, self~adviceCalls) + wordpos(w, self~known2) > 0 then return 1; return ""; end
  return word(self~values2, k)
/* words of Apple's headers that change nothing in a run: alone, and with ( ) */
::constant adviceWords "NS_STRING_ENUM NS_TYPED_ENUM NS_TYPED_EXTENSIBLE_ENUM NS_EXTENSIBLE_STRING_ENUM NS_REFINED_FOR_SWIFT NS_NOESCAPE DEPRECATED_ATTRIBUTE UNAVAILABLE_ATTRIBUTE OBJC_DESIGNATED_INITIALIZER NS_SWIFT_NOTHROW NS_REQUIRES_PROPERTY_DEFINITIONS NS_VALID_UNTIL_END_OF_SCOPE NS_DESIGNATED_INITIALIZER NS_REQUIRES_SUPER NS_UNAVAILABLE NS_RETURNS_RETAINED NS_REQUIRES_NIL_TERMINATION IBOutlet IBInspectable IB_DESIGNABLE NS_SWIFT_SENDABLE NS_SWIFT_NONSENDABLE NS_SWIFT_UI_ACTOR NS_SWIFT_DISABLE_ASYNC OS_ASSUME_NONNULL_BEGIN OS_ASSUME_NONNULL_END CF_ASSUME_NONNULL_BEGIN CF_ASSUME_NONNULL_END NS_ASSUME_NONNULL_BEGIN NS_ASSUME_NONNULL_END CF_BOXABLE NS_BOXABLE CF_EXTERN_C_BEGIN CF_EXTERN_C_END __BEGIN_DECLS __END_DECLS CF_BRIDGED_TYPE_NONE __unused __used __deprecated __cold __pure __dead2 __result_use_check OBJC_EXPORT CF_EXPORT CF_RETURNS_RETAINED CF_RETURNS_NOT_RETAINED CF_CONSUMED NS_RETURNS_NOT_RETAINED NS_RETURNS_INNER_POINTER NS_RELEASES_ARGUMENT NS_CONSUMED NS_CONSUMES_SELF NS_AUTOMATED_REFCOUNT_UNAVAILABLE NS_AUTOMATED_REFCOUNT_WEAK_UNAVAILABLE NS_REFINED_FOR_SWIFT_ASYNC NS_WARN_UNUSED_RESULT NS_UNAVAILABLE_IOS NS_UNAVAILABLE_MAC NS_PROTOCOL_REQUIRES_EXPLICIT_IMPLEMENTATION OS_NOTHROW OS_WARN_RESULT DISPATCH_NOTHROW UI_APPEARANCE_SELECTOR OBJC_ARC_UNAVAILABLE OS_OBJECT_RETURNS_RETAINED NS_DIRECT NS_DIRECT_MEMBERS OBJC_DIRECT OBJC_DIRECT_MEMBERS OBJC_RUNTIME_VISIBLE OBJC_BOXABLE NS_ENUM_AVAILABLE_ALL"
::constant adviceCalls "NS_SWIFT_UNAVAILABLE API_DEPRECATED API_UNAVAILABLE NS_AVAILABLE_IOS NS_AVAILABLE_MAC NS_DEPRECATED_IOS NS_CLASS_AVAILABLE_IOS NS_EXTENSION_UNAVAILABLE DEPRECATED_MSG_ATTRIBUTE NS_ENUM_AVAILABLE NS_ENUM_AVAILABLE_IOS NS_ENUM_DEPRECATED __OSX_AVAILABLE_STARTING __deprecated_msg objc_subclassing_restricted __declspec NS_FORMAT_FUNCTION NS_FORMAT_ARGUMENT __attribute__ __attribute _Pragma __pragma NS_SWIFT_NAME API_AVAILABLE NS_AVAILABLE NS_CLASS_AVAILABLE NS_DEPRECATED IBOutletCollection NS_DEPRECATED_MAC NS_CLASS_AVAILABLE_MAC NS_CLASS_DEPRECATED NS_CLASS_DEPRECATED_IOS NS_HEADER_AUDIT_BEGIN NS_HEADER_AUDIT_END API_DEPRECATED_WITH_REPLACEMENT API_AVAILABLE_BEGIN API_UNAVAILABLE_BEGIN NS_SWIFT_ASYNC NS_SWIFT_ASYNC_NAME NS_SWIFT_ASYNC_THROWS_ON_FALSE CF_AVAILABLE CF_DEPRECATED CF_FORMAT_FUNCTION CF_BRIDGED_TYPE CF_BRIDGED_MUTABLE_TYPE CF_RELATED_TYPE CF_SWIFT_NAME OBJC_AVAILABLE OBJC_DEPRECATED __IOS_AVAILABLE __OSX_AVAILABLE __TVOS_AVAILABLE __WATCHOS_AVAILABLE __API_AVAILABLE __API_UNAVAILABLE __API_DEPRECATED UNAVAILABLE_MSG_ATTRIBUTE NS_EXTENSION_UNAVAILABLE_IOS NS_EXTENSION_UNAVAILABLE_MAC NS_SWIFT_UNAVAILABLE_FROM_ASYNC __printflike"
::constant known2 "NS_ENUM NS_OPTIONS NS_CLOSED_ENUM NS_ERROR_ENUM NS_INLINE FOUNDATION_EXPORT FOUNDATION_EXTERN MIN MAX ABS NSLocalizedString NSLocalizedStringFromTable NSAssert NSCAssert NSParameterAssert NSCParameterAssert IBAction NS_ROOT_CLASS OBJC_ROOT_CLASS NS_BLOCKS_AVAILABLE NULL nil Nil YES NO TRUE FALSE"
::constant names3 "OBJC_NEW_PROPERTIES OBJC_ZEROCOST_EXCEPTIONS TARGET_IPHONE_SIMULATOR TARGET_OS_DRIVERKIT TARGET_OS_EMBEDDED TARGET_OS_LINUX TARGET_OS_MACCATALYST TARGET_OS_NANO TARGET_OS_UIKITFORMAC TARGET_OS_UNIX TARGET_OS_WIN32 TARGET_OS_WINDOWS _LP64 __AARCH64EL__ __AARCH64_CMODEL_SMALL__ __AARCH64_SIMD__ __APPLE_CC__ __ARM64_ARCH_8__ __ARM_64BIT_STATE __ARM_ACLE __ARM_ALIGN_MAX_STACK_PWR __ARM_ARCH __ARM_ARCH_ISA_A64 __ARM_FP16_ARGS __ARM_FP16_FORMAT_IEEE __ARM_NEON __ARM_NEON__ __ARM_PCS_AAPCS64 __ARM_SIZEOF_MINIMAL_ENUM __ARM_SIZEOF_WCHAR_T __ARM_STATE_ZA __ARM_STATE_ZT0 __ATOMIC_ACQUIRE __ATOMIC_ACQ_REL __ATOMIC_CONSUME __ATOMIC_RELAXED __ATOMIC_RELEASE __ATOMIC_SEQ_CST __BIGGEST_ALIGNMENT__ __BITINT_MAXWIDTH__ __BOOL_WIDTH__ __CONSTANT_CFSTRINGS__ __DBL_DECIMAL_DIG__ __DBL_DIG__ __DBL_HAS_DENORM__ __DBL_HAS_INFINITY__ __DBL_HAS_QUIET_NAN__ __DBL_MANT_DIG__ __DBL_MAX_10_EXP__ __DBL_MAX_EXP__ __DYNAMIC__ __ENVIRONMENT_MAC_OS_X_VERSION_MIN_REQUIRED__ __ENVIRONMENT_OS_VERSION_MIN_REQUIRED__ __EXCEPTIONS __FINITE_MATH_ONLY__ __FLT_DECIMAL_DIG__ __FLT_DIG__ __FLT_HAS_DENORM__ __FLT_HAS_INFINITY__ __FLT_HAS_QUIET_NAN__ __FLT_MANT_DIG__ __FLT_MAX_10_EXP__ __FLT_MAX_EXP__ __FLT_RADIX__ __FP_FAST_FMA __FP_FAST_FMAF __GCC_ASM_FLAG_OUTPUTS__ __GCC_ATOMIC_BOOL_LOCK_FREE __GCC_ATOMIC_CHAR16_T_LOCK_FREE __GCC_ATOMIC_CHAR32_T_LOCK_FREE __GCC_ATOMIC_CHAR_LOCK_FREE __GCC_ATOMIC_INT_LOCK_FREE __GCC_ATOMIC_LLONG_LOCK_FREE __GCC_ATOMIC_LONG_LOCK_FREE __GCC_ATOMIC_POINTER_LOCK_FREE __GCC_ATOMIC_SHORT_LOCK_FREE __GCC_ATOMIC_TEST_AND_SET_TRUEVAL __GCC_ATOMIC_WCHAR_T_LOCK_FREE __GNUC_MINOR__ __GNUC_PATCHLEVEL__ __GNUC_STDC_INLINE__ __GXX_ABI_VERSION __HAVE_FUNCTION_MULTI_VERSIONING __INTMAX_WIDTH__ __INTPTR_WIDTH__ __INT_WIDTH__ __LDBL_DECIMAL_DIG__ __LDBL_DIG__ __LDBL_HAS_DENORM__ __LDBL_HAS_INFINITY__ __LDBL_HAS_QUIET_NAN__ __LDBL_MANT_DIG__ __LDBL_MAX_10_EXP__ __LDBL_MAX_EXP__ __LLONG_WIDTH__ __LONG_WIDTH__ __NEXT_RUNTIME__ __NO_INLINE__ __NO_MATH_ERRNO__ __OBJC_BOOL_IS_BOOL __ORDER_PDP_ENDIAN__ __PIC__ __POINTER_WIDTH__ __PRAGMA_REDEFINE_EXTNAME __PTRDIFF_WIDTH__ __SHRT_WIDTH__ __SIG_ATOMIC_MAX__ __SIG_ATOMIC_WIDTH__ __SIZEOF_LONG_DOUBLE__ __SIZEOF_WINT_T__ __SIZE_WIDTH__ __SSP__ __STDC_NO_THREADS__ __STDC_UTF_16__ __STDC_UTF_32__ __UINTMAX_WIDTH__ __UINTPTR_WIDTH__ __WCHAR_WIDTH__ __WINT_MAX__ __WINT_WIDTH__ __aarch64__ __arm64 __arm64__ __clang_major__ __clang_minor__ __clang_patchlevel__ __llvm__ __pic__"
::constant values3 "1 1 0 0 0 0 0 0 0 0 0 0 1 1 1 1 6000 1 1 200 4 8 1 1 1 1 1 1 4 4 1 1 2 4 1 0 3 5 8 128 8 1 17 15 1 1 1 53 308 1024 1 130000 130000 1 0 9 6 1 1 1 24 38 128 2 1 1 1 2 2 2 2 2 2 2 2 2 1 2 2 1 1 1002 1 64 64 32 17 15 1 1 1 53 308 1024 64 64 1 1 1 1 3412 2 64 1 64 16 2147483647 32 8 4 64 1 1 1 1 64 64 32 2147483647 32 1 1 1 15 0 0 1 2"
::constant names2 "__OBJC__ __APPLE__ __MACH__ TARGET_OS_MAC TARGET_OS_OSX __LP64__ __BLOCKS__ __clang__ __GNUC__ __STDC__ __STDC_VERSION__ __STDC_HOSTED__ __OBJC2__ OBJC_ARC_WEAK TARGET_OS_IPHONE TARGET_OS_IOS TARGET_OS_WATCH TARGET_OS_TV TARGET_OS_SIMULATOR TARGET_CPU_ARM64 MAC_OS_X_VERSION_MAX_ALLOWED MAC_OS_X_VERSION_MIN_REQUIRED __MAC_OS_X_VERSION_MAX_ALLOWED __MAC_OS_X_VERSION_MIN_REQUIRED __BYTE_ORDER__ __ORDER_LITTLE_ENDIAN__ __ORDER_BIG_ENDIAN__ __LITTLE_ENDIAN__ __CHAR_BIT__ CHAR_BIT __SCHAR_MAX__ SCHAR_MAX SCHAR_MIN CHAR_MAX CHAR_MIN UCHAR_MAX __SHRT_MAX__ SHRT_MAX SHRT_MIN USHRT_MAX __INT_MAX__ INT_MAX INT_MIN UINT_MAX __LONG_MAX__ LONG_MAX LONG_MIN ULONG_MAX __LONG_LONG_MAX__ LLONG_MAX LLONG_MIN ULLONG_MAX SIZE_MAX __SIZE_MAX__ SSIZE_MAX INT8_MAX INT8_MIN UINT8_MAX INT16_MAX INT16_MIN UINT16_MAX INT32_MAX INT32_MIN UINT32_MAX INT64_MAX INT64_MIN UINT64_MAX INTPTR_MAX INTPTR_MIN UINTPTR_MAX PTRDIFF_MAX PTRDIFF_MIN INTMAX_MAX UINTMAX_MAX __INT8_MAX__ __INT16_MAX__ __INT32_MAX__ __INT64_MAX__ __UINT8_MAX__ __UINT16_MAX__ __UINT32_MAX__ __UINT64_MAX__ WCHAR_MAX __WCHAR_MAX__ __SIZEOF_SHORT__ __SIZEOF_INT__ __SIZEOF_LONG__ __SIZEOF_LONG_LONG__ __SIZEOF_POINTER__ __SIZEOF_SIZE_T__ __SIZEOF_FLOAT__ __SIZEOF_DOUBLE__ __SIZEOF_INT128__ __SIZEOF_WCHAR_T__ __SIZEOF_PTRDIFF_T__"
::constant values2 "1 1 1 1 1 1 1 1 4 1 201710 1 1 1 0 0 0 0 0 1 140000 110000 140000 110000 1234 1234 4321 1 8 8 127 127 -128 127 -128 255 32767 32767 -32768 65535 2147483647 2147483647 -2147483648 4294967295 9223372036854775807 9223372036854775807 -9223372036854775808 18446744073709551615 9223372036854775807 9223372036854775807 -9223372036854775808 18446744073709551615 18446744073709551615 18446744073709551615 9223372036854775807 127 -128 255 32767 -32768 65535 2147483647 -2147483648 4294967295 9223372036854775807 -9223372036854775808 18446744073709551615 9223372036854775807 -9223372036854775808 18446744073709551615 9223372036854775807 -9223372036854775808 9223372036854775807 18446744073709551615 127 32767 2147483647 9223372036854775807 255 65535 4294967295 18446744073709551615 2147483647 2147483647 2 4 8 8 8 8 4 8 16 4 8"
::method init unguarded
  expose T p line skip
  use strict arg T, line
  p = 1; skip = 0
::method value unguarded
  expose T p line
  v = self~choice
  if p <= T~items then .OcRefusal~at("UNSUPPORTED", line, "this #if, from" T[p]~v)
  return v
::method op private unguarded
  expose T p
  if p > T~items then return ""
  if T[p]~k \== "op" then return ""
  return T[p]~v
::method choice private unguarded
  expose p line skip
  c = self~level(1); if self~op \== "?" then return c
  p = p + 1; idle = c = 0; skip = skip + idle; a = self~choice; skip = skip - idle; if self~op \== ":" then .OcRefusal~at("PARSE", line, "#if: a ? without its :"); p = p + 1; idle = c \= 0; skip = skip + idle; b = self~choice; skip = skip - idle
  if c \= 0 then return a; return b
::method level private unguarded
  expose T p line skip
  use strict arg n
  ops = .array~of("||", "&&", "|", "^", "&", "== !=", "< > <= >=", "<< >>", "+ -", "* / %")
  if n > ops~items then return self~single
  a = self~level(n + 1)
  do while wordpos(self~op, ops[n]) > 0
    o = self~op; p = p + 1
    idle = (o == "&&" & a = 0) | (o == "||" & a \= 0); skip = skip + idle; b = self~level(n + 1); skip = skip - idle      /* read, and not worked out */
    select case o
      when "||" then a = a \= 0 | b \= 0
      when "&&" then a = a \= 0 & b \= 0
      when "|" then a = a~d2x(32)~x2c~bitOr(b~d2x(32)~x2c)~c2x~x2d(32)
      when "^" then a = a~d2x(32)~x2c~bitXor(b~d2x(32)~x2c)~c2x~x2d(32)
      when "&" then a = a~d2x(32)~x2c~bitAnd(b~d2x(32)~x2c)~c2x~x2d(32)
      when "==" then a = a = b
      when "!=" then a = a \= b
      when "<" then a = a < b
      when ">" then a = a > b
      when "<=" then a = a <= b
      when ">=" then a = a >= b
      when "<<" then a = a * 2 ** b
      when ">>" then a = (a - a // 2 ** b) % 2 ** b
      when "+" then a = a + b
      when "-" then a = a - b
      when "*" then a = a * b
      otherwise do; if b = 0 then do; if skip = 0 then .OcRefusal~at("PARSE", line, "#if divides by 0"); b = 1; end; if o == "/" then a = a % b; else a = a // b; end
    end
  end
  return a
::method single private unguarded
  expose T p line
  if p > T~items then .OcRefusal~at("PARSE", line, "#if ends too early")
  x = T[p]; p = p + 1
  if x~k == "op" then select case x~v
    when "!" then do; v = self~single; return v = 0; end
    when "-" then return -self~single
    when "+" then return self~single
    when "~" then return -self~single - 1
    when "(" then do; v = self~choice; p = p + 1; return v; end
    otherwise nop
  end
  if x~k == "num" | x~k == "chr" then return x~v~word(1)
  if x~k == "id" then do
    v = .OcCondition~standing(x~v); if v \== "" then return v
    if p <= T~items then if T[p]~v == "(" & T[p]~k == "op" then do; d = 0; do p = p to T~items; if T[p]~v == "(" then d = d + 1; if T[p]~v == ")" then d = d - 1; if d = 0 then leave; end; p = p + 1; end
    return x~v == "true"
  end
  .OcRefusal~at("UNSUPPORTED", line, "this #if")
