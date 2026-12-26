/* auth_admin.rex -- sets up and controls the grid Auth on one node, one verb per run (root).
 * Grid plan v0.11, G4.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
 *   kit-rexx auth_admin.rex [--dir DIR] [--etc DIR] [--state DIR] [--units DIR] VERB ...
 * Defaults: --dir /var/lib/rexxos-auth  --etc /etc/rexxos/auth  --state /var/lib/rexxos/auth-seen
 *           --units /etc/systemd/system
 * On the node that signs:
 *   setup-signer NODE   the locked account rexxos-auth, the group rexxos-authuse, DIR (700),
 *                       and the systemd socket and service that run auth_sign.rex.  No key.
 *   init NAME           makes the Auth's Ed25519 key in DIR, mode 600, owned by rexxos-auth.
 *                       KEY MATERIAL: needs Tom's direct approval.  Refuses if a key exists.
 *                       Prints the public line only.
 *   pub                 prints the public line: NAME KEYID PUBLICKEY.
 *   start               enables and starts the signer socket (needs systemd and a key).
 *   lock | unlock       the one lockout point: a locked Auth signs and grants nothing.
 *   revoke-grant        ends the current grant now (for a holder that lost its grant id).
 * On a node that takes signed requests:
 *   setup-host          the unprivileged account rexxos-run, ETC (755) and STATE (700).
 *   trust NAME KEYID PUBLICKEY   records the Auth's public key in ETC/NAME.pub.
 *                       Refuses to replace a different key.
 *   delegate NAME USER  requests signed by NAME run here as USER.  Never root.
 *   undelegate NAME     takes the delegate away: requests signed by NAME are refused here.
 * Anywhere:  show       what is set up here.  Never prints a key.
 * Every verb checks before it changes, says what it did, and ends PASS or FAIL. */
parse arg args
dir = '/var/lib/rexxos-auth'; etc = '/etc/rexxos/auth'; state = '/var/lib/rexxos/auth-seen'; units = '/etc/systemd/system'
do while args~word(1)~left(2) == '--'
  parse var args opt val args
  select
    when opt == '--dir' then dir = val
    when opt == '--etc' then etc = val
    when opt == '--state' then state = val
    when opt == '--units' then units = val
    otherwise do; say 'FAIL unknown option' opt; exit 2; end
  end
end
parse var args verb a b c extra
kit = .File~new(.File~new(.context~package~name)~parent)~parent
signal on syntax name broken
select
  when verb == 'setup-signer' & authName(a) & b == '' then call setupSigner a
  when verb == 'init' & authName(a) & b == '' then call init a
  when verb == 'pub' & a == '' then call pub
  when verb == 'start' & a == '' then call start
  when verb == 'lock' & a == '' then call lock .true
  when verb == 'unlock' & a == '' then call lock .false
  when verb == 'revoke-grant' & a == '' then call revoke
  when verb == 'setup-host' & a == '' then call setupHost
  when verb == 'trust' & extra == '' then call trust a, b, c
  when verb == 'delegate' & c == '' then call delegate a, b
  when verb == 'undelegate' & b == '' then call delegate a, ''
  when verb == 'show' & a == '' then call show
  otherwise
    say 'usage: auth_admin.rex [--dir D] [--etc D] [--state D] [--units D] setup-signer NODE | init NAME | pub | start | lock | unlock | revoke-grant | setup-host | trust NAME KEYID PUBLICKEY | delegate NAME USER | undelegate NAME | show'
    exit 2
end
exit 0

broken:
  say 'FAIL' condition('O')['ADDITIONAL']~makeString
  exit 9

/* ------------------------------------------------------------------ signer -- */
setupSigner: procedure expose dir units kit
  use arg node
  call account 'rexxos-auth', dir
  if sh('getent group rexxos-authuse >/dev/null') \= 0 then do
    if sh('groupadd -r rexxos-authuse') \= 0 then call fail 'cannot make group rexxos-authuse'
    say 'made group rexxos-authuse'
  end
  if \SysIsFileDirectory(dir) then do
    if sh('install -d -m 700 -o rexxos-auth -g rexxos-auth' dir) \= 0 then call fail 'cannot make' dir
    say 'made' dir
  end
  if authStat(dir) \== '700 rexxos-auth' then do
    if sh('chown rexxos-auth:rexxos-auth' dir '&& chmod 700' dir) \= 0 then call fail 'cannot set' dir 'to 700 rexxos-auth'
    say 'set' dir 'to 700 rexxos-auth'
  end
  nl = '0a'x
  socket = '[Unit]' || nl || 'Description=RexxOS Auth: the signer socket (grid plan G4)' || nl || -
    '[Socket]' || nl || 'ListenStream=/run/rexxos-auth/sign.sock' || nl || 'SocketUser=root' || nl || -
    'SocketGroup=rexxos-authuse' || nl || 'SocketMode=0660' || nl || 'DirectoryMode=0755' || nl || -
    'Accept=yes' || nl || 'MaxConnections=8' || nl || '[Install]' || nl || 'WantedBy=sockets.target' || nl
  service = '[Unit]' || nl || 'Description=RexxOS Auth: one signer request (grid plan G4)' || nl || -
    '[Service]' || nl || 'User=rexxos-auth' || nl || 'Group=rexxos-auth' || nl || -
    'StandardInput=socket' || nl || 'StandardOutput=socket' || nl || 'StandardError=journal' || nl || -
    'ExecStart='kit'/bin/kit-rexx' kit'/bin/auth_sign.rex' node || nl || -
    'NoNewPrivileges=yes' || nl || 'PrivateTmp=yes' || nl || 'ProtectHome=yes' || nl || 'TimeoutStopSec=30' || nl
  changed = unit(units'/rexxos-auth.socket', socket) + unit(units'/rexxos-auth@.service', service)
  if changed > 0 & SysIsFileDirectory('/run/systemd/system') & units == '/etc/systemd/system' then call sh 'systemctl daemon-reload'
  say 'PASS setup-signer' node': account rexxos-auth (locked), group rexxos-authuse,' dir', units. No key made.'
  return

unit: procedure
  use arg path, text
  old = authLines(path)~makeString('L', '0a'x)
  if old || '0a'x == text then return 0
  call authWrite path, text, 420
  say 'wrote' path
  return 1

init: procedure expose dir
  use arg name
  if authStat(dir) \== '700 rexxos-auth' then call fail dir 'is not set up (run setup-signer first)'
  if SysFileExists(dir'/auth.key') then call fail 'this node already has an Auth key; init never replaces one'
  seed = authRandomHex(32)
  kp = .Ed25519~keypair(seed)
  pubHex = kp['public']~string~strip~lower
  if \authHex(pubHex, 64) then call fail 'key generation failed'
  /* self-test before anything is kept: sign and verify with the new pair */
  if .Ed25519~verify('rexxos-auth self-test', .Ed25519~sign('rexxos-auth self-test', seed), pubHex) \== 1 then call fail 'the new key failed its self-test'
  keyId = pubHex~left(16)
  if sh('install -m 600 -o rexxos-auth -g rexxos-auth /dev/null' dir'/auth.key') \= 0 then call fail 'cannot make' dir'/auth.key'
  s = .stream~new(dir'/auth.key'); s~open('write replace'); s~lineout(name keyId seed); s~close
  drop seed kp
  if authStat(dir'/auth.key') \== '600 rexxos-auth' then call fail dir'/auth.key is not 600 rexxos-auth'
  call authWrite dir'/auth.pub', name keyId pubHex || '0a'x, 420
  call sh 'chown rexxos-auth:rexxos-auth' dir'/auth.pub'
  say 'PUBLIC' name keyId pubHex
  say 'PASS init: Auth' name 'key' keyId 'made in' dir '(private key mode 600, owner rexxos-auth, never printed)'
  return

pub: procedure expose dir
  l = authLines(dir'/auth.pub')
  if l~items < 1 then call fail 'no Auth key here'
  say 'PUBLIC' l[1]~strip
  say 'PASS pub'
  return

start: procedure expose dir
  if \SysFileExists(dir'/auth.key') then call fail 'no Auth key here: init first (needs Tom''s direct approval)'
  if \SysIsFileDirectory('/run/systemd/system') then call fail 'no systemd here'
  if sh('systemctl enable --now rexxos-auth.socket') \= 0 then call fail 'cannot start rexxos-auth.socket'
  say 'PASS start: rexxos-auth.socket is enabled and listening'
  return

lock: procedure expose dir
  use arg on
  if \SysIsFileDirectory(dir) then call fail 'no signer here'
  if on then do
    if \SysFileExists(dir'/LOCKED') then call authWrite dir'/LOCKED', 'locked' authUtc(authNow()) || '0a'x, 420
    say 'PASS lock: the Auth is LOCKED. It signs nothing and grants nothing until unlock.'
  end
  else do
    call SysFileDelete dir'/LOCKED'
    if SysFileExists(dir'/LOCKED') then call fail 'cannot remove' dir'/LOCKED'
    say 'PASS unlock: the Auth signs again'
  end
  return

revoke: procedure expose dir
  if \SysIsFileDirectory(dir) then call fail 'no signer here'
  call SysFileDelete dir'/grant'
  if SysFileExists(dir'/grant') then call fail 'cannot remove' dir'/grant'
  say 'PASS revoke-grant: no grant is held'
  return

/* -------------------------------------------------------------------- host -- */
setupHost: procedure expose etc state
  call account 'rexxos-run', '/nonexistent'
  if \SysIsFileDirectory(etc) then do
    if sh('install -d -m 755' etc) \= 0 then call fail 'cannot make' etc
    say 'made' etc
  end
  if \SysIsFileDirectory(state) then do
    if sh('install -d -m 700' state) \= 0 then call fail 'cannot make' state
    say 'made' state
  end
  say 'PASS setup-host: account rexxos-run (locked, no shell),' etc',' state
  return

trust: procedure expose etc
  use arg name, keyId, pubHex
  if \authName(name) | \authHex(keyId, 16) | \authHex(pubHex, 64) | pubHex~left(16) \== keyId then call fail 'trust NAME KEYID PUBLICKEY (KEYID is the first 16 digits of PUBLICKEY)'
  if \SysIsFileDirectory(etc) then call fail etc 'is missing (run setup-host first)'
  new = name keyId pubHex
  old = authLines(etc'/'name'.pub')
  if old~items > 0 then do
    if old[1]~strip == new then do; say 'PASS trust: already trusted, nothing changed'; return; end
    call fail 'a different key is already trusted for' name'; remove' etc'/'name'.pub by hand to replace it'
  end
  call authWrite etc'/'name'.pub', new || '0a'x, 420
  say 'PASS trust: Auth' name 'key' keyId
  return

delegate: procedure expose etc
  use arg name, user
  if \authName(name) then call fail 'delegate NAME USER'
  if \SysIsFileDirectory(etc) then call fail etc 'is missing (run setup-host first)'
  if user \== '' then do
    if \authName(user) then call fail 'bad user name'
    address system 'id -u' user '2>/dev/null' with output stem u.
    if u.0 < 1 then call fail 'no such user:' user
    if u.1~strip == 0 then call fail 'the delegate is never root'
  end
  out = ''
  do l over authLines(etc'/delegates')
    if l~word(1) \== name & l~strip \== '' then out = out || l || '0a'x
  end
  if user \== '' then out = out || name user || '0a'x
  call authWrite etc'/delegates', out, 420
  if user == '' then say 'PASS undelegate:' name 'has no delegate here; its requests are refused'
  else say 'PASS delegate: requests signed by' name 'run here as' user
  return

show: procedure expose dir etc
  say '-- signer' dir
  if SysFileExists(dir'/auth.pub') then do
    say '   ' authLines(dir'/auth.pub')[1]
    say '    key file:' authStat(dir'/auth.key')
    say '    locked:' word('no yes', SysFileExists(dir'/LOCKED') + 1)
  end
  else say '    none'
  say '-- trusted here' etc
  call SysFileTree etc'/*.pub', 'f.', 'FO'
  do i = 1 to f.0; say '   ' authLines(f.i)[1]; end
  say '-- delegates'
  do l over authLines(etc'/delegates'); say '   ' l; end
  say 'PASS show'
  return

/* ----------------------------------------------------------------- helpers -- */
/* a system account nobody can log in to: no password (locked), no shell */
account: procedure
  use arg user, home
  if sh('getent passwd' user '>/dev/null') = 0 then return
  nologin = '/usr/sbin/nologin'
  if \SysFileExists(nologin) then nologin = '/sbin/nologin'
  if sh('useradd -r -M -d' home '-s' nologin user) \= 0 then call fail 'cannot make account' user
  call sh 'usermod -L' user
  say 'made account' user '(locked, shell' nologin')'
  return

sh: procedure
  parse arg command
  address system command with output stem o. error stem e.
  return rc

fail:
  parse arg text
  say 'FAIL' text
  exit 1

::requires 'AuthCore.cls'

/* epoch seconds have 10 digits: the default of 9 would round them */
::options digits 20
