/* PyBuiltins.cls -- Decision Python SLAM, part 4: built-in functions,
 * constructors and the methods of str, list, dict and set. A mixin of
 * PyInterp: self is the interpreter (pyRaise, iterate, callValue, ...).
 * A builtin outside this set is refused (PyUnsupported), never guessed.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Written: 2026-12-21.
 */

::class PyBuiltins public mixinclass Object
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"

::method builtin
  use strict arg name, args, kw
  numeric digits 100
  a1 = self~argAt(args, kw, 1, "")
  select
    when name = "len" then do
      x = a1
      select
        when x~t = "str" then return .PyOps~int(.PyOps~ulen(x~v))
        when x~t = "list" | x~t = "tuple" | x~t = "gen" then return .PyOps~int(x~v~items)
        when x~t = "dict" | x~t = "set" then return .PyOps~int(x~v~items)
        when x~t = "range" then return .PyOps~int(.PyOps~rangeLen(x))
        otherwise self~pyRaise("TypeError", "object of type '" || x~t || "' has no len()")
      end
    end
    when name = "range" then do
      self~needArgs(args, 1, 3, "range")
      if args~items = 1 then return .PyV~new("range", .array~of(0, self~asInt(args[1]), 1))
      st = 1
      if args~items = 3 then st = self~asInt(args[3])
      if st = 0 then self~pyRaise("ValueError", "range() arg 3 must not be zero")
      return .PyV~new("range", .array~of(self~asInt(args[1]), self~asInt(args[2]), st))
    end
    when name = "enumerate" then do
      start = self~argAt(args, kw, 2, "start", .PyOps~int(0))~v
      return .PyV~new("iter", .PyIter~new("enum", self~iterOf(a1), .nil, start))
    end
    when name = "zip" then do
      its = .array~new
      do a over args; its~append(self~iterOf(a)); end
      return .PyV~new("iter", .PyIter~new("zip", its))
    end
    when name = "map" then do
      its = .array~new
      do i = 2 to args~items; its~append(self~iterOf(args[i])); end
      return .PyV~new("iter", .PyIter~new("map", its, args[1]))
    end
    when name = "filter" then return .PyV~new("iter", .PyIter~new("filter", self~iterOf(args[2]), args[1]))
    when name = "reversed" then do
      select
        when a1~t = "list" then return .PyV~new("iter", .PyIter~new("rev", a1~v, .nil, a1~v~items))
        when a1~t = "dict" then items = a1~v~keys~copy
        when "tuple str range"~wordPos(a1~t) > 0 then items = self~iterate(a1)
        otherwise self~pyRaise("TypeError", "'" || a1~t || "' object is not reversible")
      end
      return .PyV~new("iter", .PyIter~new("rev", items, .nil, items~items))
    end
    when name = "sorted" then do
      items = self~iterate(a1)
      key = self~argAt(.array~new, kw, 1, "key", .PyOps~None)
      rev = .PyOps~truthy(self~argAt(.array~new, kw, 1, "reverse", .PyOps~False))
      return .PyOps~list(self~sortItems(items, key, rev))
    end
    when name = "min" | name = "max" then do
      if args~items = 1 then items = self~iterate(a1)
      else items = args
      key = self~argAt(.array~new, kw, 1, "key", .PyOps~None)
      if items~items = 0 then do
        if kw~hasIndex("default") then return kw["default"]
        self~pyRaise("ValueError", name || "() arg is an empty sequence")
      end
      best = items[1]; bk = self~keyOf(key, best)
      do i = 2 to items~items
        x = items[i]; xk = self~keyOf(key, x)
        if name = "max" then better = self~less(bk, xk)
        else better = self~less(xk, bk)
        if better then do; best = x; bk = xk; end
      end
      return best
    end
    when name = "sum" then do
      total = self~argAt(args, kw, 2, "start", .PyOps~int(0))
      do x over self~iterate(a1)
        total = self~binop("+", total, x)
      end
      return total
    end
    when name = "any" then do
      do x over self~iterate(a1)
        if .PyOps~truthy(x) then return .PyOps~True
      end
      return .PyOps~False
    end
    when name = "all" then do
      do x over self~iterate(a1)
        if \.PyOps~truthy(x) then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "abs" then do
      if a1~t = "float" then return .PyOps~float(abs(a1~v) + 0)
      return .PyOps~int(abs(a1~v))
    end
    when name = "isinstance" then do
      want = args[2]
      types = .array~new
      if want~t = "tuple" then types = want~v
      else types~append(want)
      have = .PyOps~typeName(args[1])
      do t over types
        if self~isSubclass(have, t~v) then return .PyOps~True
      end
      return .PyOps~False
    end
    when name = "type" then return .PyOps~type(.PyOps~typeName(a1))
    when name = "ord" then do
      if a1~t \= "str" then self~pyRaise("TypeError", "ord() expected string")
      s = a1~v
      if s~length = 1 then return .PyOps~int(s~c2d)
      b = s~subchar(1)~c2d
      if b >= 240 & s~length = 4 then return .PyOps~int((b - 240) * 262144 + (s~subchar(2)~c2d - 128) * 4096 + (s~subchar(3)~c2d - 128) * 64 + s~subchar(4)~c2d - 128)
      if b >= 224 & s~length = 3 then return .PyOps~int((b - 224) * 4096 + (s~subchar(2)~c2d - 128) * 64 + s~subchar(3)~c2d - 128)
      if b >= 192 & s~length = 2 then return .PyOps~int((b - 192) * 64 + s~subchar(2)~c2d - 128)
      self~pyRaise("TypeError", "ord() expected a character")
    end
    when name = "chr" then return .PyOps~str(.PyLexer~utf8(self~asInt(a1)))
    when name = "repr" then return .PyOps~str(.PyOps~repr(a1))
    when name = "round" then do
      nd = self~argAt(args, kw, 2, "ndigits", .PyOps~None)
      if nd~t = "NoneType" then return .PyOps~int(self~roundHalfEven(a1~v, 0))
      r = self~roundHalfEven(a1~v, nd~v)
      if a1~t = "float" then return .PyOps~float(r)
      return .PyOps~int(r)
    end
    when name = "divmod" then return .PyOps~tuple(.array~of(self~binop("//", args[1], args[2]), self~binop("%", args[1], args[2])))
    when name = "pow" then do
      if args~items = 3 then do
        r = 1; b = args[1]~v // args[3]~v; e = args[2]~v; m = args[3]~v
        do while e > 0
          if e // 2 = 1 then r = r * b // m
          b = b * b // m; e = e % 2
        end
        return .PyOps~int(r)
      end
      return self~binop("**", args[1], args[2])
    end
    when name = "print" then return .PyOps~None
    when name = "hex" then return .PyOps~str(self~signed(a1~v, "0x", self~formatValue(.PyOps~int(abs(a1~v)), "x")))
    when name = "bin" then return .PyOps~str(self~signed(a1~v, "0b", self~toBase(abs(a1~v), 2)))
    when name = "oct" then return .PyOps~str(self~signed(a1~v, "0o", self~toBase(abs(a1~v), 8)))
    when name = "iter" then return .PyV~new("iter", self~iterOf(a1))
    when name = "next" then do
      if a1~t = "iter" then x = a1~v~next(self)
      else if a1~t = "gen" then do
        x = .nil
        if a1~v~items > 0 then do; x = a1~v[1]; a1~v~delete(1); end
      end
      else self~pyRaise("TypeError", "'" || a1~t || "' object is not an iterator")
      if x == .nil then do
        if args~items > 1 then return args[2]
        self~pyRaise("StopIteration")
      end
      return x
    end
    when name = "callable" then return .PyOps~bool("function builtin type method"~wordPos(a1~t) > 0)
    when name = "hash" then self~unsupported("hash()")
    otherwise self~unsupported("builtin" name)
  end

::method signed
  use strict arg n, prefix, digits
  if n < 0 then return "-" || prefix || digits
  return prefix || digits

::method roundHalfEven
  use strict arg x, nd
  numeric digits 100
  scale = 10 ** nd
  y = x * scale
  f = y % 1
  r = abs(y - f)
  if r > 0.5 | (r = 0.5 & f // 2 \= 0) then f = f + sign(y)
  return f / scale

::method keyOf
  use strict arg key, x
  if key~t = "NoneType" then return x
  return self~callValue(key, .array~of(x), .directory~new)

::method less
  use strict arg a, b
  r = .PyOps~lt(a, b)
  if r == .nil then self~pyRaise("TypeError", "'<' not supported between instances of '" || a~t || "' and '" || b~t || "'")
  return r

/* a stable merge sort by key; reverse keeps equal items in order */
::method sortItems
  use strict arg items, key, rev
  n = items~items
  keys = .array~new(n)
  do i = 1 to n; keys[i] = self~keyOf(key, items[i]); end
  idx = .array~new(n)
  do i = 1 to n; idx[i] = i; end
  idx = self~mergeSort(idx, keys, rev)
  out = .array~new
  do i over idx; out~append(items[i]); end
  return out

::method mergeSort
  use strict arg idx, keys, rev
  n = idx~items
  if n <= 1 then return idx
  h = n % 2
  a = self~mergeSort(idx~section(1, h), keys, rev)
  b = self~mergeSort(idx~section(h + 1), keys, rev)
  out = .array~new
  i = 1; j = 1
  do while i <= a~items & j <= b~items
    /* take from b only if b's item comes strictly before a's */
    if rev then takeB = self~less(keys[a[i]], keys[b[j]])
    else takeB = self~less(keys[b[j]], keys[a[i]])
    if takeB then do; out~append(b[j]); j = j + 1; end
    else do; out~append(a[i]); i = i + 1; end
  end
  do while i <= a~items; out~append(a[i]); i = i + 1; end
  do while j <= b~items; out~append(b[j]); j = j + 1; end
  return out

/* ---------- constructors ---------- */
::method construct
  use strict arg type, args, kw
  numeric digits 100
  a1 = .nil
  if args~items > 0 then a1 = args[1]
  if self~exceptionNames~wordPos(type) > 0 then return .PyV~new("exception", .array~of(type, args))
  select
    when type = "int" then do
      if a1 == .nil then return .PyOps~int(0)
      if a1~t = "int" then return a1
      if a1~t = "bool" then return .PyOps~int(a1~v)
      if a1~t = "float" then return .PyOps~int(a1~v % 1)
      if a1~t = "str" then do
        base = 10
        if args~items > 1 then base = args[2]~v
        s = a1~v~strip("B", " ")~strip("B", "09"x)~strip("B", "0a"x)~changeStr("_", "")
        sg = 1
        if s~left(1) = "-" then do; sg = -1; s = s~substr(2); end
        else if s~left(1) = "+" then s = s~substr(2)
        if base = 16 & s~left(2)~lower = "0x" then s = s~substr(3)
        if base = 2 & s~left(2)~lower = "0b" then s = s~substr(3)
        if base = 8 & s~left(2)~lower = "0o" then s = s~substr(3)
        if s = "" then self~pyRaise("ValueError", "invalid literal for int() with base" base || ": '" || a1~v || "'")
        n = 0
        digits = "0123456789abcdefghijklmnopqrstuvwxyz"
        do c over s~lower~makeArray("")
          d = digits~pos(c) - 1
          if d < 0 | d >= base then self~pyRaise("ValueError", "invalid literal for int() with base" base || ": '" || a1~v || "'")
          n = n * base + d
        end
        return .PyOps~int(sg * n)
      end
      self~pyRaise("TypeError", "int() argument must be a string or a number")
    end
    when type = "float" then do
      if a1 == .nil then return .PyOps~float(0)
      if .PyOps~isNumber(a1) then return .PyOps~float(a1~v)
      s = a1~v~strip~lower
      if s = "inf" | s = "+inf" | s = "infinity" then return .PyOps~float("inf")
      if s = "-inf" | s = "-infinity" then return .PyOps~float("-inf")
      if s = "nan" then return .PyOps~float("nan")
      if \s~datatype("N") then self~pyRaise("ValueError", "could not convert string to float: '" || a1~v || "'")
      return .PyOps~float(s)
    end
    when type = "str" then do
      if a1 == .nil then return .PyOps~str("")
      return .PyOps~str(.PyOps~toStr(a1))
    end
    when type = "bool" then do
      if a1 == .nil then return .PyOps~False
      return .PyOps~bool(.PyOps~truthy(a1))
    end
    when type = "list" then do
      if a1 == .nil then return .PyOps~list
      return .PyOps~list(self~iterate(a1))
    end
    when type = "tuple" then do
      if a1 == .nil then return .PyOps~tuple
      return .PyOps~tuple(self~iterate(a1))
    end
    when type = "set" | type = "frozenset" then do
      st = .PyStore~new
      if a1 \== .nil then do x over self~iterate(a1); st~put(x, x); end
      return .PyOps~set(st)
    end
    when type = "dict" then do
      st = .PyStore~new
      if a1 \== .nil then self~dictUpdate(st, a1)
      do k over kw~allIndexes; st~put(.PyOps~str(k), kw[k]); end
      return .PyOps~dict(st)
    end
    when type = "object" then self~unsupported("object()")
    otherwise self~unsupported("constructor" type)
  end

::method dictUpdate
  use strict arg st, src
  if src~t = "dict" then do
    do i = 1 to src~v~items; st~put(src~v~keys[i], src~v~vals[i]); end
    return
  end
  do p over self~iterate(src)
    kv = self~iterate(p)
    if kv~items \= 2 then self~pyRaise("ValueError", "dictionary update sequence element has wrong length")
    st~put(kv[1], kv[2])
  end

/* ---------- methods ---------- */
::method callMethod
  use strict arg obj, name, args, kw
  select
    when obj~t = "str" then return self~strMethod(obj, name, args, kw)
    when obj~t = "list" then return self~listMethod(obj, name, args, kw)
    when obj~t = "dict" then return self~dictMethod(obj, name, args, kw)
    when obj~t = "set" then return self~setMethod(obj, name, args, kw)
    when obj~t = "tuple" then do
      if name = "count" | name = "index" then return self~listMethod(obj, name, args, kw)
    end
    when obj~t = "type" then do
      if obj~v = "dict" & name = "fromkeys" then do
        st = .PyStore~new
        v = self~argAt(args, kw, 2, "", .PyOps~None)
        do k over self~iterate(args[1]); st~put(k, v); end
        return .PyOps~dict(st)
      end
      if obj~v = "str" & name = "maketrans" then return self~makeTrans(args)
      if obj~v = "str" & args~items > 0 then return self~strMethod(args[1], name, args~section(2), kw)
      if obj~v = "list" & args~items > 0 then return self~listMethod(args[1], name, args~section(2), kw)
      if obj~v = "dict" & args~items > 0 then return self~dictMethod(args[1], name, args~section(2), kw)
    end
    when obj~t = "gen" then do
      if name = "__next__" then return self~builtin("next", .array~of(obj), kw)
    end
    otherwise nop
  end
  self~unsupported("method" name "of" obj~t)

::method strMethod
  use strict arg o, name, args, kw
  numeric digits 100
  s = o~v
  ws = " " || "090a0b0c0d1c1d1e1f"x
  a1 = self~argAt(args, kw, 1, "")
  select
    when name = "upper" then return .PyOps~str(.PyOps~caseStr(s, "U"))
    when name = "lower" | name = "casefold" then return .PyOps~str(.PyOps~caseStr(s, "L"))
    when name = "swapcase" then do
      out = ""
      do c over .PyOps~chars(s)
        u = .PyOps~caseChar(c, "U")
        if u \== c then out = out || u
        else out = out || .PyOps~caseChar(c, "L")
      end
      return .PyOps~str(out)
    end
    when name = "capitalize" then do
      if s == "" then return o
      cs = .PyOps~chars(s)
      out = .PyOps~caseChar(cs[1], "U")
      do i = 2 to cs~items; out = out || .PyOps~caseChar(cs[i], "L"); end
      return .PyOps~str(out)
    end
    when name = "title" then do
      out = ""; prev = .false
      do c over .PyOps~chars(s)
        isL = .PyOps~isLetterChar(c)
        if isL then do
          if prev then out = out || .PyOps~caseChar(c, "L")
          else out = out || .PyOps~caseChar(c, "U")
        end
        else out = out || c
        prev = isL
      end
      return .PyOps~str(out)
    end
    when name = "strip" | name = "lstrip" | name = "rstrip" then do
      chars = ws
      if a1 \== .nil then if a1~t \= "NoneType" then chars = a1~v
      if chars == "" then return o
      l = 1; r = s~length
      if name \= "rstrip" then do while l <= r
        if chars~pos(s~subchar(l)) = 0 then leave
        l = l + 1
      end
      if name \= "lstrip" then do while r >= l
        if chars~pos(s~subchar(r)) = 0 then leave
        r = r - 1
      end
      return .PyOps~str(s~substr(l, r - l + 1))
    end
    when name = "split" | name = "rsplit" then do
      sep = self~argAt(args, kw, 1, "sep", .PyOps~None)
      maxs = self~argAt(args, kw, 2, "maxsplit", .PyOps~int(-1))~v
      return .PyOps~list(self~splitStr(s, sep, maxs, name = "rsplit"))
    end
    when name = "splitlines" then do
      keep = .PyOps~truthy(self~argAt(args, kw, 1, "keepends", .PyOps~False))
      out = .array~new; cur = ""; i = 1
      do while i <= s~length
        c = s~subchar(i)
        if "0a0d0b0c1c1d1e"x~pos(c) > 0 then do
          e = c
          if c == "0d"x & s~subchar(i + 1) == "0a"x then do; e = "0d0a"x; i = i + 1; end
          if keep then out~append(.PyOps~str(cur || e))
          else out~append(.PyOps~str(cur))
          cur = ""
        end
        else cur = cur || c
        i = i + 1
      end
      if cur \== "" then out~append(.PyOps~str(cur))
      return .PyOps~list(out)
    end
    when name = "join" then do
      out = ""; first = .true
      do x over self~iterate(a1)
        if x~t \= "str" then self~pyRaise("TypeError", "sequence item: expected str instance," x~t "found")
        if first then first = .false
        else out = out || s
        out = out || x~v
      end
      return .PyOps~str(out)
    end
    when name = "replace" then do
      old = args[1]~v; new = args[2]~v
      cnt = self~argAt(args, kw, 3, "count", .PyOps~int(-1))~v
      if cnt < 0 then cnt = 999999999
      if old == "" then do
        out = ""; done = 0
        do i = 1 to s~length
          if done < cnt then do; out = out || new; done = done + 1; end
          out = out || s~subchar(i)
        end
        if done < cnt then out = out || new
        return .PyOps~str(out)
      end
      out = ""; p = 1; done = 0
      do forever
        if done >= cnt then leave
        q = s~pos(old, p)
        if q == 0 then leave
        out = out || s~substr(p, q - p) || new
        p = q + old~length; done = done + 1
      end
      return .PyOps~str(out || s~substr(p))
    end
    when name = "find" | name = "index" | name = "rfind" | name = "rindex" then do
      sub = a1~v
      parse value self~range(s~length, args, 2) with lo hi
      r = -1
      if hi - lo >= sub~length then do
        seg = s~substr(lo + 1, hi - lo)
        if name~left(1) = "r" then q = seg~lastPos(sub)
        else q = seg~pos(sub)
        if sub == "" then do
          if name~left(1) = "r" then q = seg~length + 1
          else q = 1
        end
        if q > 0 then r = lo + q - 1
      end
      if r = -1 & (name = "index" | name = "rindex") then self~pyRaise("ValueError", "substring not found")
      return .PyOps~int(r)
    end
    when name = "count" then do
      sub = a1~v
      parse value self~range(s~length, args, 2) with lo hi
      if hi < lo then return .PyOps~int(0)
      seg = s~substr(lo + 1, hi - lo)
      if sub == "" then return .PyOps~int(seg~length + 1)
      return .PyOps~int(seg~countStr(sub))
    end
    when name = "startswith" | name = "endswith" then do
      parse value self~range(s~length, args, 2) with lo hi
      seg = ""
      if hi > lo then seg = s~substr(lo + 1, hi - lo)
      cands = .array~new
      if a1~t = "tuple" then cands = a1~v
      else cands~append(a1)
      do c over cands
        if c~t \= "str" then self~pyRaise("TypeError", name "first arg must be str or a tuple of str")
        if lo > s~length then iterate
        if name = "startswith" then do; if seg~left(c~v~length) == c~v & seg~length >= c~v~length then return .PyOps~True; end
        else if seg~right(c~v~length) == c~v & seg~length >= c~v~length then return .PyOps~True
      end
      return .PyOps~False
    end
    when name = "isdigit" | name = "isdecimal" | name = "isnumeric" then return .PyOps~bool(s \== "" & s~verify("0123456789") = 0)
    when name = "isalpha" then do
      if s == "" then return .PyOps~False
      if .PyOps~isAscii(s) then return .PyOps~bool(s~datatype("M"))
      do c over .PyOps~chars(s)
        if \.PyOps~isLetterChar(c) then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "isalnum" then return .PyOps~bool(s \== "" & s~datatype("A"))
    when name = "isspace" then do
      if s == "" then return .PyOps~False
      if .PyOps~isAscii(s) then return .PyOps~bool(s~verify(ws) = 0)
      do c over .PyOps~chars(s)
        if \.PyOps~isSpaceChar(c) then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "isupper" then return .PyOps~bool(.PyOps~caseStr(s, "U") == s & .PyOps~caseStr(s, "L") \== s)
    when name = "islower" then return .PyOps~bool(.PyOps~caseStr(s, "L") == s & .PyOps~caseStr(s, "U") \== s)
    when name = "isascii" then do
      do i = 1 to s~length
        if s~subchar(i)~c2d > 127 then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "isidentifier" then return .PyOps~bool(s \== "" & s~left(1)~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 & s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789") = 0)
    when name = "isprintable" then do
      do i = 1 to s~length
        c = s~subchar(i)~c2d
        if c < 32 | c == 127 then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "istitle" then do
      seen = .false; prevCased = .false
      do i = 1 to s~length
        c = s~subchar(i)
        if c~datatype("U") then do
          if prevCased then return .PyOps~False
          prevCased = .true; seen = .true
        end
        else if c~datatype("L") then do
          if \prevCased then return .PyOps~False
          prevCased = .true; seen = .true
        end
        else prevCased = .false
      end
      return .PyOps~bool(seen)
    end
    when name = "center" | name = "ljust" | name = "rjust" then do
      w = self~asInt(a1)
      fill = self~argAt(args, kw, 2, "", .PyOps~str(" "))~v
      if fill~length \= 1 then self~pyRaise("TypeError", "The fill character must be exactly one character long")
      pad = w - s~length
      if pad <= 0 then return o
      if name = "ljust" then return .PyOps~str(s || fill~copies(pad))
      if name = "rjust" then return .PyOps~str(fill~copies(pad) || s)
      left = pad % 2 + (pad // 2 = 1 & w // 2 = 1)
      return .PyOps~str(fill~copies(left) || s || fill~copies(pad - left))
    end
    when name = "zfill" then do
      w = self~asInt(a1)
      pad = w - s~length
      if pad <= 0 then return o
      if s~left(1) = "-" | s~left(1) = "+" then return .PyOps~str(s~left(1) || "0"~copies(pad) || s~substr(2))
      return .PyOps~str("0"~copies(pad) || s)
    end
    when name = "partition" | name = "rpartition" then do
      sep = a1~v
      if sep == "" then self~pyRaise("ValueError", "empty separator")
      if name = "partition" then q = s~pos(sep)
      else q = s~lastPos(sep)
      if q == 0 then do
        if name = "partition" then return .PyOps~tuple(.array~of(o, .PyOps~str(""), .PyOps~str("")))
        return .PyOps~tuple(.array~of(.PyOps~str(""), .PyOps~str(""), o))
      end
      return .PyOps~tuple(.array~of(.PyOps~str(s~left(q - 1)), .PyOps~str(sep), .PyOps~str(s~substr(q + sep~length))))
    end
    when name = "removeprefix" then do
      p = a1~v
      if p \== "" & s~left(p~length) == p & s~length >= p~length then return .PyOps~str(s~substr(p~length + 1))
      return o
    end
    when name = "removesuffix" then do
      p = a1~v
      if p \== "" & s~right(p~length) == p & s~length >= p~length then return .PyOps~str(s~left(s~length - p~length))
      return o
    end
    when name = "format" then return .PyOps~str(self~strFormat(s, args, kw))
    when name = "format_map" then do
      m = .directory~new
      do i = 1 to a1~v~items; m[.PyOps~toStr(a1~v~keys[i])] = a1~v~vals[i]; end
      return .PyOps~str(self~strFormat(s, .array~new, m))
    end
    when name = "expandtabs" then do
      ts = self~argAt(args, kw, 1, "tabsize", .PyOps~int(8))~v
      out = ""; col = 0
      do i = 1 to s~length
        c = s~subchar(i)
        if c == "09"x then do
          if ts > 0 then do
            n = ts - col // ts
            out = out || " "~copies(n); col = col + n
          end
        end
        else do
          out = out || c; col = col + 1
          if c == "0a"x | c == "0d"x then col = 0
        end
      end
      return .PyOps~str(out)
    end
    when name = "translate" then do
      out = ""
      do i = 1 to s~length
        c = s~subchar(i)
        v = a1~v~get(.PyOps~int(c~c2d))
        if v == .nil then out = out || c
        else if v~t = "NoneType" then nop
        else if v~t = "int" then out = out || .PyLexer~utf8(v~v)
        else out = out || v~v
      end
      return .PyOps~str(out)
    end
    when name = "maketrans" then return self~makeTrans(args)
    when name = "encode" | name = "decode" then self~unsupported("bytes")
    otherwise self~unsupported("str method" name)
  end

::method makeTrans
  use strict arg args
  st = .PyStore~new
  if args~items = 1 then do
    d = args[1]
    do i = 1 to d~v~items
      k = d~v~keys[i]
      if k~t = "str" then k = .PyOps~int(k~v~c2d)
      st~put(k, d~v~vals[i])
    end
    return .PyOps~dict(st)
  end
  a = args[1]~v; b = args[2]~v
  if a~length \= b~length then self~pyRaise("ValueError", "the first two maketrans arguments must have equal length")
  do i = 1 to a~length
    st~put(.PyOps~int(a~subchar(i)~c2d), .PyOps~int(b~subchar(i)~c2d))
  end
  if args~items > 2 then do i = 1 to args[3]~v~length
    st~put(.PyOps~int(args[3]~v~subchar(i)~c2d), .PyOps~None)
  end
  return .PyOps~dict(st)

/* start and end arguments, sliced the Python way: "lo hi" (0-based) */
::method range
  use strict arg n, args, first
  lo = 0; hi = n
  if args~items >= first then if args[first]~t \= "NoneType" then do
    lo = args[first]~v
    if lo < 0 then lo = max(0, lo + n)
  end
  if args~items >= first + 1 then if args[first + 1]~t \= "NoneType" then do
    hi = args[first + 1]~v
    if hi < 0 then hi = max(0, hi + n)
    hi = min(hi, n)
  end
  return lo hi

::method splitStr
  use strict arg s, sep, maxs, fromRight
  out = .array~new
  if maxs < 0 then maxs = 999999999
  if sep~t = "NoneType" then do
    ws = " " || "090a0b0c0d1c1d1e1f"x
    words = .array~new
    w = ""
    do i = 1 to s~length
      c = s~subchar(i)
      if ws~pos(c) > 0 then do
        if w \== "" then do; words~append(w); w = ""; end
      end
      else w = w || c
    end
    if w \== "" then words~append(w)
    if words~items <= maxs + 1 then do
      do x over words; out~append(.PyOps~str(x)); end
      return out
    end
    /* maxsplit: keep the rest of the text as it stands */
    if \fromRight then do
      p = 1; done = 0
      do while done < maxs
        do while ws~pos(s~subchar(p)) > 0; p = p + 1; end
        e = p
        do while e <= s~length & ws~pos(s~subchar(e)) = 0; e = e + 1; end
        out~append(.PyOps~str(s~substr(p, e - p)))
        done = done + 1; p = e
      end
      do while ws~pos(s~subchar(p)) > 0 & p <= s~length; p = p + 1; end
      if p <= s~length then out~append(.PyOps~str(s~substr(p)))
      return out
    end
    p = s~length; done = 0; tmp = .array~new
    do while done < maxs
      do while p >= 1 & ws~pos(s~subchar(p)) > 0; p = p - 1; end
      e = p
      do while e >= 1 & ws~pos(s~subchar(e)) = 0; e = e - 1; end
      tmp~append(.PyOps~str(s~substr(e + 1, p - e)))
      done = done + 1; p = e
    end
    do while p >= 1 & ws~pos(s~subchar(p)) > 0; p = p - 1; end
    if p >= 1 then out~append(.PyOps~str(s~left(p)))
    do i = tmp~items to 1 by -1; out~append(tmp[i]); end
    return out
  end
  sp = sep~v
  if sp == "" then self~pyRaise("ValueError", "empty separator")
  if \fromRight then do
    p = 1; done = 0
    do forever
      if done >= maxs then leave
      q = s~pos(sp, p)
      if q == 0 then leave
      out~append(.PyOps~str(s~substr(p, q - p)))
      p = q + sp~length; done = done + 1
    end
    out~append(.PyOps~str(s~substr(p)))
    return out
  end
  pieces = .array~new
  e = s~length; done = 0
  do forever
    if done >= maxs then leave
    q = s~left(e)~lastPos(sp)
    if q == 0 then leave
    pieces~append(.PyOps~str(s~substr(q + sp~length, e - q - sp~length + 1)))
    e = q - 1; done = done + 1
  end
  out~append(.PyOps~str(s~left(e)))
  do i = pieces~items to 1 by -1; out~append(pieces[i]); end
  return out

::method listMethod
  use strict arg o, name, args, kw
  numeric digits 100
  l = o~v
  a1 = self~argAt(args, kw, 1, "")
  select
    when name = "append" then do; l~append(a1); return .PyOps~None; end
    when name = "extend" then do
      do x over self~iterate(a1); l~append(x); end
      return .PyOps~None
    end
    when name = "insert" then do
      i = self~asInt(a1); n = l~items
      if i < 0 then i = max(0, i + n)
      i = min(i, n)
      if i = 0 then l~insert(args[2], .nil)
      else l~insert(args[2], i)
      return .PyOps~None
    end
    when name = "pop" then do
      if l~items = 0 then self~pyRaise("IndexError", "pop from empty list")
      i = l~items - 1
      if a1 \== .nil then i = self~normIndex(l~items, a1)
      x = l[i + 1]
      l~delete(i + 1)
      return x
    end
    when name = "remove" then do
      do i = 1 to l~items
        if .PyOps~eq(l[i], a1) then do; l~delete(i); return .PyOps~None; end
      end
      self~pyRaise("ValueError", "list.remove(x): x not in list")
    end
    when name = "index" then do
      parse value self~range(l~items, args, 2) with lo hi
      do i = lo + 1 to hi
        if .PyOps~eq(l[i], a1) then return .PyOps~int(i - 1)
      end
      self~pyRaise("ValueError", .PyOps~repr(a1) "is not in list")
    end
    when name = "count" then do
      n = 0
      do x over l
        if .PyOps~eq(x, a1) then n = n + 1
      end
      return .PyOps~int(n)
    end
    when name = "reverse" then do
      r = .array~new
      do i = l~items to 1 by -1; r~append(l[i]); end
      l~empty
      do x over r; l~append(x); end
      return .PyOps~None
    end
    when name = "sort" then do
      key = self~argAt(.array~new, kw, 1, "key", .PyOps~None)
      rev = .PyOps~truthy(self~argAt(.array~new, kw, 1, "reverse", .PyOps~False))
      r = self~sortItems(l~copy, key, rev)
      l~empty
      do x over r; l~append(x); end
      return .PyOps~None
    end
    when name = "copy" then return .PyOps~list(l~copy)
    when name = "clear" then do; l~empty; return .PyOps~None; end
    otherwise self~unsupported("list method" name)
  end

::method dictMethod
  use strict arg o, name, args, kw
  d = o~v
  a1 = self~argAt(args, kw, 1, "")
  select
    when name = "get" then do
      v = d~get(a1)
      if v == .nil then return self~argAt(args, kw, 2, "", .PyOps~None)
      return v
    end
    when name = "keys" then return .PyOps~list(d~keys~copy)
    when name = "values" then return .PyOps~list(d~vals~copy)
    when name = "items" then do
      out = .array~new
      do i = 1 to d~items; out~append(.PyOps~tuple(.array~of(d~keys[i], d~vals[i]))); end
      return .PyOps~list(out)
    end
    when name = "pop" then do
      v = d~remove(a1)
      if v == .nil then do
        if args~items > 1 then return args[2]
        self~pyRaise("KeyError", a1)
      end
      return v
    end
    when name = "popitem" then do
      if d~items = 0 then self~pyRaise("KeyError", "popitem(): dictionary is empty")
      k = d~keys[d~items]
      v = d~remove(k)
      return .PyOps~tuple(.array~of(k, v))
    end
    when name = "setdefault" then do
      v = d~get(a1)
      if v \== .nil then return v
      v = self~argAt(args, kw, 2, "", .PyOps~None)
      d~put(a1, v)
      return v
    end
    when name = "update" then do
      if a1 \== .nil then self~dictUpdate(d, a1)
      do k over kw~allIndexes; d~put(.PyOps~str(k), kw[k]); end
      return .PyOps~None
    end
    when name = "copy" then return .PyOps~dict(d~copy)
    when name = "clear" then do; d~clear; return .PyOps~None; end
    when name = "fromkeys" then return self~callMethod(.PyOps~type("dict"), "fromkeys", args, kw)
    otherwise self~unsupported("dict method" name)
  end

::method setMethod
  use strict arg o, name, args, kw
  st = o~v
  a1 = self~argAt(args, kw, 1, "")
  select
    when name = "add" then do; st~put(a1, a1); return .PyOps~None; end
    when name = "remove" then do
      if st~remove(a1) == .nil then self~pyRaise("KeyError", a1)
      return .PyOps~None
    end
    when name = "discard" then do; st~remove(a1); return .PyOps~None; end
    when name = "pop" then do
      if st~items = 0 then self~pyRaise("KeyError", "pop from an empty set")
      k = .PyOps~setOrder(st)[1]; st~remove(k)
      return k
    end
    when name = "union" | name = "intersection" | name = "difference" | name = "symmetric_difference" then do
      op = "|"
      if name = "intersection" then op = "&"
      if name = "difference" then op = "-"
      if name = "symmetric_difference" then op = "^"
      r = o
      do a over args
        other = .PyStore~new
        do x over self~iterate(a); other~put(x, x); end
        r = self~binop(op, r, .PyOps~set(other))
      end
      if args~items = 0 then return .PyOps~set(st~copy)
      return r
    end
    when name = "update" then do
      do a over args
        do x over self~iterate(a); st~put(x, x); end
      end
      return .PyOps~None
    end
    when name = "issubset" | name = "issuperset" then do
      other = .PyStore~new
      do x over self~iterate(a1); other~put(x, x); end
      if name = "issubset" then do k over st~keys
        if \other~has(k) then return .PyOps~False
      end
      else do k over other~keys
        if \st~has(k) then return .PyOps~False
      end
      return .PyOps~True
    end
    when name = "copy" then return .PyOps~set(st~copy)
    when name = "clear" then do; st~clear; return .PyOps~None; end
    otherwise self~unsupported("set method" name)
  end

::requires "PyValues.cls"
::requires "PyParse.cls"
