/* CausalWorld.cls -- the stated quantities and the graph of one causal
 * world, and the sums that answer questions about it.
 *
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Quantities are held as P(head = 1 | assignment) under keys such as
 *  "y|x=1,z=0"; a marginal has no assignment ("x|"); a joint is held as
 *  "j:x=1,y=1". Every estimate says which formula it used, so the
 *  evidence names the identification (difference, back door, front door,
 *  instrument, mediation) and its inputs. An estimate that cannot be made
 *  from what is stated answers .nil, never a guess.
 */

::class CausalWorld public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"
::attribute reader get
::attribute table get
::attribute heads get     -- head -> array of condition-variable sets (as sorted strings)
::attribute how get       -- the formula the last estimate used

::method init
  expose reader table heads how
  use strict arg reader
  table = .directory~new
  heads = .directory~new
  how = ""
  do d over reader~statements
    select
      when d["kind"] = "marginal" then do
        h = reader~varOf(d["head"])
        if h <> "" then self~put(h, .directory~new, d["p"])
      end
      when d["kind"] = "conditional" then do
        h = reader~varOf(d["head"])
        if h = "" then iterate
        a = .directory~new
        ok = .true
        do c over d["conds"]
          v = reader~varOf(c)
          if v = "" | v = h then ok = .false
          else a[v] = reader~valueOf(c)
        end
        if ok then self~put(h, a, d["p"])
      end
      when d["kind"] = "joint" then do
        x = reader~varOf(d["a"]); y = reader~varOf(d["head"])
        if x <> "" & y <> "" then table["j:" || x || "=" || reader~valueOf(d["a"]) || "," || y || "=1"] = d["p"]
      end
      otherwise nop
    end
  end

::method key class
  use strict arg h, a
  names = a~allIndexes~sort
  k = h || "|"
  sep = ""
  do n over names
    k = k || sep || n || "=" || a[n]
    sep = ","
  end
  return k

::method put
  expose table heads
  use strict arg h, a, p
  table[.CausalWorld~key(h, a)] = p
  s = a~allIndexes~sort~makeString("L", ",")
  if \heads~hasIndex(h) then heads[h] = .array~new
  if \heads[h]~hasItem(s) then heads[h]~append(s)

/* P(h = 1 | a) or .nil */
::method p
  expose table
  use strict arg h, a = (.directory~new)
  k = .CausalWorld~key(h, a)
  if table~hasIndex(k) then return table[k]
  return .nil

/* P(h = val | a) */
::method pv
  use strict arg h, val, a = (.directory~new)
  p = self~p(h, a)
  if p == .nil then return .nil
  if val = 1 then return p
  return 1 - p

::method has
  expose heads
  use strict arg h, condNames
  if \heads~hasIndex(h) then return .false
  return heads[h]~hasItem(condNames~sort~makeString("L", ","))

::method a class
  use arg n1, v1, n2 = "", v2 = ""
  d = .directory~new
  d[n1] = v1
  if n2 <> "" then d[n2] = v2
  return d

/* ---------- graph ---------- */
::method parents
  expose reader
  use strict arg v
  out = .array~new
  do e over reader~edges
    parse var e a ">" b
    if b = v then out~append(a)
  end
  return out

::method children
  expose reader
  use strict arg v
  out = .array~new
  do e over reader~edges
    parse var e a ">" b
    if a = v then out~append(b)
  end
  return out

::method descendants
  use strict arg v
  seen = .set~new
  todo = .queue~of(v)
  do while todo~items > 0
    c = todo~pull
    do k over self~children(c)
      if \seen~hasIndex(k) then do; seen~put(k); todo~queue(k); end
    end
  end
  return seen

::method hasPath
  use strict arg x, y
  return self~descendants(x)~hasIndex(y)

/* Back-door criterion: no member of s is a descendant of x, and s blocks
   every path from x to y that starts with an arrow into x. */
::method validAdjustment
  expose reader
  use strict arg x, y, s
  desc = self~descendants(x)
  /* the question is which set is correct in principle: a set naming an
     unobserved confounder is still the right set to condition on */
  do z over s
    if desc~hasIndex(z) then return .false
  end
  do path over self~paths(x, y)
    if path~items < 2 then iterate
    /* starts with an arrow into x: the first edge is path[2] -> x */
    if \self~edge(path[2], x) then iterate
    if \self~blocked(path, s) then return .false
  end
  return .true

::method edge
  expose reader
  use strict arg a, b
  return reader~edges~hasItem(a || ">" || b)

/* all simple paths between x and y over the skeleton */
::method paths
  expose reader
  use strict arg x, y
  out = .array~new
  self~walk(.array~of(x), y, out)
  return out

::method walk
  expose reader
  use strict arg path, y, out
  last = path[path~items]
  if last = y then do; out~append(path~copy); return; end
  do v over reader~vars
    if path~hasItem(v) then iterate
    if self~edge(last, v) | self~edge(v, last) then do
      p2 = path~copy
      p2~append(v)
      self~walk(p2, y, out)
    end
  end

::method blocked
  use strict arg path, s
  do i = 2 to path~items - 1
    a = path[i - 1]; m = path[i]; b = path[i + 1]
    collider = self~edge(a, m) & self~edge(b, m)
    if collider then do
      open = s~hasItem(m)
      if \open then do d over self~descendants(m)~allIndexes
        if s~hasItem(d) then do; open = .true; leave; end
      end
      if \open then return .true
    end
    else if s~hasItem(m) then return .true
  end
  return .false

/* ---------- estimates; each sets how ---------- */

/* E[Y | do(X=1)] - E[Y | do(X=0)] */
::method ate
  expose how
  use strict arg x, y
  if self~has(y, .array~of(x)) then do
    how = "difference P(y|x=1) - P(y|x=0)"
    return self~p(y, .CausalWorld~a(x, 1)) - self~p(y, .CausalWorld~a(x, 0))
  end
  do z over self~others(y, x)
    if self~has(y, .array~of(x, z)) & self~p(z) \== .nil then do
      how = "back door over" z
      return self~adjust(x, y, z, self~margin(z))
    end
  end
  do z over self~others(y, x)
    if self~has(y, .array~of(z)) & self~has(x, .array~of(z)) then do
      dy = self~p(y, .CausalWorld~a(z, 1)) - self~p(y, .CausalWorld~a(z, 0))
      dx = self~p(x, .CausalWorld~a(z, 1)) - self~p(x, .CausalWorld~a(z, 0))
      if dx = 0 then return .nil
      how = "instrument" z "(Wald)"
      return dy / dx
    end
  end
  m = self~frontMediator(x, y)
  if m <> "" then do
    how = "front door through" m
    return self~frontDoor(x, y, m)
  end
  how = "not identified from what is stated"
  return .nil

/* variables other than the given ones, in order of mention */
::method others
  expose reader
  use strict arg a, b
  out = .array~new
  do v over reader~vars
    if v <> a & v <> b then out~append(v)
  end
  return out

/* P(z = v) as a function: weights for v = 0, 1 */
::method margin
  use strict arg z
  p = self~p(z)
  return .array~of(1 - p, p)

/* sum over z of w(z) [P(y|x=1,z) - P(y|x=0,z)] */
::method adjust
  use strict arg x, y, z, w
  t = 0
  do v = 0 to 1
    t = t + w[v + 1] * (self~p(y, .CausalWorld~a(x, 1, z, v)) - self~p(y, .CausalWorld~a(x, 0, z, v)))
  end
  return t

::method frontMediator
  use strict arg x, y
  do m over self~others(x, y)
    if self~has(m, .array~of(x)) & self~has(y, .array~of(x, m)) & self~p(x) \== .nil then return m
  end
  return ""

::method frontDoor
  use strict arg x, y, m
  px = self~p(x)
  t = 0
  do v = 0 to 1
    dm = self~pv(m, v, .CausalWorld~a(x, 1)) - self~pv(m, v, .CausalWorld~a(x, 0))
    inner = 0
    do h = 0 to 1
      w = px; if h = 0 then w = 1 - px
      inner = inner + self~p(y, .CausalWorld~a(x, h, m, v)) * w
    end
    t = t + dm * inner
  end
  return t

/* E[Y_{X=1} - Y_{X=0} | X = g] */
::method ett
  expose how
  use strict arg x, y, g
  if self~has(y, .array~of(x)) then do
    how = "difference P(y|x=1) - P(y|x=0)"
    return self~p(y, .CausalWorld~a(x, 1)) - self~p(y, .CausalWorld~a(x, 0))
  end
  do z over self~others(y, x)
    if \self~has(y, .array~of(x, z)) then iterate
    if self~has(z, .array~of(x)) then do
      if self~hasPath(x, z) then do
        how = "front door, treated group" g "through" z
        t = 0
        do v = 0 to 1
          t = t + self~p(y, .CausalWorld~a(x, g, z, v)) * (self~pv(z, v, .CausalWorld~a(x, 1)) - self~pv(z, v, .CausalWorld~a(x, 0)))
        end
        return t
      end
      how = "adjust over" z "weighted by P(z|x=" || g || ")"
      return self~adjust(x, y, z, .array~of(self~pv(z, 0, .CausalWorld~a(x, g)), self~pv(z, 1, .CausalWorld~a(x, g))))
    end
    if self~p(z) \== .nil & self~has(x, .array~of(z)) then do
      pz = self~p(z)
      w1 = self~pv(x, g, .CausalWorld~a(z, 1)) * pz
      w0 = self~pv(x, g, .CausalWorld~a(z, 0)) * (1 - pz)
      how = "adjust over" z "weighted by P(z|x=" || g || ") from Bayes"
      return self~adjust(x, y, z, .array~of(w0 / (w0 + w1), w1 / (w0 + w1)))
    end
    if self~p(z) \== .nil then do
      d0 = self~p(y, .CausalWorld~a(x, 1, z, 0)) - self~p(y, .CausalWorld~a(x, 0, z, 0))
      d1 = self~p(y, .CausalWorld~a(x, 1, z, 1)) - self~p(y, .CausalWorld~a(x, 0, z, 1))
      if sign(d0) = sign(d1) then do
        how = "sign of the effect is the same in every stratum of" z
        return (d0 + d1) / 2
      end
      how = "adjust over" z "weighted by P(z) (P(z|x) not stated)"
      return self~adjust(x, y, z, self~margin(z))
    end
  end
  how = "not identified from what is stated"
  return .nil

/* natural direct effect */
::method nde
  expose how
  use strict arg x, y, ms
  do m over ms
    if self~has(y, .array~of(x, m)) & self~has(m, .array~of(x)) then do
      how = "mediation formula, direct, through" m
      return self~adjust(x, y, m, .array~of(self~pv(m, 0, .CausalWorld~a(x, 0)), self~pv(m, 1, .CausalWorld~a(x, 0))))
    end
    do k over self~others(m, x)
      if k = y then iterate
      if self~has(y, .array~of(x, m)) & self~has(m, .array~of(x, k)) & self~p(k) \== .nil then do
        how = "mediation formula, direct, through" m "with" k
        t = 0
        do v = 0 to 1
          dy = self~p(y, .CausalWorld~a(x, 1, m, v)) - self~p(y, .CausalWorld~a(x, 0, m, v))
          do kk = 0 to 1
            t = t + dy * self~pv(m, v, .CausalWorld~a(x, 0, k, kk)) * self~pv(k, kk)
          end
        end
        return t
      end
    end
  end
  if self~has(y, .array~of(x)) then do
    how = "difference (no mediator stated)"
    return self~p(y, .CausalWorld~a(x, 1)) - self~p(y, .CausalWorld~a(x, 0))
  end
  how = "not identified from what is stated"
  return .nil

/* natural indirect effect */
::method nie
  expose how reader
  use strict arg x, y, ms
  if self~has(y, .array~of(x)) then do
    how = "difference P(y|x=1) - P(y|x=0): every path runs through the mediators"
    return self~p(y, .CausalWorld~a(x, 1)) - self~p(y, .CausalWorld~a(x, 0))
  end
  do m over ms
    if self~has(y, .array~of(x, m)) & self~has(m, .array~of(x)) then do
      if self~p(x) \== .nil & self~hiddenParent(x) then do
        how = "front door through" m
        return self~frontDoor(x, y, m)
      end
      how = "mediation formula, indirect, through" m
      t = 0
      do v = 0 to 1
        t = t + self~p(y, .CausalWorld~a(x, 0, m, v)) * (self~pv(m, v, .CausalWorld~a(x, 1)) - self~pv(m, v, .CausalWorld~a(x, 0)))
      end
      return t
    end
    do k over self~others(m, x)
      if k = y then iterate
      if self~has(y, .array~of(x, m)) & self~has(m, .array~of(x, k)) & self~p(k) \== .nil then do
        how = "mediation formula, indirect, through" m "with" k
        t = 0
        do v = 0 to 1
          do kk = 0 to 1
            t = t + self~p(y, .CausalWorld~a(x, 0, m, v)) * (self~pv(m, v, .CausalWorld~a(x, 1, k, kk)) - self~pv(m, v, .CausalWorld~a(x, 0, k, kk))) * self~pv(k, kk)
          end
        end
        return t
      end
    end
  end
  how = "not identified from what is stated"
  return .nil

::method hiddenParent
  expose reader
  use strict arg x
  do p over self~parents(x)
    if reader~hidden~hasItem(p) then return .true
  end
  return .false

/* P(y = 1) */
::method marginal
  expose how
  use strict arg y
  if self~p(y) \== .nil then do; how = "stated"; return self~p(y); end
  do x over self~others(y, "")
    if self~has(y, .array~of(x)) & self~p(x) \== .nil then do
      how = "sum over" x
      px = self~p(x)
      return px * self~p(y, .CausalWorld~a(x, 1)) + (1 - px) * self~p(y, .CausalWorld~a(x, 0))
    end
  end
  how = "not identified from what is stated"
  return .nil

/* P(y=1 | x=1) - P(y=1 | x=0), from joints and P(x), or stated */
::method association
  expose how table
  use strict arg x, y
  if self~has(y, .array~of(x)) then do
    how = "stated conditionals"
    return self~p(y, .CausalWorld~a(x, 1)) - self~p(y, .CausalWorld~a(x, 0))
  end
  k1 = "j:" || x || "=1," || y || "=1"; k0 = "j:" || x || "=0," || y || "=1"
  if table~hasIndex(k1) & table~hasIndex(k0) & self~p(x) \== .nil then do
    px = self~p(x)
    if px <= 0 | px >= 1 then do; how = "P(x) is 0 or 1: no comparison"; return .nil; end
    how = "joints over P(x)"
    return table[k1] / px - table[k0] / (1 - px)
  end
  how = "not identified from what is stated"
  return .nil
