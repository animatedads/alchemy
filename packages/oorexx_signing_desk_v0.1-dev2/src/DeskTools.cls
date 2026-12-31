/* DeskTools.cls -- small helpers of the signing desk: programs run with their output, file bytes, digests, the log.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 * The file target of the log follows UmiLog.cls and BenchLog.cls (Claude (Opus 5.6)); logging itself is oorexx_logging. */
::class DeskLog public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-31"
::method init
  expose service
  use strict arg path
  service=.LogService~new("signing-desk")
  service~addTarget(.DeskLogFile~new("file", path))
  service~addRule(.LogRule~new("desk", "signing-desk", "DESKLOG", "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
::method note
  expose service
  use strict arg text
  service~loggerFor(self, "NOTE")~log(.Log~INFO, deskPlain(text))
::class DeskLogFile
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled path
  use strict arg name, path
  scopeObject=.Log~normalizeScope("INTERNAL"); scope=scopeObject~disclosure; enabled=.true
::method accept guarded
  expose enabled path scopeObject
  use strict arg event
  if \enabled then return .false
  if \scopeObject~equivalent(event~deliveryScopeObject) then return .false
  s=.stream~new(path)
  if s~open("write append")\=="READY:" then return .false
  s~lineout(deskNow() event~levelName event~payload); s~close
  return .true
::method enable; expose enabled; enabled=.true; return self
::method disable; expose enabled; enabled=.false; return self

/* runs a program: .rc, .lines (its output), .errors.  Words are quoted here, so no name can become a command */
::routine deskRun public
  use strict arg words, folder=""
  cmd=""; do w over words; cmd=cmd deskQuote(w); end
  if folder\=="" then cmd="cd" deskQuote(folder) "&&"cmd
  o=.array~new; e=.array~new
  address system cmd "</dev/null" with output using (o) error using (e)
  d=.directory~new; d["rc"]=rc; d["lines"]=o; d["errors"]=e
  return d
/* the same with this terminal: for ssh-keygen, which asks for the passphrase itself */
::routine deskRunHere public
  use strict arg words
  cmd=""; do w over words; cmd=cmd deskQuote(w); end
  address system cmd
  return rc
::routine deskQuote public
  use strict arg s
  return "'"s~changeStr("'", "'\''")"'"
::routine deskNow public
  return .DateTime~new~toUtcTime~isoDate~left(19)"Z"
::routine deskRead public
  use strict arg f
  s=.stream~new(f); if s~open("read")\=="READY:" then raise syntax 93.900 array("cannot read" f)
  b=s~charin(1, s~chars); s~close
  return b
::routine deskWrite public               /* whole or not at all */
  use strict arg f, b, mode="600"
  t=f".new"; call SysFileDelete t
  s=.stream~new(t); if s~open("write replace")\=="READY:" then raise syntax 93.900 array("cannot write" t)
  ignore=s~charout(b); s~close
  r=deskRun(.array~of("chmod", mode, t)); if r["rc"]==0 then r=deskRun(.array~of("mv", "-f", t, f))
  if r["rc"]\==0 then raise syntax 93.900 array("cannot write" f)
::routine deskSha public
  use strict arg f
  r=deskRun(.array~of("sha256sum", "--", f))
  if r["rc"]\==0 then raise syntax 93.900 array("no digest of" f)
  return r["lines"][1]~word(1)~strip("L", "\")
::routine deskPlain public               /* text of others on one line: no control character reaches the terminal or a file */
  use strict arg s, most=600
  s=s~string~translate("   ", "0a0d09"x)
  t=.mutableBuffer~new
  do c over s~makeArray(""); if c<<" " | c=="7f"x then t~append("?"); else t~append(c); end
  t=t~string~space
  if t~length>most then t=t~left(most-3)"..."
  return t
/* 0.1-dev9 before 0.1-dev10, v0.94-dev1 before v0.94-dev2: numbers count as numbers */
::routine deskVersionKey public
  use strict arg v
  k=""; n=""
  do c over v~makeArray("")
    if datatype(c, "W") then n=n||c; else do; if n\=="" then k=k||n~right(9, "0"); n=""; k=k||c; end
  end
  if n\=="" then k=k||n~right(9, "0")
  return k
::requires "LoggingCore.cls"
