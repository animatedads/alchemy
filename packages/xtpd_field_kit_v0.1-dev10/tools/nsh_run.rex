/* nsh_run.rex -- the newshell.run XTP hook: runs one signed ooRexx script as the Auth's delegate.
 * Grid plan v0.11, G4.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
 *
 * xtpd runs it (as root) with the session on stdin and stdout, after xtpd has admitted the
 * session (registered service, known peer, service key).  In services.txt:
 *   newshell.run management encrypt exec KIT/bin/kit-rexx KIT/bin/nsh_run.rex NODE [--etc D] [--state D] [--log F] [--oorexx D]
 * Defaults: --etc /etc/rexxos/auth, --state /var/lib/rexxos/auth-seen, --log /var/log/rexxos-run.log.
 * Scripts run with the node deployer's ooRexx (/opt/rexxos/oorexx) where the node has it, else with
 * the kit's own; --oorexx names one outright.
 * One request line:   RUN ENVELOPE SIGNATURE SCRIPTHEX
 * It runs the script only if every check passes, in this order:
 *   the line is well formed; the Auth is trusted here (ETC/AUTH.pub) under that key id;
 *   the script matches the envelope's SHA-256; the Ed25519 signature verifies;
 *   the envelope is addressed TO this node; it has not expired and is not dated too far ahead;
 *   its (grant, seq) was never taken here before; the Auth has a delegate here that is not root.
 * It does not ask the signer: the signature is sufficient (Tom Dyer's ruling).
 * Then: the script is written to a root-owned folder the delegate can only read, and run as the
 * delegate with an empty environment, no extra groups and a 60 second limit.  Output comes
 * back through a pipe (never a file the delegate could swap), capped at 256 KB.
 * Answer:  ACCEPTED ...   the output   rc N   END ok        (END error if rc is not 0)
 *     or:  REFUSED CODE text            END error
 * Every acceptance and refusal is logged with auth, grant, seq, from and sha256; never the script.
 * Limit: xtpd does not tell a hook which peer opened the session, so FROM is what the Auth
 * signed, not checked against the session. */
parse arg node rest
etc = '/etc/rexxos/auth'; state = '/var/lib/rexxos/auth-seen'; logPath = '/var/log/rexxos-run.log'; oorexx = ''
do while rest~word(1)~left(2) == '--'
  parse var rest opt val rest
  select
    when opt == '--etc' then etc = val
    when opt == '--state' then state = val
    when opt == '--log' then logPath = val
    when opt == '--oorexx' then oorexx = val
    otherwise nop
  end
end
kit = .File~new(.File~new(.context~package~name)~parent)~parent
log = .AuthLog~new('nsh-run', logPath)
tag = '-'
signal on syntax name broken
line = linein()
now = authNow()                          /* the time the request arrived: checking the signature takes
                                            seconds on a small node and must not use up its lifetime */
if line~length > 70000 then call refuse 'SCRIPT_TOO_BIG', 'the request is over 70000 bytes'
parse var line verb canonical sig hex extra
if verb \== 'RUN' | hex == '' | extra \== '' then call refuse 'MALFORMED', 'RUN ENVELOPE SIGNATURE SCRIPTHEX'
env = .AuthEnvelope~new(canonical)
tag = 'auth' env~auth 'grant' env~grant 'seq' env~seq 'from' env~from 'sha256' env~sha256
if sig == '-' then call refuse 'UNSIGNED', 'the request carries no signature'
if \authHex(sig, 128) then call refuse 'MALFORMED', 'the signature is not 128 hex digits'
if hex~length // 2 \= 0 | hex~verify('0123456789abcdef') \= 0 then call refuse 'MALFORMED', 'the script is not hex'
pub = authLines(etc'/'env~auth'.pub')
if pub~items < 1 then call refuse 'UNKNOWN_AUTH', 'Auth' env~auth 'is not trusted on' node
parse value pub[1] with pName pKeyId pHex .
if pName \== env~auth | \authHex(pHex, 64) then call refuse 'UNKNOWN_AUTH', 'the trust file for' env~auth 'is not valid'
if pKeyId \== env~keyId then call refuse 'UNKNOWN_KEY', 'key' env~keyId 'is not the trusted key of' env~auth
script = hex~x2c
if authSha256(script) \== env~sha256 then call refuse 'HASH_MISMATCH', 'the script is not the one that was signed'
if .Ed25519~verify(env~canonical, sig, pHex) \== 1 then call refuse 'BAD_SIGNATURE', 'the signature does not verify'
if env~to \== node then call refuse 'WRONG_TARGET', 'signed for' env~to', this is' node
if env~notAfter < now then call refuse 'EXPIRED', 'expired' authUtc(env~notAfter)', now' authUtc(now)
if env~notAfter - now > 300 then call refuse 'TOO_FAR', 'dated more than 300 s ahead:' authUtc(env~notAfter)', now' authUtc(now)
user = ''
do l over authLines(etc'/delegates')
  if l~word(1) == env~auth then user = l~word(2)
end
if user == '' then call refuse 'NO_DELEGATE', 'Auth' env~auth 'has no delegate on' node
address system 'id -u' user '2>/dev/null' with output stem u.
address system 'id -g' user '2>/dev/null' with output stem g.
if \authName(user) | u.0 < 1 | g.0 < 1 then call refuse 'DELEGATE_INVALID', 'delegate' user 'is not an account here'
if u.1~strip == 0 then call refuse 'DELEGATE_INVALID', 'the delegate is never root'
/* taken once: the highest seq seen for this grant is kept; checked and stored under one lock */
if \authLock(state'/.busy') then call refuse 'BUSY', 'cannot take the replay lock'
seenFile = state'/'env~auth'.'env~grant
last = 0
seen = authLines(seenFile)
if seen~items > 0 then if authCount(seen[1]~strip) then last = seen[1]~strip
if env~seq <= last then do
  call authUnlock state'/.busy'
  call refuse 'REPLAY', 'seq' env~seq 'of this grant was already taken here (last' last')'
end
call authWrite seenFile, env~seq || '0a'x, 384
address system 'find' state '-maxdepth 1 -type f -mtime +2 -delete 2>/dev/null'
call authUnlock state'/.busy'

/* run it */
address system 'mktemp -d /tmp/nsh-run.XXXXXXXX' with output stem d.
if d.0 < 1 then call refuse 'RUN_FAILED', 'no run folder'
run = d.1~strip
address system 'chmod 755' run
call authWrite run'/script.rex', script, 420
r = oorexx
if r == '' then r = '/opt/rexxos/oorexx'             /* the node deployer's ooRexx; else the kit's own */
if \SysFileExists(r'/bin/rexx') then r = kit'/oorexx'
if \SysFileExists(r'/bin/rexx') then do
  address system 'rm -rf' run
  call refuse 'RUN_FAILED', 'no ooRexx on' node 'to run the script with'
end
rexxPath = r'/bin'; libPath = r'/lib'
if SysIsFileDirectory('/opt/newshell/src') then do    /* NewShell's classes, where the node has them */
  rexxPath = '/opt/newshell/src:'rexxPath; libPath = '/opt/newshell/lib:'libPath
end
log~info('ACCEPTED' tag 'delegate' user)
say 'ACCEPTED auth' env~auth 'grant' env~grant 'seq' env~seq 'delegate' user 'node' node
start = time('E')
command = '( cd' run '&& timeout -k 5 60 setpriv --reuid='user '--regid='g.1~strip '--clear-groups' -
  'env -i PATH=/usr/bin:/bin HOME=/tmp NODE='node 'REXX_PATH='rexxPath 'LD_LIBRARY_PATH='libPath -
  r'/bin/rexx' run'/script.rex ; echo "__NSH_RC__ $?" ) 2>&1 | head -c 262144'
address system command with output stem o.
address system 'rm -rf' run
code = ''
do i = 1 to o.0
  if i == o.0 & o.i~word(1) == '__NSH_RC__' then code = o.i~word(2)
  else say o.i
end
elapsed = format(time('E') - start, , 2)
if code == '' then do
  log~warn('RAN' tag 'delegate' user 'output over 256 KB, cut' elapsed's')
  say 'REFUSED OUTPUT_CUT the output passed 256 KB and was cut'
  say 'END error'
  exit 1
end
log~info('RAN' tag 'delegate' user 'rc' code elapsed's')
say 'rc' code
if code == 0 then say 'END ok'
else say 'END error'
exit code \== 0

refuse:
  parse arg code, text
  log~warn('REFUSED' code tag '-' text)
  say 'REFUSED' code text
  say 'END error'
  exit 1

broken:
  why = condition('O')['ADDITIONAL']~makeString
  if why~word(1) == 'MALFORMED' then call refuse 'MALFORMED', why~subWord(2)
  call refuse 'RUN_FAILED', why~left(160)~strip

::requires 'AuthCore.cls'

/* epoch seconds have 10 digits: the default of 9 would round them */
::options digits 20
