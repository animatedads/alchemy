/* Os4.cls - an AlchemyOS4 on the cage's own wire, and a 5250 that calls it by TCP through the switches.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  AlchemyOS4, its line and its TCP: Claude (Opus 5.6), lane as400-platform.  Terminal Machine: ChatGPT.
 * The system has its address at the switch and at no address of the host.  Two of them find each other by PING over the cables: a cut cable is a real partition. */
::requires "As400System.cls"
::requires "As400Telnet.cls"
::requires "As400Server.cls"
::requires "As400Http.cls"
::requires "As400Wire.cls"
::requires "As400WireTcp.cls"
::requires "As400PowerHa.cls"
::requires "TN5250Automation.cls"
::requires "TN3270Wire.cls"
::requires "CodePage3270.cls"
::class Doorman
::method check
  return arg(2) == "SESAME"
::class CageAs400 public
::attribute system get
::attribute job get
::attribute nic get
::method init                             /* the words: a folder with sources, or nothing */
  expose name root ip sources system job nic; use strict arg cage, name, mac, ip, vlan, sources
  root = cage~root(name); self~start; q = "'"
  if sources \== "" then do; ignore = system~attach(job, sources, "SHOP"); self~must("CHGCURLIB SHOP"); end
  self~must("CRTLINETH ETHLINE"); self~must("ADDTCPIFC" q || ip || q "ETHLINE '255.255.255.0'"); self~wire
::method start private
  expose name root system job
  system = .As400System~new(root, name); ignore = system~cluster; system~network~atHost = .false; job = system~newJob("LAB", "QSECOFR")
  system~network~server = .As400TelnetServer~new(system, .Doorman~new)
  system~network~web = .As400Web~new(system, .Doorman~new)   /* dev9 (WE1, WE8): STRTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN) and instances of one's own */
::method wire private                     /* the card, not yet at a cable */
  expose system nic name
  l = system~qsys~find("ETHLINE", "*LIND"); l~wire = .As400Wire~new("ETHLINE", name); nic = l~wire
::method must private; use strict arg c; o = self~job~do(c); if \o~ok then raise syntax 93.900 array(c":" o~text); return o~text
::method gatewayIs                        /* the cable is in: now it may talk */
  expose system ip way
  use strict arg way = ""; q = "'"
  if system~qsys~find("ETHLINE", "*LIND")~status \== "ACTIVE" then self~must("VRYCFG ETHLINE *LIN *ON")
  ignore = self~job~do("STRTCPIFC" q || ip || q)
  if way \== "" then ignore = self~job~do("ADDTCPRTE *DFTROUTE *NONE" q || way || q)
  ignore = self~job~do("STRTCPSVR *TELNET")
  ignore = self~job~do("STRTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN)")      /* dev9 (WE1) */
::method about; return "AS/400 (AlchemyOS4)"
::method panel; return "5250"             /* how a person works at it from elsewhere */
::method do
  expose job system; use strict arg c
  o = job~do(c); if job~queueWait \== .nil then o = system~settle(job); system~network~look; return o~text
::method servers; expose system; net = system~network; out = .array~new; do n over net~servers; out~append(net~server(n)); end; return out
::method turn                             /* its servers, its TCP and what waits for the clock */
  expose system; if system == .nil then return 0
  all = self~servers; n = .As400Server~turn(all, 0) + system~turn; do v over all; v~tick; end; system~network~look; return n
::method beat; expose system; if system \== .nil then system~network~beat
::method power                            /* off: the current is gone. on: it starts from its disk */
  expose system way; use strict arg on
  if on then do; self~start; self~wire; end
  else do; .As400Interconnect~leave(system); system = .nil; end
::method holds; expose shared system; if system == .nil then return "off"   /* dev8 (BO9): no current, nothing to read */
  r = ""; do f over .array~of("CUSTOMER", "ITEM", "ORDERS"); r = r self~do("RUNSQL SQL('SELECT * FROM" f"')"); end; if \var("shared") then return r; return r self~do("DSPCRGINF" shared) self~do("RUNSQL SQL('SELECT * FROM" shared~word(3)"/STOCK')")
::method pairWith                         /* two systems become a cluster: one library that both have, on the disk of the one that is primary, and an address that goes with it */
  expose system ip shared; use strict arg other, address, words = ""
  q = "'"; c = "SHOPCLU"; g = "SHOPCRG"; lib = words~word(1)~upper; if lib == "" then lib = "SHOPHA"; me = system~name; you = other~system~name; shared = c g lib; other~shares(shared)
  if address == "" then raise syntax 93.900 array("a pair needs an address that goes with the primary system")
  do m over .array~of(self, other); m~sure("CHGNETA ALWADDCLU(*ANY)"); m~sure("CRTDEVASP IASP1"); m~sure("ADDTCPIFC" q || address || q "ETHLINE '255.255.255.0' ALIASNAME(TAKEOVER) AUTOSTART(*NO)"); end
  self~sure("VRYCFG IASP1 *DEV *ON"); self~sure("CRTLIB" lib "ASPDEV(IASP1)"); self~sure("RUNSQL SQL('CREATE TABLE" lib"/STOCK (ITEM CHAR(10), QTY DEC(7,0))')")
  self~sure("CRTCLU" c "NODE(("me q || ip || q") ("you q || other~address || q"))"); do n over .array~of(me, you); self~sure("ADDDEVDMNE" c "SHOPDMN" n); end
  self~sure("CRTCRG" c g "*DEV *NONE QSECOFR RCYDMN(("me "*PRIMARY) ("you "*BACKUP 1))"); self~sure("ADDCRGDEVE" c g "CFGOBJ((IASP1 *DEVD *ONLINE" q || address || q"))"); self~sure("CFGGEOMIR IASP1 *CREATE SSN(SHOPSSN)"); self~sure("STRCRG" c g)
::method shares; expose shared; use strict arg shared
::method cageUser                         /* (not addUser: the Cisco switch has a method of that name, for another thing) a user for people: an ordinary one, whose password the host keeps (dev7) */
  use strict arg who                      /* no grant: on AlchemyOS4, as on OS/400, everybody may change a new table unless somebody says otherwise */
  self~sure("CRTUSRPRF USRPRF("who") PASSWORD(*HOST) USRCLS(*USER) TEXT('A user of the model')")
::method address; expose ip; return ip
::method sure; use strict arg c; o = self~must(c); return
::class CageTerminal public                /* a 5250 with a cable of its own */
::attribute nic get
::attribute lost get
::method init; expose cage nic run sock lost to; use strict arg cage, name, mac, ip, vlan, words; nic = .As400Station~new(name, mac, ip); run = .nil; sock = .nil; lost = ""; to = ""
::method gatewayIs; expose nic; use strict arg g; nic~gateway = g
::method about; return "a 5250 terminal"
::method panel; return "terminal"
::method holds; return ""
::method connectedTo; expose to run lost; if run == .nil | lost \== "" then return ""; return to
::method do                               /* connect NAME-or-ADDRESS | show | off | KEY row col text / row col text.  A text may be x'hexadecimal' */
  expose cage nic run sock lost to
  use strict arg l; parse var l w rest
  if w~lower == "connect" then do
    ask = rest~strip; at = ask; if cage~has(at) then do; h = cage~thing(at); if \h~hasMethod("NIC") then return at "has no terminal server"; at = cage~addressOf(at); end
    if sock \== .nil then ignore = sock~close; sock = .nil; run = .nil; lost = ""; nic~connections~empty; s = nic~call(at, 23); if \s~isA(.As400WireSocket) then return "NO CONNECTION" s
    to = ask; sock = s; run = self~session; self~settle; if lost \== "" then return "NO CONNECTION" lost; return self~text
  end
  if run == .nil then return "not connected"
  if lost \== "" then return "THE LINE IS GONE" lost
  if w~lower == "off" then do; ignore = sock~close; self~settle; run = .nil; return "signed off the line"; end
  if w~lower \== "show" then do
    typed = .array~new
    do while rest \== ""; parse var rest r c t " / " rest; t = t~strip; if \r~datatype("W") | \c~datatype("W") then return "KEY row column text / row column text"; if r < 1 | r > 43 | c < 1 | c > 132 then return "there is no place" r c
      if t~left(2) == "x'" & t~right(1) == "'" & t~length > 2 then if t~substr(3, t~length - 3)~datatype("X") then t = t~substr(3, t~length - 3)~x2c; typed~append(.array~of(r, c, t)); end
    o = self~pressed(run, w~upper, typed); if o~left(1) == "%" then return o~substr(3); self~say(o)
  end
  self~settle; if lost \== "" then return "THE LINE IS GONE" lost; return self~text
::method session private; return .TN5250RuntimeSession~new("LAB")
::method pressed private                  /* -> the bytes, or "% why not" */
  use strict arg run, key, typed; aid = self~aid(key); if aid == "" then return "% a key is ENTER, F1 to F24, PAGEUP, PAGEDOWN or HELP, not" key
  b = "0101"x || aid; do x over typed; b = b || "11"x || d2c(x[1]) || d2c(x[2]) || dspfToEbcdic(x[3]); end; return .TelnetCodec~frameRecord(.TN5250RecordCodec~encode("00"x, b)~value)
::method feed private                     /* bytes in -> bytes out */
  use strict arg run, b; r = run~feedNetwork(b); if r~ok then return r~value~outboundBytes; return ""
::method aid private
  use strict arg k
  if k == "ENTER" then return "F1"x; if k == "PAGEUP" then return "F4"x; if k == "PAGEDOWN" then return "F5"x; if k == "HELP" then return "F3"x; if k == "CLEAR" then return "BD"x
  n = k~substr(2); if k~left(1) \== "F" | \n~datatype("W") then return ""; if n >= 1 & n <= 12 then return d2c(48 + n); if n > 12 & n <= 24 then return d2c(164 + n); return ""
::method say private; expose sock lost; use strict arg b; do while b \== ""; n = sock~send(b); if n < 1 then do; lost = "nobody takes what is typed"; return; end; b = b~substr(n + 1); end
::method settle private                   /* the others work until nothing more comes */
  expose cage nic run sock lost
  idle = 0; waits = 0
  do while idle < 3 & lost == ""
    did = cage~turn; b = sock~recv(4096)
    if b == .nil then do
      if sock~connection~unackedCount > 0 then do; nic~beat; cage~beat; waits += 1; if waits > 40 then lost = "no answer"; iterate; end
      if did = 0 then do; idle += 1; cage~beat; end; iterate
    end
    if b == "" then do; why = sock~connection~closeReason~string; if why~pos("timeout") > 0 then lost = "no answer"; else lost = ("the other end closed the connection" why)~strip; leave; end
    idle = 0; self~say(self~feed(run, b))
  end
::method rows private; use strict arg run; t = .array~new; do r over run~snapshot~textRows; t~append(r~translate(" ", "00"x)); end; return t
::method text private; expose run; t = .array~new; do r over self~rows(run); t~append(r~strip("T")); end; return t~toString("L", "0A"x)
::method screen                           /* what a page needs to draw it: ROWS, FIELDS (ROW COL LENGTH HIDDEN NUMERIC TEXT), CURSOR "row col"; .nil when there is no screen */
  expose run lost; if run == .nil | lost \== "" then return .nil; return self~picture(run)
::method picture private
  use strict arg run; s = run~snapshot; d = .directory~new; d["ROWS"] = self~rows(run); d["CURSOR"] = s~cursorRow s~cursorColumn; f = .array~new
  do x over s~fields; if \x~inputCapable | x~protected then iterate; f~append(self~field(x~row, x~column, x~length, x~nonDisplay, x~numeric, x~value)); end; d["FIELDS"] = f; return d
::method field private; use strict arg r, c, l, hidden, numeric, text; f = .directory~new; f["ROW"] = r; f["COL"] = c; f["LENGTH"] = l; f["HIDDEN"] = hidden; f["NUMERIC"] = numeric; if hidden then text = ""; f["TEXT"] = text~translate(" ", "00"x)~strip("T"); return f
::class CageTerminal3270 public subclass CageTerminal     /* the same place with a 3270 at it: TN3270 of the Terminal Machine */
::method about; return "a 3270 terminal"
::method session private; return .TN3270Wire~new(.nil, .TN3270TelnetProfile~new("IBM-3279-2-E"))
::method feed private; use strict arg w, b; do r over w~feed(b); nop; end; return w~drainOutbound
::method pressed private
  use strict arg w, key, typed
  select
    when key == "ENTER" then aid = "7D"x; when key == "CLEAR" then aid = "6D"x; when wordPos(key, "PA1 PA2 PA3") > 0 then aid = word("6C 6E 6B", key~right(1))~x2c
    otherwise n = key~translate("", "PF")~space(0); if \n~datatype("W") then n = 0; if n < 1 | n > 24 then return "% a key is ENTER, CLEAR, PF1 to PF24 or PA1 to PA3, not" key; aid = word("F1 F2 F3 F4 F5 F6 F7 F8 F9 7A 7B 7C C1 C2 C3 C4 C5 C6 C7 C8 C9 4A 4B 4C", n)~x2c
  end
  do x over typed; f = w~model~fieldAtPosition(x[1], x[2]); if f == .nil then return "% there is no field at" x[1] x[2]; r = w~model~setFieldText(f, x[3], w~stream~codepage); if \r~ok then return "%" r~detail~string; end
  if wordPos(aid~c2x, "6C 6E 6B 6D") > 0 then return w~frameInput(aid); return w~frameInput(w~stream~buildReadModified(aid))
::method rows private; use strict arg w; t = w~model~text(w~stream~codepage)~makeArray("0A"x); out = .array~new; do r over t; out~append(r~translate(" ", "00"x)); end; return out
::method picture private
  use strict arg w; d = .directory~new; d["ROWS"] = self~rows(w); f = .array~new; width = w~model~columns
  do x over w~model~inputFields; at = w~model~fieldDataBytes(x)~length; p = (x~address + 1) // w~model~size; f~append(self~field(p % width + 1, p // width + 1, at, x~nonDisplay, x~numeric, w~model~fieldText(x, w~stream~codepage))); end; d["FIELDS"] = f; c = w~model~cursor; d["CURSOR"] = (c % width + 1) (c // width + 1); return d
