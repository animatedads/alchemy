/* nsh_remote.rex -- sends a signed ooRexx script to run on another node (newshell.run).
 * Grid plan v0.11, G4.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
 *   kit-rexx nsh_remote.rex [--socket XTPD] [--auth-socket SIGNER] [--grant-file F] VERB ...
 * Defaults: --socket /run/xtpd/xtpd.sock  --auth-socket /run/rexxos-auth/sign.sock
 *           --grant-file $HOME/.rexxos-grant
 * It holds no key.  It asks the signer (the locked account) through the signer's socket:
 *   status                     the Auth's state, from the signer
 *   grant N SECONDS            take the Auth for N requests and SECONDS; keeps the grant id
 *                              in the grant file (mode 600)
 *   release                    give the Auth back
 *   run PEER FILE [--save F]   sign FILE's script for PEER, send it, print what it printed.
 *                              --save keeps the exact request line in F (for a replay test).
 *   resend PEER F              send a saved request line again, unchanged
 *   unsigned PEER FILE         send FILE with no signature (it must be refused)
 * Ends "PASS newshell.run PEER ..." (exit 0) only if the far end ran it and it ended rc 0;
 * otherwise "FAIL newshell.run PEER: reason" (exit 1). */
parse arg args
sock = '/run/xtpd/xtpd.sock'; authSock = '/run/rexxos-auth/sign.sock'
grantFile = value('HOME', , 'ENVIRONMENT')'/.rexxos-grant'
do while args~word(1)~left(2) == '--'
  parse var args opt val args
  select
    when opt == '--socket' then sock = val
    when opt == '--auth-socket' then authSock = val
    when opt == '--grant-file' then grantFile = val
    otherwise do; say 'FAIL unknown option' opt; exit 2; end
  end
end
parse var args verb a b c d extra
signal on syntax name broken
select
  when verb == 'status' & a == '' then do
    answer = authAsk(authSock, 'STATUS')
    say answer
    exit answer~word(1) \== 'OK'
  end
  when verb == 'grant' & authCount(a) & authCount(b) & c == '' then do
    holder = userName()
    answer = authAsk(authSock, 'GRANT' a b holder)
    if answer~subWord(1, 2) \== 'OK GRANT' then do; say 'FAIL grant:' answer; exit 1; end
    address system 'install -m 600 /dev/null' grantFile
    call authWrite grantFile, answer~word(3) || '0a'x, 384
    say 'PASS grant:' answer~word(4) 'requests until' answer~word(5) '(holder' holder')'
  end
  when verb == 'release' & a == '' then do
    answer = authAsk(authSock, 'RELEASE' grantId(grantFile))
    call SysFileDelete grantFile
    if answer \== 'OK RELEASED' then do; say 'FAIL release:' answer; exit 1; end
    say 'PASS release'
  end
  when verb == 'run' & authName(a) & b \== '' & (c == '' | (c == '--save' & d \== '' & extra == '')) then do
    script = readFile(b)
    answer = authAsk(authSock, 'SIGN' grantId(grantFile) a authSha256(script))
    if answer~word(1) \== 'OK' then do; say 'FAIL newshell.run' a': the signer refused:' answer; exit 1; end
    line = 'RUN' answer~word(2) answer~word(3) script~c2x~lower
    if c == '--save' then do
      address system 'install -m 600 /dev/null' d
      call authWrite d, line || '0a'x, 384
    end
    call send sock, a, line
  end
  when verb == 'resend' & authName(a) & b \== '' & c == '' then do
    l = authLines(b)
    if l~items < 1 then do; say 'FAIL no saved request in' b; exit 1; end
    call send sock, a, l[1]
  end
  when verb == 'unsigned' & authName(a) & b \== '' & c == '' then do
    script = readFile(b)
    env = .AuthEnvelope~build('grid', '0'~copies(16), '0'~copies(16), 1, 'nobody', a, authNow() + 60, authSha256(script))
    call send sock, a, 'RUN' env~canonical '-' script~c2x~lower
  end
  otherwise
    say 'usage: nsh_remote.rex [--socket P] [--auth-socket P] [--grant-file F] status | grant N SECONDS | release | run PEER FILE [--save F] | resend PEER F | unsigned PEER FILE'
    exit 2
end
exit 0

broken:
  say 'FAIL' condition('O')['ADDITIONAL']~makeString
  exit 1

userName: procedure
  address system 'id -un' with output stem u.
  if u.0 < 1 then return 'unknown'
  if authName(u.1~strip) then return u.1~strip
  return 'unknown'

grantId: procedure
  use arg file
  l = authLines(file)
  if l~items < 1 then do; say 'FAIL no grant: run "grant N SECONDS" first'; exit 1; end
  return l[1]~strip

readFile: procedure
  use arg path
  if \SysFileExists(path) then do; say 'FAIL no such file:' path; exit 1; end
  s = .stream~new(path); s~open('read')
  bytes = ''
  if s~chars > 0 then bytes = s~charin(1, s~chars)
  s~close
  if bytes~length < 1 | bytes~length > 32768 then do; say 'FAIL the script must be 1 to 32768 bytes'; exit 1; end
  return bytes

/* opens newshell.run on PEER through the local xtpd, sends the line, prints the answer */
send: procedure
  use arg sock, peer, line
  conn = .UnixSocket~new('SOCK_STREAM')
  if conn~connect(.UnixAddress~pathname(sock)) \= 0 then call bad peer, 'cannot reach xtpd at' sock':' conn~errorText
  conn~sendAll('OPEN newshell.run' peer || '0a'x)
  msg = conn~recvMessage(512, 1)
  if msg == .nil then call bad peer, 'no answer from xtpd:' conn~errorText
  if msg~descriptors~items = 0 then do
    parse value msg~data with answer '0a'x .
    call bad peer, answer
  end
  conn~close
  h = msg~descriptors[1]~transferHandle
  if h == .nil then call bad peer, 'could not take the session descriptor'
  s = .UnixSocket~fromHandle(h)
  start = time('E')
  s~sendAll(line || '0a'x)
  answer = ''
  do while answer~length < 4194304
    m = s~recvMessage(65536, 0)
    if m == .nil then leave
    if m~data == '' then leave
    answer = answer || m~data
  end
  s~close
  if answer == '' then call bad peer, 'the session closed with no answer'
  lines = answer~strip('T', '0a'x)~makeArray('0a'x)
  do l over lines; say l; end
  if lines[lines~items] \== 'END ok' then call bad peer, 'the far end did not end with END ok'
  say 'PASS newshell.run' peer '('lines~items 'lines,' format(time('E') - start, , 2)'s)'
  return

bad:
  parse arg peer, why
  say 'FAIL newshell.run' peer':' why
  exit 1

::requires 'AuthCore.cls'

/* epoch seconds have 10 digits: the default of 9 would round them */
::options digits 20
