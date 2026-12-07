/* auth_sign.rex -- the Auth's signer: one request line in, one answer line out, then it ends.
 * Grid plan v0.11, G4.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 7 December 2026.
 *
 * It is the one means by which anything is signed.  systemd runs it for each connection
 * to /run/rexxos-auth/sign.sock (Accept=yes) as the locked account rexxos-auth, the only
 * account that can read the key.  A caller needs group rexxos-authuse (or root) to connect.
 *   kit-rexx auth_sign.rex [--dir DIR] [--ttl SECONDS] NODE
 * DIR (default /var/lib/rexxos-auth) holds: auth.key (NAME KEYID SEED, mode 600), auth.pub,
 * grant, LOCKED (present = locked), sign.log.  NODE is this node's name, signed as FROM.
 * Requests:
 *   STATUS                    OK auth NAME key KEYID node NODE locked yes|no grant ...
 *   PUB                       OK NAME KEYID PUBLICKEY          (public; safe to print)
 *   GRANT N SECONDS HOLDER    OK GRANT ID N UNTIL    take the Auth for N requests and SECONDS,
 *                             whichever ends first.  One holder at a time: request-and-lock.
 *   SIGN ID TO SHA256         OK ENVELOPE SIGNATURE  count one request against grant ID and
 *                             sign it for node TO and the script with that SHA-256.
 *   RELEASE ID                OK RELEASED            give the Auth back early.
 * Refusals are "ERR CODE text": LOCKED, HELD, NO_GRANT, GRANT_EXPIRED, GRANT_SPENT, BAD_REQUEST,
 * NO_KEY, BUSY.  A locked Auth signs nothing and grants nothing: that is the lockout point.
 * It never sees a script, only its hash, and never prints or logs the key. */
parse arg args
dir = '/var/lib/rexxos-auth'; ttl = 60
do while args~word(1)~left(2) == '--'
  parse var args opt val args
  select
    when opt == '--dir' then dir = val
    when opt == '--ttl' & authCount(val) then ttl = val
    otherwise do; say 'ERR BAD_REQUEST unknown option' opt; exit 2; end
  end
end
node = args~strip
if \authName(node) then do; say 'ERR BAD_REQUEST the signer needs this node''s name'; exit 2; end
signal on syntax name broken
log = .AuthLog~new('auth-sign', dir'/sign.log')
line = linein()~strip
if line~length > 256 then call refuse 'BAD_REQUEST', 'request too long'
parse var line verb a b c extra
key = authLines(dir'/auth.key')
if key~items < 1 then call refuse 'NO_KEY', 'this node has no Auth key'
parse value key[1] with name keyId seed .
if \authName(name) | \authHex(keyId, 16) | \authHex(seed, 64) then call refuse 'NO_KEY', 'the key file is not valid'
locked = SysFileExists(dir'/LOCKED')
if \authLock(dir'/.busy') then call refuse 'BUSY', 'another request holds the signer'
held = .true
now = authNow()
parse value grantLine(dir) with gId gLeft gUntil gSeq gHolder .
live = gId \== '' & gUntil > now & gLeft > 0
select
  when verb == 'STATUS' & a == '' then do
    if live then g = 'grant held holder' gHolder 'remaining' gLeft 'until' authUtc(gUntil)
    else g = 'grant none'
    call answer 'OK auth' name 'key' keyId 'node' node 'locked' word('no yes', locked + 1) g
  end
  when verb == 'PUB' & a == '' then do
    pub = authLines(dir'/auth.pub')
    if pub~items < 1 then call refuse 'NO_KEY', 'no public key file'
    call answer 'OK' pub[1]~strip
  end
  when verb == 'GRANT' & extra == '' then do
    if locked then call refuse 'LOCKED', 'the Auth is locked'
    if \authCount(a) | \authCount(b) | \authName(c) then call refuse 'BAD_REQUEST', 'GRANT N SECONDS HOLDER'
    if a > 1000 | b > 86400 then call refuse 'BAD_REQUEST', 'at most 1000 requests and 86400 seconds'
    if live then call refuse 'HELD', 'held by' gHolder 'until' authUtc(gUntil)
    id = authRandomHex(8)
    call authWrite dir'/grant', id a (now + b) 0 c || '0a'x, 384
    log~info('GRANT' id 'n' a 'seconds' b 'holder' c)
    call answer 'OK GRANT' id a authUtc(now + b)
  end
  when verb == 'RELEASE' & b == '' then do
    if gId == '' | a \== gId then call refuse 'NO_GRANT', 'no such grant'
    call SysFileDelete dir'/grant'
    log~info('RELEASE' gId 'unused' gLeft)
    call answer 'OK RELEASED'
  end
  when verb == 'SIGN' & extra == '' then do
    if locked then call refuse 'LOCKED', 'the Auth is locked'
    if \authHex(a, 16) | \authName(b) | \authHex(c, 64) then call refuse 'BAD_REQUEST', 'SIGN GRANT TO SHA256'
    if gId == '' | a \== gId then call refuse 'NO_GRANT', 'no such grant'
    if gUntil <= now then call refuse 'GRANT_EXPIRED', 'the grant ended' authUtc(gUntil)
    if gLeft < 1 then call refuse 'GRANT_SPENT', 'the grant''s requests are used up'
    seq = gSeq + 1
    /* counted before it is signed: a crash here loses a number, it never reuses one */
    call authWrite dir'/grant', gId (gLeft - 1) gUntil seq gHolder || '0a'x, 384
    env = .AuthEnvelope~build(name, keyId, gId, seq, node, b, now + ttl, c)
    sig = .Ed25519~sign(env~canonical, seed)~string~lower
    drop seed
    if \authHex(sig, 128) then call refuse 'NO_KEY', 'signing failed'
    log~info('SIGNED grant' gId 'seq' seq 'to' b 'sha256' c 'left' (gLeft - 1))
    call answer 'OK' env~canonical sig
  end
  otherwise call refuse 'BAD_REQUEST', 'STATUS | PUB | GRANT N SECONDS HOLDER | SIGN GRANT TO SHA256 | RELEASE GRANT'
end
exit 0

grantLine: procedure
  use arg dir
  l = authLines(dir'/grant')
  if l~items < 1 then return ''
  parse value l[1] with id left until seq holder .
  if \authHex(id, 16) | \datatype(left, 'W') | \authCount(until) | \datatype(seq, 'W') | \authName(holder) then return ''
  return id left until seq holder

answer:
  parse arg text
  if held then call authUnlock dir'/.busy'
  say text
  exit 0

refuse:
  parse arg code, text
  if symbol('HELD') == 'VAR' then if held then call authUnlock dir'/.busy'
  if symbol('LOG') == 'VAR' then log~warn('REFUSED' code text '(request:' verb')')
  say 'ERR' code text
  exit 1

broken:
  if symbol('HELD') == 'VAR' then if held then call authUnlock dir'/.busy'
  say 'ERR BAD_REQUEST' condition('O')['ADDITIONAL']~makeString~left(120)~strip
  exit 1

::requires 'AuthCore.cls'

/* epoch seconds have 10 digits: the default of 9 would round them */
::options digits 20
