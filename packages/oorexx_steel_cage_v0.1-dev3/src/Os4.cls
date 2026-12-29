/* Os4.cls - an AlchemyOS4 on the cage's own wire, and a 5250 that calls it by TCP through the switches.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  AlchemyOS4, its line and its TCP: Claude (Opus 5.6), lane as400-platform.  Terminal Machine: ChatGPT.
 * The system has its address at the switch and at no address of the host.  Two of them find each other by PING over the cables: a cut cable is a real partition. */
::requires "As400System.cls"
::requires "As400Telnet.cls"
::requires "As400Server.cls"
::requires "As400Wire.cls"
::requires "As400WireTcp.cls"
::requires "As400PowerHa.cls"
::requires "TN5250Automation.cls"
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
::method holds; expose shared; r = ""; do f over .array~of("CUSTOMER", "ITEM", "ORDERS"); r = r self~do("RUNSQL SQL('SELECT * FROM" f"')"); end; if \var("shared") then return r; return r self~do("DSPCRGINF" shared) self~do("RUNSQL SQL('SELECT * FROM" shared~word(3)"/STOCK')")
::method pairWith                         /* two systems become a cluster: one library that both have, on the disk of the one that is primary, and an address that goes with it */
  expose system ip shared; use strict arg other, address, words = ""
  q = "'"; c = "SHOPCLU"; g = "SHOPCRG"; lib = words~word(1)~upper; if lib == "" then lib = "SHOPHA"; me = system~name; you = other~system~name; shared = c g lib; other~shares(shared)
  if address == "" then raise syntax 93.900 array("a pair needs an address that goes with the primary system")
  do m over .array~of(self, other); m~sure("CHGNETA ALWADDCLU(*ANY)"); m~sure("CRTDEVASP IASP1"); m~sure("ADDTCPIFC" q || address || q "ETHLINE '255.255.255.0' ALIASNAME(TAKEOVER) AUTOSTART(*NO)"); end
  self~sure("VRYCFG IASP1 *DEV *ON"); self~sure("CRTLIB" lib "ASPDEV(IASP1)"); self~sure("RUNSQL SQL('CREATE TABLE" lib"/STOCK (ITEM CHAR(10), QTY DEC(7,0))')")
  self~sure("CRTCLU" c "NODE(("me q || ip || q") ("you q || other~address || q"))"); do n over .array~of(me, you); self~sure("ADDDEVDMNE" c "SHOPDMN" n); end
  self~sure("CRTCRG" c g "*DEV *NONE QSECOFR RCYDMN(("me "*PRIMARY) ("you "*BACKUP 1))"); self~sure("ADDCRGDEVE" c g "CFGOBJ((IASP1 *DEVD *ONLINE" q || address || q"))"); self~sure("CFGGEOMIR IASP1 *CREATE SSN(SHOPSSN)"); self~sure("STRCRG" c g)
::method shares; expose shared; use strict arg shared
::method address; expose ip; return ip
::method sure; use strict arg c; o = self~must(c); return
::class CageTerminal public
::attribute nic get
::method init; expose cage nic run sock lost; use strict arg cage, name, mac, ip, vlan, words; nic = .As400Station~new(name, mac, ip); run = .nil; sock = .nil; lost = ""
::method gatewayIs; expose nic; use strict arg g; nic~gateway = g
::method about; return "a 5250 terminal"
::method panel; return "terminal"
::method holds; return ""
::method do                               /* connect NAME-or-ADDRESS | show | off | KEY row col text / row col text */
  expose cage nic run sock lost
  use strict arg l; parse var l w rest
  if w~lower == "connect" then do
    to = rest~strip; if cage~has(to) then do; h = cage~thing(to); if \h~hasMethod("NIC") then return to "has no 5250 server"; to = cage~addressOf(to); end
    if sock \== .nil then ignore = sock~close; sock = .nil; run = .nil; lost = ""; nic~connections~empty; s = nic~call(to, 23); if \s~isA(.As400WireSocket) then return "NO CONNECTION" s
    sock = s; run = .TN5250RuntimeSession~new("LAB"); self~settle; if lost \== "" then return "NO CONNECTION" lost; return self~text
  end
  if run == .nil then return "not connected"
  if lost \== "" then return "THE LINE IS GONE" lost
  if w~lower == "off" then do; ignore = sock~close; self~settle; run = .nil; return "signed off the line"; end
  if w~lower == "show" then do; self~settle; if lost \== "" then return "THE LINE IS GONE" lost; return self~text; end
  aid = self~aid(w~upper); if aid == "" then return "a key is ENTER, F1 to F24, PAGEUP, PAGEDOWN or HELP, not" w
  b = "0101"x || aid; do while rest \== ""; parse var rest r c t " / " rest; if \r~datatype("W") | \c~datatype("W") then return "KEY row column text / row column text"; if r < 1 | r > 27 | c < 1 | c > 132 then return "there is no place" r c; b = b || "11"x || d2c(r) || d2c(c) || dspfToEbcdic(t~strip); end
  self~say(.TelnetCodec~frameRecord(.TN5250RecordCodec~encode("00"x, b)~value)); self~settle; if lost \== "" then return "THE LINE IS GONE" lost; return self~text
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
    if b == "" then do; lost = "the other end closed the connection"; if sock~connection~closeReason~string~pos("timeout") > 0 then lost = "no answer"; leave; end
    idle = 0; r = run~feedNetwork(b); if r~ok then self~say(r~value~outboundBytes)
  end
::method text private; expose run; t = .array~new; do r over run~snapshot~textRows; t~append(r~translate(" ", "00"x)~strip("T")); end; return t~toString("L", "0A"x)
::method screen                           /* the fields too, for a page that draws it -> .directory: rows, fields (.array of row col length kind), cursor, or .nil */
  expose run lost; if run == .nil | lost \== "" then return .nil; return run~snapshot
