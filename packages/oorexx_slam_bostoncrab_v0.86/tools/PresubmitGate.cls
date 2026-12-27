/* PresubmitGate.cls - Boston Crab's pre-submit gate (v0.49).               */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/*                                                                          */
/* Tom Dyer's rule (9 Dec 2026): ask the estate before writing code, and    */
/* name what a change could break before it is submitted. A rule that has   */
/* to be remembered is weaker than a check that runs, so this gate runs it: */
/*                                                                          */
/* check  (before alchemy_submit, on the machine that builds the package):  */
/*   1. the classes whose module_version changed against the newest         */
/*      published Boston Crab below this one (or that are new);             */
/*   2. Body Slam's blast radius for each, from an estate database no       */
/*      older than maxAgeHours (Body Slam makes it again when it is);       */
/*   3. no routine or method hand-rolls a primitive the estate's crypto     */
/*      provides: a name that contains a public class of the newest         */
/*      oorexx_crypto (SHA256, MD5, ChaCha20, ...) and whose body never      */
/*      sends to that class;                                                */
/*   4. writes PRESUBMIT_GATE.json (objects, as Tom's rule on SLAM output   */
/*      asks) and a README section between presubmit-gate markers.          */
/*   5. (v0.50) fails any class whose source changed against the previous   */
/*      package while its module_version did not, and records a SHA-256 of  */
/*      the whole package (all files but README.md, MANIFEST.sha256 and     */
/*      PRESUBMIT_GATE.json, which come after) so that verify sees any edit. */
/*   6. (v0.52) fails when the package holds a build product, a file that  */
/*      compile.rex makes (BUILD_PRODUCTS) and the tests copy into story    */
/*      folders: v0.51 shipped 66 such copies. verify reads the same from   */
/*      MANIFEST.sha256, as Autobuild's earlier tests make them again.      */
/* verify (an Autobuild test, no Body Slam needed): PRESUBMIT_GATE.json is  */
/*   for this version; every changed class, found again from the repo, has  */
/*   a blast and the SHA-256 of its file as it is now; no hand-rolled       */
/*   primitive.                                                             */
/* Progress goes through oorexx_logging (GateConsoleTarget prints it).      */

::class PresubmitGate public
::method module_version class
  return "0.52"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.52"
::method module_lastChanged
  return "2026-12-10"
::constant SCHEMA "alchemy.bostoncrab.presubmit/1"
::constant FAMILY "oorexx_slam_bostoncrab"
::constant BUILD_PRODUCTS "concepts.words lexicon.words rules.words"
::attribute pkg get
::attribute repo get
::attribute version get
::attribute previous get
::attribute log get
::attribute failures get

/* .PresubmitGate~new(packageDir, repoRoot) */
::method init
  expose pkg repo version previous log failures service
  use strict arg pkg, repo
  failures = .Array~new
  service = .LogService~new('bostoncrab-presubmit')
  service~addTarget(.GateConsoleTarget~new('console'))
  do m over .array~of('CHECK', 'VERIFY')
    service~addRule(.LogRule~new('gate-'m~lower, self~FAMILY, 'PresubmitGate', m, .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of('console')))
  end
  version = self~packageVersion(pkg)
  previous = self~previousPackage(version)

/* the version this package publishes, from integration.json */
::method packageVersion private
  use arg dir
  j = .json~fromJson(self~readAll(dir'/integration.json'))
  return j['package']['version']

/* the newest published Boston Crab in the repo below this version */
::method previousPackage private
  expose repo
  use arg v
  best = ''
  bestN = -1
  call SysFileTree repo'/packages/'self~FAMILY'_v*', 'd.', 'DO'
  parse var v maj '.' mnr
  mine = maj * 1000 + mnr
  do i = 1 to d.0
    nm = filespec('name', d.i)
    parse var nm (self~FAMILY) '_v' a '.' b
    if \datatype(a, 'W') | \datatype(b, 'W') then iterate
    n = a * 1000 + b
    if n < mine & n > bestN then do
      bestN = n
      best = d.i
    end
  end
  return best

/* ---------- check ---------- */

/* check(bodySlamDb, maxAgeHours): returns .true when the gate passes */
::method check
  expose pkg repo version previous failures
  use strict arg db, maxAge = 12
  log = self~logFor('CHECK')
  log~log(.Log~INFO, 'gate for' self~FAMILY 'v'version', against' filespec('name', previous))
  changed = self~changedClasses
  log~log(.Log~INFO, changed~items 'class(es) changed or new')
  self~ensureEstate(db, maxAge, log)
  /* Body Slam is loaded here, not by ::requires, so that verify runs where
     Body Slam and Rexx/SQL are not installed (Autobuild) */
  r = .context~package~loadPackage('BodySlamReport.cls')~findClass('BodySlamReport')~new(db)
  do c over changed
    log~log(.Log~INFO, 'blast' c['class'] '('c['file']', 'c['from'] '->' c['to']')')
    c['blast'] = self~blastOf(r, c['class'])
    c['sha256'] = self~fileSha(pkg'/'c['file'])
  end
  r~close
  rolled = self~handRolled(log)
  do f over self~buildProducts(.false)
    failures~append('build product' f 'is in the package: remove it before the manifest is made')
  end
  do u over self~unbumped
    failures~append('class' u['class'] 'in' u['file'] 'changed without a module_version bump (still' u['version']')')
  end
  tree = .Directory~new
  tree['packageSha256'] = self~treeSha
  tree['schema'] = self~SCHEMA
  tree['package'] = self~FAMILY
  tree['version'] = version
  tree['previous'] = filespec('name', previous)
  tree['ranAt'] = date('S')'T'time('N')
  bs = .Directory~new
  bs['tool'] = 'oorexx_slam_v0.1 Body Slam (BodySlamReport~blast)'
  bs['database'] = db
  bs['databaseMade'] = self~fileTime(db)
  tree['bodySlam'] = bs
  tree['changed'] = changed
  tree['handRolled'] = rolled
  tree['crypto'] = bostonCryptoProvider()
  if rolled~items > 0 then do r1 over rolled
    failures~append('hand-rolled' r1['primitive'] 'in' r1['file'] r1['name'] '(use .'r1['primitive']' from' r1['provider']')')
  end
  if failures~items = 0 then tree['verdict'] = 'PASS'
  else tree['verdict'] = 'FAIL'
  tree['failures'] = failures
  self~writeAll(pkg'/PRESUBMIT_GATE.json', .json~toJson(tree, .true))
  self~writeReadme(changed, rolled)
  do f over failures
    log~log(.Log~ERROR, 'FAIL' f)
  end
  log~log(.Log~INFO, 'verdict' tree['verdict']'; wrote PRESUBMIT_GATE.json and the README section')
  return failures~items = 0

/* Body Slam's database, made again when it is missing or too old */
::method ensureEstate private
  expose repo
  use arg db, maxAge, log
  age = self~ageHours(db)
  if age >= 0 & age <= maxAge then do
    log~log(.Log~INFO, 'estate database' db 'is' format(age, , 1) 'h old (limit' maxAge 'h)')
    return
  end
  log~log(.Log~INFO, 'estate database missing or older than' maxAge 'h: Body Slam ingests' repo'/packages (several minutes)')
  b = .context~package~loadPackage('BodySlam.cls')~findClass('BodySlam')~new(repo'/packages')
  counts = b~ingest(db)
  b~session~close
  log~log(.Log~INFO, 'ingested' counts['FILES'] 'files,' counts['USES'] 'uses')

/* the blast as objects: DEFINITE and POSSIBLE, each with files, projects
   and the projects themselves; and the projects outside Boston Crab */
::method blastOf private
  use arg r, cls
  lines = r~blast(cls, 1000)
  d = .Directory~new
  d['lines'] = lines
  outside = .Array~new
  cur = .nil
  do ln over lines
    if ln~word(1)~right(1) == ':' & wordpos(ln~word(1), 'DEFINITE: POSSIBLE:') > 0 then do
      cur = .Directory~new
      cur['files'] = ln~word(2)
      cur['projects'] = .Array~new
      d[ln~word(1)~strip('T', ':')~lower] = cur
      iterate
    end
    if cur == .nil then iterate
    if ln~left(2) \== '  ' then iterate
    p = .Directory~new
    p['project'] = ln~word(1)
    p['files'] = ln~word(2)
    cur['projects']~append(p)
    if ln~word(1)~pos(self~FAMILY) \= 1 then if \self~has(outside, ln~word(1)) then outside~append(ln~word(1))
  end
  d['outside'] = outside
  return d

::method has private
  use arg a, x
  do y over a
    if y == x then return .true
  end
  return .false

/* ---------- verify ---------- */

::method verify
  expose pkg version failures
  log = self~logFor('VERIFY')
  text = self~readAll(pkg'/PRESUBMIT_GATE.json')
  if text == '' then do
    failures~append('no PRESUBMIT_GATE.json: run tools/presubmit_gate.rex check before submitting')
    return self~report(log)
  end
  g = .json~fromJson(text)
  if g['version'] \== version then failures~append('PRESUBMIT_GATE.json is for v'g['version']', not v'version)
  if g['verdict'] \== 'PASS' then failures~append('the gate recorded' g['verdict'])
  done = .Directory~new
  do c over g['changed']
    done[c['file']'|'c['class']] = c
  end
  do c over self~changedClasses
    k = c['file']'|'c['class']
    if \done~hasIndex(k) then do
      failures~append('no blast recorded for' c['class'] 'in' c['file'])
      iterate
    end
    rec = done[k]
    if \rec~hasIndex('blast') then failures~append('no blast recorded for' c['class'])
    if rec['sha256'] \== self~fileSha(pkg'/'c['file']) then failures~append(c['file'] 'changed after the gate ran')
  end
  do r1 over self~handRolled(log)
    failures~append('hand-rolled' r1['primitive'] 'in' r1['file'] r1['name'])
  end
  do u over self~unbumped
    failures~append('class' u['class'] 'in' u['file'] 'changed without a module_version bump (still' u['version']')')
  end
  do f over self~buildProducts(.true)
    failures~append('build product' f 'is in MANIFEST.sha256')
  end
  if \g~hasIndex('packageSha256') then failures~append('the gate record has no package SHA-256: run the check again')
  else if g['packageSha256'] \== self~treeSha(.true) then failures~append('the package changed after the gate ran: run tools/presubmit_gate.rex check again')
  log~log(.Log~INFO, g['changed']~items 'blast(s) recorded, by Body Slam, database made' g['bodySlam']['databaseMade'])
  return self~report(log)

::method report private
  expose failures
  use arg log
  do f over failures
    log~log(.Log~ERROR, 'FAIL' f)
  end
  if failures~items = 0 then log~log(.Log~INFO, 'PASS presubmit gate')
  return failures~items = 0

/* ---------- what changed ---------- */

/* each class in a .cls or .rex of this package whose module_version is
   new or differs from the previous package's (same file first, then any) */
::method changedClasses
  expose pkg previous
  mine = self~classVersions(pkg)
  prev = self~classVersions(previous)
  out = .Array~new
  do k over mine~allIndexes~sort
    parse var k file '|' cls
    v = mine[k]
    if prev~hasIndex(k) then pv = prev[k]
    else do
      pv = ''
      do pk over prev~allIndexes
        if pk~substr(pk~pos('|') + 1) == cls then pv = prev[pk]
      end
    end
    if pv == v then iterate
    c = .Directory~new
    c['class'] = cls
    c['file'] = file
    c['from'] = pv
    if pv == '' then c['from'] = 'new'
    c['to'] = v
    out~append(c)
  end
  return out

/* "file|Class" -> module_version, for every class in dir */
::method classVersions private
  use arg dir
  t = .Directory~new
  if dir == '' then return t
  call SysFileTree dir'/*', 'f.', 'FSO'
  do i = 1 to f.0
    ext = f.i~substr(f.i~lastPos('.') + 1)~lower
    if wordpos(ext, 'cls rex') = 0 then iterate
    rel = f.i~substr(dir~length + 2)
    lines = self~readAll(f.i)~makeArray
    cls = ''
    want = .false
    do ln over lines
      w1 = ln~word(1)~lower
      if w1 == '::class' then do
        cls = ln~word(2)~strip('B', '"')~strip('B', "'")
        want = .false
        iterate
      end
      if cls == '' then iterate
      if w1 == '::method' & ln~word(2)~lower == 'module_version' & ln~word(3)~lower == 'class' then do
        want = .true
        iterate
      end
      if want & ln~word(1)~lower == 'return' then do
        t[rel'|'cls] = ln~word(2)~strip('B', '"')~strip('B', "'")
        want = .false
      end
    end
  end
  return t

/* classes whose source text differs from the previous package's while
   their module_version is the same (v0.50) */
::method unbumped
  expose pkg previous
  out = .Array~new
  if previous == '' then return out
  mineV = self~classVersions(pkg)
  prevV = self~classVersions(previous)
  mineB = self~classBodies(pkg)
  prevB = self~classBodies(previous)
  do k over mineB~allIndexes~sort
    if \prevB~hasIndex(k) then iterate
    if mineB[k] == prevB[k] then iterate
    if \mineV~hasIndex(k) | \prevV~hasIndex(k) then iterate
    if mineV[k] \== prevV[k] then iterate
    parse var k file '|' cls
    u = .Directory~new
    u['class'] = cls
    u['file'] = file
    u['version'] = mineV[k]
    out~append(u)
  end
  return out

/* "file|Class" -> the class's source, from its ::class line to the next
   ::class, ::routine, ::requires, ::options or ::resource, or the end of
   the file; trailing blanks ignored */
::method classBodies private
  use arg dir
  t = .Directory~new
  if dir == '' then return t
  call SysFileTree dir'/*', 'f.', 'FSO'
  do i = 1 to f.0
    ext = f.i~substr(f.i~lastPos('.') + 1)~lower
    if wordpos(ext, 'cls rex') = 0 then iterate
    rel = f.i~substr(dir~length + 2)
    cls = ''
    body = .MutableBuffer~new
    do ln over self~readAll(f.i)~makeArray
      w1 = ln~word(1)~lower
      /* a class ends at the next directive that is not part of it */
      if wordpos(w1, '::class ::routine ::requires ::options ::resource') > 0 then do
        if cls \== '' then t[rel'|'cls] = body~string
        cls = ''
        if w1 == '::class' then do
          cls = ln~word(2)~strip('B', '"')~strip('B', "'")
          body = .MutableBuffer~new
        end
      end
      if cls \== '' then body~append(ln~strip('T'), '0A'x)
    end
    if cls \== '' then t[rel'|'cls] = body~string
  end
  return t

/* SHA-256 over every file of the package, by path and content, except the
   files written after the gate (README.md, MANIFEST.sha256) and its record */
/* check hashes the files present (the package is clean then); verify
   hashes the files MANIFEST.sha256 lists, the shipped files, because tests
   that ran before it leave build products in the folder */
::method treeSha
  expose pkg
  use arg fromManifest = .false
  names = .Array~new
  if fromManifest then do
    do ln over self~readAll(pkg'/MANIFEST.sha256')~makeArray
      if ln~words < 2 then iterate
      rel = ln~word(2)
      if rel~left(2) == './' then rel = rel~substr(3)
      if wordpos(rel, 'README.md MANIFEST.sha256 PRESUBMIT_GATE.json') > 0 then iterate
      names~append(rel)
    end
  end
  else do
    call SysFileTree pkg'/*', 'f.', 'FSO'
    do i = 1 to f.0
      rel = f.i~substr(pkg~length + 2)
      if wordpos(rel, 'README.md MANIFEST.sha256 PRESUBMIT_GATE.json') > 0 then iterate
      if rel~pos('/out/') > 0 | rel~left(4) == 'out/' then iterate
      names~append(rel)
    end
  end
  buf = .MutableBuffer~new
  do rel over names~sort
    buf~append(rel, ' ', self~fileSha(pkg'/'rel), '0A'x)
  end
  return .SHA256~new(buf~string)~digest~lower

/* files named in BUILD_PRODUCTS, from the tree or from MANIFEST.sha256 (v0.52) */
::method buildProducts
  expose pkg
  use strict arg fromManifest
  found = .Array~new
  if fromManifest then do
    do ln over self~readAll(pkg'/MANIFEST.sha256')~makeArray
      if ln~words < 2 then iterate
      rel = ln~word(2)
      if rel~left(2) == './' then rel = rel~substr(3)
      if wordpos(filespec('name', rel), self~BUILD_PRODUCTS) > 0 then found~append(rel)
    end
    return found
  end
  call SysFileTree pkg'/*', 'f.', 'FSO'
  do i = 1 to f.0
    rel = f.i~substr(pkg~length + 2)
    if wordpos(filespec('name', rel), self~BUILD_PRODUCTS) > 0 then found~append(rel)
  end
  return found~sort

/* ---------- hand-rolled primitives ---------- */

/* routines and methods in this package named after a public class of the
   newest oorexx_crypto whose body never sends to that class */
::method handRolled private
  expose pkg repo
  use arg log
  prov = self~newest(repo'/packages', 'oorexx_crypto_v')
  prims = .Array~new
  call SysFileTree prov'/src/*.cls', 'c.', 'FO'
  do i = 1 to c.0
    do ln over self~readAll(c.i)~makeArray
      if ln~word(1)~lower \== '::class' then iterate
      if wordpos('public', ln~lower) = 0 then iterate
      nm = ln~word(2)
      if nm~length < 3 then iterate
      if wordpos(nm~upper, 'CRYPTOHASH CRYPTOUTILS CRYPTOSTREAM CRYPTOLIBRARYBUILD INT32 INT64 CURVEPOINT') > 0 then iterate
      prims~append(nm)
    end
  end
  log~log(.Log~INFO, 'primitives the estate provides (' || filespec('name', prov) || '):' prims~makeString('L', ' '))
  out = .Array~new
  call SysFileTree pkg'/*', 'f.', 'FSO'
  do i = 1 to f.0
    ext = f.i~substr(f.i~lastPos('.') + 1)~lower
    if wordpos(ext, 'cls rex') = 0 then iterate
    rel = f.i~substr(pkg~length + 2)
    if rel == 'tools/PresubmitGate.cls' then iterate
    lines = self~readAll(f.i)~makeArray
    n = lines~items
    do j = 1 to n
      w1 = lines[j]~word(1)~lower
      if wordpos(w1, '::routine ::method') = 0 then iterate
      nm = lines[j]~word(2)
      body = ''
      do k = j + 1 to n
        if lines[k]~strip~left(2) == '::' then leave
        body = body lines[k]
      end
      do p over prims
        if nm~upper~pos(p~upper) = 0 then iterate
        if body~upper~pos('.'p~upper) > 0 then iterate
        r1 = .Directory~new
        r1['file'] = rel
        r1['name'] = nm
        r1['primitive'] = p
        r1['provider'] = filespec('name', prov)
        out~append(r1)
      end
    end
  end
  log~log(.Log~INFO, out~items 'hand-rolled primitive(s)')
  return out

::method newest private
  use arg dir, prefix
  call SysFileTree dir'/'prefix'*', 'd.', 'DO'
  best = ''
  bestK = ''
  do i = 1 to d.0
    v = filespec('name', d.i)~substr(prefix~length + 1)
    k = ''
    do part over v~makeArray('.')
      if \datatype(part, 'W') then do
        k = ''
        leave
      end
      k = k || part~right(6, '0')
    end
    if k == '' then iterate
    if k > bestK then do
      bestK = k
      best = d.i
    end
  end
  return best

/* ---------- README ---------- */

::method writeReadme private
  expose pkg version previous
  use arg changed, rolled
  t = .MutableBuffer~new
  t~append('<!-- presubmit-gate -->', '0A'x)
  t~append('Body Slam blast radius for v'version' (tools/presubmit_gate.rex; against' filespec('name', previous)'):', '0A'x)
  do c over changed
    b = c['blast']
    df = '0'
    pf = '0'
    if b~hasIndex('definite') then df = b['definite']['files']
    if b~hasIndex('possible') then pf = b['possible']['files']
    o = 'none'
    if b['outside']~items > 0 then o = b['outside']~makeString('L', ', ')
    if \b~hasIndex('definite') then t~append('- ', c['class'], ' (', c['file'], ', ', c['from'], ' -> ', c['to'], '): not in the estate database yet, so nothing outside can use it', '0A'x)
    else t~append('- ', c['class'], ' (', c['file'], ', ', c['from'], ' -> ', c['to'], '): DEFINITE ', df, ' files, POSSIBLE ', pf, '; outside Boston Crab: ', o, '0A'x)
  end
  if rolled~items = 0 then t~append('- No hand-rolled crypto primitive.', '0A'x)
  t~append('<!-- /presubmit-gate -->', '0A'x)
  text = self~readAll(pkg'/README.md')
  a = text~pos('<!-- presubmit-gate -->')
  z = text~pos('<!-- /presubmit-gate -->')
  if a > 0 & z > a then text = text~left(a - 1) || t~string || text~substr(z + '<!-- /presubmit-gate -->'~length + 1)
  else do
    /* after the title line */
    nl = text~pos('0A'x)
    text = text~left(nl) || '0A'x || t~string || text~substr(nl + 1)
  end
  self~writeAll(pkg'/README.md', text)

/* ---------- small helpers ---------- */

::method logFor private
  expose service
  use arg m
  return service~loggerFor(self, m, .array~new, .Log~INTERNAL)

::method fileSha private
  use arg f
  return .SHA256~new(self~readAll(f))~digest~lower

::method readAll private
  use arg f
  s = .Stream~new(f)
  if s~open('read') \= 'READY:' then return ''
  t = s~charIn(1, s~chars)
  s~close
  return t

::method writeAll private
  use arg f, t
  s = .Stream~new(f)
  s~open('write replace')
  s~charOut(t)
  s~close

::method fileTime private
  use arg f
  return .File~new(f)~lastModified~string

::method ageHours private
  use arg f
  fo = .File~new(f)
  if \fo~exists then return -1
  return (.DateTime~new - fo~lastModified)~totalSeconds / 3600

/* prints each progress event: time, level and text */
::class GateConsoleTarget public
::method module_version class
  return "0.50"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.50"
::method module_lastChanged
  return "2026-12-09"
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled
  use strict arg name = 'console', scopeValue = 'INTERNAL'
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
::method accept
  expose enabled
  use strict arg event
  if \enabled then return .false
  say time('N') event~levelName~left(5) event~payload
  return .true
::method enable
  expose enabled
  enabled = .true
  return self
::method disable
  expose enabled
  enabled = .false
  return self

::requires 'LoggingCore.cls'
::requires 'json.cls'
::requires 'crypto.cls'
::requires 'boston_crypto.cls'   /* the package root is on REXX_PATH */
