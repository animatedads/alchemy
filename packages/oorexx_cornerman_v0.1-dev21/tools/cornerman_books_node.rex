#!/usr/bin/env rexx
/* cornerman_books_node.rex -- sign this machine's Cornerman zone.book, the
 * per-machine way: one facts file per node, one run per node.
 *
 *  Architecture: Tom Dyer (zone.book is Tom's, signed with zone.key).
 *  Code:         Claude (Opus 5.5), 2026-12-08, on CornermanBooks.cls (dev11,
 *                BK01-BK16, REQ-00008733); in git from dev12 (NB01-NB17,
 *                REQ-00008757).
 *
 *  rexx cornerman_books_node.rex FACTSFILE [--repo DIR] [--yes]
 *
 *  What it does, in order, stopping at the first problem with what to do:
 *   1. run from tools/ inside a Cornerman package, uses that package and the
 *      checkout it sits in (--repo, if given, names the checkout); copied out
 *      on its own, finds the checkout (--repo, else $ALCHEMY_REPO_ROOT, else
 *      ~/alchemy, ~/alchemy-autobuild/repo, /opt/alchemy) and the newest
 *      packages/oorexx_cornerman_v0.1-devN there (N >= 11);
 *   2. builds REXX_PATH and LD_LIBRARY_PATH from that package's own
 *      integration.json, checks every directory is there, and runs itself
 *      again with them;
 *   3. reads the facts file (key=value; see newyork1.facts) and checks it;
 *   4. checks zone.key (present, not empty, mode 600). It never makes,
 *      copies, prints or writes the key: if there is none it stops and says
 *      how to make one, for you to run;
 *   5. writes the draft next to the book (<secrets>/zone.book.draft), shows
 *      it, and a diff against the live zone.book if there is one;
 *   6. asks "yes" (unless --yes), then signs with the dev11 tool, which has
 *      the service's own loader read the result, keeps the old book as
 *      zone.book.prev.<UTC>, and refuses anything the service would not load;
 *   7. checks the signed book and prints the digest the service will log.
 *  Steps 3-7 go through oorexx_logging into <logs>/cornerman-books.log.
 *  services.book is not signed by this script (see the note it prints).
 *  Exit 0 signed and checked; 1 stopped or refused; 2 usage.
 */
parse arg factsArg rest
parse source . . me
sep = '/'
if factsArg = '' | factsArg = '--help' then do
  say 'usage: rexx cornerman_books_node.rex FACTSFILE [--repo DIR] [--yes]'
  exit 2
end
repo = ''
autoYes = .false
words = rest~space~makeArray(' ')
i = 1
do while i <= words~items
  w = words[i]
  if w = '--repo' then do
    repo = words[i + 1]
    i = i + 2
  end
  else if w = '--yes' then do
    autoYes = .true
    i = i + 1
  end
  else do
    say 'STOP unknown option' w
    exit 2
  end
end
if value('CM_BOOKS_KIT', , 'ENVIRONMENT') \== '1' then exit launch(me, factsArg, rest, repo)
exit signNode(factsArg, autoYes, value('CM_BOOKS_PACKAGE', , 'ENVIRONMENT'))

/* ------------------------------------------------------------------ */
/* pass 1: find the checkout and the kit, then run again inside it     */
launch: procedure
  use arg me, factsFile, rest, repo
  say 'cornerman_books_node: preflight'
  if \.File~new(factsFile)~exists then do
    say 'STOP no facts file' factsFile
    return 1
  end
  /* inside a package: <checkout>/packages/oorexx_cornerman_v0.1-devN/tools/ */
  here = filespec('location', me)~strip('T', '/')
  own = ''
  if filespec('name', here) = 'tools' then do
    up = filespec('location', here)~strip('T', '/')
    if filespec('name', up)~left(25) = 'oorexx_cornerman_v0.1-dev' then if .File~new(up'/integration.json')~exists then own = up
  end
  if own <> '' then do
    root = repo
    if root = '' then root = filespec('location', filespec('location', own)~strip('T', '/'))~strip('T', '/')
    return runInKit(me, factsFile, rest, root, own)
  end
  home = value('HOME', , 'ENVIRONMENT')
  cands = .array~new
  if repo <> '' then cands~append(repo)
  else do
    env = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
    if env <> '' then cands~append(env)
    cands~append(home'/alchemy')
    cands~append(home'/alchemy-autobuild/repo')
    cands~append('/opt/alchemy')
  end
  root = ''
  do c over cands
    if root = '' then if .File~new(c'/packages')~isDirectory then root = c
  end
  if root = '' then do
    say 'STOP no alchemy checkout found (looked in:' cands~makeString('L', ', ')')'
    say 'Give it with --repo DIR, or fetch only what this needs (see the README beside this script).'
    return 1
  end
  pkg = newestCornerman(root)
  if pkg = '' then do
    say 'STOP' root'/packages has no oorexx_cornerman_v0.1-dev11 or later; update the checkout'
    return 1
  end
  return runInKit(me, factsFile, rest, root, pkg)

runInKit: procedure
  use arg me, factsFile, rest, root, pkg
  say 'PASS checkout' root
  say 'PASS package ' pkg
  integ = pkg'/integration.json'
  rp = .array~of(pkg)
  lp = ''
  do line over .stream~new(integ)~arrayIn
    line = line~strip
    if line~pos('"${REPO_ROOT}/packages/') = 1 then do
      parse var line '"${REPO_ROOT}' tail '"' .
      rp~append(root || tail)
    end
    if line~pos('"LD_LIBRARY_PATH"') = 1 then do
      parse var line '"LD_LIBRARY_PATH"' ':' '"' v '"' .
      lp = v~changeStr('${REPO_ROOT}', root)
    end
  end
  missing = 0
  do d over rp
    if \.File~new(d)~isDirectory then do
      say 'STOP missing kit directory' d
      missing = missing + 1
    end
  end
  if missing > 0 then do
    say 'Update the checkout so it has every package in' integ
    return 1
  end
  /* the interpreter by full path (sudo may drop it from PATH); json.cls
     ships beside it */
  rexxBin = ''
  out = .array~new
  /* the interpreter running this script: the parent of the shell it spawns */
  address system 'readlink /proc/$PPID/exe' with output using (out) error using (.array~new)
  if out~items > 0 then if filespec('name', out[1]~strip) = 'rexx' then rexxBin = out[1]~strip
  if rexxBin = '' then do
    out = .array~new
    address system 'command -v rexx' with output using (out) error using (.array~new)
    if out~items > 0 then rexxBin = out[1]~strip
  end
  do c over .array~of('/usr/local/bin/rexx', '/usr/bin/rexx', '/opt/oorexx/bin/rexx')
    if rexxBin = '' then if .File~new(c)~exists then rexxBin = c
  end
  if rexxBin = '' then do
    say 'STOP cannot find the rexx interpreter; run with its directory on PATH'
    return 1
  end
  rp~append(filespec('location', rexxBin)~strip('T', '/'))
  say 'PASS rexx     ' rexxBin
  say 'PASS kit      ' rp~items 'directories from' filespec('name', pkg)'/integration.json'
  kitPath = rp~makeString('L', ':')
  old = value('LD_LIBRARY_PATH', , 'ENVIRONMENT')
  if old <> '' then lp = lp':'old
  cmd = 'env CM_BOOKS_KIT=1 CM_BOOKS_PACKAGE="'pkg'" ALCHEMY_REPO_ROOT="'root'" REXX_PATH="'kitPath'" LD_LIBRARY_PATH="'lp'" "'rexxBin'" "'me'" "'factsFile'"' rest
  address system cmd
  return rc

newestCornerman: procedure
  use arg root
  best = ''
  bestN = 0
  call SysFileTree root'/packages/oorexx_cornerman_v0.1-dev*', 'd.', 'DO'
  do i = 1 to d.0
    parse value filespec('name', d.i) with 'oorexx_cornerman_v0.1-dev' n
    if datatype(n, 'W') then if n >= 11 & n > bestN then do
      bestN = n
      best = d.i
    end
  end
  return best

/* ------------------------------------------------------------------ */
/* pass 2: inside the kit                                               */
signNode: procedure
  use arg factsFile, autoYes, pkg
  numeric digits 20
  signal on syntax name kitBroken
  x = .context~package~loadPackage('CornermanBooks.cls')
  signal off syntax
  facts = readFacts(factsFile)
  if facts~problem <> '' then do
    say 'STOP facts file' factsFile':' facts~problem
    return 1
  end
  cfg = .directory~new
  cfg~SECRETS = facts~secrets
  cfg~LOGS = facts~logs
  tool = .CmBookTool~new(cfg)
  tool~logLine('cornerman_books_node: node' facts~node 'zone' facts~zone 'facts' factsFile 'package' filespec('name', pkg))
  tool~logLine('cornerman_books_node: secrets' facts~secrets 'logs' facts~logs)

  /* step 4: the key */
  if \.File~new(facts~secrets)~isDirectory then do
    tool~logLine('STOP no secrets directory' facts~secrets)
    say 'Make it (as root):'
    say ''
    say 'mkdir -p' facts~secrets
    say 'chmod 700' facts~secrets
    say ''
    return 1
  end
  why = tool~keyProblem
  if why <> '' then do
    tool~logLine('STOP' why)
    if why~word(1) = 'NO_KEY' then do
      say 'This node has no zone.key. Making it is yours to do; if you want one, run (as root):'
      say ''
      say 'umask 077'
      say 'openssl rand -hex 32 >' tool~keyFile
      say 'chmod 600' tool~keyFile
      say ''
      say 'then run this script again. Keep a copy wherever you keep the other node keys.'
    end
    else do
      say 'Fix it (as root):'
      say ''
      say 'chmod 600' tool~keyFile
      say ''
    end
    return 1
  end
  tool~logLine('PASS zone.key present, mode 600 (not read until signing)')

  /* step 5: the draft */
  draft = facts~secrets'/zone.book.draft'
  lines = draftLines(facts, factsFile)
  call SysFileDelete draft
  s = .stream~new(draft)
  s~open('write replace')
  do l over lines
    s~lineOut(l)
  end
  s~close
  address system 'chmod 600 "'draft'"'
  tool~logLine('draft written' draft 'lines' lines~items)
  say ''
  say '---- zone.book draft for' facts~node '----'
  do l over lines
    say l
  end
  say '---- end of draft ----'
  live = tool~bookFile('zone')
  if .File~new(live)~exists then do
    say ''
    say '---- changes against the live zone.book (- live, + draft; the MAC line is replaced) ----'
    address system 'diff -u "'live'" "'draft'" | tail -n +3'
    say '---- end of changes ----'
  end
  say ''
  if \autoYes then do
    call charout , 'Sign this zone.book for' facts~node'? Type yes to sign, anything else to stop: '
    parse pull answer
    if answer~strip~lower \== 'yes' then do
      tool~logLine('STOP not signed: the operator answered' answer~strip~left(min(20, answer~strip~length)))
      return 1
    end
  end
  tool~logLine('operator confirmed signing for' facts~node)

  /* step 6 and 7: sign, then check */
  r = tool~sign('zone', draft)
  if r <> 0 then do
    tool~logLine('STOP zone.book not signed; the live book is unchanged')
    return 1
  end
  t2 = .CmBookTool~new(cfg)
  r = t2~check('zone')
  if r <> 0 then return 1
  call SysFileDelete draft
  say ''
  say 'DONE' facts~node': zone.book signed and checked. If a Cornerman service runs on this node, restart it to apply.'
  say ''
  say 'services.book was not signed. I''d prefer not to sign one on the nodes yet, because:'
  say '  - live provider transport is not built (dev10 is recorded transport only), so a deployment it lists'
  say '    would be quoted to users but could not run;'
  say '  - each DEPLOYMENT needs an EVIDENCE line with measured quality and samples, and no deployment'
  say '    has been measured yet.'
  say 'When both exist, sign it with: rexx cornerman.rex book sign services DRAFT'
  return 0

kitBroken:
  c = condition('O')
  say 'STOP the Cornerman kit did not load:' c['MESSAGE']
  say '  Error' c['CODE'] 'at line' sigl'; condition' condition('C') condition('D')
  if c['MESSAGE']~pos('library') > 0 then do
    say 'A native library did not load on this machine. Rebuild it from the checkout, then run again:'
    say ''
    say 'make -C' value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')'/packages/oorexx_foreign_runtime_v0.22.6'
    say 'sh' value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')'/packages/oorexx_crypto_v0.8.5/native/build_crypto_compat.sh'
    say ''
  end
  return 1

/* the facts file: key=value lines, # comments; client= and model= repeat */
readFacts: procedure
  use arg file
  f = .directory~new
  f~problem = ''
  f~clients = .array~new
  f~models = .array~new
  conf = .directory~new
  if .File~new('/etc/cornerman/cornerman.conf')~exists then do line over .stream~new('/etc/cornerman/cornerman.conf')~arrayIn
    if line~strip = '' | line~strip~left(1) = '#' then iterate
    parse var line k '=' v
    conf[k~strip~upper] = v~strip
  end
  do line over .stream~new(file)~arrayIn
    if line~strip = '' | line~strip~left(1) = '#' then iterate
    parse var line k '=' v
    k = k~strip~lower
    v = v~strip
    select
      when k = 'client' then f~clients~append(v)
      when k = 'model' then f~models~append(v)
      otherwise f[k~upper] = v
    end
  end
  do k over .array~of('NODE', 'ZONE', 'COUNTRY', 'PROVIDER', 'EVIDENCE', 'EXPIRES')
    if f[k] == .nil then f[k] = ''
    if f[k] = '' then do
      f~problem = k~lower 'is not filled in'
      return f
    end
  end
  f~node = f~node~lower
  f~zone = f~zone~upper
  f~country = f~country~upper
  f~provider = f~provider~lower
  if f~node~verify('abcdefghijklmnopqrstuvwxyz0123456789-') > 0 then f~problem = 'node must be letters, digits and -'
  if f~provider~verify('abcdefghijklmnopqrstuvwxyz0123456789-') > 0 then f~problem = 'provider must be letters, digits and -'
  if f~zone \== 'US' & f~zone \== 'UKEU' then f~problem = 'zone must be US or UKEU'
  if f~problem <> '' then return f
  if f~country~length \= 2 | \datatype(f~country, 'U') then do
    f~problem = 'country must be a two-letter code (GB, US, DE)'
    return f
  end
  if f~zone = 'UKEU' then if wordpos(f~country, .StorageZoneCountries~euUk) = 0 then do
    f~problem = 'a UKEU node must be in the UK or the EU; country' f~country 'is not'
    return f
  end
  /* expiry: a date, the end of that UTC day in Unix seconds */
  signal on syntax name badDate
  d = .DateTime~fromIsoDate(f~expires'T00:00:00.000000')
  signal off syntax
  f~expirySeconds = d~ticks + 86399
  if f~expirySeconds <= .DateTime~new~ticks then do
    f~problem = 'expires' f~expires 'is already past'
    return f
  end
  if f['ADMIN_COUNTRIES'] == .nil then do
    if f~zone = 'US' then f['ADMIN_COUNTRIES'] = 'GLOBAL'
    else f['ADMIN_COUNTRIES'] = 'EUUK'
  end
  if f['SECRETS'] == .nil then do
    if conf['SECRETS'] \== .nil then f['SECRETS'] = conf['SECRETS']
    else f['SECRETS'] = '/etc/cornerman/secrets'
  end
  if f['LOGS'] == .nil then do
    if conf['LOGS'] \== .nil then f['LOGS'] = conf['LOGS']
    else f['LOGS'] = '/var/log/cornerman'
  end
  do c over f~clients
    if c~words < 3 then f~problem = 'client= needs HOST COUNTRIES EVIDENCE:' c
  end
  do m over f~models
    if m~words < 3 then f~problem = 'model= needs PROVIDERID COUNTRIES EVIDENCE:' m
  end
  return f
badDate:
  f~problem = 'expires must be a date YYYY-MM-DD, not' f~expires
  return f

/* the zone book's lines, in the order CmZoneFile documents */
draftLines: procedure
  use arg f, factsFile
  n = f~node
  e = f~expirySeconds
  b = .array~new
  b~append('CORNERMAN-ZONE-BOOK 1')
  b~append('# zone book for' n || '.rasenfalcon.com, drafted' .DateTime~new~utcIsoDate~left(10) 'by cornerman_books_node.rex from' filespec('name', factsFile))
  b~append('# placements and evidence are Tom Dyer''s declarations; expiry' f~expires 'end of day UTC')
  b~append('ZONE UKEU EUUK')
  b~append('ZONE US GLOBAL')
  b~append('ROLE CORNERMAN.COMPANY.ADMIN' f~admin_countries)
  b~append('ROLE CORNERMAN.USER GLOBAL')
  b~append('ROLE CORNERMAN.USER.READONLY GLOBAL')
  b~append('DOMAIN CORNERMAN.MCP GLOBAL')
  b~append('DOMAIN CORNERMAN.WEB GLOBAL')
  b~append('THIS NODE:'n 'PROVIDER:'f~provider 'WORKSPACE:'n'-state ROUTE:https-'n f~zone)
  b~append('ENDPOINT NODE:'n f~country e f~evidence)
  b~append('ENDPOINT PROVIDER:'f~provider f~country e f~evidence)
  b~append('ENDPOINT WORKSPACE:'n'-state' f~country e 'the state volume on' n'; ' || f~evidence)
  b~append('ENDPOINT ROUTE:https-'n f~country e 'TLS to' n'.rasenfalcon.com; ' || f~evidence)
  b~append('ENDPOINT RECIPIENT:UNDECLARED ANY' e 'no attested location')
  do c over f~clients
    parse var c host countries evidence
    b~append('ENDPOINT RECIPIENT:CLIENT:'host~lower countries~upper e evidence)
  end
  do m over f~models
    parse var m pid countries evidence
    pid = pid~lower
    b~append('MODEL' pid 'NODE:model-'pid 'PROVIDER:'pid 'WORKSPACE:'pid'-api ROUTE:https-'pid)
    b~append('ENDPOINT NODE:model-'pid countries~upper e evidence)
    b~append('ENDPOINT PROVIDER:'pid countries~upper e evidence)
    b~append('ENDPOINT WORKSPACE:'pid'-api' countries~upper e evidence)
    b~append('ENDPOINT ROUTE:https-'pid countries~upper e evidence)
  end
  return b
