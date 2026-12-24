/* RulesCells.cls -- the allowed requests, cut into cells in which no rule can
 *  change its mind. A rule that only compares a field with limits (18, "UK", a
 *  date) says the same everywhere between two limits, so one request for each
 *  cell stands for all of them: that is a proof. Where a rule uses a field in
 *  another way the cells are only samples, and exact is .false.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesEndpoint.cls"

/* One part of one field: a value that stands for lo to hi */
::class RulesPart public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-23"
::attribute value get
::attribute lo get
::attribute hi get
::attribute loIn get
::attribute hiIn get
::method init
  expose value lo hi loIn hiIn
  use strict arg value, lo = "", hi = "", loIn = .true, hiIn = .true

::class RulesCells public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-23"
::constant asOfName "as-of date"
::attribute names get        /* fields, in order; the as-of date may be the last */
::attribute parts get        /* for each, an array of RulesPart */
::attribute exact get
::attribute why get          /* what made it not exact */
::attribute size get
::attribute types get
::attribute ties get
::attribute rough get        /* for each field: are its parts only samples? */

/* names: the fields to cut. uses: the rules whose limits count. asOf: "" or
   the first day to look at. soft: more fields to sample, because a value is
   computed from them; hard: more fields that no limit can cut exactly. */
::method init
  expose names parts exact why size types endpoint literals rough ties
  use strict arg endpoint, names, uses, asOf = "", hard = (.array~new), soft = (.array~new)
  rough = .array~new
  parts = .array~new; types = .array~new; exact = .true; why = .array~new; size = 1; literals = .array~new; names = names~copy
  do n over names
    f = endpoint~fields[n]; lim = .array~new; loose = .false
    do u over uses
      if u~limits~hasIndex(n) then self~join(lim, u~limits[n])
      if u~scope~hasIndex(n) then do; self~join(lim, u~scope[n]~literals); if u~scope[n]~others~items > 0 then loose = .true; end
      do s over u~scope; if u~scope[s]~others~hasItem(n) then loose = .true; end
      if u~loose~hasItem(n) then loose = .true
    end
    if hard~hasItem(n) then loose = .true
    a = self~cut(f, lim, loose, soft~hasItem(n))
    rough~append((loose | f~type == "RELATION") & f~all == .nil)
    parts~append(a); types~append(f~type); literals~append(lim); size = size * a~items
  end
  /* a number of items, the named items beside it, and whether any other item is allowed */
  ties = .array~new
  if endpoint~counts~items > 0 then do l over endpoint~counts~allIndexes~sort
    at = names~index(endpoint~counts[l]); if at == .nil then iterate; mine = .array~new; all_ = .true
    do p over endpoint~parts[l]; i = names~index(p[1]); if i == .nil then all_ = .false; else mine~append(i); end
    ties~append(.array~of(at, mine, all_ & endpoint~spare(l, 1)~items = 0))
  end
  if asOf \== "" then do
    lim = .array~new
    do u over uses
      if u~from \== "" then if u~from > asOf then self~join(lim, .array~of(u~from))
      if u~until \== "" then do; x = self~day(u~until, 1); if x > asOf then self~join(lim, .array~of(x)); end
    end
    if lim~items > 0 then do
      b = .array~new; b~append(asOf)
      do x over lim~sortWith(.NumericComparator~new); b~append(x); end
      a = .array~new
      do i = 1 to b~items
        last = ""; if i < b~items then last = self~day(b[i + 1], -1)
        a~append(.RulesPart~new(b[i], b[i], last))
      end
      rough~append(.false); names~append(self~asOfName); parts~append(a); types~append("DATE"); literals~append(lim); size = size * a~items
    end
  end

/* Can there be a list for these places? A list that has two named items has two at least; and
   one with items has a named one when no other is allowed. Answers .true, or for a box also what
   it takes: with one, a request in the box (name -> value) */
::method possible
  expose ties
  use strict arg places
  do t over ties
    sure = 0; may = 0; do i over t[2]; if places[i]~items = 1 then do; if self~isYes(i, places[i][1]) then do; sure = sure + 1; may = may + 1; end; end; else may = may + 1; end
    ok = .false; do k over places[t[1]]; p = self~partAt(t[1], k); if p~hi < sure then iterate; if p~hi > 0 | p~lo = 0 then if \(t[3] & may = 0 & p~lo > 0) then do; ok = .true; leave; end; end
    if \ok then return .false
  end
  return .true
::method partAt private
  expose parts
  use strict arg i, k
  return parts[i][k]
::method isYes private
  expose parts
  use strict arg i, k
  return parts[i][k]~value == "true"
/* one request in a box: values that go together. e: name -> value, changed here */
::method agree
  expose ties parts names
  use strict arg places, e
  do t over ties
    yes = 0; open = .array~new
    do i over t[2]; n = names[i]; no = .false; can = .false; do k over places[i]; if self~isYes(i, k) then can = .true; else no = .true; end; if no then do; e[n] = "false"; if can then open~append(n); end; else do; e[n] = "true"; yes = yes + 1; end; end
    v = ""; do k over places[t[1]]; p = parts[t[1]][k]; if p~hi < yes then iterate; x = max(p~lo, yes); if t[3] & yes + open~items = 0 & x > 0 then iterate; if v == "" then v = x; else v = min(v, x); end
    if v == "" then iterate; e[names[t[1]]] = v; if t[3] & yes = 0 & v > 0 then e[open[1]] = "true"
  end
::method join private
  use strict arg a, b
  do x over b; if \a~hasItem(x) then a~append(x); end

::method day private
  use strict arg d, n
  return date("S", date("B", d, "S") + n, "B")

/* a field into parts */
::method cut private
  expose exact why
  use strict arg f, lim, loose, soft
  out = .array~new; all = f~all
  if all \== .nil then do
    if f~type == "NUMBER" then all = all~sortWith(.NumericComparator~new)
    if f~type == "DATE" then all = all~sort
    do v over all; out~append(.RulesPart~new(v, v, v)); end
    return out
  end
  if f~type == "RELATION" then do; exact = .false; self~join(why, .array~of(f~name "is a RELATION")); return .array~of(.RulesPart~new(.array~new)); end
  if loose then do; exact = .false; self~join(why, .array~of(f~name "is used in a calculation or against another field")); end
  if f~type == "STRING" then do
    do v over lim~sort; out~append(.RulesPart~new(v, v, v)); end
    other = "any other text"; do while lim~hasItem(other); other = other"."; end
    out~append(.RulesPart~new(other, "", "", .false, .false))
    return out
  end
  whole = f~whole | f~type == "DATE"; dates = f~type == "DATE"
  lo = f~min; hi = f~max; at = .array~new
  do x over lim
    if lo \== "" then if x < lo then iterate
    if hi \== "" then if x > hi then iterate
    if f~whole then if \x~datatype("W") then do; at~append(x~floor); at~append(x~ceiling); iterate; end
    at~append(x)
  end
  if loose | soft then do
    if lo \== "" then at~append(lo)
    if hi \== "" then at~append(hi)
    if lo \== "" & hi \== "" & \dates then do k = 1 to 3; x = lo + (hi - lo) * k / 4; if f~whole then x = x~floor; at~append(x); end
    if hi == "" & \dates then do; b = 0; if lo \== "" then b = lo; do x over lim; if x > b then b = x; end; at~append(b + 10); at~append(b + 1000); at~append(b * 3 + 7); at~append(1000000 + b); end
  end
  if dates then do; c = .array~new; do x over at; c~append(date("B", x, "S")); end; at = c; if lo \== "" then lo = date("B", lo, "S"); if hi \== "" then hi = date("B", hi, "S"); end
  sorted = .array~new; do x over at~sortWith(.NumericComparator~new); if sorted~items = 0 then sorted~append(x); else if sorted[sorted~items] \= x then sorted~append(x); end
  prev = lo; prevIn = .true                                   /* where the next part begins */
  do x over sorted
    if whole then do
      if prev == "" then self~part(out, x - 1, "", x - 1, .true, .true, dates)
      else if prev <= x - 1 then self~part(out, x - 1, prev, x - 1, .true, .true, dates)
      self~part(out, x, x, x, .true, .true, dates); prev = x + 1
    end
    else do
      if prev == "" then self~part(out, x - 1, "", x, .false, .false, dates)
      else if prev < x then self~part(out, (prev + x) / 2, prev, x, prevIn, .false, dates)
      self~part(out, x, x, x, .true, .true, dates); prev = x; prevIn = .false
    end
  end
  if sorted~items = 0 & prev == "" then do
    v = 0; if dates then v = date("B", "20260101", "S")
    if hi \== "" then v = hi
    self~part(out, v, "", hi, .true, .true, dates); return out
  end
  if hi == "" then do; v = prev; if \whole & \prevIn then v = prev + 1; self~part(out, v, prev, "", prevIn, .false, dates); end
  else if prev < hi | (prev = hi & prevIn) then do
    if whole then self~part(out, prev, prev, hi, .true, .true, dates)
    else if prev = hi then self~part(out, hi, hi, hi, .true, .true, dates)
    else self~part(out, (prev + hi) / 2, prev, hi, prevIn, .true, dates)
  end
  return out

::method part private
  use strict arg out, v, lo, hi, loIn, hiIn, dates
  if dates then do; v = date("S", v, "B"); if lo \== "" then lo = date("S", lo, "B"); if hi \== "" then hi = date("S", hi, "B"); end
  else v = v / 1
  out~append(.RulesPart~new(v, lo, hi, loIn, hiIn))

/* the parts at these places, written as the test of a table: "" when it is
   every part of the field */
::method describe
  expose parts types literals endpoint names
  use strict arg n, places
  p = parts[n]; type = types[n]
  if places~items = p~items then return ""
  if type == "STRING" | type == "BOOLEAN" then do
    a = .array~new; other = .false
    do i over places; if p[i]~loIn then a~append(.RulesField~pretty(type, p[i]~value)); else other = .true; end
    if \other then return a~makeString("L", ", ")
    a = .array~new; do i = 1 to p~items; if \places~hasItem(i) & p[i]~loIn then a~append(.RulesField~pretty(type, p[i]~value)); end
    if a~items = 0 then return ""
    return "not(" || a~makeString("L", ", ") || ")"
  end
  runs = .array~new; from = 0; last = 0
  do i over places
    if from = 0 then do; from = i; last = i; iterate; end
    if i = last + 1 then do; last = i; iterate; end
    runs~append(self~range(p[from], p[last], type)); from = i; last = i
  end
  runs~append(self~range(p[from], p[last], type))
  return runs~makeString("L", ", ")

::method range private
  use strict arg a, b, type
  if a~lo \== "" & b~hi \== "" then do
    if a~lo = b~hi then return .RulesField~pretty(type, a~lo / 1)
    l = "["; if \a~loIn then l = "("; r = "]"; if \b~hiIn then r = ")"
    return l || .RulesField~pretty(type, a~lo) || ".." || .RulesField~pretty(type, b~hi) || r
  end
  if a~lo == "" & b~hi == "" then return "-"
  if a~lo == "" then do; if b~hiIn then return "<=" .RulesField~pretty(type, b~hi); return "<" .RulesField~pretty(type, b~hi); end
  if a~loIn then return ">=" .RulesField~pretty(type, a~lo)
  return ">" .RulesField~pretty(type, a~lo)
