/* AdMemberLog.cls - the security log of a machine that is no controller: who
   signed on here (4624), who tried (4625), who left (4634, 4647), and who came
   as an administrator (4672). A controller writes the tickets
   it gave; this tells where somebody sat, or whence he came over the network.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
::requires "AdEvents.cls"
::requires "AdDomain.cls"

::options digits 20

::class AdMemberLog public
::constant module_version "0.1-dev48"
::constant module_lastChanged "2027-01-01"
::method init
  expose client rows next limit
  use strict arg client
  rows = .array~new; next = 1; limit = 20000
::method flat private; expose client; parse value client~dnsName with f "."; return f~upper
/* somebody at the keyboard: type 2, or 11 with the credentials that are kept here */
::method atConsole
  expose client
  use strict arg user, code
  admin = .false; if wordpos(code, "OK CACHED LOCAL") > 0, client~local \== .nil then admin = client~local~elevated = ""
  select
    when code = "OK" then return self~came(user, 2, "Kerberos", "127.0.0.1", admin)
    when code = "LOCAL" then return self~came(user, 2, "Negotiate", "127.0.0.1", admin)
    when code = "CACHED" then return self~came(user, 11, "Negotiate", "127.0.0.1", admin)
    otherwise self~failed(user, code, 2, "Negotiate", "127.0.0.1")
  end
  return ""
::method came
  use strict arg user, type, package, address, admin = .false
  parse value self~subject(type) with a b c d; parse value self~split(user) with dom who
  seat = "0x" || d2x(65536 + self~count * 4)
  self~write(4624, .true, a, b, c, d, "?", who, dom, seat, type, self~process(type, package), package, self~from(type), "{00000000-0000-0000-0000-000000000000}", "-", "-", 0, "0x0", "-", address, self~port(type))
  if admin then self~write(4672, .true, "?", who, dom, seat, "SeSecurityPrivilege SeTakeOwnershipPrivilege SeLoadDriverPrivilege SeBackupPrivilege SeRestorePrivilege SeDebugPrivilege SeSystemEnvironmentPrivilege SeImpersonatePrivilege")
  return type seat
/* He goes. seat: what came or atConsole answered: the type and the number of
   the logon. From the keyboard 4647, from the network 4634. When the power
   goes, nobody writes anything: a logon without an end is a trace too */
::method left
  use strict arg user, seat
  parse var seat type id; if id = "" then return
  parse value self~split(user) with dom who
  if type = 3 then self~write(4634, .true, "?", who, dom, id, type)
  else self~write(4647, .true, "?", who, dom, id)
::method failed
  use strict arg user, code, type, package, address
  parse value self~subject(type) with a b c d; parse value self~split(user) with dom who; parse value self~why(code) with status reason sub
  self~write(4625, .false, a, b, c, d, "S-1-0-0", who, dom, status, reason, sub, type, self~process(type, package), package, self~from(type), "-", "-", 0, "0x0", "-", address, self~port(type))
::method host private; expose client; return client~computer
/* the name of the other machine is not known here; its address is */
::method from private; use strict arg type; if type = 3 then return "-"; return self~host
::method count private; expose next; return next
::method port private; use strict arg type; if type = 3 then return 50000; return 0
::method process private
  use strict arg type, package
  if type <> 3 then return "User32"
  if package = "NTLM" then return "NtLmSsp"
  return "Kerberos"
/* who let him in: the machine itself, or nobody yet when he comes over the network */
::method subject private
  use strict arg type
  if type = 3 then return "S-1-0-0 - - 0x0"
  return "S-1-5-18" self~host"$" self~flat "0x3e7"
::method split private
  use strict arg user
  if user~pos("\") > 0 then do; parse var user dom "\" who; return dom~upper who; end
  if user~pos("@") > 0 then return "-" user
  return self~flat user
/* Status, FailureReason and SubStatus. That a name does not exist is told
   here; the screen says the same words for both */
::method why private
  use strict arg code
  select
    when code = "525" then return "0xc000006d %%2313 0xc0000064"
    when code = "533" then return "0xc000006e %%2310 0xc0000072"
    when code = "775" then return "0xc0000234 %%2307 0x0"
    when code = "532" then return "0xc000006e %%2309 0xc0000071"
    when code = "773" then return "0xc0000224 %%2309 0x0"
    when code = "701" then return "0xc000006e %%2305 0xc0000193"
    when code = "DENIED" then return "0xc000015b %%2308 0x0"
    when code = "SKEW" then return "0xc0000133 %%2304 0x0"
    when code = "TRUST" then return "0xc000018d %%2304 0x0"
    when code = "52f" then return "0xc000006e %%2304 0xc000006e"
    when wordpos(code, "NO-DC NO-GC NO-PEER") > 0 then return "0xc000005e %%2304 0x0"
    otherwise return "0xc000006d %%2313 0xc000006a"
  end
::method write private
  expose client rows next limit
  t = ""; do i = 3 to arg(); t = t c2x(arg(i)); end
  rows~append(.array~of(next, client~time, arg(1), arg(2), t~strip~translate(".", " "))); next = next + 1
  do while rows~items > limit; rows~delete(1); end
/* the lines that a controller would answer with, for the same reader */
::method answer
  expose client rows next limit
  use strict arg line, here = .true
  parse var line verb rest
  select
    when verb = "EVENTS" then do
      parse var rest after most ids; if most = "-" then most = 100000; out = .array~new; sids = .directory~new
      last = after; first = next; if rows~items > 0 then first = rows[1][1]
      do r over rows
        if r[1] <= after then iterate
        if out~items >= most then leave
        last = r[1]
        if ids <> "" then if wordpos(r[3], ids) = 0 then iterate
        out~append("EV" r[1] r[2] r[3] r[4] self~named(r, sids, here))
      end
      return out~~append("END OK" first last (next - 1))
    end
    when verb = "CLEARLOG" then do
      rows = .array~new; parse value self~split(client~session~user) with dom who; self~write(1102, .true, "?", who, dom, "0x3e8")
    end
    when verb = "SIZELOG" then do; limit = max(1, rest); do while rows~items > limit; rows~delete(1); end; end
    otherwise nop
  end
  return .array~of("END OK")
/* The log keeps the name. The SID is asked for when somebody reads, with the
   ticket of the reader; "-" when no controller can say it */
::method named private
  expose client
  use strict arg r, sids, here
  f = r[5]~makeArray("."); at = f~index("3F"); if at == .nil then return r[5]
  who = x2c(f[at + 1]); dom = x2c(f[at + 2]); key = (dom"\"who)~lower
  if \sids~hasIndex(key) then do
    sids[key] = "-"
    if here, dom = self~flat then do
      link = client~directory
      if \link~isA(.String) then do
        a = link~search("DC=" || client~dnsName~changestr(".", ",DC="), "SUB", "(sAMAccountName=" || .LdapFilter~escapeAssertionValue(who) || ")"); link~unbind
        if a~ok then if a~value~items = 1 then sids[key] = a~value[1]~attributes~first("objectSid")
      end
    end
  end
  f[at] = c2x(sids[key]); return f~makeString("L", ".")
/* may this one read it? "" = yes: an administrator, or Event Log Readers of the machine */
::method refuses
  expose client
  if client~local~elevated = "" then return ""
  s = client~session; if s == .nil then return "NONE"
  ids = s~token; if s~network then ids = s~ids
  if client~local~has("Event Log Readers", ids) then return ""
  return "ACCESS"
/* Port 5985, for a collector. He shows a ticket for this machine; its computer
   account must be in the group Event Log Readers of this machine. Not the group
   of that name in the domain: that one is for the controllers */
::method answerLine
  expose client
  use strict arg service, line, address = ""
  parse var line verb hex when seal rest
  if verb <> "EVENTS" | client~machineKey = "" | \hex~datatype("X") | \when~datatype("W") then return .array~of("END NO WHAT")
  if .DirectoryCanonical~hash(client~machineKey":"hex":"when) \== seal then return .array~of("END NO TICKET")
  if abs(client~time - when) > 300 then return .array~of("END NO SKEW")
  ids = x2c(hex); if \client~local~has("Event Log Readers", ids), \client~local~has("Administrators", ids) then return .array~of("END NO ACCESS")
  return self~answer("EVENTS" rest, .false)
::method freeze; expose rows next limit; return .array~of(rows~copy, next, limit)
::method thaw; expose rows next limit; use strict arg f; rows = f[1]~copy; next = f[2]; limit = f[3]
::method string; expose rows next; return "security log:" rows~items "of" (next - 1)
