/* RulesRows.cls -- a basket: rows with named columns. A rule asks for a number that is worked out from them:
 *  count(basket where category = "wine") or sum(basket.price * basket.quantity). RulesSum works it out;
 *  RulesRowMaker looks for rows whose numbers lie where a finding of the check needs them.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 60
::requires "RulesFields.cls"

/* one such number. spec: op (count or sum), columns, where: arrays of column, operator, values */
::class RulesSum public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-27"
::constant mostWork 20000      /* rows times numbers in one call */
::attribute problem get
::attribute op get
::attribute columns get
::attribute where get
::attribute factor get       /* a fixed number that every row is multiplied by, above 0 */
::method init
  expose problem op columns where factor
  use strict arg field, spec
  problem = ""; op = spec["op"]~string; columns = .array~new; where = .array~new; factor = 1; if spec["factor"] \== .nil then factor = self~class~plain(spec["factor"]~string)
  do c over spec["columns"]; c = c~string; f = field~cellOf(c); if f == .nil then do; problem = "there is no column" c "in" field~name || ". It has:" field~columns~makeString("L", ", "); return; end
    if f~type \== "NUMBER" then do; problem = c "is" f~type "and cannot be added up"; return; end; columns~append(c); end
  do w over spec["where"]
    c = w[1]~string; f = field~cellOf(c); if f == .nil then do; problem = "there is no column" c "in" field~name || ". It has:" field~columns~makeString("L", ", "); return; end
    o = w[2]~string; if o \== "=" & o \== "!=" & (f~type == "STRING" | f~type == "BOOLEAN") then do; problem = c "is" f~type "and cannot be compared with" o; return; end
    a = .array~new; do v over w[3]; if f~type == "STRING" then v = .JsonString~new(v~string); r = f~read(v); if r[1] \== "OK" then do; problem = c || ":" r[2]; return; end; a~append(r[2]); end
    where~append(.array~of(c, o, a))
  end
/* does a row count? */
::method takes
  expose where
  use strict arg row
  do w over where
    x = row[w[1]]; y = .false
    select
      when w[2] == "=" then do v over w[3]; if x == v then do; y = .true; leave; end; end
      when w[2] == "!=" then do; y = .true; do v over w[3]; if x == v then y = .false; end; end
      when w[2] == "<" then y = x < w[3][1]
      when w[2] == "<=" then y = x <= w[3][1]
      when w[2] == ">" then y = x > w[3][1]
      otherwise y = x >= w[3][1]
    end
    if \y then return .false
  end
  return .true
/* what one row adds */
::method adds
  expose op columns factor
  use strict arg row
  if \self~takes(row) then return 0
  if op == "count" then return 1
  p = factor; do c over columns; p = p * row[c]; end; return p
::method of
  use strict arg rows
  t = 0; do r over rows; t = t + self~adds(r); end; return self~class~plain(t)
/* exact, without zeros at the end and never with an exponent */
::method plain class
  use strict arg t
  t = t + 0; if t~pos("E") > 0 then return t / 1
  if t~pos(".") > 0 then t = t~strip("T", "0")~strip("T", "."); if t == "" | t == "-" | t == "-0" then t = 0
  return t
/* the lowest and the highest that a row can add when it counts; "" where there is no end */
::method span
  expose op columns factor
  use strict arg field
  if op == "count" then return .array~of(1, 1)
  lo = factor; hi = factor
  do c over columns; f = field~cellOf(c); a = f~min; b = f~max; if f~values \== .nil then do; a = f~values[1]; b = a; do v over f~values; a = min(a, v); b = max(b, v); end; end
    if a == "" then return .array~of("", ""); if a < 0 then return .array~of("", ""); lo = lo * a; if hi \== "" then if b == "" then hi = ""; else hi = hi * b; end
  return .array~of(lo, hi)
/* is every row that counts here also counted there? Told from the text of the conditions only */
::method inside
  expose where
  use strict arg other
  do w over other~where; k = .RulesSum~key(w); found = .false; do x over where; if .RulesSum~key(x) == k then found = .true; end; if \found then return .false; end
  return .true
::method key class
  use strict arg w
  return w[1] || "00"x || w[2] || "00"x || w[3]~makeString("L", "00"x)

/* Looks for rows. goals: name of the number -> array of ranges (lo, hi, lo allowed, hi allowed).
   Finding none is no proof that there are none. */
::class RulesRowMaker public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-27"
::constant mostRows 100
::attribute last get        /* the nearest that was built, also when it does not fit */
::attribute left            /* work that is left for all calls together: how often a row is counted for a number */
::method init
  expose field sums pool seed left memo last
  use strict arg field, sums, left = 20000
  seed = 20261227; memo = .directory~new; last = .array~new; pool = .directory~new
  do c over field~columns
    f = field~cellOf(c); a = .array~new; all = f~all
    if all \== .nil then a = all
    else do
      if f~type == "STRING" then try = .array~of("other"); else if f~type == "DATE" then try = .array~of("20260203"); else try = .array~of(0, 1)
      if f~min \== "" then try~append(f~min); if f~max \== "" then try~append(f~max)
      do s over sums; do w over s[2]~where; if w[1] \== c then iterate; do v over w[3]
        try~append(v); if f~type == "NUMBER" then do; d = 0.01; if f~whole then d = 1; try~append(v - d); try~append(v + d); end
        if f~type == "DATE" then do; b = date("B", v, "S"); try~append(date("S", b - 1, "B")); try~append(date("S", b + 1, "B")); end
        if f~type == "STRING" then if try[1] == v then try[1] = v"."
      end; end; end
      do v over try; if f~min \== "" then if v < f~min then iterate; if f~max \== "" then if v > f~max then iterate; if f~whole then if \v~datatype("W") then iterate; if f~type == "NUMBER" then v = .RulesSum~plain(v); if \a~hasItem(v) then a~append(v); end
    end
    pool[c] = a
  end
::method next private
  expose seed
  use strict arg n
  seed = (seed * 48271) // 2147483647; return seed // n + 1
/* rows, or .nil */
::method make
  expose sums left memo last seed act
  use strict arg goals
  key = ""; do s over sums; key = key || "|"; if goals~hasIndex(s[1]) then do r over goals[s[1]]; key = key || r~makeString("L", ",") || ";"; end; end
  if memo~hasIndex(key) then do; last = memo[key][2]; return memo[key][1]; end
  act = .array~new; do s over sums; if goals~hasIndex(s[1]) then act~append(s); end      /* the others can be anything */
  best = .array~new; bestOff = ""; got = .nil; seed = 20261227; last = best
  floor_ = left - left % 5      /* one that cannot be must not use up the work for those after it */
  do try = 1 to 60 while left > floor_ & got == .nil
    aim = .array~new
    left = left - act~items; do s over act
      g = goals[s[1]]; g = g[self~next(g~items)]; a = g[1]; b = g[2]; d = 0.01; if a \== "" & b \== "" then if b > a then d = min(d, (b - a) / 4)
      if a \== "" & \g[3] then a = a + d; if b \== "" & \g[4] then b = b - d; aim~append(.array~of(a, b))
    end
    got = self~build(aim); if got == .nil then do; off = self~off(last, aim); if bestOff == "" then do; bestOff = off; best = last; end; else if off < bestOff then do; bestOff = off; best = last; end; end
  end
  if got \== .nil then last = got; else last = best
  memo[key] = .array~of(got, last); return got
/* how many of the numbers are not where they should be */
::method off private
  expose act left
  use strict arg rows, aim
  left = left - act~items * rows~items; n = 0; do i = 1 to act~items; t = act[i][2]~of(rows); if \self~within(t, aim[i]) then n = n + 1; end; return n
::method within private
  use strict arg t, a
  if a[1] \== "" then if t < a[1] then return .false; if a[2] \== "" then if t > a[2] then return .false; return .true
::method build private
  expose act left last
  use strict arg aim
  rows = .array~new; tot = .array~new; do i = 1 to act~items; tot[i] = 0; end
  do 40 while left > 0
    short = .array~new; do i = 1 to act~items; if \self~within(tot[i], aim[i]) then short~append(i); end
    if short~items = 0 then do; last = rows; return rows; end
    i = short[self~next(short~items)]; done = .false; s = act[i][2]
    do 14 until done | left <= 0
      left = left - 4
      if s~op == "sum" & rows~items > 0 & self~next(3) < 3 then do                  /* change a row that is there */
        k = self~next(rows~items); old = rows[k]; if \s~takes(old) then iterate; row = old~copy; many = 1; base = tot[i] - s~adds(old)
      end
      else do; k = 0; old = .nil; row = self~fresh(s); if row == .nil then iterate; many = 1; base = tot[i]; if s~op == "count" & aim[i][1] \== "" then do; many = max(1, aim[i][1] - tot[i]); if self~next(4) = 1 then many = 1; end; end
      if s~op == "sum" then if \self~set(row, s, base, aim[i]) then iterate
      if rows~items + many > self~mostRows then iterate
      new = .array~new; good = .true
      do j = 1 to act~items; left = left - 1; x = act[j][2]~adds(row) * many; if old \== .nil then x = x - act[j][2]~adds(old); new[j] = tot[j] + x
        if aim[j][2] \== "" then if new[j] > aim[j][2] & new[j] > tot[j] then do; good = .false; leave; end
        if aim[j][1] \== "" then if new[j] < aim[j][1] & new[j] < tot[j] then do; good = .false; leave; end
      end
      if \good then iterate
      tot = new; if old \== .nil then rows[k] = row; else do many; rows~append(row~copy); end; done = .true
    end
    if \done then leave
  end
  last = rows; return .nil
/* a row that this number counts, the rest by chance */
::method fresh private
  expose field pool
  use strict arg s
  row = .directory~new; do c over field~columns; a = pool[c]; if a~items = 0 then return .nil; row[c] = a[self~next(a~items)]; end
  do 12 until s~takes(row); do w over s~where; a = pool[w[1]]; row[w[1]] = a[self~next(a~items)]; end; end
  if s~takes(row) then return row; return .nil
/* one of the factors so that the sum comes where it should */
::method set private
  expose field
  use strict arg row, s, base, aim
  lo = aim[1]; hi = aim[2]; if lo == "" then lo = hi; if hi == "" then hi = lo; want = word(lo (lo + hi) / 2 hi, self~next(3)) - base
  c = s~columns[self~next(s~columns~items)]; f = field~cellOf(c); if f~values \== .nil then return .true; q = 1; same = 0
  do x over s~columns; if x == c then do; same = same + 1; iterate; end; q = q * row[x]; end
  if same > 1 then return .true
  if q = 0 then do x over s~columns; if x == c then iterate; if row[x] = 0 then do; g = field~cellOf(x); if g~values \== .nil then return .true; if g~max \== "" then if g~max < 1 then return .true; row[x] = max(1, word(g~min 1, 1)); if g~whole then row[x] = row[x]~ceiling; end; end
  q = s~factor; do x over s~columns; if x \== c then q = q * row[x]; end; if q = 0 then return .true
  v = want / q; if f~whole then v = v~ceiling; else if v \= trunc(v, 6) then v = trunc(v, 6)
  if f~min \== "" then v = max(v, f~min); if f~max \== "" then v = min(v, f~max); v = .RulesSum~plain(v); was = row[c]; row[c] = v; if \s~takes(row) then do; row[c] = was; return .true; end
  return .true
