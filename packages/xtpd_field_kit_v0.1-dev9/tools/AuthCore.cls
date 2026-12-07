/* AuthCore.cls -- shared parts of the grid Auth: the signed-request envelope, checks,
 * file and socket helpers, and logging.  Grid plan v0.11, milestone G4.
 * Architecture: Tom Dyer (24 Nov 2026): the shell never holds the key; a su-locked
 * account does the signing, by one means; a request is signed for n (a count and a
 * time window), sent, and run under the Auth's delegate on the target; no delegate
 * there, no run; signing is sufficient, so a receiving host does not ask the
 * authority per request; one lockout point.
 * Coding: Claude (Fable 5.2), 7 December 2026.
 *
 * The envelope, one canonical line of nine fields joined by "|":
 *   NSRUN/1 | AUTH | KEYID | GRANT | SEQ | FROM | TO | NOTAFTER | SHA256
 * AUTH      the Auth's name                 KEYID  first 16 hex digits of its public key
 * GRANT     the grant the signer counted this request against (16 hex)
 * SEQ       the request's number within the grant, from 1; a receiver takes each once
 * FROM, TO  node names; a receiver runs only requests addressed TO itself
 * NOTAFTER  UTC seconds since 1970; the signer gives each request 60 seconds
 * SHA256    of the script the request carries
 * The signature is Ed25519 (crypto.cls, checked against RFC 8032 test 1) over that line. */
::requires 'crypto.cls'
::requires 'LoggingCore.cls'
::requires 'AtomicFile.cls'
::requires 'unixsocket.cls'

::routine authHex public                       /* lowercase hex of exactly n digits? */
  use strict arg s, n
  return s~length == n & s~verify('0123456789abcdef') == 0

::routine authName public                      /* a node, Auth or user name */
  use strict arg s
  return s~length >= 1 & s~length <= 32 & s~verify('abcdefghijklmnopqrstuvwxyz0123456789._-') == 0 & s~left(1)~verify('abcdefghijklmnopqrstuvwxyz0123456789') == 0

::routine authCount public                     /* a whole number from 1, at most 18 digits */
  use strict arg s
  return s~length >= 1 & s~length <= 18 & s~verify('0123456789') == 0 & s~left(1) \== '0'

::routine authNow public                       /* UTC seconds since 1970 */
  return time('T')

::routine authUtc public
  use strict arg t
  if \authCount(t) then return '-'
  return .DateTime~fromTicks(t)~utcIsoDate~left(19)'Z'

::routine authSha256 public
  use strict arg bytes
  return .SHA256~new(bytes)~digest~lower

::routine authRandomHex public                 /* n random bytes as hex; a transient stream has no position */
  use strict arg n
  s = .stream~new('/dev/urandom'); s~open('read'); b = s~charin(, n); s~close
  if b~length \= n then raise syntax 93.900 array('no random bytes')
  return b~c2x~lower

::routine authLines public                     /* a file's lines; none if it is missing; refuses a link */
  use strict arg path
  out = .array~new
  if \SysFileExists(path) then return out
  if SysIsFileLink(path) then raise syntax 93.900 array('refusing a symbolic link:' path)
  s = .stream~new(path); s~open('read')
  do forever
    l = s~linein
    if s~state \= 'READY' then leave
    out~append(l)
  end
  s~close
  return out

::routine authWrite public                     /* atomic replace; mode is decimal (384 = 0600, 420 = 0644) */
  use strict arg path, text, mode
  opts = .AtomicFileOptions~new; opts~mode = mode
  r = .AtomicFile~new~replace(path, text, opts)
  if \(r~ok & r~published) then raise syntax 93.900 array('cannot write' path':' r~errorMessage)
  return .true

::routine authStat public                      /* "MODE OWNER" of a path, or "" */
  use strict arg path
  address system 'stat -c "%a %U"' path '2>/dev/null' with output stem m.
  if m.0 < 1 then return ''
  return m.1~strip

/* One request line to a unix socket, one answer line back.  Used for the signer. */
::routine authAsk public
  use strict arg sockPath, line
  conn = .UnixSocket~new('SOCK_STREAM')
  if conn~connect(.UnixAddress~pathname(sockPath)) \= 0 then return 'ERR NO_SIGNER cannot reach' sockPath':' conn~errorText
  conn~sendAll(line || '0a'x)
  answer = ''
  do 400 while answer~pos('0a'x) = 0
    m = conn~recvMessage(4096, 0)
    if m == .nil then leave
    if m~data == '' then leave
    answer = answer || m~data
  end
  conn~close
  parse var answer answer '0a'x .
  if answer == '' then return 'ERR NO_ANSWER the signer closed without answering'
  return answer

/* A lock made of a directory: mkdir is atomic.  Waits up to about 20 s; a lock older
 * than a minute belongs to a dead process and is taken over. */
::routine authLock public
  use strict arg dir
  do i = 1 to 200
    if SysMkDir(dir, 448) == 0 then return .true
    if i // 50 == 0 then do
      address system 'find' dir '-maxdepth 0 -mmin +1 2>/dev/null' with output stem old.
      if old.0 > 0 then call SysRmDir dir
    end
    call SysSleep 0.1
  end
  return .false

::routine authUnlock public
  use strict arg dir
  call SysRmDir dir
  return .true

/* ------------------------------------------------------------------ envelope -- */
::class AuthEnvelope public
::attribute canonical get
::attribute auth get
::attribute keyId get
::attribute grant get
::attribute seq get
::attribute from get
::attribute to get
::attribute notAfter get
::attribute sha256 get
::method build class                          /* the signer's side */
  use strict arg auth, keyId, grant, seq, from, to, notAfter, sha256
  return self~new('NSRUN/1|'auth'|'keyId'|'grant'|'seq'|'from'|'to'|'notAfter'|'sha256)
::method init                                 /* raises on anything that is not exactly an envelope */
  expose canonical auth keyId grant seq from to notAfter sha256
  use strict arg canonical
  if canonical~length > 400 then raise syntax 93.900 array('MALFORMED envelope too long')
  f = canonical~makeArray('|')
  if f~items \= 9 | canonical~countStr('|') \= 8 then raise syntax 93.900 array('MALFORMED envelope needs nine fields')
  if f[1] \== 'NSRUN/1' then raise syntax 93.900 array('MALFORMED not an NSRUN/1 envelope')
  auth = f[2]; keyId = f[3]; grant = f[4]; seq = f[5]; from = f[6]; to = f[7]; notAfter = f[8]; sha256 = f[9]
  if \authName(auth) | \authName(from) | \authName(to) then raise syntax 93.900 array('MALFORMED bad name in the envelope')
  if \authHex(keyId, 16) | \authHex(grant, 16) | \authHex(sha256, 64) then raise syntax 93.900 array('MALFORMED bad hex field in the envelope')
  if \authCount(seq) | \authCount(notAfter) then raise syntax 93.900 array('MALFORMED bad number in the envelope')

/* ----------------------------------------------------------------------- log -- */
/* The estate's logging framework: one rule at DEBUG, a file target and stderr. */
::class AuthLog public
::method init
  expose log
  use strict arg name, path
  service = .LogService~new(name)
  service~addTarget(.AuthFileTarget~new('events', path))
  service~addTarget(.AuthStderrTarget~new('journal', name))
  rule = .LogRule~new(name'-all', name, 'AuthLog', 'RUN', .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .nil, .array~of('events', 'journal'), .array~new)
  service~addRule(rule)
  log = service~loggerFor(self, 'RUN', .array~new, 'INTERNAL')
::method emit private
  expose log
  use strict arg level, text
  if log == .nil then return
  log~log(log~send(level), .AuthEvent~new(text))
::method info;  use strict arg text; self~emit('INFO', text)
::method warn;  use strict arg text; self~emit('WARN', text)

::class AuthEvent
::method init
  expose text
  use strict arg text
::method string
  expose text
  return text
::method makeString
  expose text
  return text

::class AuthFileTarget
::attribute name get
::method init
  expose name path
  use strict arg name, path
::method scope
  return 'INTERNAL'
::method accept
  expose path
  use strict arg event
  signal on syntax name lost                  /* a log that cannot be written never stops a refusal */
  call lineout path, .DateTime~new~utcIsoDate~left(19)'Z' left(event~levelName, 5) event~payload~string
  call lineout path
lost:
  return .true

::class AuthStderrTarget
::attribute name get
::method init
  expose name tag
  use strict arg name, tag
::method scope
  return 'INTERNAL'
::method accept
  expose tag
  use strict arg event
  .error~lineout('['tag']' left(event~levelName, 5) event~payload~string)
  return .true

/* epoch seconds have 10 digits: the default of 9 would round them */
::options digits 20
