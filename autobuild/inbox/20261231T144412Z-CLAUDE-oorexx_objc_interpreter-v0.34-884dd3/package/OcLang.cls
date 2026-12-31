/* OcLang.cls -- the C beneath: memory as bytes, addresses, setjmp, atomics
 *  and the compiler's own functions.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26.
 *
 *  A variable stays a cell with a type and a value. Whoever looks at it
 *  through a pointer of another type gets a view: cells that are made when
 *  they are asked for, and that take their value out of the bytes of the real
 *  cells each time, and put it back into them. Bytes nobody has written stay
 *  unknown, one by one. An address is given out when it is first asked for;
 *  it is made up, and the same in every run.
 */
::requires "OcLib.cls"
::options digits 60

/* a pointer made of a number nobody gave out */
::class OcWild public subclass OcPtr
::constant module_version "0.34"
::constant module_lastChanged "2026-12-26"
::attribute address get unguarded
::method init unguarded
  expose address
  use strict arg address
  self~init:super(.OcRun~make("void"), 1)

/* cells of another type over the bytes of root, from a byte on */
::class OcViewRun public subclass OcRun
::constant module_version "0.34"
::constant module_lastChanged "2026-12-26"
::attribute root get unguarded
::attribute from get unguarded
::attribute width get unguarded
::attribute first unguarded          /* the bytes of the variable whose address was taken */
::attribute last unguarded
::method make class unguarded
  use strict arg engine, root, from, of, many, name
  r = self~new; r~of = of; r~name = name; r~over(engine, root, from, many); return r
::method over unguarded
  expose engine root from width many first last made
  use strict arg engine, root, from, many
  width = engine~evSize(self~of); first = 0; last = -1; made = .directory~new
::attribute name unguarded
::method items unguarded
  expose many
  return many
::method "[]" unguarded
  expose engine root from width many first last made
  use strict arg i
  if i < 1 | i > many then return .nil
  at = from + (i - 1) * width
  if last > first then if at < first | at >= last then engine~crossed(self~name, root)
  if \made~hasIndex(i) then made[i] = engine~viewCell(self~of, root, at, self, i, width)
  return made[i]
::method makeArray unguarded
  expose many
  a = .array~new; do i = 1 to many; a~append(self[i]); end; return a
::method supplier unguarded
  return self~makeArray~supplier
::method section unguarded
  use strict arg from, many = (self~items - from + 1)
  a = .array~new; do i = from to min(self~items, from + many - 1); a~append(self[i]); end; return a

::class OcView public subclass OcCell
::constant module_version "0.34"
::constant module_lastChanged "2026-12-26"
::attribute root get unguarded
::attribute at get unguarded
::method init unguarded
  expose engine root at kept
  use strict arg t, name, engine, root, at
  kept = .nil; self~init:super(t, name)
::method set unguarded
  expose engine kept
  if "{["~pos(self~t~left(1)) > 0 then return .true
  kept = engine~viewValue(self); return kept \== .nil
::method "set=" unguarded
  expose kept
  kept = .nil                                              /* its bytes say so */
::method v unguarded
  expose engine kept inner
  if "{["~pos(self~t~left(1)) > 0 then do
    if \var("inner") then inner = engine~viewInside(self)
    return inner
  end
  if kept == .nil then kept = engine~viewValue(self)
  x = kept; kept = .nil; if x == .nil then return .nil; return x[1]
::method "v=" unguarded
  expose engine kept
  use strict arg x
  kept = .nil; if "{["~pos(self~t~left(1)) = 0 then engine~viewStore(self, x)

::class OcLang public subclass OcLib
::constant module_version "0.34"
::constant module_lastChanged "2026-12-26"

::method openMore unguarded
  expose bases low high nextLow nextHigh views tokens byToken jumping atEnd
  bases = .identityTable~new; low = .array~new; high = .array~new; nextLow = 105553116270592; nextHigh = 140732920750080
  views = .identityTable~new; tokens = .directory~new; byToken = .directory~new; jumping = .nil; atEnd = .array~new; self~landing = .nil
  self~openMore:super

/* cells made one by one, now the elements of one array */
::method asRun unguarded
  use strict arg of, a
  r = .OcRun~make(of); i = 0
  do c over a; i = i + 1; c~within = r; c~nth = i; r~append(c); end
  return r
/* ---- where a place lies: the whole it belongs to, and the byte in it ---- */
::method rootOf unguarded
  use strict arg v
  if v~isA(.OcRaw) then return .array~of(v, 0)
  l = v~cells
  if l~isA(.OcViewRun) then return .array~of(l~root, l~from + (v~at - 1) * l~width)
  if l~isA(.OcRun) then do; n = l; off = (v~at - 1) * self~evSize(l~of); end
  else do; n = l[1]; off = (v~at - 1) * self~evSize(n~t); end
  do forever
    select
      when n~isA(.OcView) then return .array~of(n~root, n~at + off)
      when n~isA(.OcCell) then do
        w = n~within; if w == .nil then leave
        if w~isA(.OcRun) then off = off + (n~nth - 1) * self~evSize(w~of)
        else off = off + self~layoutOf(w~name)[3][n~nth][1] % 8
        n = w
      end
      when n~isA(.OcRaw) then leave
      otherwise do; w = n~owner; if w == .nil then leave; n = w; end
    end
  end
  return .array~of(n, off)
::method elemOf unguarded                                  /* the type of what a pointer points to */
  use strict arg v
  if v~isA(.OcRaw) then return v~type
  l = v~cells; if l~isA(.OcRun) then return l~of
  if l~items = 0 then return ""
  return l[1]~t
::method nodeSize private unguarded
  use strict arg n
  select
    when n~isA(.OcRaw) then return n~bytes
    when n~isA(.OcCell) then return self~evSize(n~t)
    when n~isA(.OcStruct) then return self~layoutOf(n~name)[1]
    otherwise return n~items * self~evSize(n~of)
  end
::method nodeName private unguarded
  use strict arg n
  select
    when n~isA(.OcRaw) then return "heap" || n~number
    when n~isA(.OcCell) then return n~name
    when n~isA(.OcStruct) then return "a struct" n~name
    when n~items > 0 then return n[1]~name~makeArray("[")[1]
    otherwise return "an array"
  end
/* how many bytes there are from here to the end of the array around it */
::method room unguarded
  use strict arg v
  l = v~cells
  if v~isA(.OcRaw) then return v~bytes
  if l~isA(.OcRun) then of = l~of; else of = l[1]~t
  w = self~evSize(of); left = (l~items - v~at + 1) * w
  if l~isA(.OcViewRun) then return left
  if \l~isA(.OcRun) then do; c = l[1]; if c~within == .nil then return left; if \c~within~isA(.OcRun) then return left; l = c~within; left = left + (l~items - c~nth) * w; end
  do forever                                               /* rows of an array of arrays */
    o = l~owner; if o == .nil then leave; if \o~isA(.OcCell) then leave; w = o~within; if w == .nil then leave; if \w~isA(.OcRun) then leave
    left = left + (w~items - o~nth) * self~evSize(w~of); l = w
  end
  if l~owner~isA(.OcRaw) then return max(left, l~owner~bytes - self~rootOf(v)[2])
  return left

/* the cell a byte lies in, and which byte of it; between fields: .nil, how
   many follow, the struct, where; among bits: "bits", which byte, the struct */
::method leafAt private unguarded
  use strict arg n, off
  do forever
    select
      when n == .nil then return .nil
      when n~isA(.OcRaw) then n = n~run
      when n~isA(.OcCell) then do; if "{["~pos(n~t~left(1)) = 0 then return .array~of(n, off); n = n~v; end
      when n~isA(.OcStruct) then do
        r = self~layoutOf(n~name); l = self~fieldsOf(n~name); hit = .nil; next = r[1]
        if off >= next then do                               /* the open end of struct { int n; char text[]; } */
          if n~order~items = 0 then return .nil; c = n~cells[n~order~lastItem]; if c~t~left(1) \== "[" then return .nil
          a = r[3]~lastItem[1] % 8; if off < a | off >= a + c~v~items * self~evSize(c~v~of) then return .nil; n = c~v; off = off - a; iterate
        end
        if n~pool \== .nil then return .array~of("pool", off, n)
        do i = 1 to l~items
          f = l[i]; p = r[3][i]
          if f~items > 3 then do; if p[1] < (off + 1) * 8 & p[1] + p[2] > off * 8 then return .array~of("bits", off, n); if p[1] % 8 > off then next = min(next, p[1] % 8); iterate; end
          a = p[1] % 8; z = self~evSize(f[1])
          if off >= a & off < a + z then do
            c = n~cells[f[2]]; if hit == .nil then hit = .array~of(c, off - a)
            if f[3] = 0 then leave
            do x over self~leaves(c); if x~set | x~home2 \== .nil then do; hit = .array~of(c, off - a); leave i; end; end
          end
          else if a > off then next = min(next, a)
        end
        if hit == .nil then return .array~of(.nil, next - off, n, off)
        n = hit[1]; off = hit[2]
      end
      otherwise do
        w = self~evSize(n~of); if w = 0 then return .nil; i = off % w + 1; if off < 0 | i > n~items then return .nil
        n = n[i]; off = off // w
      end
    end
  end
/* the bytes of a cell, and which of them are known */
::method leafBytes private unguarded
  use strict arg c
  if \c~alive then self~gone(c)
  n = self~evSize(c~t)
  if c~home2 \== .nil then do; h = c~home2; return .array~of(h[1]~substr(h[2] + 1, n), h[3]~substr(h[2] + 1, n)); end
  if c~set then return .array~of(self~bytesOf(.OcV~new(c~t, c~v)), "1"~copies(n))
  return .array~of("00"x~copies(n), "0"~copies(n))
/* n bytes, and for each if it is known: 1, 0, or P between the fields */
::method gather unguarded
  use strict arg root, off, n
  s = .mutableBuffer~new; m = .mutableBuffer~new; at = off; left = n
  do while left > 0
    x = self~leafAt(root, at)
    if x == .nil then do
      if root~isA(.OcRaw) then if root~run == .nil | (at < root~bytes & at >= 0) then do; s~append("00"x); m~append(root~zeroed + 0); at = at + 1; left = left - 1; iterate; end
      self~refuse("OUT_OF_BOUNDS", "byte" at "of" self~nodeName(root) || ", which has" self~nodeSize(root))
    end
    select
      when x[1] == .nil then do
        k = min(left, x[2]); pad = x[3]~pad
        do i = 0 to k - 1
          if pad == .nil then do; s~append("00"x); m~append("P"); end
          else do; w = 0; if pad~hasIndex(x[4] + i) then w = pad[x[4] + i]; s~append(w~d2c(1)); m~append("1"); end
        end
      end
      when x[1] == "pool" then do; b = x[3]~pool; k = min(left, b[1]~length - x[2]); s~append(b[1]~substr(x[2] + 1, k)); m~append(b[2]~substr(x[2] + 1, k)); end
      when x[1]~isA(.string) then do; k = 1; b = self~bitByte(x[3], x[2]); s~append(b[1]); m~append(b[2]); end
      otherwise do
        b = self~leafBytes(x[1]); k = min(left, b[1]~length - x[2]); s~append(b[1]~substr(x[2] + 1, k)); m~append(b[2]~substr(x[2] + 1, k))
      end
    end
    at = at + k; left = left - k
  end
  return .array~of(s~string, m~string)
::method scatter unguarded
  use strict arg root, off, s, m = (copies("1", s~length))
  at = off; p = 1
  do while p <= s~length
    x = self~leafAt(root, at); left = s~length - p + 1
    if x == .nil then do
      if root~isA(.OcRaw) then if at < root~bytes & at >= 0 & root~run \== .nil then do; at = at + 1; p = p + 1; iterate; end
      self~refuse("OUT_OF_BOUNDS", "byte" at "of" self~nodeName(root) || ", which has" self~nodeSize(root) || ", is written")
    end
    select
      when x[1] == .nil then do
        k = min(left, x[2]); if x[3]~pad == .nil then x[3]~pad = .directory~new
        do i = 0 to k - 1; w = s~subchar(p + i)~c2d; if w = 0 then x[3]~pad~remove(x[4] + i); else x[3]~pad[x[4] + i] = w; end
      end
      when x[1] == "pool" then do
        b = x[3]~pool; k = min(left, b[1]~length - x[2]); b[1]~overlay(s~substr(p, k), x[2] + 1); b[2]~overlay(m~substr(p, k)~translate("0", "P"), x[2] + 1)
        do y over b[3]; if \y[1]~alive then self~gone(y[1]); y[1]~set = .false; y[1]~v = .nil; end
      end
      when x[1]~isA(.string) then do; k = 1; self~setBits(x[3], x[2], s~subchar(p), m~substr(p, 1)); end
      otherwise do
        c = x[1]; z = self~evSize(c~t); k = min(left, z - x[2]); if c~const then self~refuse("CONST", c~name "is const")
        if \c~alive then self~gone(c)
        x2 = .nil; if k = z & c~home2 == .nil & m~substr(p, k)~verify("1") = 0 then do; x2 = .OcV~new(c~t, self~ofBytes(s~substr(p, k), c~t)); if self~number(c~t) then if self~bytesOf(x2) \== s~substr(p, k) then x2 = .nil; end      /* a NaN has bytes that its value does not say */
        if x2 \== .nil then self~store(c, x2)
        else self~patch(c, x[2], s~substr(p, k), m~substr(p, k))
      end
    end
    at = at + k; p = p + k
  end
::method patch private unguarded                             /* some bytes of a cell */
  use strict arg c, at, s, m
  if c~home2 == .nil then do; b = self~leafBytes(c); c~home2 = .array~of(.mutableBuffer~new(b[1]), 0, .mutableBuffer~new(b[2])); end
  h = c~home2; h[1]~overlay(s, h[2] + at + 1); h[3]~overlay(m~translate("0", "P"), h[2] + at + 1)
  if c~siblings \== .nil then do u over c~siblings; u~set = .false; u~v = .nil; end
  self~markTouched(c~home); c~set = .false; c~v = .nil; self~fromUnion(c)
::method bitByte private unguarded
  use strict arg s, at
  l = self~fieldsOf(s~name); r = self~layoutOf(s~name)[3]; v = 0; known = 1; mine = 0
  do i = 1 to l~items
    if l[i]~items < 4 then iterate; if l[i][2] == "" then iterate; p = r[i]; if p[1] >= (at + 1) * 8 | p[1] + p[2] <= at * 8 then iterate
    mine = mine + min(p[1] + p[2], (at + 1) * 8) - max(p[1], at * 8)
    c = s~cells[l[i][2]]; if \c~set then do; known = 0; iterate; end
    w = c~v; if w < 0 then w = w + 2 ** p[2]; k = p[1] - at * 8; if k >= 0 then v = v + w * 2 ** k // 256; else v = v + w % 2 ** (-k) // 256
  end
  if mine < 8 then do                                      /* the bits beside them */
    if s~pad == .nil then do; if known then known = "P"; end
    else if s~pad~hasIndex(at) then v = v + self~beside(s~pad[at], l, r, at)
  end
  return .array~of(v~d2c(1), known)
::method beside private unguarded                          /* of the bits of a byte, those no field has */
  use strict arg b, l, r, at
  do i = 1 to l~items
    if l[i]~items < 4 then iterate; if l[i][2] == "" then iterate; p = r[i]
    do j = max(p[1], at * 8) to min(p[1] + p[2], (at + 1) * 8) - 1; q = 2 ** (j - at * 8); if b % q // 2 then b = b - q; end
  end
  return b
::method setBits private unguarded
  use strict arg s, at, b, m
  l = self~fieldsOf(s~name); r = self~layoutOf(s~name)[3]; b = b~c2d; if s~pad == .nil then s~pad = .directory~new
  w = self~beside(b, l, r, at); if w = 0 then s~pad~remove(at); else s~pad[at] = w
  do i = 1 to l~items
    if l[i]~items < 4 then iterate; if l[i][2] == "" then iterate; p = r[i]; if p[1] >= (at + 1) * 8 | p[1] + p[2] <= at * 8 then iterate
    c = s~cells[l[i][2]]; w = 0; if c~set then w = c~v; if w < 0 then w = w + 2 ** p[2]
    do j = max(p[1], at * 8) to min(p[1] + p[2], (at + 1) * 8) - 1
      new = b % 2 ** (j - at * 8) // 2; q = 2 ** (j - p[1]); old = w % q // 2; w = w + (new - old) * q
    end
    if c~t~left(1) \== "u" & c~t \== "bool" then if w >= 2 ** (p[2] - 1) then w = w - 2 ** p[2]
    c~v = w; c~set = m == "1"
  end

/* ---- a union is its bytes: each member reads them, and writes them ---- */
::method united unguarded
  use strict arg s
  n = self~layoutOf(s~name)[1]; b = .mutableBuffer~new("00"x~copies(n)); known = .mutableBuffer~new("0"~copies(n)); l = .array~new
  if n = 0 then return
  self~laidOut(s, 0, l)
  do x over l; x[1]~home2 = .array~of(b, x[2] % 8, known, x[2] // 8); end
  s~pool = .array~of(b, known, l)
  if s~pad \== .nil then known~overlay("1"~copies(n), 1)
  do x over l; if x[1]~set then self~toUnion(x[1]); end
::method laidOut private unguarded                          /* each leaf and its first bit */
  use strict arg s, at, l
  r = self~layoutOf(s~name)[3]; s~pool = .nil
  do w over s~order; c = s~cells[w]; self~laidCell(c, at + r[c~nth][1], l); end
::method laidCell private unguarded
  use strict arg c, at, l
  select
    when c~t~left(1) == "{" then self~laidOut(c~v, at, l)
    when c~t~left(1) == "[" then do; w = self~evSize(c~v~of) * 8; i = 0; do x over c~v; self~laidCell(x, at + i * w, l); i = i + 1; end; end
    otherwise l~append(.array~of(c, at))
  end
::method clearPool unguarded
  use strict arg s
  b = s~pool; b[1]~overlay("00"x~copies(b[1]~length), 1); b[2]~overlay("1"~copies(b[2]~length), 1)
::method toUnion unguarded
  use strict arg c
  h = c~home2; if h[1]~length = 0 then return
  if c~bits = 0 then do; s = self~bytesOf(.OcV~new(c~t, c~v)); h[1]~overlay(s, h[2] + 1); h[3]~overlay("1"~copies(s~length), h[2] + 1); return; end
  n = (h[4] + c~bits + 7) % 8; w = h[1]~substr(h[2] + 1, n)~reverse~c2d; v = c~v; if v < 0 then v = v + 2 ** c~bits
  old = w % 2 ** h[4] // 2 ** c~bits; w = w + (v - old) * 2 ** h[4]
  h[1]~overlay(w~d2c(n)~reverse, h[2] + 1); h[3]~overlay("1"~copies(n), h[2] + 1)
::method fromUnion unguarded
  use strict arg c
  h = c~home2
  if c~bits = 0 then do; n = self~evSize(c~t); if h[3]~substr(h[2] + 1, n)~pos("0") > 0 then return; c~v = self~ofBytes(h[1]~substr(h[2] + 1, n), c~t); c~set = .true; return; end
  n = (h[4] + c~bits + 7) % 8; if h[3]~substr(h[2] + 1, n)~pos("0") > 0 then return
  v = h[1]~substr(h[2] + 1, n)~reverse~c2d % 2 ** h[4] // 2 ** c~bits
  if c~t~left(1) \== "u" & c~t \== "bool" then if v >= 2 ** (c~bits - 1) then v = v - 2 ** c~bits
  c~v = v; c~set = .true

/* ---- views ---- */
::method viewCell unguarded
  use strict arg t, root, at, run, i, width
  w = self~nodeName(root); if width = 1 then w = w "byte" at; else w = w "from byte" at
  c = .OcView~new(t, w, self, root, at); c~within = .nil; return c
::method viewValue unguarded
  use strict arg c
  if c~bits > 0 then do                                    /* nth: the first of its bits in that byte */
    n = (c~nth + c~bits + 7) % 8; g = self~gather(c~root, c~at, n); if g[2]~pos("0") > 0 then return .nil
    v = g[1]~reverse~c2d % 2 ** c~nth // 2 ** c~bits
    if c~t~left(1) \== "u" & c~t \== "bool" then if v >= 2 ** (c~bits - 1) then v = v - 2 ** c~bits
    return .array~of(v)
  end
  g = self~gather(c~root, c~at, self~evSize(c~t))
  if g[2] == "P" then do; self~note("PADDING", "the bytes between the fields of a struct are read, and nobody has given them a value: they count as 0 here"); return .array~of(0); end
  if g[2]~verify("1") > 0 then return .nil
  return .array~of(self~ofBytes(g[1], c~t))
::method viewShown unguarded                               /* for the recorder: it looks, and changes and says nothing */
  use strict arg c
  if "{["~pos(c~t~left(1)) > 0 then return self~sayValue(c~t, c~v)
  signal on syntax name not
  if c~bits > 0 then do; x = self~viewValue(c); if x == .nil then return "never given a value"; return x[1]; end
  g = self~gather(c~root, c~at, self~evSize(c~t)); if g[2]~verify("1") > 0 then return "never given a value"
  return self~sayValue(c~t, self~ofBytes(g[1], c~t))
not: return "gone"
::method viewStore unguarded
  use strict arg c, x
  if c~bits > 0 then do
    n = (c~nth + c~bits + 7) % 8; g = self~gather(c~root, c~at, n); w = g[1]~reverse~c2d; if x < 0 then x = x + 2 ** c~bits
    w = w + (x - w % 2 ** c~nth // 2 ** c~bits) * 2 ** c~nth; self~scatter(c~root, c~at, w~d2c(n)~reverse); return
  end
  self~scatter(c~root, c~at, self~bytesOf(.OcV~new(c~t, x)))
::method viewInside unguarded
  use strict arg c
  if c~t~left(1) == "[" then do; parse value c~t with "[" n "]" of; return .OcViewRun~make(self, c~root, c~at, of, n, c~name); end
  n = c~t~substr(2, c~t~length - 2); s = .OcStruct~new(n); r = self~layoutOf(n)[3]; i = 0
  do f over self~fieldsOf(n)
    i = i + 1; if f~items > 3 then if f[2] == "" then iterate
    x = .OcView~new(f[1], f[2], self, c~root, c~at + r[i][1] % 8); if f~items > 3 then do; x~bits = f[4]; x~nth = r[i][1] // 8; end; s~add(x)
    if f[2]~left(1) == "#" then do n over x~v~cells~allIndexes; if \s~cells~hasIndex(n) then s~cells[n] = x~v~cells[n]; end
  end
  return s
::method crossed unguarded
  use strict arg name, root
  self~note("MEMBER_CROSSED", "a pointer to" name "leaves it, and reads or writes what lies beside it in" self~nodeName(root))
/* the real cell of a type at a byte, as a pointer into its run, or .nil */
::method cellAt private unguarded
  use strict arg n, off, of
  do forever
    select
      when n == .nil then return .nil
      when n~isA(.OcRaw) then n = n~run
      when n~isA(.OcCell) then do
        if n~t == of & off = 0 then do; w = n~within; if w~isA(.OcRun) then return .OcPtr~new(w, n~nth); return .OcPtr~new(.array~of(n), 1); end
        if "{["~pos(n~t~left(1)) = 0 then return .nil; n = n~v
      end
      when n~isA(.OcStruct) then do
        r = self~layoutOf(n~name); l = self~fieldsOf(n~name); hit = .nil
        do i = 1 to l~items
          f = l[i]; if f~items > 3 then iterate; a = r[3][i][1] % 8
          z = self~evSize(f[1]); if i = l~items & f[1]~left(1) == "[" then z = max(z, self~evSize(n~cells[f[2]]~t))
          if off < a | off >= a + z then iterate
          if f[3] = 0 then do; hit = n~cells[f[2]]; off = off - a; leave; end
          x = self~cellAt(n~cells[f[2]], off - a, of); if x \== .nil then return x
        end
        if hit == .nil then return .nil; n = hit
      end
      otherwise do
        w = self~evSize(n~of); if w = 0 | off < 0 then return .nil
        if n~of == of & off // w = 0 & off % w <= n~items then return .OcPtr~new(n, off % w + 1)
        i = off % w + 1; if i > n~items then return .nil; n = n[i]; off = off // w
      end
    end
  end
::method sameBytes private unguarded                           /* the same bytes, read alike or nearly so */
  use strict arg a, b
  if a == b then return .true
  if wordpos(a, "char uchar") + wordpos(b, "char uchar") > 0 then return .true
  if self~whole(a) & self~whole(b) then return self~evSize(a) = self~evSize(b)
  return \self~number(a) & \self~number(b)
/* the pointer v, now to things of the type of */
::method retype unguarded
  expose views
  use strict arg v, of
  if of == "void" | v~isA(.OcWild) then return v
  e = self~elemOf(v); if e == of | e == "" then return v
  if self~objectType(e) & self~objectType(of) then return v
  r = self~rootOf(v); root = r[1]; off = r[2]
  if e~left(1) \== "{" | of~left(1) == "{" then do; p = self~cellAt(root, off, of); if p \== .nil then return p; end      /* a struct seen as its first field's type may go on to the next */
  if of~left(1) == "~" | of == "FILE" | of == "va" then self~refuse("TYPE", "a pointer to" self~words(e) "is used as one to" self~words(of))
  a = self~alignOf(of); if a > 1 then if off // a \= 0 then self~refuse("UB_ALIGNMENT", "a pointer to" self~words(of) "is made from byte" off "of" self~nodeName(root) || ", which is no multiple of" a)
  if \root~isA(.OcRaw) then do
    x = self~leafAt(root, off); if x \== .nil then if x[1]~isA(.OcCell) then do
      q = of; do while q~left(1) == "["; q = q~substr(q~pos("]") + 1); end; if q~left(1) == "{" then q = "char"
      if \self~sameBytes(x[1]~t, q) | (wordpos(x[1]~t, "char uchar") > 0 & a > 1) then self~note("ALIASING", x[1]~name "is" self~words(x[1]~t) "and is looked at as" self~words(of) || ": C does not promise what comes out, and compilers may leave such code out. memcpy is the way that always works")
    end
  end
  w = max(1, self~evSize(of)); lo = off // w; many = max(0, (self~nodeSize(root) - lo) % w)
  l = v~cells; first = 0; last = -1
  if l~isA(.OcViewRun) then do; first = l~first; last = l~last; end
  else if \v~isA(.OcRaw) then do; last = off + self~room(v); first = last - self~extent(v); if first = 0 & last = self~nodeSize(root) then last = -1; end
  if \views~hasIndex(root) then views[root] = .directory~new
  k = of lo first last; if \views[root]~hasIndex(k) then do
    x = .OcViewRun~make(self, root, lo, of, many, self~nameOf(v)); x~first = first; x~last = last; views[root][k] = x
  end
  return .OcPtr~new(views[root][k], (off - lo) / w + 1)
::method nameOf private unguarded
  use strict arg v
  l = v~cells; if l~items = 0 then return "nothing"; return l[min(max(1, v~at), l~items)]~name
::method extent private unguarded                          /* all bytes of the array that v points into */
  use strict arg v
  l = v~cells; if \l~isA(.OcRun) then do; c = l[1]; if c~within~isA(.OcRun) then return self~extent(.OcPtr~new(c~within, c~nth)); return self~evSize(c~t); end
  z = l~items * self~evSize(l~of)
  do forever
    o = l~owner; if \o~isA(.OcCell) then leave; w = o~within; if \w~isA(.OcRun) then leave
    z = w~items * self~evSize(w~of); l = w
  end
  return z
/* a step out of a row of an array of arrays, into the next one */
::method across unguarded
  use strict arg v, by, why
  l = v~cells; if l~isA(.OcViewRun) then self~refuse("OUT_OF_BOUNDS", why)
  if \l~isA(.OcRun) then do; c = l[1]; if \c~within~isA(.OcRun) then self~refuse("OUT_OF_BOUNDS", why); l = c~within; v = .OcPtr~new(l, c~nth + v~at - 1); end
  of = l~of; w = self~evSize(of); off = (v~at - 1 + by) * w; top = l
  do forever
    o = top~owner; if \o~isA(.OcCell) then leave; x = o~within; if \x~isA(.OcRun) then leave
    off = off + (o~nth - 1) * self~evSize(x~of); top = x
  end
  all = top~items * self~evSize(top~of)
  if (top == l & v~at + by > l~items + 1) | off < 0 | off > all then self~refuse("OUT_OF_BOUNDS", why)
  if top == l then return .OcPtr~new(l, v~at + by)
  self~note("ROW_CROSSED", l[1]~name "is left into the next row: the rows lie one behind the other and it works, though C counts each row as an array of its own")
  if off = all then do; n = top; do while n~of \== of; n = n[n~items]~v; end; return .OcPtr~new(n, n~items + 1); end
  return self~cellAt(top, off, of)

/* ---- addresses ---- */
::method baseOf private unguarded
  expose bases low high nextLow nextHigh
  use strict arg n
  if bases~hasIndex(n) then return bases[n]
  z = self~nodeSize(n); k = (z + 47) % 16 * 16
  if n~isA(.OcRaw) then do; a = nextLow; nextLow = nextLow + k; low~append(.array~of(a, z, n)); end
  else do; a = nextHigh; nextHigh = nextHigh + k; high~append(.array~of(a, z, n)); end
  bases[n] = a; return a
::method addressOf unguarded
  expose tokens byToken
  use strict arg v
  select
    when v == .nil then return 0
    when v~isA(.OcWild) then return v~address
    when v~isA(.OcPtr) then do; r = self~rootOf(v); return self~baseOf(r[1]) + r[2]; end
    when v~isA(.OcObject) then do; a = self~address(v)~substr(3)~x2d; byToken[a] = v; return a; end
    when v~isA(.string) then k = "S" || v
    when v~isA(.OcClass) then k = "C" || v~name
    when v~isA(.OcFn) then do; k = v~def; if k~isA(.OcDef) then do; k = k~name k~line; if v~cls \== .nil then k = k v~cls~name; end; else if \k~isA(.string) then k = k~identityHash; k = "F" || k; end
    otherwise self~refuse("UNSUPPORTED", "the address of this")
  end
  if \tokens~hasIndex(k) then do; a = 4294983680 + tokens~items * 64; tokens[k] = a; byToken[a] = v; end
  return tokens[k]
/* what lies at an address, for a pointer of the type t */
::method pointerAt unguarded
  expose low high byToken
  use strict arg a, t
  if a = 0 then return .nil
  if byToken~hasIndex(a) then return byToken[a]
  if t~left(1) \== "^" & t \== "cstr" then return .OcWild~new(a)
  l = low; if a >= 140732920750080 then l = high
  i = 1; j = l~items
  do while i <= j
    m = (i + j) % 2; x = l[m]
    if a < x[1] then j = m - 1
    else if a > x[1] + x[2] then i = m + 1
    else do
      of = t~substr(2); if t == "cstr" then of = "char"; off = a - x[1]
      if of == "void" | of == "char" then do; c = self~leafAt(x[3], off); if c \== .nil then if c[1]~isA(.OcCell) then if c[2] = 0 then do; of = c[1]~t; end; else of = "char"; else of = "char"; end
      p = self~cellAt(x[3], off, of); if p \== .nil then do; if t == "cstr" then return self~retype(p, "char"); return p; end
      b = x[3]; if b~isA(.OcCell) then p = .OcPtr~new(.array~of(b), 1); else if b~isA(.OcRaw) then do; if b~run == .nil then return b; p = .OcPtr~new(b~run, 1); end; else p = .OcPtr~new(b, 1)
      p = self~retype(p, "char"); return self~retype(.OcPtr~new(p~cells, off + 1), of)
    end
  end
  return .OcWild~new(a)
::method bytesOf unguarded
  use strict arg x
  if self~number(x~t) then return self~bytesOf:super(x)
  v = x~v; if v~isA(.string) & x~t == "cstr" then v = self~asPointer(v)
  return self~addressOf(v)~d2c(8)~reverse
::method ofBytes unguarded
  use strict arg s, t
  if self~number(t) then return self~ofBytes:super(s, t)
  return self~pointerAt(s~reverse~c2d, t)

/* ---- memcpy and its like: any bytes ---- */
::method memory private unguarded                          /* what a function on memory is given */
  use strict arg x, who
  v = x~v
  if v == .nil then self~refuse("NULL_POINTER", who "is given NULL")
  if v~isA(.string) & x~t == "cstr" then v = self~asPointer(v)
  if \v~isA(.OcPtr) then self~refuse("TYPE", who "is given" self~words(x~t))
  if v~isA(.OcWild) then self~refuse("BAD_POINTER", who "is given the address" self~hex(v~address) || ", where nothing is")
  if v~isA(.OcRaw) then if v~freed > 0 then self~refuse("USE_AFTER_FREE", who "is given heap" || v~number || ", which was freed on line" v~freed)
  return v
::method hex unguarded
  use strict arg a
  return "0x" || a~d2x~lower
::method fits private unguarded
  use strict arg v, n, who
  have = self~room(v); if n <= have then return
  w = max(1, self~evSize(self~elemOf(v)))
  if self~elemOf(v) == "" then self~refuse("OUT_OF_BOUNDS", who "of" n "bytes goes past the end of" self~nodeName(v) || ", which has" have)
  self~refuse("OUT_OF_BOUNDS", who "of" (n + w - 1) % w "element(s) goes past the end of" self~nameOf(v) || ", which has" have % w)
::method e_memcpy unguarded
  use strict arg a, who = "memcpy"
  n = self~convert(a[3], "ulong"); if n = 0 then return a[1]
  p = self~memory(a[1], who); q = self~memory(a[2], who)
  if q~isA(.OcRaw) then do; if q~run == .nil then do; e = "char"; if \p~isA(.OcRaw) then e = self~elemOf(p); q = self~shaped(q, "^" || e); end; else q = .OcPtr~new(q~run, 1); end
  if p~isA(.OcRaw) then do; if p~run == .nil then p = self~shaped(p, "^" || self~elemOf(q)); else p = .OcPtr~new(p~run, 1); end
  self~fits(p, n, who); self~fits(q, n, who)
  x = p~cells; y = q~cells; e = self~elemOf(p); w = self~evSize(e)
  if e == self~elemOf(q) & w > 0 then if n // w = 0 & \x~isA(.OcViewRun) & \y~isA(.OcViewRun) then do
    k = n % w; if p~at + k - 1 <= x~items & q~at + k - 1 <= y~items then do
      if x == y & abs(p~at - q~at) < k & who == "memcpy" then self~refuse("UB_OVERLAP", "memcpy between places that overlap: memmove allows it")
      back = x == y & p~at > q~at
      do i = 0 to k - 1; j = i; if back then j = k - 1 - i; self~moveCell(y[q~at + j], x[p~at + j]); end
      return a[1]
    end
  end
  r1 = self~rootOf(p); r2 = self~rootOf(q)
  if who == "memcpy" & r1[1] == r2[1] & abs(r1[2] - r2[2]) < n then self~refuse("UB_OVERLAP", "memcpy between places that overlap: memmove allows it")
  g = self~gather(r2[1], r2[2], n); self~scatter(r1[1], r1[2], g[1], g[2])
  return a[1]
::method e_memmove unguarded
  use strict arg a
  return self~e_memcpy(a, "memmove")
::method e_memcmp unguarded
  use strict arg a
  n = self~convert(a[3], "ulong"); if n = 0 then return .OcV~new("int", 0)
  l = .array~new
  do i = 1 to 2
    v = self~memory(a[i], "memcmp"); self~fits(v, n, "memcmp"); r = self~rootOf(v); g = self~gather(r[1], r[2], n)
    if g[2]~pos("0") > 0 then self~refuse("UNINITIALIZED", "byte" g[2]~pos("0") - 1 "of" self~nameOf(v) "is compared before it is given a value")
    if g[2]~pos("P") > 0 then self~note("PADDING", "memcmp also compares the bytes between the fields of a struct, which nobody has given a value: equal structs may differ there")
    l~append(g[1])
  end
  k = l[1]~compare(l[2], "00"x); if k = 0 | k > n then return .OcV~new("int", 0)
  return .OcV~new("int", l[1]~subchar(k)~c2d - l[2]~subchar(k)~c2d)
::method f_memset unguarded
  use strict arg a
  n = self~convert(a[3], "ulong"); if n = 0 then return a[1]
  v = a[1]~v; if v == .nil then self~refuse("NULL_POINTER", "memset without memory")
  p = self~memory(a[1], "memset"); x = self~wrap(self~convert(a[2], "int"), "uchar")
  if p~isA(.OcRaw) then if p~run == .nil then do; if n > p~bytes then self~refuse("OUT_OF_BOUNDS", "memset past the end of heap" || p~number); if x = 0 & n = p~bytes then do; p~zeroed = .true; return a[1]; end; p = self~shaped(p, "^char"); end
  else p = .OcPtr~new(p~run, 1)
  if n > self~room(p) then self~refuse("OUT_OF_BOUNDS", "memset past the end of" self~nameOf(p))
  r = self~rootOf(p); root = r[1]; at = r[2]; left = n; b = x~d2c(1)
  do while left > 0
    l = self~leafAt(root, at)
    if l == .nil then do; k = left; self~scatter(root, at, b~copies(k)); leave; end
    if l[1]~isA(.OcCell) then do
      c = l[1]; z = self~evSize(c~t); k = min(left, z - l[2])
      if x = 0 & k = z then do; if \c~alive then self~gone(c); if c~const then self~refuse("CONST", c~name "is const"); if self~number(c~t) then self~store(c, .OcV~new("int", 0)); else do; self~zero(c); self~touch(c, .true); end; end
      else self~scatter(root, at, b~copies(k))
    end
    else do; k = 1; if l[1] == .nil then k = min(left, l[2]); self~scatter(root, at, b~copies(k)); end
    at = at + k; left = left - k
  end
  return a[1]
::method plainRun unguarded
  use strict arg q, n
  if \q~isA(.OcPtr) then return .false
  if q~isA(.OcRaw) | q~isA(.OcWild) then return .false; if q~at > q~cells~items then return .false
  return \self~objectType(self~elemOf(q))
::method takeBytes unguarded
  use strict arg q, n
  have = self~room(q); if n > have then self~refuse("OUT_OF_BOUNDS", n "bytes from" self~nameOf(q) || ", which has" have)
  r = self~rootOf(q); g = self~gather(r[1], r[2], n); k = g[2]~pos("0")
  if k > 0 then self~refuse("UNINITIALIZED", self~nameOf(q) "is read before it is given a value")
  if g[2]~pos("P") > 0 then self~note("PADDING", "the bytes between the fields of a struct are read, and nobody has given them a value")
  return g[1]
::method putBytes unguarded
  use strict arg q, s
  have = self~room(q); if s~length > have then self~refuse("OUT_OF_BOUNDS", s~length "bytes written to" self~nameOf(q) || ", which has room for" have)
  r = self~rootOf(q); self~scatter(r[1], r[2], s)
::method anyBytes private unguarded                        /* fread, fwrite: size times count */
  use strict arg a, who
  v = self~memory(a[1], who); if v~isA(.OcRaw) then v = self~convert(a[1], "^char"); return v
::method e_fread unguarded
  use strict arg a
  w = self~convert(a[2], "ulong"); if w = 1 then return self~e_fread:super(a)
  self~fromInput(a[4], "fread"); if w = 0 then return .OcV~new("ulong", 0)
  s = self~take(self~convert(a[3], "ulong") * w); if s \== "" then self~putBytes(self~anyBytes(a, "fread"), s); return .OcV~new("ulong", s~length % w)
::method e_fwrite unguarded
  use strict arg a
  w = self~convert(a[2], "ulong"); if w = 1 then return self~e_fwrite:super(a)
  n = self~convert(a[3], "ulong"); self~toOutput(a[4], "fwrite", self~takeBytes(self~anyBytes(a, "fwrite"), n * w)); return .OcV~new("ulong", n)
::method rawOf unguarded
  use strict arg p, who
  v = p~v
  if v~isA(.OcPtr) & \v~isA(.OcRaw) & \v~isA(.OcWild) then do
    r = self~rootOf(v)
    if r[1]~isA(.OcRaw) then do; if r[2] \= 0 then self~refuse("BAD_FREE", who "is given a pointer into the middle of heap" || r[1]~number); return r[1]; end
  end
  return self~rawOf:super(p, who)

/* ---- offsetof, through arrays and bits as well ---- */
::method ev_offset unguarded
  use strict arg n
  t = self~settledType(n~a); at = 0
  do w over n~b
    if w~isA(.array) then do
      if t~left(1) \== "[" then self~refuse("TYPE", "offsetof with [ ] in" self~words(t)); t = t~substr(t~pos("]") + 1); at = at + self~eval(w[1])~v * self~evSize(t); iterate
    end
    if t~left(1) \== "{" then self~refuse("TYPE", "offsetof in" self~words(t))
    f = self~fieldPlace(t~substr(2, t~length - 2), w); if f == .nil then self~refuse("UNDECLARED", "a struct" t~substr(2, t~length - 2) "has no field" w)
    if f[3] > 0 then self~refuse("TYPE", "offsetof a bit field"); at = at + f[2] % 8; t = f[1]
  end
  return .OcV~new("ulong", at)
/* a field by its name, also one of a struct without a name: type, first bit, bits */
::method fieldPlace unguarded
  use strict arg n, w
  l = self~fieldsOf(n); r = self~layoutOf(n)[3]; i = 0
  do f over l
    i = i + 1; if f[2] == w then return .array~of(f[1], r[i][1], r[i][2])
    if f[2]~left(1) == "#" then do; x = self~fieldPlace(f[1]~substr(2, f[1]~length - 2), w); if x \== .nil then return .array~of(x[1], x[2] + r[i][1], x[3]); end
  end
  return .nil

/* ---- setjmp and longjmp: the statement setjmp stands in begins again ---- */
::method setsJump private unguarded
  expose jumping
  use strict arg a
  if a~v == .nil then self~refuse("NULL_POINTER", "setjmp with NULL"); if \a~t~endsWith("J") then self~refuse("UNSUPPORTED", "setjmp into something that is no jmp_buf")
  fr = self~frame; if jumping \== .nil then do; v = jumping; jumping = .nil; end; else v = 0
  c = a~v~cells[a~v~at]; c~v = .array~of(fr, fr~spot); c~set = .true
  return .OcV~new("int", v)
::method longJump private unguarded
  expose jumping landing
  use strict arg a, v
  if a~v == .nil then self~refuse("NULL_POINTER", "longjmp with NULL"); if \a~t~endsWith("J") then self~refuse("UNSUPPORTED", "longjmp to something that is no jmp_buf"); c = a~v~cells[a~v~at]; if \c~set | \c~v~isA(.array) then self~refuse("UNINITIALIZED", "longjmp to" c~name || ", where setjmp has never been")
  if \self~running(c~v[1]) then self~refuse("UB_LONGJMP", "longjmp back into" c~v[1]~name || ", which has returned already")
  v = self~convert(v, "int"); if v = 0 then v = 1
  landing = c~v[2]; jumping = v; raise syntax 98.900 array("OCJUMP")
::attribute landing unguarded

/* ---- functions of the compiler, atomics, and some of C that were missing ---- */
::constant langNames "memchr __va_copy alloca setjmp _setjmp sigsetjmp longjmp _longjmp siglongjmp atexit div ldiv lldiv wcslen memccpy strxfrm mbstowcs quick_exit _Exit"
::constant compilerNames "expect expect_with_probability popcount popcountl popcountll clz clzl clzll ctz ctzl ctzll ffs ffsl ffsll parity parityl parityll bswap16 bswap32 bswap64 constant_p unreachable trap assume add_overflow sub_mul mul_overflow sub_overflow sadd_overflow ssub_overflow smul_overflow uadd_overflow usub_overflow umul_overflow saddl_overflow ssubl_overflow smull_overflow uaddl_overflow usubl_overflow umull_overflow saddll_overflow ssubll_overflow smulll_overflow uaddll_overflow usubll_overflow umulll_overflow rotateleft8 rotateleft16 rotateleft32 rotateleft64 rotateright8 rotateright16 rotateright32 rotateright64 bitreverse8 bitreverse16 bitreverse32 bitreverse64 huge_val huge_valf inf inff nan nanf alloca alloca_with_align object_size prefetch LINE FUNCTION FILE"
::method cFunction unguarded
  use strict arg w
  if w~left(10) == "__builtin_" then do; x = w~substr(11); if wordpos(x, self~compilerNames) > 0 then return .true; return self~cFunction(x); end
  if wordpos(w, self~langNames) > 0 | self~atomic(w) \== "" then return .true
  return self~cFunction:super(w)
/* atomic_fetch_add, __atomic_fetch_add, __sync_fetch_and_add, OSAtomicIncrement32: what they do */
::method atomic private unguarded
  use strict arg w
  if w~left(7) == "atomic_" then do; k = w~substr(8); if k~right(9) == "_explicit" then k = k~left(k~length - 9)
    if wordpos(k, "load store exchange init fetch_add fetch_sub fetch_and fetch_or fetch_xor compare_exchange_strong compare_exchange_weak flag_test_and_set flag_clear thread_fence signal_fence is_lock_free") > 0 then return k; return ""; end
  if w~left(9) == "__atomic_" then do; k = w~substr(10); if k~right(2) == "_n" then k = k~left(k~length - 2)
    if wordpos(k, "load store exchange fetch_add fetch_sub fetch_and fetch_or fetch_xor add_fetch sub_fetch and_fetch or_fetch xor_fetch compare_exchange test_and_set clear thread_fence") > 0 then return k~changeStr("test_and_set", "flag_test_and_set")~changeStr("clear", "flag_clear"); return ""; end
  if w~left(7) == "__sync_" then do; k = w~substr(8)
    if wordpos(k, "fetch_and_add fetch_and_sub fetch_and_or fetch_and_and fetch_and_xor add_and_fetch sub_and_fetch or_and_fetch and_and_fetch xor_and_fetch bool_compare_and_swap val_compare_and_swap lock_test_and_set lock_release synchronize") > 0 then return k~changeStr("fetch_and_", "fetch_")~changeStr("_and_fetch", "_fetch"); return ""; end
  if w~left(8) == "OSAtomic" & wordpos(w, "OSAtomicIncrement32 OSAtomicDecrement32 OSAtomicIncrement64 OSAtomicDecrement64 OSAtomicIncrement32Barrier OSAtomicDecrement32Barrier OSAtomicAdd32 OSAtomicAdd64") > 0 then return "os" || w~substr(9, 3)
  return ""
::method callC unguarded
  use strict arg w, nodes
  if w~left(10) == "__builtin_" then do; x = w~substr(11); if wordpos(x, self~compilerNames) = 0 then return self~callC(x, nodes); return self~builtIn2(x, nodes); end
  k = self~atomic(w); if k \== "" then do; a = .array~new; do x over nodes; a~append(self~eval(x)); end; return self~atomicNow(k, a, w); end
  if wordpos(w, "malloc calloc realloc") > 0 then do
    v = self~callC:super(w, nodes); if v~v~isA(.OcRaw) then if nodes~lastItem~k == "bin" then v~v~plus = nodes~lastItem~a == "+"
    return v
  end
  if w == "__va_copy" then w = "va_copy"
  if wordpos(w, self~langNames) = 0 then return self~callC:super(w, nodes)
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if a~items < 1 + (wordpos(w, "longjmp _longjmp siglongjmp div ldiv lldiv") > 0) then self~refuse("ARGUMENTS", w "is given" a~items "argument(s)")
  select case w
    when "memchr" then do
      if a~items < 3 then self~refuse("ARGUMENTS", "memchr is given" a~items "argument(s)"); n = self~convert(a[3], "ulong"); if n = 0 then return .OcV~new("^void", .nil)
      v = self~memory(a[1], w); if v~isA(.OcRaw) then v = self~shaped(v, "^char"); b = self~convert(a[2], "uchar")~d2c(1); r = self~rootOf(v); have = self~room(v)
      g = self~gather(r[1], r[2], min(n, have)); k = g[1]~pos(b); m = g[2]~verify("1"); if m > 0 & (k = 0 | m < k) then self~refuse("UNINITIALIZED", "byte" m - 1 "of" self~nameOf(v) "is read before it is given a value")
      if k = 0 then do; if n > have then self~refuse("OUT_OF_BOUNDS", "memchr reads past" self~nameOf(v)); return .OcV~new("^void", .nil); end
      return .OcV~new("^void", self~shift(.OcV~new("cstr", self~convert(.OcV~new("^void", v), "cstr")), .OcV~new("long", k - 1))~v)
    end
    when "alloca" then do; v = self~grant(self~convert(a[1], "ulong"), .false, "alloca"); self~frame~borrow(v~v); return v; end
    when "setjmp", "_setjmp", "sigsetjmp" then return self~setsJump(a[1])
    when "longjmp", "_longjmp", "siglongjmp" then self~longJump(a[1], a[2])
    when "atexit" then do; self~whenDone(self~convert(a[1], "!void")); return .OcV~new("int", 0); end
    when "quick_exit", "_Exit" then do; self~forgetDone; self~exitValue = self~convert(a[1], "int"); raise syntax 98.900 array("OCEXIT"); end
    when "div", "ldiv", "lldiv" then do
      of = "long"; t = "ldiv_t"; if w == "div" then do; of = "int"; t = "div_t"; end
      x = .OcV~new(of, self~convert(a[1], of)); y = .OcV~new(of, self~convert(a[2], of)); s = self~newStruct("{" || t || "}")
      self~store(s~cells["quot"], self~arith("/", x, y)); self~store(s~cells["rem"], self~arith("%", x, y)); return .OcV~new("{" || t || "}", s)
    end
    when "wcslen" then do; v = self~memory(a[1], w); n = 0; do i = v~at; if i > v~cells~items then self~refuse("OUT_OF_BOUNDS", "a wide text without a zero at its end"); if self~load(v~cells[i])~v = 0 then leave; n = n + 1; end; return .OcV~new("ulong", n); end
    otherwise self~refuse("NOT_HERE", w)
  end
::method whenDone private unguarded
  expose atEnd
  use strict arg f
  atEnd~append(f)
::method forgetDone private unguarded
  expose atEnd
  atEnd = .array~new
/* main has returned or exit was called: atexit, the last first, then __attribute__((destructor)) */
::method programDone unguarded
  expose atEnd
  do while atEnd~items > 0; f = atEnd~lastItem; atEnd~delete(atEnd~items); self~callFn(f, .array~new); end
::method builtIn2 private unguarded
  use strict arg w, nodes
  select
    when w == "constant_p" then return .OcV~new("int", wordpos(nodes[1]~k, "num str sizeof") > 0)
    when w == "unreachable" then self~refuse("UB_UNREACHABLE", "__builtin_unreachable is reached")
    when w == "trap" then self~refuse("TRAP", "__builtin_trap: the program stops itself here")
    when wordpos(w, "prefetch assume") > 0 then return .OcV~new("void", .nil)
    when w == "LINE" then return self~constantNamed(.OcN~new("id", self~underLine, "__LINE__"))
    when w == "FUNCTION" then return self~constantNamed(.OcN~new("id", self~underLine, "__func__"))
    when w == "FILE" then return self~constantNamed(.OcN~new("id", self~underLine, "__FILE__"))
    when w~left(6) == "alloca" then do; v = self~grant(self~convert(self~eval(nodes[1]), "ulong"), .false, "alloca"); v~v~freed = -1; v~v~freed = 0; self~frame~borrow(v~v); return v; end
    when w == "object_size" then return .OcV~new("ulong", 18446744073709551615)
    when w~left(4) == "huge" | wordpos(w, "inf inff") > 0 then return .OcV~new(word("double float", 1 + (w~right(1) == "f" & w \== "inf")), "INF")
    when w~left(3) == "nan" then return .OcV~new(word("double float", 1 + (w == "nanf")), "NAN")
    otherwise nop
  end
  a = .array~new; do x over nodes; a~append(self~eval(x)); end
  if w~left(6) == "expect" then return .OcV~new("long", self~convert(a[1], "long"))
  if w~right(9) == "_overflow" then do
    t = a[3]~t~substr(2); p = a[3]
    op = word("+ - *", wordpos(self~opIn(w), "add sub mul")); x = a[1]~v; y = a[2]~v
    if w~length > 12 then do; u = w~left(w~length - 9); f = "int"; if u~right(1) == "l" then f = "long"; if u~left(1) == "u" then f = "u" || f; x = self~convert(a[1], f); y = self~convert(a[2], f); end
    select case op
      when "+" then v = x + y
      when "-" then v = x - y
      otherwise v = x * y
    end
    r = .OcInt~range(t); self~store(self~pointed(p), .OcV~new(t, self~wrap(v, t))); return .OcV~new("bool", v < r[1] | v > r[2])
  end
  if w~left(5) == "bswap" then do; n = w~substr(6); t = word("ushort uint ulong", wordpos(n, "16 32 64")); return .OcV~new(t, self~convert(a[1], t)~d2c(n / 8)~reverse~c2d); end
  if w~left(6) == "rotate" then do
    n = w~substr(w~verify("0123456789", "M")); t = word("uchar ushort uint ulong", wordpos(n, "8 16 32 64")); v = self~convert(a[1], t); k = self~convert(a[2], t) // n; if w~pos("right") > 0 then k = (n - k) // n
    return .OcV~new(t, v * 2 ** k // 2 ** n + v % 2 ** (n - k))
  end
  if w~left(10) == "bitreverse" then do; n = w~substr(11); t = word("uchar ushort uint ulong", wordpos(n, "8 16 32 64")); return .OcV~new(t, self~convert(a[1], t)~d2x(n / 4)~x2b~reverse~b2x~x2d); end
  t = "uint"; n = 32; if w~right(1) == "l" & w \== "ctzl0" then do; t = "ulong"; n = 64; end
  k = w~strip("T", "l"); b = self~convert(a[1], t)~d2x(n / 4)~x2b
  select case k
    when "popcount" then v = b~countStr("1")
    when "parity" then v = b~countStr("1") // 2
    when "ffs" then do; v = b~reverse~pos("1"); end
    when "clz" then do; v = b~pos("1") - 1; if v < 0 then self~refuse("UB_ZERO", "__builtin_" || w "of 0: C compilers do not say what that gives"); end
    otherwise do; v = b~reverse~pos("1") - 1; if v < 0 then self~refuse("UB_ZERO", "__builtin_" || w "of 0: C compilers do not say what that gives"); end
  end
  return .OcV~new("int", v)
::method moreConstant unguarded
  use strict arg w
  k = wordpos(w, "ATOMIC_FLAG_INIT memory_order_relaxed memory_order_consume memory_order_acquire memory_order_release memory_order_acq_rel memory_order_seq_cst __ATOMIC_RELAXED __ATOMIC_CONSUME __ATOMIC_ACQUIRE __ATOMIC_RELEASE __ATOMIC_ACQ_REL __ATOMIC_SEQ_CST __COUNTER__")
  if k > 0 then return .OcV~new("int", word("0 0 1 2 3 4 5 0 1 2 3 4 5 0", k))
  x = self~moreConstant:super(w); if x \== .nil then return x
  if w~left(6) == "__FLT_" | w~left(6) == "__DBL_" then return self~moreConstant(w~strip("B", "_"))
  v = .OcCondition~standing(w); if v == "" then return .nil
  t = "int"; if v > 2147483647 | v < -2147483648 | (w~pos("LONG") > 0 & w~pos("SIZEOF") = 0) then t = "long"
  if v > 9223372036854775807 | wordpos(w, "UINTMAX_MAX") > 0 then t = "ulong"; if wordpos(w, "UINT_MAX UINT32_MAX __UINT32_MAX__") > 0 then t = "uint"
  return .OcV~new(t, v)
::method opIn private unguarded
  use strict arg w
  do k over .array~of("add", "sub", "mul"); if w~pos(k) > 0 then return k; end
::method atomicNow private unguarded
  use strict arg k, a, w
  if k~right(5) == "fence" | k == "synchronize" then return .OcV~new("void", .nil)
  if k == "is_lock_free" then return .OcV~new("bool", 1)
  if k~left(2) == "os" then do
    c = self~pointed(a[a~items]); by = .OcV~new("int", 1); op = "+"; if k == "osDec" then op = "-"; if k == "osAdd" then by = a[1]
    x = self~arith(op, self~quietly(c), by); self~store(c, x); return self~quietly(c)
  end
  c = self~pointed(a[1]); self~hushed(.true)
  if wordpos(k, "store init") > 0 then do; if w~right(2) \== "_n" & w~left(9) == "__atomic_" then a[2] = self~load(self~pointed(a[2])); self~store(c, a[2]); self~hushed(.false); return .OcV~new("void", .nil); end
  if k == "flag_clear" | k == "lock_release" then do; self~store(c, .OcV~new("int", 0)); self~hushed(.false); return .OcV~new("void", .nil); end
  if k == "flag_test_and_set" then do; if \c~set then self~store(c, .OcV~new("int", 0)); old = self~load(c); self~store(c, .OcV~new("int", 1)); self~hushed(.false); return .OcV~new("bool", old~v \= 0); end
  old = self~load(c)
  select
    when k == "load" then nop
    when k == "exchange" | k == "lock_test_and_set" then self~store(c, a[2])
    when k~left(16) == "compare_exchange" then do
      e = self~pointed(a[2]); same = self~arith("==", old, self~load(e))~v; new = a[3]
      if w == "__atomic_compare_exchange" then new = self~load(self~pointed(a[3]))
      if same then self~store(c, new); else self~store(e, old); old = .OcV~new("bool", same)
    end
    when k~right(16) == "compare_and_swap" then do
      same = self~arith("==", old, .OcV~new(old~t, self~convert(a[2], old~t)))~v; if same then self~store(c, a[3]); if k~left(4) == "bool" then old = .OcV~new("bool", same)
    end
    otherwise do
      op = "+"; if k~pos("sub") > 0 then op = "-"; if k~pos("xor") > 0 then op = "^"; else if k~pos("or") > 0 then op = "|"; if k~pos("and") > 0 then op = "&"
      if self~number(old~t) then do; t = old~t; x = .OcV~new(t, self~wrap(self~arith(op, .OcV~new("int128", old~v), .OcV~new("int128", self~convert(a[2], t)))~v, t)); end      /* they wrap, and that is defined */
      else x = self~arith(op, old, a[2])
      self~store(c, x); if k~left(5) \== "fetch" then old = self~load(c)
    end
  end
  self~hushed(.false); return old
::method quietly private unguarded
  use strict arg c
  self~hushed(.true); x = self~load(c); self~hushed(.false); return x
::method hushed private unguarded                          /* atomics race with nothing */
  use strict arg b
  self~quiet(b)
