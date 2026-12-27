/* As400Telnet.cls - TN5250D: the platform's screens for terminals that come over the network (RFC 1205, RFC 2877).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The parser of telnet and the frame of a record are the Terminal
 * Machine's (ChatGPT), which has them for the other end; the data stream is the screen designer's.
 * One thread: turn(seconds) waits for a socket and serves what came.  A program that computes keeps the others waiting.
 * Nobody signs on over a network without a password, so a server needs an authenticator. */
::requires "As400Session.cls"
::requires "As400Network.cls"
::requires "TerminalCore.cls"
::requires "TelnetProtocol.cls"
::requires "TN5250Wire.cls"

/* the session's workstation, which keeps the bytes that it drew */
::class As400WireGlass public subclass ScreenWorkstation
::attribute drawn
::method init
  expose aim files
  use strict arg terminal, target, files
  aim = target; self~drawn = ""; self~init:super(terminal, target, files)
::method draw
  expose aim
  use strict arg record, out
  self~draw:super(record, out)                                                  /* the estate's own 5250 has accepted it */
  values = .directory~new
  do f over record~fields
    if f~isConstant | f~usage == "I" then iterate
    v = out[f~name]; if v == .nil then iterate
    values[f~name] = aim~shownAs(f, v)
  end
  clear = \record~hasKeyword("OVERLAY"); s = aim~stream(self~file, record, values, clear)
  if clear then self~drawn = s; else self~drawn = self~drawn || s

::class As400WireSession public subclass As400Session
::method newGlass
  use strict arg terminal, target, files
  return .As400WireGlass~new(terminal, target, files)

/* the server's half of the telnet options */
::class As400TelnetProfile public inherit As400Module
::attribute terminalType get
::attribute refused get                    /* why the other end cannot be served, or "" */
::method init
  expose terminalType refused mine theirs
  terminalType = ""; refused = ""; mine = .set~new; theirs = .set~new
::method opening
  return .TelnetCodec~command(.TelnetByte~DO, .TelnetOption~TERMINAL_TYPE)
::method negotiate
  expose refused mine theirs
  use strict arg command, option
  out = .array~new; known = option == .TelnetOption~BINARY | option == .TelnetOption~EOR
  select
    when command == .TelnetByte~WILL then do
      if option == .TelnetOption~TERMINAL_TYPE then out~append(.TelnetCodec~subnegotiation(option, .TelnetTerminalType~SEND))
      else if known then theirs~put(option); else out~append(.TelnetCodec~command(.TelnetByte~DONT, option))
    end
    when command == .TelnetByte~DO then if known then mine~put(option); else out~append(.TelnetCodec~command(.TelnetByte~WONT, option))
    otherwise if known | option == .TelnetOption~TERMINAL_TYPE then refused = "The terminal does not take option" option~c2d"."
  end
  return out
::method subnegotiate
  expose terminalType refused
  use strict arg option, data
  out = .array~new; if option \== .TelnetOption~TERMINAL_TYPE | data~left(1) \== .TelnetTerminalType~IS then return out
  if terminalType \== "" then return out
  terminalType = data~substr(2)~upper~left(40)~strip
  if terminalType~left(4) \== "IBM-" then do; refused = "This server speaks to 5250 terminals only, not to" terminalType~translate(copies("?", 32), xrange("00"x, "1F"x))"."; return out; end
  do o over .array~of(.TelnetOption~EOR, .TelnetOption~BINARY); out~append(.TelnetCodec~command(.TelnetByte~DO, o)); out~append(.TelnetCodec~command(.TelnetByte~WILL, o)); end
  return out
::method ready
  expose terminalType mine theirs
  return terminalType \== "" & mine~items = 2 & theirs~items = 2

/* one terminal */
::class As400TelnetPeer public inherit As400Module
::attribute socket get
::attribute place get                      /* the address it came to */
::attribute from get
::attribute device                         /* its name, "" before the first screen */
::attribute session
::attribute since get
::attribute machine get
::attribute profile get
::attribute unread                         /* bytes since the last whole record */
::attribute misses                         /* sign ons that were refused */
::method init
  expose socket place from since machine profile
  use strict arg socket, place, from
  since = time("F"); profile = .As400TelnetProfile~new; machine = .TelnetMachine~new(profile)
  self~device = ""; self~session = .nil; self~unread = 0; self~misses = 0
::method write
  expose socket
  use strict arg bytes
  do while bytes~length > 0
    ready = socket~select(.array~new, .array~of(socket), .array~new, 5); if ready == .nil | ready = 0 then return .false           /* it does not read: it does not stop the others */
    n = socket~send(bytes~left(min(1024, bytes~length))); if n < 1 then return .false; bytes = bytes~substr(n + 1)
  end
  return .true

::class As400TelnetServer public inherit As400Module
::constant MOST 20                         /* terminals at a time */
::attribute port get
::attribute peers get
::attribute places get                     /* address -> listening socket */
::method init
  expose system authenticator port peers places
  use strict arg system, authenticator, port = 2323
  if authenticator == .nil then call as400Escape "ALC0014", "A server needs somebody who checks passwords."
  peers = .array~new; places = .directory~new
::method open                              /* "" or why not */
  expose port places
  use strict arg address
  if places~hasIndex(address) then return ""
  s = .Socket~new; ignore = s~setOption("SO_REUSEADDR", 1)
  if s~bind(.InetAddress~new(address, port)) \== 0 then do; why = s~errno; s~close; return "port" port "cannot be had ("why")"; end
  if s~listen(5) \== 0 then do; why = s~errno; s~close; return "it cannot listen ("why")"; end
  places[address] = s; return ""
::method close                             /* the address goes, and who came to it */
  expose places peers
  use strict arg address
  s = places~remove(address); if s \== .nil then ignore = s~close
  do p over peers~copy; if p~place == address then self~drop(p, "interface" address "is ended"); end
::method closeAll
  expose places
  do a over places~allIndexes; self~close(a); end
::method drop
  expose peers system
  use strict arg p, why
  if \peers~hasItem(p) then return
  peers~removeItem(p); ignore = p~socket~close
  if p~session \== .nil then do; p~session~hangUp; p~session = .nil; end
  if p~device \== "" then do; d = system~qsys~find(p~device, "*DEVD"); if d \== .nil then d~jobName = ""; end
  ignore = system~network~say("Terminal" strip(p~device "from" p~from) "is gone:" why".")
/* wait for something to do, at most so long, and do it.  -> how much was done */
::method turn
  expose peers places
  use strict arg seconds = 1
  reads = .array~new; do a over places~allIndexes; reads~append(places[a]); end; do p over peers; reads~append(p~socket); end
  if reads~items = 0 then do; call SysSleep min(seconds, 0.2); return 0; end
  if reads[1]~select(reads, .array~new, .array~new, seconds) == .nil then return 0
  done = 0
  do s over reads
    do a over places~allIndexes; if places[a] == s then do; self~welcome(s, a); done += 1; end; end
    do p over peers~copy; if p~socket == s then do; self~hear(p); done += 1; end; end
  end
  do p over peers~copy; if p~session == .nil & abs(time("F") - p~since) > 30000000 then self~drop(p, "it did not say what it is"); end
  return done
::method welcome private
  expose peers
  use strict arg listener, address
  s = listener~accept; if s == .nil then return; if \s~isA(.Socket) then return
  who = s~getPeerName; if who == .nil then from = "?"; else from = who~address
  if peers~items >= self~MOST then do; ignore = s~close; return; end
  p = .As400TelnetPeer~new(s, address, from); peers~append(p); if \p~write(p~profile~opening) then self~drop(p, "it does not read")
::method hear private
  use strict arg p
  signal on syntax name broken
  b = p~socket~recv(4096); if b == .nil then b = ""
  if b == "" then do; self~drop(p, "it hung up"); return; end
  p~unread += b~length; if p~unread > 16384 then do; self~drop(p, "it sends no whole record"); return; end
  p~machine~feed(b); out = p~machine~drainOutbound; if out \== "" then if \p~write(out) then do; self~drop(p, "it does not read"); return; end
  if p~profile~refused \== "" then do; ignore = p~write(p~profile~refused"0D0A"x); self~drop(p, "it is no 5250 terminal"); return; end
  do e over p~machine~drainEvents
    if e~eventType == "RECORD" & p~session \== .nil then do; p~unread = 0; self~record(p, e~data); if \self~peers~hasItem(p) then return; end
  end
  if p~session == .nil & p~profile~ready then self~begin(p)
  return
broken:                                    /* whatever a terminal sends, it costs that terminal only */
  t = as400Caught(condition("O"))~string; self~drop(p, t~left(200)~strip~strip("T", "."))
::method begin private
  expose system peers authenticator
  use strict arg p
  taken = .set~new; do x over peers; taken~put(x~device); end
  d = system~network~deviceFor(taken); if d == .nil then do; self~drop(p, "no device is varied on"); return; end
  p~device = d~name; p~session = .As400WireSession~new(system, d~name); p~session~authenticator = .As400Counting~new(authenticator, p)
  self~show(p)
::method show private                      /* the screen, and: tell me what changed */
  use strict arg p
  r = .TN5250RecordCodec~encode(.TN5250Opcode~PUT_GET, p~session~drawn"04520008"x)
  if \p~write(.TN5250RecordCodec~telnetFrame(r~value)) then self~drop(p, "it does not read")
::method complain private                  /* the screen stays; line 24 says why, and the keyboard waits for Reset */
  use strict arg p, why
  r = .TN5250RecordCodec~encode(.TN5250Opcode~PUT_GET, "0421"x || "22"x || dspfToEbcdic(why~left(76)~strip) || "20"x || "04520008"x)
  if \p~write(.TN5250RecordCodec~telnetFrame(r~value)) then self~drop(p, "it does not read")
::method record private
  expose system
  use strict arg p, bytes
  r = .TN5250RecordCodec~decode(bytes); if \r~ok then do; self~drop(p, "its record is wrong:" r~code); return; end
  body = r~value~payload; if body~length < 3 then return                         /* attention, system request: nothing here */
  why = self~input(p~session, body); if p~session~state == "ENDED" then do; self~drop(p, "signed off"); return; end
  j = p~session~job; d = system~qsys~find(p~device, "*DEVD"); if d \== .nil then if j == .nil then d~jobName = ""; else d~jobName = j~string
  if p~misses >= 5 then do; self~drop(p, "five sign ons were refused"); return; end
  if why == "" then self~show(p); else self~complain(p, why)
/* cursor, key, and for each changed field: 11, row, column, its text -> the turn as a session takes it.  "" or why not */
::method input private
  use strict arg session, body
  key = self~keyName(body~substr(3, 1)); if key == "" then return "That key does nothing here."
  t = ""; rest = body~substr(4); fields = session~fieldsShown
  if key~left(1) \== "F" | key == "F4" | session~keepsData(key) then do while rest \== ""
    if rest~left(1) \== "11"x | rest~length < 3 then raise syntax 93.900 array("Its input has no field where one belongs.")
    at = (rest~substr(2, 1)~c2d - 1) * 80 + rest~substr(3, 1)~c2d; e = rest~pos("11"x, 4); if e = 0 then e = rest~length + 1
    v = fromEbcdic(rest~substr(4, e - 4)); rest = rest~substr(e)
    name = fields[at]; if name == .nil then raise syntax 93.900 array("Its input is for a field that is not there.")
    if v~pos(";") > 0 then return "A ; cannot be typed here yet."
    t = t || name"="v~strip("T")"; "
  end
  return session~send(t || key)
::method keyName private
  use strict arg aid
  n = aid~c2d
  select
    when aid == "F1"x then return "ENTER"
    when n >= x2d(31) & n <= x2d("3C") then return "F"n - x2d(30)
    when n >= x2d("B1") & n <= x2d("BC") then return "F"n - x2d("B0") + 12
    when aid == "F4"x then return "PAGEUP"
    when aid == "F5"x then return "PAGEDOWN"
    otherwise return ""
  end

/* counts what was refused for one terminal */
::class As400Counting inherit As400Module
::method init
  expose real peer
  use strict arg real, peer
::method check
  expose real peer
  use strict arg user, password
  if real~check(user, password) then do; peer~misses = 0; return .true; end
  peer~misses += 1; return .false

/* one password for one run of a server, for whoever its starter gives it to */
::class As400RunPassword public inherit As400Module
::attribute text get
::method init
  expose text
  s = .stream~new("/dev/urandom"); if s~open("read") \== "READY:" then call as400Escape "ALC0022", "There is nothing here to make a password from."
  text = ""; a = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; do c over s~charIn(, 10)~makeArray(""); text = text || a~substr(c~c2d // 32 + 1, 1); end; s~close
::method check
  expose text
  use strict arg user, password
  return password~upper == text

::routine fromEbcdic
  use strict arg t
  ascii = xrange("20"x, "7E"x)
  return t~translate(ascii || " ", dspfToEbcdic(ascii) || "00"x, "?")
