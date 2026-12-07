/* grid_watch.rex -- one pass of the grid watcher: asks each watched peer's NewShell
 * "host" over XTP and records who is READY and who is DOWN.  Grid plan v0.9, G3.
 * Architecture: Tom Dyer ("an MU notices a dead MI; other MUs notice a dead MU").
 * Coding: Claude (Opus 5.5), 5 December 2026.
 *
 * Run by rexxos-grid-watch.timer every 30 seconds (kit-rexx, as root):
 *   kit-rexx grid_watch.rex [--conf FILE] [--state DIR] [--log FILE] [--socket PATH]
 *                           [--caller PROGRAM] [--verbose]
 * Defaults: --conf /etc/rexxos/grid-watch.conf  --state /var/lib/rexxos/grid
 *           --log /var/log/rexxos-grid.log
 * The conf file:   watch PEER        (one line per peer; PEER as in /etc/xtpd/peers.txt)
 *                  down_after N      (failed passes before MU_DOWN; default 2)
 * For each peer it runs  PROGRAM PEER host  (default: the kit's xtp_call.rex --all newshell.ro
 * PEER host through xtpd's socket, default /run/xtpd/xtpd.sock, under a 20 s timeout) and
 * reads hostname, bootId and uptimeSeconds.  --caller (one word, a program; for tests) replaces it.
 * Events, through oorexx_logging to the log file and to stderr (the journal):
 *   MU_READY PEER ...           first answer, or answering again after MU_DOWN
 *   MU_READY PEER rebooted ...  answering with a new bootId (it rebooted between passes)
 *   MU_DOWN PEER ...            down_after passes in a row with no answer
 * State: STATE/peers.tsv (peer, state, bootId, fails, since, lastSeen), replaced atomically.
 * The log file and the journal get transitions and warnings; --verbose also puts each
 * pass's DEBUG lines on stderr.  Always exits 0, so a down peer never fails the timer. */
parse arg args
kit = .File~new(.File~new(.context~package~name)~parent)~parent   /* KIT/bin/grid_watch.rex -> KIT */
conf = '/etc/rexxos/grid-watch.conf'; state = '/var/lib/rexxos/grid'; logf = '/var/log/rexxos-grid.log'
caller = ''; sock = '/run/xtpd/xtpd.sock'
verbose = .false
do while args~word(1)~left(2) == '--'
  if args~word(1) == '--verbose' then do; verbose = .true; args = args~subWord(2); iterate; end
  parse var args opt val args
  select
    when opt == '--conf'   then conf = val
    when opt == '--state'  then state = val
    when opt == '--log'    then logf = val
    when opt == '--caller' then caller = val
    when opt == '--socket' then sock = val
    otherwise do; say 'usage: grid_watch.rex [--conf FILE] [--state DIR] [--log FILE] [--socket PATH] [--caller PROGRAM] [--verbose]'; exit 2; end
  end
end
if caller == '' then caller = 'timeout 20' kit'/bin/kit-rexx' kit'/bin/xtp_call.rex --socket' sock '--all newshell.ro'
log = .GwLog~new(logf, verbose)
peers = .array~new; downAfter = 2
do l over readLines(conf)
  parse var l key val .
  if key == 'watch' & val \== '' then peers~append(val)
  if key == 'down_after' & datatype(val, 'W') then downAfter = max(1, val)
end
if peers~items = 0 then do
  log~warn('no peers to watch in' conf)
  exit 0
end
dummy = .File~new(state)~makeDirs                  /* there is no SysMkDirPath */
old = readState(state'/peers.tsv')
now = .DateTime~new~utcIsoDate~left(19)'Z'
new = .array~new
do peer over peers
  rec = old[peer]
  if rec == .nil then rec = .GwPeer~new(peer)
  r = ask(caller, peer)
  if r['ok'] then do
    boot = r['bootId']
    if rec~state \== 'READY' then do
      log~info('MU_READY' peer 'host' r['hostname'] 'boot' boot 'uptime' r['uptime']'s')
      rec~since = now
    end
    else if boot \== rec~bootId then do
      log~info('MU_READY' peer 'rebooted: boot' rec~bootId '->' boot 'uptime' r['uptime']'s')
      rec~since = now
    end
    else log~debug('seen' peer 'uptime' r['uptime']'s')
    rec~state = 'READY'; rec~bootId = boot; rec~fails = 0; rec~lastSeen = now
  end
  else do
    rec~fails = rec~fails + 1
    log~debug('no answer from' peer '('rec~fails'):' r['why'])
    if rec~fails >= downAfter & rec~state \== 'DOWN' then do
      log~warn('MU_DOWN' peer 'after' rec~fails 'passes with no answer; last:' r['why'])
      rec~state = 'DOWN'; rec~since = now
    end
  end
  new~append(rec)
end
call writeState state'/peers.tsv', new
exit 0

/* asks one peer; returns a directory: ok, hostname, bootId, uptime, why */
ask: procedure
  use arg caller, peer
  r = .directory~new; r['ok'] = .false; r['why'] = ''
  address system caller peer 'host' with output stem o. error stem e.
  last = ''
  do i = 1 to o.0
    parse var o.i key val
    val = val~strip
    select
      when key == 'hostname' then r['hostname'] = val
      when key == 'bootId' then r['bootId'] = val
      when key == 'uptimeSeconds' then r['uptime'] = val~word(1)
      otherwise nop
    end
    if o.i~strip \== '' then last = o.i~strip
  end
  if last~word(1) == 'PASS' & r~hasIndex('bootId') then do
    r['ok'] = .true
    if \r~hasIndex('hostname') then r['hostname'] = '?'
    if \r~hasIndex('uptime') then r['uptime'] = '?'
  end
  else if last \== '' then r['why'] = last~left(min(160, last~length))
  else if e.0 > 0 then r['why'] = e.1~left(min(160, e.1~length))
  else r['why'] = 'no output (rc' rc')'
  return r

readLines: procedure
  use arg path
  out = .array~new
  if \SysFileExists(path) then return out
  s = .stream~new(path); s~open('read')
  do forever
    l = s~linein
    if s~state \= 'READY' then leave
    l = l~strip
    if l == '' | l~left(1) == '#' then iterate
    out~append(l)
  end
  s~close
  return out

readState: procedure
  use arg path
  d = .directory~new
  do l over readLines(path)
    parse var l peer '09'x st '09'x boot '09'x fails '09'x since '09'x seen
    if peer == 'peer' then iterate        /* header */
    p = .GwPeer~new(peer); p~state = st; p~bootId = boot; p~since = since; p~lastSeen = seen
    if datatype(fails, 'W') then p~fails = fails
    d[peer] = p
  end
  return d

writeState: procedure
  use arg path, recs
  t = 'peer' || '09'x || 'state' || '09'x || 'bootId' || '09'x || 'fails' || '09'x || 'since' || '09'x || 'lastSeen' || '0a'x
  do p over recs
    t = t || p~name || '09'x || p~state || '09'x || p~bootId || '09'x || p~fails || '09'x || p~since || '09'x || p~lastSeen || '0a'x
  end
  opts = .AtomicFileOptions~new; opts~mode = 420
  r = .AtomicFile~new~replace(path, t, opts)
  if \(r~ok & r~published) then .error~lineout('[grid] cannot write' path':' r~errorMessage)
  return

::requires 'LoggingCore.cls'
::requires 'AtomicFile.cls'

::class GwPeer
::attribute name
::attribute state
::attribute bootId
::attribute fails
::attribute since
::attribute lastSeen
::method init
  expose name state bootId fails since lastSeen
  use strict arg name
  state = 'NEW'; bootId = '-'; fails = 0; since = '-'; lastSeen = '-'

/* the estate's logging framework: one rule at DEBUG, a file target and a stderr target */
::class GwLog
::method init
  expose log
  use strict arg path, verbose
  service = .LogService~new('gridwatch')
  service~addTarget(.GwFileTarget~new('events', path))
  service~addTarget(.GwStderrTarget~new('journal', verbose))
  rule = .LogRule~new('gridwatch-pass', 'gridwatch', 'GwLog', 'PASS', .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .nil, .array~of('events', 'journal'), .array~new)
  service~addRule(rule)
  log = service~loggerFor(self, 'PASS', .array~new, 'INTERNAL')
::method emit private
  expose log
  use strict arg level, text
  if log == .nil then return
  log~log(log~send(level), .GwEvent~new(text))
::method info;  use strict arg text; self~emit('INFO', text)
::method warn;  use strict arg text; self~emit('WARN', text)
::method debug; use strict arg text; self~emit('DEBUG', text)

::class GwEvent
::attribute text get
::method init
  expose text
  use strict arg text
::method string
  expose text
  return text
::method makeString
  expose text
  return text

::class GwFileTarget
::attribute name get
::method init
  expose name path
  use strict arg name, path
::method scope
  return 'INTERNAL'
::method accept
  expose path
  use strict arg event
  if event~levelName == 'DEBUG' then return .true     /* the file keeps transitions and warnings */
  call lineout path, .DateTime~new~utcIsoDate~left(19)'Z' left(event~levelName, 5) event~payload~string
  call lineout path
  return .true

::class GwStderrTarget
::attribute name get
::method init
  expose name verbose
  use strict arg name, verbose
::method scope
  return 'INTERNAL'
::method accept
  expose verbose
  use strict arg event
  if event~levelName == 'DEBUG' & \verbose then return .true
  .error~lineout('[grid]' left(event~levelName, 5) event~payload~string)
  return .true
