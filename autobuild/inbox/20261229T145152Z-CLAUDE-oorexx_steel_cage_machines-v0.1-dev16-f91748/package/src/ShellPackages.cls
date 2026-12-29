/* ShellPackages.cls -- the virtual package database behind SLAM's virtual package managers.
 * Architecture: Tom Dyer (feed the virtual package managers the actual
 *   package names and dependency lists, so they can check them).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * A catalogue (bin/pkg_import.rex turns a real Packages file, RPM
 * primary.xml or pacman db into one) gives every package its version,
 * dependencies, provides, summary and listed files. A VirtualPackageDb
 * holds one catalogue plus the set installed on a virtual computer, and
 * answers what a package manager needs: is it known, what would installing
 * it pull in (the real dependency tree, through alternatives, provides and
 * file paths), what depends on it, what does it own.
 * Catalogues are loaded once per process and shared; the installed set
 * belongs to each world.
 */

::class VirtualPackageCatalogue public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-21"
::attribute name get
::attribute pkgs get        /* name -> Array: version depends provides summary files */
::attribute provides get    /* capability or file -> Array of package names */

/* the catalogue for a file, loaded once */
::method load class
  expose cache
  use strict arg file
  if \var("cache") then cache = .directory~new
  if cache~hasIndex(file) then return cache[file]
  c = self~new(file)
  cache[file] = c
  return c

::method init
  expose name pkgs provides
  use strict arg file
  pkgs = .directory~new; provides = .directory~new
  s = .stream~new(file)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read package catalogue" file)
  name = ""
  tab = "09"x
  do while s~lines > 0
    line = s~linein
    if line~left(6) == "#pkgdb" then do; name = line~word(3); iterate; end
    if line == "" | line~left(1) == "#" then iterate
    parse var line nm (tab) ver (tab) deps (tab) prov (tab) summ (tab) files
    if pkgs~hasIndex(nm) then iterate      /* first entry wins */
    pkgs[nm] = .array~of(ver, deps, prov, summ, files)
    self~addProvider(nm, nm)
    if prov \== "" then do p over prov~makeArray(","); self~addProvider(p, nm); end
    if files \== "" then do f over files~makeArray(","); self~addProvider(f, nm); end
  end
  s~close

::method addProvider private
  expose provides
  use strict arg cap, pkg
  a = provides~at(cap)
  if a == .nil then do; provides[cap] = .array~of(pkg); return; end
  if a~items < 8 then a~append(pkg)

::method has
  expose pkgs
  use strict arg n
  return pkgs~hasIndex(n)

::method version
  expose pkgs
  use strict arg n
  return pkgs[n][1]

::method summary
  expose pkgs
  use strict arg n
  return pkgs[n][4]

::method depends
  expose pkgs
  use strict arg n
  d = pkgs[n][2]
  if d == "" then return .array~new
  return d~makeArray(",")

::method files
  expose pkgs
  use strict arg n
  f = pkgs[n][5]
  if f == "" then return .array~new
  return f~makeArray(",")

/* the packages that satisfy a dependency token (a, a|b, a capability or a file) */
::method providers
  expose pkgs provides
  use strict arg token
  out = .array~new
  /* RPM rich dependency: (a or b), (a and b), (a if b), (a with b) */
  if token~left(1) == "(" then do
    t = token~strip("B", "(")~strip("B", ")")~space(1)
    if t~pos(" if ") > 0 | t~pos(" unless ") > 0 then return .array~of("*")
    t = t~changestr(" or ", "|")~changestr(" and ", "|")~changestr(" with ", "|")~changestr(" without ", "|")
    alts = ""
    do a over t~makeArray("|")
      a = a~strip~strip("B", "(")~strip("B", ")")~word(1)
      if a == "" then iterate
      if alts \== "" then alts = alts || "|"
      alts = alts || a
    end
    token = alts
  end
  do alt over token~makeArray("|")
    if pkgs~hasIndex(alt) then do; out~append(alt); iterate; end
    p = provides~at(alt)
    if p \== .nil then do x over p; out~append(x); end
  end
  return out

/* which of several providers to take: one already installed; else the
   package with the token's own name; else, dropping providers whose own
   dependencies nothing provides (such as Tumbleweed's build-environment-only
   packages), the first in the index's order, moved to a newer version of
   the same family (python311 -> python313) */
::method best
  use strict arg token, prov, installed = .nil
  if prov~items = 1 then return prov[1]
  if installed \== .nil then do p over prov
    if installed~hasIndex(p) then return p
  end
  do alt over token~makeArray("|")
    do p over prov
      if p == alt then return p
    end
  end
  /* the rest does not depend on what is installed: worked out once a token */
  key = token "|" prov~makeString("L", ",")
  memo = self~bestMemo
  if memo~hasIndex(key) then return memo[key]
  ok = .array~new
  do p over prov
    if p == "*" then return p
    if self~installable(p) then ok~append(p)
  end
  if ok~items = 0 then ok = prov
  /* the first in the index's order; a newer version only within the same
     family (python311 -> python313), since versions of different packages
     do not compare */
  pick = ok[1]
  stem = .VirtualPackageCatalogue~stem(pick)
  do p over ok
    if .VirtualPackageCatalogue~stem(p) \== stem then iterate
    if .VirtualPackageCatalogue~vercmp(self~version(p), self~version(pick)) > 0 then pick = p
  end
  memo[key] = pick
  return pick

/* a package's family: its name without trailing digits and dots */
::method stem class
  use strict arg n
  k = n~length
  do while k > 0 & pos(n~substr(k, 1), "0123456789.") > 0
    k = k - 1
  end
  return n~left(k)

/* every direct dependency has some provider (remembered per package) */
::method installable
  use strict arg p
  memo = self~goodMemo
  if memo~hasIndex(p) then return memo[p]
  good = .true
  do d over self~depends(p)
    if self~providers(d)~items = 0 then do
      good = .false
      leave
    end
  end
  memo[p] = good
  return good

::method bestMemo
  expose bestMemo
  if \var("bestMemo") then bestMemo = .directory~new
  return bestMemo

::method goodMemo
  expose goodMemo
  if \var("goodMemo") then goodMemo = .directory~new
  return goodMemo

/* rpm-style version order: digit runs by number, letter runs by text */
::method vercmp class
  use strict arg a, b
  sa = self~segments(a); sb = self~segments(b)
  do i = 1 to max(sa~items, sb~items)
    x = sa[i]; y = sb[i]
    if x == .nil then return -1
    if y == .nil then return 1
    if datatype(x, "W") & datatype(y, "W") then do
      if x + 0 > y + 0 then return 1
      if x + 0 < y + 0 then return -1
    end
    else do
      if datatype(x, "W") then return 1
      if datatype(y, "W") then return -1
      if x >> y then return 1
      if x << y then return -1
    end
  end
  return 0

::method segments class
  use strict arg v
  out = .array~new
  cur = ""; kind = ""
  do i = 1 to v~length
    c = v~substr(i, 1)
    k = ""
    if datatype(c, "W") then k = "d"
    else if datatype(c, "M") then k = "a"
    if k \== kind & cur \== "" then do
      out~append(cur)
      cur = ""
    end
    if k \== "" then cur = cur || c
    kind = k
  end
  if cur \== "" then out~append(cur)
  return out

::method search
  expose pkgs
  use strict arg text
  out = .array~new
  t = text~lower
  do n over pkgs~allIndexes
    if n~lower~pos(t) > 0 | pkgs[n][4]~lower~pos(t) > 0 then out~append(n)
    if out~items >= 200 then leave
  end
  return out

/* ------------------------------------------------------------------ per world */
::class VirtualPackageDb public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-21"
::attribute catalogue get
::attribute installed      /* name -> version */

::method init
  expose catalogue installed
  use strict arg catalogue, base = (.array~new)
  installed = .directory~new
  if catalogue == .nil then return
  /* the base system, with what it needs */
  do n over base
    if \catalogue~has(n) then iterate
    plan = self~installPlan(n)
    if plan~isA(.Array) then do p over plan; installed[p] = catalogue~version(p); end
  end

::method copy
  expose catalogue installed
  c = self~class~new(.nil)
  c~setTo(catalogue, installed~copy)
  return c

::method setTo
  expose catalogue installed
  use strict arg catalogue, installed

::method isInstalled
  expose installed
  use strict arg n
  return installed~hasIndex(n)

/* is a dependency token already met by what is installed? */
::method met
  expose catalogue installed
  use strict arg token
  do p over catalogue~providers(token)
    if p == "*" | installed~hasIndex(p) then return .true
  end
  return .false

/* what installing n pulls in: Array of package names (not yet installed),
   or a String: the first unmet dependency */
::method installPlan
  expose catalogue installed
  use strict arg n
  if \catalogue~has(n) then do
    p = catalogue~providers(n)
    if p~items = 0 then return "unknown package" n
    n = catalogue~best(n, p, installed)
  end
  plan = .array~new; seen = .set~new
  queue = .array~of(n)
  do while queue~items > 0
    x = queue[1]; queue~delete(1)
    if seen~hasIndex(x) then iterate
    seen~put(x)
    if installed~hasIndex(x) then iterate
    plan~append(x)
    do dep over catalogue~depends(x)
      if self~met(dep) then iterate
      prov = catalogue~providers(dep)
      if prov~items = 0 then return x "depends on" dep "but it is not installable"
      ok = .false
      do pp over prov
        if seen~hasIndex(pp) then do; ok = .true; leave; end
      end
      if \ok then queue~append(catalogue~best(dep, prov, installed))
    end
    if plan~items > 5000 then return "dependency tree too large"
  end
  return plan

/* installed packages that need n (directly) */
::method dependents
  expose catalogue installed
  use strict arg n
  out = .array~new
  offered = .set~new
  offered~put(n)
  do x over catalogue~pkgs[n][3]~makeArray(",")
    if x \== "" then offered~put(x)
  end
  do f over catalogue~files(n); offered~put(f); end
  do p over installed~allIndexes
    if p == n then iterate
    do dep over catalogue~depends(p)
      hit = .false
      do alt over dep~makeArray("|")
        if offered~hasIndex(alt) then do; hit = .true; leave; end
      end
      if \hit then iterate
      /* still met by another installed provider? */
      other = .false
      do q over catalogue~providers(dep)
        if q \== n, installed~hasIndex(q) then do; other = .true; leave; end
      end
      if \other then do; out~append(p); leave; end
    end
  end
  return out

::method snapshot
  expose installed
  s = ""
  do n over installed~allIndexes~sortWith(.CaselessComparator~new)
    s = s n || "=" || installed[n]
  end
  return s~strip
