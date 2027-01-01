/* AdTime.cls - w32tm: how wrong a clock is, whose time a machine takes, and
   the mending. Time goes by SNTP over UDP 123, with real packets of 48 bytes
   (RFC 4330). It needs no ticket: a clock that is too wrong for Kerberos can
   still be set right.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.

   The clock of the lab is the truth; "skew" is the error of one machine. */
::requires "AdSchema.cls"
::options digits 20

::class AdTime public
::constant module_version "0.1-dev47"
::constant module_lastChanged "2027-01-01"
::constant EPOCH 2208988800                        /* seconds from 1900 to 1970 */
::constant NO_DATA "The computer did not resync because no time data was available."
::constant NO_ANSWER "0x800705B4"                  /* ERROR_TIMEOUT */
::method init
  expose client
  use strict arg client

/* ------------------------------------------------------------ the packet */
/* seconds since 1970 as eight bytes; the fraction carries a number that makes
   each question different */
::method stamp class
  use strict arg seconds, fraction = 0
  return d2c((seconds + self~EPOCH) // 4294967296, 4) || d2c(fraction, 4)
::method seconds class
  use strict arg bytes
  return c2d(bytes~left(4)) - self~EPOCH
::method question class
  use strict arg now, number
  return "23"x || copies("00"x, 39) || self~stamp(now, number)
/* what a controller answers, or .nil when that was no question */
::method answer class
  use strict arg ask, now, stratum, reference
  if ask~length < 48 then return .nil
  if c2d(ask~left(1)) // 8 <> 3 then return .nil                    /* mode 3: a client */
  t = self~stamp(now)
  return "24"x || d2c(stratum, 1) || "06"x || "E9"x || copies("00"x, 8) || reference~left(4, "00"x) || t || ask~substr(41, 8) || t || t

/* ------------------------------------------------------------ asking */
/* "offset stratum" of the clock at an address, seen from here, or "" */
::method measure
  expose client
  use strict arg ip
  reply = client~net~askTime(ip, client~time); if reply == .nil then return ""
  return self~class~seconds(reply~substr(41, 8)) - client~time c2d(reply~substr(2, 1))
/* "NAME.domain ip" of those whose time this machine would take, the first is
   the one in use. A member: its controller. A controller: the PDC emulator.
   The PDC emulator of a domain below another: that of the domain above */
::method sources
  expose client
  out = .array~new
  if client~post == .nil then do
    if client~machineKey = "" then return out
    if client~controller <> "" then out~append(client~controller)
    do row over client~discover; if \out~hasItem(row) then out~append(row); end
    do i = 1 to out~items; out[i] = out[i]~word(1)"."client~dnsName out[i]~word(2); end
    return out
  end
  d = client~post~domain; dns = d~dnsName
  if d~policy("fsmoPdc")~caselessEquals(d~dcName) then do
    up = ""; do row over d~forest; if row~word(1) = dns then up = row~word(4); end
    if up = "" | up = "-" then return out
    dns = up
  end
  return self~emulator(dns)
::method emulator
  expose client
  use strict arg dns
  out = .array~new; rows = client~net~lookup("_ldap._tcp.pdc._msdcs."dns, "SRV"); if rows~isA(.String) then return out
  do row over rows; host = row~word(4); ip = client~net~lookup(host); if ip~isA(.String) then iterate; parse var host name "." rest; out~append(name~upper"."rest ip[1]); end
  return out
/* the first of them that answers: "name ip offset stratum", or "" */
::method source
  do row over self~sources
    m = self~measure(row~word(2)); if m <> "" then return row m
  end
  return ""
/* may this person set the clock? */
::method allowed private
  expose client
  if client~post == .nil then return client~local~elevated = ""
  s = client~session; if s == .nil then return .false
  d = client~post~domain; return d~mayWrite(d~accept(s~ticket))
::method signed class
  use strict arg n
  if n < 0 then return "-"right(-n, max(2, n~abs~length), 0)".0000000s"
  return "+"right(n, max(2, n~length), 0)".0000000s"

/* ------------------------------------------------------------ w32tm */
/* the lines and the exit code */
::method w32tm
  expose client
  use strict arg shell, words
  if words~items = 0 then do; shell~nm("w32tm without a switch"); end
  what = words[1]~lower; rest = .directory~new
  do i = 2 to words~items; parse value words[i] with key ":" value; rest[key~lower] = value; end
  select
    when what = "/query" then return self~query(shell, rest)
    when what = "/stripchart" then return self~chart(shell, rest)
    when what = "/resync" then return self~resync(shell, rest)
    when what = "/monitor" then do; self~only(shell, "/monitor", rest, ""); return self~monitor; end
    when what = "/ntte" then do
      if words~items <> 2 then shell~nm("w32tm /ntte with" words~items - 1 "numbers"); return self~told(shell, words[2])
    end
    otherwise shell~nm("w32tm" words[1])
  end
/* the number of a time in the directory, such as lastLogon, in words: the days
   since 1601, the time of the day, and the date. Here every clock is UTC */
::method told private
  use strict arg shell, n
  numeric digits 20
  if \n~datatype("W") then shell~nm("w32tm /ntte" n); if n < 0 then shell~nm("w32tm /ntte" n)
  n = n~format(, 0)~strip; s = n % 10000000; d = s % 86400; h = s // 86400 % 3600; m = s // 3600 % 60; rest = right(m, 2, 0)":"right(s // 60, 2, 0)
  return .array~of(0, d right(h, 2, 0)":"rest"."right(n // 10000000, 7, 0) "-" self~class~shownUs(.AdClock~fromFileTime(n)))
/* 12/28/2026 9:00:00 AM, as the old programs write it in the United States */
::method shownUs class
  use strict arg seconds
  numeric digits 20
  parse value .AdClock~iso(seconds) with y "-" mo "-" d h ":" rest; half = "AM"; if h > 11 then half = "PM"; twelve = h // 12; if twelve = 0 then twelve = 12
  return mo~strip("L", 0)"/"d~strip("L", 0)"/"y twelve":"rest half
::method only private
  use strict arg shell, what, rest, known
  do k over rest~allIndexes~sort; if wordpos(k, known) = 0 then shell~nm("w32tm" what k); end
::method query private
  expose client
  use strict arg shell, rest
  self~only(shell, "/query", rest, "/source /status")
  if rest~items <> 1 then shell~nm("w32tm /query with" rest~items "switches")
  from = self~source; name = "Local CMOS Clock"; if from <> "" then name = from~word(1)
  if rest~hasIndex("/source") then return .array~of(0, name)
  top = client~post \== .nil; if top then top = self~sources~items = 0
  leap = "0(no warning)"; ref = ""
  select
    when from <> "" then do; stratum = from~word(4) + 1 "(secondary reference - syncd by (S)NTP)"; ref = "0x" || self~hexOf(from~word(2)) "(source IP: " from~word(2)")"; end
    when top then do; stratum = "1 (primary reference - syncd by radio clock)"; ref = "0x4C4F434C (source name: ""LOCL"")"; end
    otherwise leap = "3(not synchronized)"; stratum = "0 (unspecified)"; ref = "0x00000000 (unspecified)"
  end
  last = "unspecified"; if client~synced <> "" then last = .AdClock~shown(client~synced)
  return .array~of(0, "Leap Indicator:" leap, "Stratum:" stratum, "ReferenceId:" ref, "Last Successful Sync Time:" last, "Source:" name)
::method hexOf private
  use strict arg ip
  out = ""; do p over ip~makeArray("."); out = out || d2x(p, 2); end; return out
::method chart private
  expose client
  use strict arg shell, rest
  self~only(shell, "/stripchart", rest, "/computer /samples /period /dataonly")
  host = rest["/computer"]; if host == .nil | host = "" then return .array~of(87, "The following error occurred: The parameter is incorrect. (0x80070057)")
  if \rest~hasIndex("/dataonly") then shell~nm("w32tm /stripchart without /dataonly")
  n = rest["/samples"]; if n == .nil then shell~nm("w32tm /stripchart without /samples, which goes on until Ctrl+C,")
  p = rest["/period"]; if p == .nil then p = 2
  if \n~datatype("W") | \p~datatype("W") then return .array~of(87, "The following error occurred: The parameter is incorrect. (0x80070057)")
  if n < 1 | n > 100 | p < 1 then shell~nm("w32tm /stripchart with /samples:"n "and /period:"p)
  ip = self~addressOf(host); if ip = "" then return .array~of(11001, "The following error occurred: No such host is known. (0x80072AF9)")
  out = .array~of(0, "Tracking" host "["ip":123].", "Collecting" n "samples.", "The current time is" .AdClock~shown(client~time)".")
  do i = 0 to n - 1
    m = self~measure(ip); at = .AdClock~shown(client~time + i * p)~word(2)
    if m = "" then out~append(at", error:" self~NO_ANSWER); else out~append(at"," self~class~signed(m~word(1)))
  end
  return out
::method addressOf private
  expose client
  use strict arg host
  if host~verify("0123456789.") = 0 then return host
  if host~pos(".") = 0 then host = host"."client~dnsName
  ip = client~net~lookup(host); if ip~isA(.String) then return ""
  if ip~items = 0 then return ""
  return ip[1]
::method resync private
  expose client
  use strict arg shell, rest
  self~only(shell, "/resync", rest, "/nowait /rediscover /soft")
  if \self~allowed then return .array~of(5, "The following error occurred: Access is denied. (0x80070005)")
  say1 = "Sending resync command to local computer"
  if rest~hasIndex("/rediscover") then do; client~forget; client~whereNow; end
  from = self~source; if from = "" then return .array~of(1, say1, self~NO_DATA)
  client~setClock(from~word(3))
  return .array~of(0, say1, "The command completed successfully.")
/* every controller of the domain, measured against the PDC emulator */
::method monitor private
  expose client
  pdc = self~emulator(client~dnsName); name = ""; base = ""
  if pdc~items > 0 then do; name = pdc[1]~word(1); base = self~measure(pdc[1]~word(2))~word(1); end
  against = name; if base = "" then do; against = "local clock"; base = 0; end
  rows = .array~new; do row over client~discover; rows~append(row~word(1)"."client~dnsName row~word(2)); end
  if pdc~items > 0 then if \rows~hasItem(pdc[1]) then rows~append(pdc[1])
  if rows~items = 0 then return .array~of(1, "The following error occurred: The specified domain either does not exist or could not be contacted. (0x8007054B)")
  out = .array~of(0)
  do row over rows~sort
    parse var row host ip; m = self~measure(ip); mark = ""; if host = name then mark = " *** PDC ***"
    out~append(host || mark"["ip":123]:")
    if m = "" then out~append("    NTP: error ERROR_TIMEOUT - no response from server in 1000ms")
    else do; out~append("    NTP:" self~class~signed(m~word(1) - base) "offset from" against); out~append("        Stratum:" m~word(2)); end
  end
  return out
