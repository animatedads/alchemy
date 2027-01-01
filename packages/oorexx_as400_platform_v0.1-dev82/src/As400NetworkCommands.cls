/* As400NetworkCommands.cls - the commands of lines, interfaces, routes, hosts and servers, for As400Commands.
 * Architecture: Tom Dyer; the options of WRKNET from the design paper drawn by Gemini.  Code: Claude (Opus 5.6). */
::requires "As400PowerHa.cls"
::requires "As400Core.cls"
::requires "As400Network.cls"
::requires "As400WorkList.cls"

::class As400NetworkCommands public mixinclass Object
::method configures private                /* *IOSYSCFG makes and changes; *JOBCTL is enough to start and to end */
  use strict arg job, orJobControl = .false
  if job~has("*IOSYSCFG") then return
  if orJobControl then do; if job~has("*JOBCTL") then return; call as400Escape "CPF2622", "That needs *IOSYSCFG or *JOBCTL."; end
  call as400Escape "CPF2622", "That needs *IOSYSCFG."
::method newLine private
  use strict arg job, p, kind
  self~configures(job); l = .As400LineDescription~new(p["LIND"], p["TEXT"]); l~attribute = kind; l~online = p["ONLINE"] == "*YES"; l~owner = job~user~ownerOfNew
  ignore = self~system~network; self~system~qsys~add(l); job~complete("Line description" l~name "is created.")
::method do_crtlineth
  use strict arg job, p
  self~newLine(job, p, "ELAN")
::method do_crtlinxtp
  use strict arg job, p
  self~newLine(job, p, "XTP")
::method do_dltlind
  use strict arg job, p
  self~configures(job); l = self~line(p["LIND"]); if wordPos(l~status, "ACTIVE RCYPND") > 0 then call as400Escape "CPF2615", "Line" l~name "is varied on."
  do r over self~system~network~interfaces; if r[3] == l~name then call as400Escape "CPF2615", "Interface" r[1] "is on line" l~name"."; end
  self~system~qsys~remove(l); job~complete("Line description" l~name "is deleted.")
::method line private
  use strict arg name
  ignore = self~system~network; l = self~system~qsys~find(name, "*LIND"); if l == .nil then call as400Escape "CPF2702", "There is no line description" name"."
  return l
::method do_vrycfg
  use strict arg job, p
  self~configures(job, .true); net = self~system~network; t = word("*LIND *CTLD *DEVD", wordPos(p["CFGTYPE"], "*LIN *CTL *DEV"))
  o = self~system~qsys~find(p["CFGOBJ"], t); if o == .nil then call as400Escape "CPF2702", "There is no" t p["CFGOBJ"]"."
  if o~isA(.As400AspDevice) then do; c = self~system~cluster; if p["STATUS"] == "*ON" then c~varyOn(o); else c~varyOff(o); job~complete("Device" o~name "is" o~status~lower"."); return; end
  why = net~vary(o, p["STATUS"] == "*ON"); if why \== "" then call as400Escape "CPF2640", why
  job~complete(o~name "is" o~status~lower".")
/* ---- interfaces ---- */
::method do_addtcpifc
  use strict arg job, p
  self~configures(job); net = self~system~network; a = p["INTNETADR"]~strip; kind = "ELAN"
  if p["LIND"] \== "*LOOPBACK" then kind = self~line(p["LIND"])~attribute
  if kind == "XTP" then do
    if a~verify("0123456789.") = 0 then call as400Escape "ALC0023", "An address of XTP is a service, not a machine: a name such as tn5250.alchemy4, not" a"."
    if a~length > 40 | a~pos(".") = 0 | a~verify(xrange("a", "z")xrange("A", "Z")"0123456789.-") > 0 then call as400Escape "ALC0023", "'"a"' is no name of a service."
    mask = ""
  end
  else do; ignore = as400Address(a); mask = as400Mask(p["SUBNETMASK"]); end
  name = p["ALIASNAME"]; if name == "*NONE" then name = p["LIND"]~strip("L", "*")
  do r over net~interfaces; if r[1]~caselessEquals(a) | r[2] == name then call as400Escape "TCP1B13", "There is an interface" r[1] r[2] "already; ALIASNAME gives another name."; end
  net~put("QATOCIFC", .array~of(a, name, p["LIND"], mask, p["AUTOSTART"], p["TEXT"]~left(50)~strip)); job~complete("Interface" a "is added; STRTCPIFC starts it.")
::method do_chgtcpifc
  use strict arg job, p
  self~configures(job); net = self~system~network; r = net~interface(p["INTNETADR"])~copy; if p["SUBNETMASK"]p["AUTOSTART"]p["TEXT"] == "*SAME*SAME*SAME" then call as400Escape "CPD0071", "Say what to change: SUBNETMASK, AUTOSTART or TEXT."
  if p["SUBNETMASK"] \== "*SAME" then r[4] = as400Mask(p["SUBNETMASK"])
  if p["AUTOSTART"] \== "*SAME" then r[5] = p["AUTOSTART"]
  if p["TEXT"] \== "*SAME" then r[6] = p["TEXT"]~left(50)~strip
  net~put("QATOCIFC", r); job~complete("Interface" r[1] "is changed.")
::method do_rmvtcpifc
  use strict arg job, p
  self~configures(job); net = self~system~network; r = net~interface(p["INTNETADR"])
  if net~statusOf(r[1]) == "ACTIVE" then call as400Escape "TCP1B14", "Interface" r[1] "is active; ENDTCPIFC ends it."
  ignore = net~take("QATOCIFC", .array~of(r[1])); job~complete("Interface" r[1] "is removed.")
::method do_strtcpifc
  use strict arg job, p
  self~configures(job, .true); net = self~system~network; r = net~interface(p["INTNETADR"]); why = net~start(r)
  if why \== "" then call as400Escape why~word(1)~strip("T", ":"), why~subWord(2)
  job~complete("Interface" r[1] "is active.")
::method do_endtcpifc
  use strict arg job, p
  self~configures(job, .true); net = self~system~network; r = net~interface(p["INTNETADR"]); net~stop(r); job~complete("Interface" r[1] "is ended.")
::method do_strtcpsvr
  use strict arg job, p
  self~configures(job, .true); net = self~system~network; if p["SERVER"] \== "*HTTP" then do; do n over self~serversOf(p); job~show(net~startServer(n)); end; return; end
  w = self~webOf; names = .array~of(p["HTTPSVR"]~upper); if names[1] == "*ALL" then names = w~names
  if names~items = 1 then do; job~show(net~startServer(w~prepared(job, names[1]))); return; end
  do n over names; if net~serving(w~class~keyOf(n)) then job~show("HTTP server" n "is active already."); else self~startHttp(job, w, n); end
::method startHttp private                 /* one of all: what does not start is said, and the others go on */
  use strict arg job, w, n
  signal on syntax name no; job~show(self~system~network~startServer(w~prepared(job, n))); return
no: job~show(n":" as400Caught(condition("O"))~string)
::method webOf private
  w = self~system~network~web; if w == .nil then call as400Escape "ALC0021", "Nobody here serves *HTTP: rexx as400.rex FOLDER serve."; return w
::method do_endtcpsvr
  use strict arg job, p
  self~configures(job, .true); net = self~system~network
  if p["SERVER"] == "*HTTP" then do
    n = p["HTTPSVR"]~upper; w = self~webOf; all = .array~new; if n == "*ALL" then do; do k over net~servers; if k~abbrev("*HTTP/") & k \== "*HTTP/ADMIN" & net~serving(k) then all~append(k); end; end; else all~append(w~class~keyOf(n))
    do k over all; if \net~serving(k) then call as400Escape "HTP8016", "HTTP server" n "is not active."; net~stopServer(k); job~complete("HTTP server" k~substr(7) "is ended."); end; return
  end
  do n over self~serversOf(p); net~stopServer(n); job~complete("The server" n "is ended."); end
::constant HOSTSERVERS "*SVRMAP *SIGNON *DATABASE"
::method do_strhostsvr                     /* what a program with IBM's driver needs: all three */
  use strict arg job, p
  self~configures(job, .true); net = self~system~network
  do n over self~HOSTSERVERS~makeArray(" "); if wordPos(p["SERVER"], "*ALL" n) = 0 then iterate; if net~serving(n) then do; job~show("Host server" n "is active already."); iterate; end; job~show(net~startServer(n)); end
::method do_endhostsvr
  use strict arg job, p
  self~configures(job, .true); net = self~system~network
  do n over self~HOSTSERVERS~makeArray(" "); if p["SERVER"] == n | p["SERVER"] == "*ALL" & net~serving(n) then do; net~stopServer(n); job~complete("The host server" n "is ended."); end; end
::method serversOf private
  use strict arg p
  if p["SERVER"] == "*ALL" then do; out = .array~new; do n over self~system~network~servers; if wordPos(n, self~HOSTSERVERS) = 0 & \n~abbrev("*HTTP/") then out~append(n); end; return out; end
  return .array~of(p["SERVER"])
/* ---- routes and hosts ---- */
::method networkOf private                 /* .Array of network, mask */
  use strict arg p
  d = p["RTEDEST"]~strip; m = p["SUBNETMASK"]~strip; if d == "*DFTROUTE" then return .array~of("0.0.0.0", "0.0.0.0")
  if as400Address(d)~bitAnd(as400Address(as400Mask(m))) \== as400Address(d) then call as400Escape "CPD0084", d "is no network of the mask" m"."
  return .array~of(d, m)
::method do_addtcprte
  use strict arg job, p
  self~configures(job); n = self~networkOf(p); ignore = as400Address(p["NEXTHOP"]); n~append(p["NEXTHOP"]); self~system~network~put("QATOCRTE", n, 2); job~complete("Route to" n[1] n[2] "goes by" n[3]".")
::method do_rmvtcprte
  use strict arg job, p
  self~configures(job); n = self~networkOf(p); if \self~system~network~take("QATOCRTE", n) then call as400Escape "TCP1B15", "There is no route" n[1] n[2]"."
  job~complete("Route to" n[1] n[2] "is removed.")
::method do_addtcphte
  use strict arg job, p
  self~configures(job); h = p["HOSTNAME"]~strip~lower; if h == "" | h~length > 64 | h~verify("abcdefghijklmnopqrstuvwxyz0123456789.-_") > 0 then call as400Escape "CPD0084", "'"h"' is no name of a host."
  ignore = as400Address(p["INTNETADR"]); self~system~network~put("QATOCHOST", .array~of(h, p["INTNETADR"])); job~complete("Host" h "is" p["INTNETADR"]".")
::method do_rmvtcphte
  use strict arg job, p
  h = p["HOSTNAME"]~strip~lower; self~configures(job); if \self~system~network~take("QATOCHOST", .array~of(h)) then call as400Escape "TCP1B15", "There is no host" h"."
  job~complete("Host" h "is removed.")
/* ---- the lists ---- */
::method do_wrknet
  use strict arg job, p
  self~interfaceList(job)
::method do_ping
  use strict arg job, p
  net = self~system~network; net~look; h = p["RMTSYS"]~strip; a = h; if h~verify("0123456789.") > 0 then do; a = net~resolve(h); if a == .nil then call as400Escape "ALC0088", "Host" h "is not in the host table: ADDTCPHTE."; end; ignore = as400Address(a)
  if \p["NBRPKT"]~datatype("W") | p["NBRPKT"] < 1 | p["NBRPKT"] > 999 then call as400Escape "CPD0084", "NBRPKT is 1 to 999."
  n = 0; why = ""; do i = 1 to p["NBRPKT"]; r = net~ping(a); if r[2] == "*HOST" then call as400Escape "ALC0088", a "is in the network of the host, by" r[1]", and the platform cannot send a PING there. From the shell of the host you can."
    if r[2] == "" then do; n += 1; job~show("Reply" i "from" a "by" r[1]"."); end; else do; why = r[2]; job~show("Packet" i "to" a":" why"."); end; end
  job~show(n "of" p["NBRPKT"] "answered."); if n = 0 then call as400Escape "ALC0088", "No answer from" a":" why"."
::method do_netstat
  use strict arg job, p
  net = self~system~network
  select case p["OPTION"]
    when "*IFC" then self~interfaceList(job)
    when "*RTE" then do
      w = .As400WorkList~new("Work with Routes", "Destination      Subnet mask      Next hop", "(no routes)")~option(4, "Remove", "RMVTCPRTE RTEDEST('&NET') SUBNETMASK('&MASK')")~key("F11", "Display interfaces", "WRKNET")~key("F15", "Display host table", "NETSTAT OPTION(*HST)")
      do r over net~rows("QATOCRTE"); w~row(r[1]~left(16) r[2]~left(16) r[3], "NET", r[1], "MASK", r[2]); end
      job~work(w)
    end
    when "*HST" then do
      w = .As400WorkList~new("Work with Host Table", "Address          Host", "(no hosts)")~option(4, "Remove", "RMVTCPHTE HOSTNAME('&HOST')")~key("F11", "Display interfaces", "WRKNET")
      do r over net~rows("QATOCHOST"); w~row(r[2]~left(16) r[1]~left(57), "HOST", r[1]); end
      job~work(w)
    end
    otherwise do
      w = .As400WorkList~new("Work with Connections", "Device      From             To                     Job", "(no connections)")~option(4, "End", "&END")~key("F11", "Display interfaces", "WRKNET")
      do k over net~servers
        v = net~server(k); do a over v~places~allIndexes~sort; w~row("*LISTEN     *               " (a":"v~portAt(a))~left(22) v~NAME, "END", ""); end
        do peer over v~peers
          t = "(sign on)"; if peer~job \== .nil then t = peer~job~string; stop = ""; if k == "*TELNET" & peer~device \== "" then stop = "VRYCFG CFGOBJ("peer~device") CFGTYPE(*DEV) STATUS(*OFF)"
          w~row(peer~device~left(11) peer~from~left(16) (peer~place":"v~portAt(peer~place))~left(22) t~left(22), "END", stop)
        end
      end
      job~work(w)
    end
  end
::method interfaceList private
  use strict arg job
  net = self~system~network; net~look; q = self~system~qsys; used = .set~new
  w = .As400WorkList~new("Work with Network Status", "Interface     Line/Type   Address          Status        Description")
  w~option(1, "Start", "&START")~option(2, "Change", "&CHANGE")~option(4, "End", "&END")~option(5, "Display", "&SHOW")~option(8, "Work with jobs", "&JOBS")~option(9, "Vary on", "&ON")~option(10, "Vary off", "&OFF")
  w~key("F11", "Display routes", "NETSTAT OPTION(*RTE)")~key("F15", "Display host table", "NETSTAT OPTION(*HST)")
  do r over net~interfaces
    a = r[1]; kind = r[3]; on = ""; show = "RUNSQL SQL("as400Quoted("SELECT * FROM QUSRSYS/QATOCIFC WHERE ADDRESS =" as400Quoted(a))")"
    if kind \== "*LOOPBACK" then do; used~put(kind); on = kind; show = "DSPOBJD OBJ(QSYS/"kind") OBJTYPE(*LIND)"; l = q~find(kind, "*LIND"); if l \== .nil then kind = "*"l~attribute; end
    self~networkRow(w, r[2]~left(13) kind~left(11) a~left(16) net~statusOf(a)~left(13) r[6]~left(17), on, show, "STRTCPIFC INTNETADR('"a"')", "ENDTCPIFC INTNETADR('"a"')", "CHGTCPIFC INTNETADR('"a"')", "")
  end
  do l over q~objects("*LIND")                                                /* lines that no interface uses */
    if \used~hasIndex(l~name) then self~networkRow(w, l~name~left(13) ("*"l~attribute)~left(11) "-"~left(16) l~status~left(13) l~text~left(17), l~name, "DSPOBJD OBJ(QSYS/"l~name") OBJTYPE(*LIND)", "", "", "", "")
  end
  do k over .array~of("*TELNET", "*FTP")
    a = "-"; t = "INACTIVE"; if net~serving(k) then do; t = "ACTIVE"; v = net~server(k); a = v~places~allIndexes~sort[1]; a = a":"v~portAt(a); end
    self~networkRow(w, word("TN5250D FTPD", 1 + (k == "*FTP"))~left(13) "*SRV       " a~left(16) t~left(13) word("5250-terminals File-transfer", 1 + (k == "*FTP"))~translate(" ", "-"), "", "NETSTAT OPTION(*CNN)", "STRTCPSVR SERVER("k")", "ENDTCPSVR SERVER("k")", "", "NETSTAT OPTION(*CNN)")
  end
  do k over net~servers
    if \k~abbrev("*HTTP/") then iterate; if \net~serving(k) then iterate; n = k~substr(7); v = net~server(k); a = v~places~allIndexes~sort[1]; if n == "ADMIN" then n = "*ADMIN"
    self~networkRow(w, "HTTP"~left(13) "*SRV       " (a":"v~portAt(a))~left(16) "ACTIVE"~left(13) n~left(17), "", "NETSTAT OPTION(*CNN)", "STRTCPSVR SERVER(*HTTP) HTTPSVR("n")", "ENDTCPSVR SERVER(*HTTP) HTTPSVR("n")", "", "NETSTAT OPTION(*CNN)")
  end
  job~work(w)
::method networkRow private
  use strict arg w, text, line, show, start, stop, change, jobs
  on = ""; off = ""; if line \== "" then do; on = "VRYCFG CFGOBJ("line") CFGTYPE(*LIN) STATUS(*ON)"; off = "VRYCFG CFGOBJ("line") CFGTYPE(*LIN) STATUS(*OFF)"; end
  w~row(text, "START", start, "END", stop, "CHANGE", change, "SHOW", show, "JOBS", jobs, "ON", on, "OFF", off)
