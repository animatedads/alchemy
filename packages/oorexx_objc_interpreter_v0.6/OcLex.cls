/* OcLex.cls -- Objective-C source to tokens.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-24.
 *
 *  Tokens: k (id num str ostr chr at op end), v, line. at: @interface,
 *  @"..." is ostr, @[ @{ @( and a lone @ are op. #define, with
 *  or without arguments, is carried out, and so are #ifdef, #ifndef, #else,
 *  #endif and the plainer kinds of #if; #import, #include and #pragma are
 *  passed over; anything else is refused.
 */
::options digits 60
::class OcTok public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::attribute k get
::attribute v get
::attribute line get
::attribute m get          /* of a #define: its parameters or .nil, its tokens */
::method init
  expose k v line m
  use strict arg k, v, line, m = .nil

/* a refusal: code, line and words, through an ooRexx syntax condition */
::class OcRefusal public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::method at class
  use strict arg code, line, what
  raise syntax 98.900 array("OCREFUSE" || "1f"x || code || "1f"x || line || "1f"x || what)

::class OcLex public
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::method scan class
  use strict arg src
  return self~expand(self~raw(src), .directory~new, .set~new)

/* macros carried out: busy holds those being carried out already */
::method expand class private
  use strict arg list, macros, busy
  out = .array~new; i = 0
  do while i < list~items
    i = i + 1; t = list[i]
    if t~k == "define" then do; macros[t~v] = t~m; iterate; end
    if t~k == "undef" then do; macros~remove(t~v); iterate; end
    if t~k \== "id" then do; out~append(t); iterate; end
    if \macros~hasIndex(t~v) | busy~hasIndex(t~v) then do; out~append(t); iterate; end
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
      names = m[1]; rest = .false
      if names~items > 0 then if names~lastItem == "..." then rest = .true
      fixed = names~items - rest
      if fixed = 0 & \rest & args~items = 1 & one~items = 0 then args = .array~new
      if args~items < fixed | (args~items > fixed & \rest) then .OcRefusal~at("PARSE", t~line, "the macro" t~v "takes" fixed "argument(s) and is given" args~items)
      by = .directory~new
      do j = 1 to fixed; by[names[j]] = self~expand(args[j], macros, busy); end
      if rest then do
        more = .array~new
        do j = fixed + 1 to args~items
          if j > fixed + 1 then more~append(.OcTok~new("op", ",", t~line))
          more~appendAll(self~expand(args[j], macros, busy))
        end
        by["__VA_ARGS__"] = more; comma = more~copy
        if more~items > 0 then comma~insert(.OcTok~new("op", ",", t~line), .nil)
        by["__VA_COMMA_ARGS__"] = comma
      end
      body = .array~new
      do x over m[2]
        if x~k == "id" & by~hasIndex(x~v) then body~appendAll(by[x~v])
        else body~append(x)
      end
    end
    do x over self~expand(body, macros, inner); out~append(.OcTok~new(x~k, x~v, t~line)); end
  end
  return out

/* is the text after this #if to be read? */
::method holds class private
  use strict arg d, macros, line
  parse var d w x
  x = x~strip
  if w == "ifdef" then return macros~hasIndex(x~word(1))
  if w == "ifndef" then return \macros~hasIndex(x~word(1))
  toks = self~raw(x); toks~delete(toks~items)
  if toks~items = 0 then .OcRefusal~at("PARSE", line, "#if without a condition")
  c = .OcCondition~new(toks, macros, line); v = c~value
  return v \= 0

::method tokens class
  use strict arg src
  return self~raw(src)

::method raw class private
  use strict arg src
  src = src~changeStr("0d"x, "") || "0a"x
  n = src~length; p = 1; line = 1; out = .array~new; macros = .directory~new; ifs = .array~new
  nl = "0a"x
  idc = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789$"
  fresh = .true
  do while p <= n
    c = src~subchar(p); c2 = src~substr(p, 2)
    select
      when c == nl then do; line = line + 1; p = p + 1; fresh = .true; iterate; end
      when c == " " | c == "09"x then do; p = p + 1; iterate; end
      when c2 == "\" || nl then do; line = line + 1; p = p + 2; iterate; end
      when c2 == "//" then do; p = src~pos(nl, p); iterate; end
      when c2 == "/*" then do
        q = src~pos("*/", p + 2)
        if q = 0 then .OcRefusal~at("PARSE", line, "a comment is not closed")
        line = line + src~substr(p, q - p)~countStr(nl); p = q + 2; iterate
      end
      when c == "#" & fresh then do
        q = src~pos(nl, p)
        do while src~substr(q - 1, 1) == "\"
          q = src~pos(nl, q + 1)
        end
        d = src~substr(p + 1, q - p - 1)~changeStr("\" || nl, " ")~strip
        w = d~word(1)
        live = .true; do x over ifs; if \x[1] then live = .false; end
        select
          when wordpos(w, "if ifdef ifndef") > 0 then do
            if live then do; v = self~holds(d, macros, line); ifs~append(.array~of(v, v)); end
            else ifs~append(.array~of(.false, .true))
          end
          when w == "else" | w == "endif" | w == "elif" then do
            if ifs~items = 0 then .OcRefusal~at("PARSE", line, "#" || w "without #if")
            if w == "endif" then ifs~delete(ifs~items)
            else if w == "elif" then do
              if ifs~lastItem[2] then ifs~lastItem[1] = .false
              else do; v = self~holds("if" d~subWord(2), macros, line); ifs~lastItem[1] = v; ifs~lastItem[2] = v; end
            end
            else ifs~lastItem[1] = \ifs~lastItem[2]
          end
          when \live then nop
          when wordpos(w, "import include pragma") > 0 | w == "" then nop
          when w == "define" then do
            x = d~substr(7)~strip; q2 = x~verify(idc); if q2 = 0 then q2 = x~length + 1
            name = x~left(q2 - 1); body = x~substr(q2); names = .nil
            if body~left(1) == "(" then do
              parse var body "(" n2 ")" body
              names = .array~new; do y over n2~makeArray(","); if y~strip \== "" then names~append(y~strip); end
            end
            cut = body~pos("//"); if cut > 0 then body = body~left(cut - 1)
            body = body~changeStr(", ##__VA_ARGS__", " __VA_COMMA_ARGS__")~changeStr(",##__VA_ARGS__", " __VA_COMMA_ARGS__")
            if body~pos("#") > 0 then .OcRefusal~at("UNSUPPORTED", line, "# or ## in the macro" name)
            m = self~raw(body); m~delete(m~items)
            macros[name] = body~strip
            out~append(.OcTok~new("define", name, line, .array~of(names, m)))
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
    fresh = .false
    select
      when c == '"' | c2 == '@"' then do
        k = "str"
        if c == "@" then do; k = "ostr"; p = p + 1; end
        v = ""; p = p + 1
        do forever
          ch = src~subchar(p)
          if ch == nl | p > n then .OcRefusal~at("PARSE", line, "a string is not closed")
          if ch == '"' then leave
          if ch == "\" then do
            parse value self~escape(src, p, line) with ch "ff"x len
            v = v || ch; p = p + len; iterate
          end
          v = v || ch; p = p + 1
        end
        p = p + 1
        out~append(.OcTok~new(k, v, line))
      end
      when c == "'" then do
        ch = src~subchar(p + 1); len = 1
        if ch == "\" then parse value self~escape(src, p + 1, line) with ch "ff"x len
        if src~substr(p + 1 + len, 1) \== "'" then .OcRefusal~at("PARSE", line, "a character constant holds one character")
        out~append(.OcTok~new("chr", ch~c2d, line)); p = p + len + 2
      end
      when c~datatype("W") | (c == "." & src~substr(p + 1, 1)~datatype("W")) then do
        if c2~lower == "0x" then do
          q = src~verify("0123456789abcdefABCDEF", "N", p + 2)
          v = src~substr(p + 2, q - p - 2)~x2d
        end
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
            o = 0; do i = 1 to v~length; o = o * 8 + v~subchar(i); end; v = o
          end
        end
        s = ""
        do while "uUlLfF"~pos(src~subchar(q)) > 0
          s = s || src~subchar(q)~lower; q = q + 1
        end
        out~append(.OcTok~new("num", v s, line)); p = q
      end
      when idc~pos(c) > 0 then do
        q = src~verify(idc, "N", p); v = src~substr(p, q - p); p = q
        if wordpos(v, "NS_DESIGNATED_INITIALIZER NS_REQUIRES_SUPER NS_UNAVAILABLE NS_RETURNS_RETAINED NS_REQUIRES_NIL_TERMINATION") > 0 then iterate
        if wordpos(v, "NS_FORMAT_FUNCTION NS_FORMAT_ARGUMENT __attribute__ NS_SWIFT_NAME API_AVAILABLE NS_AVAILABLE NS_CLASS_AVAILABLE NS_DEPRECATED") > 0 & src~substr(p)~strip("L")~left(1) == "(" then do
          q = src~pos("(", p); deep = 0            /* advice for a compiler */
          do until deep = 0 | q > src~length; if src~subchar(q) == "(" then deep = deep + 1; if src~subchar(q) == ")" then deep = deep - 1; q = q + 1; end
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
        if wordpos(c3, "<<= >>= ...") > 0 then op = c3
        else if wordpos(c2, "== != <= >= && || ++ -- += -= *= /= %= &= |= ^= -> << >>") > 0 then op = c2
        else if "+-*/%=<>!~&|^?:;,.()[]{}"~pos(c) = 0 then .OcRefusal~at("PARSE", line, "a character C does not have: '" || c || "'")
        out~append(.OcTok~new("op", op, line)); p = p + op~length
      end
    end
  end
  out~append(.OcTok~new("end", "", line))
  return out

/* the character an escape stands for, "ff"x, and the length read */
::method escape class private
  use strict arg src, p, line
  e = src~subchar(p + 1)
  if "01234567"~pos(e) > 0 then do                      /* up to three octal digits */
    h = src~substr(p + 1, 3); q = h~verify("01234567"); if q > 0 then h = h~left(q - 1)
    o = 0; do i = 1 to h~length; o = o * 8 + h~subchar(i); end
    if o < 128 then return o~d2c || "ff"x || h~length + 1
    .OcRefusal~at("UNSUPPORTED", line, "the escape \" || h)
  end
  i = "ntr\'""abvf?"~pos(e)
  if i > 0 then return "0a090d5c272207080b0c3f"x~subchar(i) || "ff"x || 2
  if e == "x" then do
    q = src~verify("0123456789abcdefABCDEF", "N", p + 2); h = src~substr(p + 2, q - p - 2)
    if h \== "" & h~length < 3 & h~x2d < 128 then return h~x2d~d2c || "ff"x || h~length + 2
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
      return u || "ff"x || w + 2
    end
  end
  .OcRefusal~at("UNSUPPORTED", line, "the escape \" || e)

/* the arithmetic of #if */
::class OcCondition
::constant module_version "0.6"
::constant module_lastChanged "2026-12-24"
::method init
  expose T p macros line
  use strict arg T, macros, line
  p = 1
::method value
  expose T p line
  v = self~level(1)
  if p <= T~items then .OcRefusal~at("UNSUPPORTED", line, "this #if, from" T[p]~v)
  return v
::method op private
  expose T p
  if p > T~items then return ""
  if T[p]~k \== "op" then return ""
  return T[p]~v
::method level private
  expose T p
  use strict arg n
  ops = .array~of("||", "&&", "== !=", "< > <= >=", "+ -")
  if n > ops~items then return self~single
  a = self~level(n + 1)
  do while wordpos(self~op, ops[n]) > 0
    o = self~op; p = p + 1; b = self~level(n + 1)
    select case o
      when "||" then a = a \= 0 | b \= 0
      when "&&" then a = a \= 0 & b \= 0
      when "==" then a = a = b
      when "!=" then a = a \= b
      when "<" then a = a < b
      when ">" then a = a > b
      when "<=" then a = a <= b
      when ">=" then a = a >= b
      when "+" then a = a + b
      otherwise a = a - b
    end
  end
  return a
::method single private
  expose T p macros line
  if p > T~items then .OcRefusal~at("PARSE", line, "#if ends too early")
  x = T[p]; p = p + 1
  select
    when x~k == "op" & x~v == "!" then do; v = self~single; return v = 0; end
    when x~k == "op" & x~v == "(" then do; v = self~level(1); p = p + 1; return v; end
    when x~k == "num" then return x~v~word(1)
    when x~k == "id" & x~v == "defined" then do
      open = self~op == "("; if open then p = p + 1
      v = macros~hasIndex(T[p]~v) | wordpos(T[p]~v, "__OBJC__ __APPLE__ TARGET_OS_MAC __LP64__ __BLOCKS__") > 0; p = p + 1 + open
      return v
    end
    when x~k == "id" & wordpos(x~v, "__has_feature __has_include __has_extension __has_attribute") > 0 then do
      n = ""; do while p <= T~items; n = n || T[p]~v; if T[p]~v == ")" then leave; p = p + 1; end; p = p + 1
      return wordpos(n, "(objc_arc) (blocks) (objc_arc_weak) (objc_arr) (objc_generics)") > 0
    end
    when x~k == "id" & wordpos(x~v, "TARGET_OS_MAC __APPLE__ __OBJC__ __LP64__") > 0 & \macros~hasIndex(x~v) then return 1
    when x~k == "id" then do
      if \macros~hasIndex(x~v) then return 0
      b = macros[x~v]; if b~datatype("W") then return b
      return .OcCondition~new(self~words(b), macros, line)~value
    end
    otherwise .OcRefusal~at("UNSUPPORTED", line, "this #if")
  end
::method words private
  use strict arg b
  a = .OcLex~tokens(b); a~delete(a~items)
  return a
