/* xtpd_edit.rex -- edits one node's xtpd files safely, one verb per run.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026 (grid plan v0.8, G1).
 *
 * Usage (as root, with the kit's rexx):
 *   kit-rexx xtpd_edit.rex [--dir DIR] VERB ARGS...
 * DIR defaults to /etc/xtpd.  Verbs:
 *   init NODE [RUNDIR [LOG]]        first xtpd.conf, empty services.txt and peers.txt.
 *                                   RUNDIR (socket, routes) defaults to /run/xtpd, LOG to
 *                                   /var/log/xtpd.log; tests give their own.
 *                                   service.keys, role.keys and role must already be there
 *                                   (copying key material needs Tom's direct approval).
 *   listen raw36|udp IPV4|auto      set this node's listen line for that carrier
 *                                   (udp listens on port 62801; auto = the address the
 *                                   node uses to reach the internet, from "ip route get").
 *   peer NAME raw36|udp IPV4        add or replace NAME's peer line (udp: port 62801).
 *   carrier raw36|udp               move every peer line to that carrier.
 *   service NAME CLASS PROTECTION PROGRAM [ARGS...]
 *                                   add or replace NAME's registration (hook kind exec).
 *   key NAME authenticate|encrypt   add a service key for NAME if it has none: a new
 *                                   secret from /dev/urandom, mode 600, never printed.
 *   show                            print the files, and key names only.
 * Every change keeps FILE.prev, replaces FILE atomically (oorexx_atomic_file), then
 * parses the whole set with xtpd's own classes; if that fails the old file is put
 * back and the run fails.  Restart xtpd afterwards for a change to take effect.
 * Never prints a secret.  Exit 0 = PASS. */
parse arg args
dir = '/etc/xtpd'
if args~word(1) == '--dir' then do
  dir = args~word(2)
  args = args~subWord(3)
end
parse var args verb rest
rest = rest~strip
PORT = 62801
signal on syntax name broken
select
  when verb == 'init'    then exit init(dir, rest)
  when verb == 'listen'  then exit listen(dir, rest, PORT)
  when verb == 'peer'    then exit peer(dir, rest, PORT)
  when verb == 'carrier' then exit carrier(dir, rest, PORT)
  when verb == 'service' then exit service(dir, rest)
  when verb == 'key'     then exit key(dir, rest)
  when verb == 'show'    then exit show(dir)
  otherwise
    say 'usage: xtpd_edit.rex [--dir DIR] init|listen|peer|carrier|service|key|show ...'
    exit 2
end
broken:
  say 'FAIL' condition('O')['ADDITIONAL']~makeString
  exit 9

/* --------------------------------------------------------------- verbs -- */
init: procedure
  use arg dir, rest
  parse var rest node run log extra
  if run == '' then run = '/run/xtpd'
  if log == '' then log = '/var/log/xtpd.log'
  if extra \== '' | \.XtpdCheck~serviceName(node) | run~left(1) \== '/' | log~left(1) \== '/' then return usage('init NODE [RUNDIR [LOG]]')
  if SysFileExists(dir'/xtpd.conf') then do
    say 'FAIL' dir'/xtpd.conf exists: init writes a new node only'
    return 3
  end
  do f over .array~of('service.keys', 'role.keys', 'role')
    if \SysFileExists(dir'/'f) then do
      say 'FAIL' dir'/'f 'is missing. Copy it in first (mode 600, owner root); key material needs Tom''s direct approval.'
      return 4
    end
    if modeOf(dir'/'f) \== '600' then do
      say 'FAIL' dir'/'f 'is mode' modeOf(dir'/'f)', not 600'
      return 4
    end
  end
  nl = '0a'x
  call writeNew dir'/services.txt', '', 420
  call writeNew dir'/peers.txt', '', 420
  conf = 'socket' run'/xtpd.sock' || nl || 'services' dir'/services.txt' || nl || 'peers' dir'/peers.txt' || nl || -
         'keys' dir'/service.keys' || nl || 'routes' run'/routes.tsv' || nl || 'node' node || nl || -
         'role_file' dir'/role' || nl || 'role_keys' dir'/role.keys' || nl || 'role_timeout_ms 3000' || nl || -
         'log' log || nl
  call writeNew dir'/xtpd.conf', conf, 420
  if \valid(dir) then return 5
  say 'PASS init' node 'in' dir
  return 0

listen: procedure
  use arg dir, rest, port
  parse var rest carrier address extra
  if extra \== '' | \.array~of('raw36', 'udp')~hasItem(carrier) | address == '' then return usage('listen raw36|udp IPV4|auto')
  if address == 'auto' then address = autoAddress()
  if \.XtpdCheck~ipv4(address) then do; say 'FAIL not an IPv4 address:' address; return 3; end
  if \onInterface(address) then do
    say 'FAIL' address 'is not on any interface of this node; xtpd binds to it'
    return 3
  end
  if carrier == 'raw36' then new = 'listen 3 raw36' address
  else new = 'listen 4 udp' address':'port
  lines = rawLines(dir'/xtpd.conf')
  out = .array~new; done = .false
  do l over lines
    if l~word(1) == 'listen' & l~word(3) == carrier then do
      if \done then out~append(new)
      done = .true
      iterate
    end
    out~append(l)
  end
  if \done then out~append(new)
  return change(dir, 'xtpd.conf', out, 'listen' carrier 'on' address)

peer: procedure
  use arg dir, rest, port
  parse var rest name carrier address extra
  if extra \== '' | \.XtpdCheck~serviceName(name) | \.array~of('raw36', 'udp')~hasItem(carrier) | \.XtpdCheck~ipv4(address) then return usage('peer NAME raw36|udp IPV4')
  new = peerLine(name, carrier, address, port)
  out = .array~new; done = .false
  do l over rawLines(dir'/peers.txt')
    if l~word(1) == name then do
      if \done then out~append(new)
      done = .true
      iterate
    end
    out~append(l)
  end
  if \done then out~append(new)
  return change(dir, 'peers.txt', out, 'peer' new)

carrier: procedure
  use arg dir, rest, port
  if \.array~of('raw36', 'udp')~hasItem(rest) then return usage('carrier raw36|udp')
  out = .array~new; n = 0
  do l over rawLines(dir'/peers.txt')
    parse var l name layer old address .
    if name == '' | name~left(1) == '#' | layer = 2 then do; out~append(l); iterate; end      /* dev10: an MI's own wire has no other carrier */
    host = address~changeStr(':', ' ')~word(1)
    out~append(peerLine(name, rest, host, port))
    n = n + 1
  end
  return change(dir, 'peers.txt', out, n 'peer lines on' rest)

service: procedure
  use arg dir, rest
  parse var rest name class protection program args
  if \.XtpdCheck~serviceName(name) | class == '' | \.array~of('none', 'authenticate', 'encrypt')~hasItem(protection) | program~left(1) \== '/' then -
    return usage('service NAME CLASS none|authenticate|encrypt /PROGRAM [ARGS...]')
  if protection \== 'none' & \hasKey(dir, name) then do
    say 'FAIL' name 'needs a service key first: xtpd_edit.rex key' name protection '(needs Tom''s direct approval)'
    return 4
  end
  new = (name class protection 'exec' program args)~strip
  out = .array~new; done = .false
  do l over rawLines(dir'/services.txt')
    if l~word(1) == name then do
      if \done then out~append(new)
      done = .true
      iterate
    end
    out~append(l)
  end
  if \done then out~append(new)
  return change(dir, 'services.txt', out, 'service' name class protection)

key: procedure
  use arg dir, rest
  parse var rest name protection extra
  if extra \== '' | \.XtpdCheck~serviceName(name) | \.array~of('authenticate', 'encrypt')~hasItem(protection) then return usage('key NAME authenticate|encrypt')
  path = dir'/service.keys'
  if \SysFileExists(path) then do; say 'FAIL' path 'is missing'; return 4; end
  if hasKey(dir, name) then do
    say 'PASS' name 'already has a key - nothing changed'
    return 0
  end
  tab = '09'x
  line = name || tab || random16() || tab || protection || tab || 'chacha20poly1305' || tab || secretHex()
  lines = rawLines(path)
  lines~append(line)
  drop line
  return change(dir, 'service.keys', lines, 'key for' name '('protection')', .true)

show: procedure
  use arg dir
  do f over .array~of('xtpd.conf', 'peers.txt', 'services.txt')
    say '--' dir'/'f
    if SysFileExists(dir'/'f) then do l over rawLines(dir'/'f); say l; end
  end
  say '--' dir'/service.keys (names only)'
  if SysFileExists(dir'/service.keys') then do l over rawLines(dir'/service.keys')
    if l~strip == '' | l~left(1) == '#' then iterate
    say l~word(1) l~word(2) l~word(3)
  end
  return 0

/* ------------------------------------------------------------- helpers -- */
usage: procedure
  use arg text
  say 'usage: xtpd_edit.rex [--dir DIR]' text
  return 2

peerLine: procedure
  use arg name, carrier, host, port
  if carrier == 'raw36' then return name '3 raw36' host
  return name '4 udp' host':'port

/* the file's lines as written, comments kept */
rawLines: procedure
  use arg path
  if \SysFileExists(path) then return .array~new
  if SysIsFileLink(path) then raise syntax 93.900 array('refusing a symbolic link:' path)
  s = .stream~new(path); s~open('read')
  bytes = ''
  if s~chars > 0 then bytes = s~charin(1, s~chars)
  s~close
  out = .array~new
  do l over bytes~makeArray('0a'x); out~append(l); end
  return out

/* keep FILE.prev, write FILE atomically, check the whole set; put it back on failure */
change: procedure
  use arg dir, name, lines, what, secret = .false
  path = dir'/'name
  text = ''
  do l over lines; text = text || l || '0a'x; end
  old = ''
  existed = SysFileExists(path)
  if existed then do
    s = .stream~new(path); s~open('read'); if s~chars > 0 then old = s~charin(1, s~chars); s~close
  end
  if existed & old == text then do
    say 'PASS' what '- already so, nothing changed'
    return 0
  end
  opts = .AtomicFileOptions~new
  if \secret then opts~mode = 420
  if existed then do
    k = .AtomicFile~new~replace(path'.prev', old, opts)
    if \(k~ok & k~published) then do; say 'FAIL could not keep' path'.prev:' k~errorMessage; return 6; end
  end
  r = .AtomicFile~new~replace(path, text, opts)
  drop text
  if \(r~ok & r~published) then do; say 'FAIL could not write' path':' r~errorMessage; return 6; end
  if secret & modeOf(path) \== '600' then do; say 'FAIL' path 'is not mode 600'; return 6; end
  if \valid(dir) then do
    if existed then do
      b = .AtomicFile~new~replace(path, old, opts)
      say 'restored' path 'from before this run'
    end
    return 5
  end
  if \secret then do l over lines; if l~strip \== '' then say '  ' l; end
  say 'PASS' what '(restart xtpd to use it)'
  return 0

/* parse the set with xtpd's own classes, as xtpd will at start */
valid: procedure
  use arg dir
  signal on syntax name bad
  c = .XtpdConfig~new(dir'/xtpd.conf')
  s = .XtpdServices~new(c~get('services'))
  p = .XtpdPeers~new(c~get('peers'))
  if c~get('keys') \== '' then do
    keys = .XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(c~get('keys'))))
    outcome = keys~refresh
    if outcome['SOURCE'] == '' then raise syntax 93.900 array('key file:' outcome['ERRORS']~makeString('L', '; '))
  end
  return .true
bad:
  say 'FAIL the files no longer parse:' condition('O')['ADDITIONAL']~makeString
  return .false

hasKey: procedure
  use arg dir, name
  do l over rawLines(dir'/service.keys')
    if l~word(1) == name then return .true
  end
  return .false

modeOf: procedure
  use arg path
  address system 'stat -c %a' path with output stem m.
  if m.0 < 1 then return '?'
  return m.1~strip

onInterface: procedure
  use arg address
  address system 'ip -4 -o addr show' with output stem a.
  do i = 1 to a.0
    parse var a.i . . . cidr .
    if cidr~left(cidr~pos('/') - 1) == address then return .true
  end
  return .false

autoAddress: procedure
  address system 'ip -4 route get 1.1.1.1' with output stem r.
  do i = 1 to r.0
    p = r.i~wordPos('src')
    if p > 0 then return r.i~word(p + 1)
  end
  return ''

random16: procedure
  s = .stream~new('/dev/urandom'); s~open('read'); b = s~charin(, 8); s~close
  return b~c2x~lower

secretHex: procedure
  s = .stream~new('/dev/urandom'); s~open('read'); b = s~charin(, 32); s~close   /* transient stream: no position */
  return b~c2x~lower

writeNew: procedure
  use arg path, bytes, mode
  if SysFileExists(path) then do; say 'kept' path '(exists)'; return; end
  opts = .AtomicFileOptions~new; opts~mode = mode
  r = .AtomicFile~new~replace(path, bytes, opts)
  if \(r~ok & r~published) then raise syntax 93.900 array('cannot write' path':' r~errorMessage)
  say 'wrote' path
  return

::requires 'Xtpd.cls'
::requires 'AtomicFile.cls'
