/* As400Telnet.cls - TN5250D: the platform's screens for terminals that come over the network (RFC 1205, RFC 2877), 3270s too (RFC 1576).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The parser of telnet and the frame of a record are the Terminal
 * Machine's (ChatGPT), which has them for the other end; the data stream is the screen designer's.
 * Nobody signs on over a network without a password, so a server needs an authenticator. */
::requires "As400Session.cls"
::requires "As400Network.cls"
::requires "As400Server.cls"
::requires "TerminalCore.cls"
::requires "TelnetProtocol.cls"
::requires "TN5250Wire.cls"
::requires "As400Display3270.cls"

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
  if \.As400Display3270~knows(terminalType) & wordPos(terminalType~substr(5, 4), "5250 5251 5291 5292 5555 3179 3180 3196 3197 3476 3477 3486 3487 3488") * (terminalType~left(4) == "IBM-") = 0 then do; refused = "This server speaks to 5250 and 3270 terminals only, not to" terminalType~translate(copies("?", 32), xrange("00"x, "1F"x))"."; return out; end
  do o over .array~of(.TelnetOption~EOR, .TelnetOption~BINARY); out~append(.TelnetCodec~command(.TelnetByte~DO, o)); out~append(.TelnetCodec~command(.TelnetByte~WILL, o)); end
  return out
::method ready
  expose terminalType mine theirs
  return terminalType \== "" & mine~items = 2 & theirs~items = 2

/* one terminal */
::class As400TelnetPeer public subclass As400Peer
::attribute session
::attribute display                        /* As400Display3270 of a 3270, else .nil */
::attribute aside                          /* the display of its keys stands over the screen */
::attribute machine get
::attribute profile get
::attribute queue                          /* writes that wait for their turn */
::attribute awaits                         /* a graphic block is on its way: the terminal answers it with a key */
::attribute unread                         /* bytes since the last whole record */
::method init
  expose machine profile
  use strict arg socket, place, from
  self~init:super(socket, place, from); profile = .As400TelnetProfile~new; machine = .TelnetMachine~new(profile); self~session = .nil; self~unread = 0; self~queue = .array~new; self~awaits = .false; self~display = .nil; self~aside = .false
::method greeting
  return self~profile~opening
::method job
  if self~session == .nil then return .nil
  return self~session~job
::method left
  if self~session \== .nil then self~session~hangUp
  self~session = .nil

::class As400TelnetServer public subclass As400Server
::constant NAME "TN5250D"
::constant SERVES "*TELNET"
::constant WIREPORT 23
::method init
  use strict arg system, authenticator, port = 2323
  self~init:super(system, authenticator, port)
::method newPeer
  use strict arg socket, place, from
  return .As400TelnetPeer~new(socket, place, from)
::method patience                          /* 30 seconds to say what it is; a person at a screen has as long as he likes */
  use strict arg p
  if p~session == .nil then return 30
  return 999999999
::method drop
  use strict arg p, why
  self~drop:super(p, why); if p~device \== "" then do; d = self~system~qsys~find(p~device, "*DEVD"); if d \== .nil then d~jobName = ""; end
::method tick                              /* programs that waited at a data queue have something to show */
  do p over self~peers~copy; if p~session == .nil then iterate; if \p~session~woke then iterate; p~session~woke = .false; if p~session~state == "ENDED" then self~drop(p, "signed off"); else if p~session~state \== "WAITS" then self~show(p); end
::method hear
  use strict arg p, from
  b = p~socket~recv(4096); if b == .nil then b = ""
  if b == "" then do; self~drop(p, "it hung up"); return; end
  p~unread += b~length; if p~unread > 16384 then do; self~drop(p, "it sends no whole record"); return; end
  p~machine~feed(b); out = p~machine~drainOutbound; if out \== "" then if \p~write(out) then do; self~drop(p, "it does not read"); return; end
  if p~profile~refused \== "" then do; ignore = p~write(p~profile~refused"0D0A"x); self~drop(p, "it is no 5250 and no 3270 terminal"); return; end
  do e over p~machine~drainEvents
    if e~eventType == "RECORD" & p~session \== .nil then do; p~unread = 0; self~record(p, e~data); if \self~peers~hasItem(p) then return; end
  end
  if p~session == .nil & p~profile~ready then self~begin(p)
::method begin private
  use strict arg p
  system = self~system; taken = .set~new; do x over self~peers; taken~put(x~device); end
  d = system~network~deviceFor(taken); if d == .nil then do; self~drop(p, "no device is varied on"); return; end
  p~device = d~name; p~session = .As400WireSession~new(system, d~name); if .As400Display3270~knows(p~profile~terminalType) then p~display = .As400Display3270~new(p~profile~terminalType); p~session~keyboard = p~display; p~session~graphical = p~profile~terminalType~left(10) == "IBM-5292-2"; p~session~authenticator = .As400Counting~new(self~authenticator, p)
  self~show(p)
::method show private                      /* the screen, and: tell me what changed */
  use strict arg p
  p~queue = p~session~toSend; self~next(p)
/* Pictures go block by block: the host waits for the key of each one before it sends the next (IBM SA21-9247, 2-107).  Those keys are
   Cmd-8 to Cmd-12 there, 6F and 38 to 3C; here they are taken as the codes that F8 to F12 have on this wire.  No real 5292 has shown it. */
::method next private
  use strict arg p
  do while p~queue~items > 0
    w = p~queue~delete(1); if p~display \== .nil then do; if w[1] == "READ" then self~put(p, p~display~screen(w[2])); iterate; end; code = .TN5250Opcode~PUT_GET
    select case w[1]
      when "TEXT" then do; b = w[2]; code = .TN5250Opcode~OUTPUT_ONLY; end
      when "GRAPHIC" then do; b = w[2]"04520000"x; p~awaits = .true; end
      otherwise b = w[2]"04520008"x
    end
    r = .TN5250RecordCodec~encode(code, b)
    if \p~write(.TN5250RecordCodec~telnetFrame(r~value)) then do; self~drop(p, "it does not read"); return; end
    if p~awaits then return
  end
::method complain private                  /* the screen stays; line 24 says why, and the keyboard waits for Reset */
  use strict arg p, why
  if p~display \== .nil then do; self~put(p, p~display~complain(dspfToEbcdic(why~translate("; ", "1C1F"x)~left(78)~strip))); return; end
  r = .TN5250RecordCodec~encode(.TN5250Opcode~PUT_GET, "0421"x || "22"x || dspfToEbcdic(why~translate("; ", "1C1F"x)~left(76)~strip) || "20"x || "04520008"x)
  if \p~write(.TN5250RecordCodec~telnetFrame(r~value)) then self~drop(p, "it does not read")
::method put private                       /* a 3270 record has no head of its own */
  use strict arg p, bytes
  if \p~write(.TelnetCodec~frameRecord(bytes)) then self~drop(p, "it does not read")
/* From a 3270.  The key is what the table of keys makes of it; then it is the same turn as that of a 5250 */
::method from3270 private                  /* -> the body of a 5250 record, or "" when there is nothing more to do */
  use strict arg p, bytes
  d = p~display; h = d~heard(bytes); key = h[1]
  if p~aside then do; p~aside = .false; self~show(p); return ""; end
  select
    when key == "PREFIX" | key == "NONE" & d~wrong then self~put(p, d~unlock)
    when key == "RESET" then if d~wrong then self~put(p, d~reset); else self~put(p, d~unlock)
    when key == "CLEAR" then self~show(p)
    when key == "HLP3270" then do; p~aside = .true; l = .array~new; do x over d~help; l~append(dspfToEbcdic(x)); end; self~put(p, d~plainScreen(l)); end
    when key == "PRINT" then self~complain(p, p~session~printScreen)
    when key == "SYSREQ" then do; why = p~session~systemRequest(""); if why == "" then self~show(p); else self~complain(p, why); end
    otherwise do
      if key == "HELP" then key = "F1"; aid = ""
      if key == "ENTER" then aid = "F1"x; if key == "PAGEUP" then aid = "F4"x; if key == "PAGEDOWN" then aid = "F5"x
      if key~left(1) == "F" then do; n = key~substr(2); if n < 13 then aid = d2c(x2d(30) + n); else aid = d2c(x2d("B0") + n - 12); end
      if aid == "" then do; self~complain(p, "That key does nothing here."); return ""; end
      return h[2] || aid || h[3]
    end
  end
  return ""
::method record private
  use strict arg p, bytes
  system = self~system
  if p~display \== .nil then do; if bytes == "" then return; body = self~from3270(p, bytes); if body \== "" then self~turn(p, body); return; end
  r = .TN5250RecordCodec~decode(bytes); if \r~ok then do; self~drop(p, "its record is wrong:" r~code); return; end
  body = r~value~payload
  if r~value~flags~bitAnd("0400"x) == "0400"x then do                              /* System Request (RFC 1205: SRQ), with what was typed after the key */
    if p~awaits then return
    why = p~session~systemRequest(fromEbcdic(body)~strip)
    if p~session~state == "ENDED" then self~drop(p, "signed off"); else if why == "" & p~session~state \== "WAITS" then self~show(p); else if why \== "" then self~complain(p, why); return
  end
  if body~length < 3 then return                                                   /* attention: nothing here */
  if p~awaits then do
    p~awaits = .false; key = body~substr(3, 1)
    if wordpos(key~c2x, "3C 39") = 0 then do; self~drop(p, "it refused a picture ("key~c2x")"); return; end
    self~next(p); return
  end
  self~turn(p, body)
::method turn private
  use strict arg p, body
  system = self~system
  why = self~input(p~session, body); if p~session~state == "ENDED" then do; self~drop(p, "signed off"); return; end
  j = p~session~job; d = system~qsys~find(p~device, "*DEVD"); if d \== .nil then if j == .nil then d~jobName = ""; else d~jobName = j~string
  if p~misses >= 5 then do; self~drop(p, "five sign ons were refused"); return; end
  if p~session~state == "WAITS" & why == "" then return                         /* the keyboard stays locked until the program goes on */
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
    if session~signedAt(at) then do                                             /* a 5250 fills with blanks before it, and has the minus in the zone of the last digit: 1234- is 123M */
      v = v~strip; n = "}JKLMNOPQR"~pos(v~right(1)); if v \== "" & n > 0 then v = v~left(v~length - 1) || (n - 1)"-"
    end
    v = v~changeStr(";", "1C"x); if session~keepsBlanks then do; n = v~verify(" "); if n > 1 then v = copies("1F"x, n - 1) || v~substr(n); end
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

::routine fromEbcdic
  use strict arg t
  ascii = xrange("20"x, "7E"x)
  return t~translate(ascii || " ", dspfToEbcdic(ascii) || "00"x, "?")
