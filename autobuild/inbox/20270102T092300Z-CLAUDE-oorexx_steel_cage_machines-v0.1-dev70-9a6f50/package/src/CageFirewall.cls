/* CageFirewall.cls -- the firewall of a machine of a cage: ufw on a virtual Linux, the cmdlets of NetFirewall on a virtual Windows, and the
 * wall itself, which stands at the network card and looks at each new connection from outside.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 * All from general knowledge (ufw 0.36, Windows 11); not compared with real ones. Only what comes in is filtered: TCP connections, questions
 * to a name server (UDP 53) and ping. An answer to what the machine itself asked comes in, as with every firewall that knows connections.
 */
::requires "ShellCommands.cls"
::requires "PsShell.cls"
::requires "Tcp.cls"

/* ------------------------------------------------------------------ the wall at the card */
::class CageWall public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-02"
::attribute active
::attribute rules          /* Array of Directory: action allow|deny|reject, proto tcp|udp|any|icmp, ports "" or "80,443 8000:8010", from "" or an address with its mask, and what a tool keeps with it */
::attribute policy         /* for what no rule names: allow, deny, reject */
::attribute ping           /* ufw lets a ping in before it looks at the rules */
::attribute tables         /* the chain INPUT of iptables (.CageTables), or .nil */
::attribute first          /* .true: the first rule that fits decides (ufw). .false: a deny comes before every allow (Windows) */
::method init
  self~active = .false; self~rules = .array~new; self~policy = "deny"; self~ping = .true; self~first = .true; self~tables = .nil
::method verdict
  use strict arg proto, from, port
  if \self~active then return "allow"
  if proto == "icmp", self~ping then return "allow"
  found = ""
  do r over self~rules
    if r~at("off") == .true then iterate
    if r["proto"] \== "any", r["proto"] \== proto then iterate; if proto == "icmp", r["proto"] \== "icmp", r["ports"] \== "" then iterate
    if \self~fitsPort(r["ports"], port) then iterate; if \self~fitsFrom(r["from"], from) then iterate
    if self~first then return r["action"]
    if r["action"] == "deny" then return "deny"; found = "allow"
  end
  if found \== "" then return found
  return self~policy
::method fitsPort class
  use strict arg ports, port
  if ports == "" then return .true
  do p over ports~translate(" ", ",")~makeArray(" "); if p == "" then iterate; parse var p a ":" b; if b == "" then b = a; if port >= a, port <= b then return .true; end
  return .false
::method fitsPort; forward to (self~class)
::method fitsFrom; forward to (self~class)
::method fitsFrom class
  use strict arg net, ip
  if net == "" then return .true
  do one over net~translate(" ", ",")~makeArray(" ")
    if one == "" then iterate; parse var one a "/" bits; if bits == "" then bits = 32; numeric digits 12
    if self~number(a) % (2 ** (32 - bits)) = self~number(ip) % (2 ** (32 - bits)) then return .true
  end
  return .false
::method number class; use strict arg ip; numeric digits 12; parse var ip a "." b "." c "." d; return ((a * 256 + b) * 256 + c) * 256 + d
::method address class          /* 10.0.0.0/8, 10.0.0.1 */
  use strict arg t
  parse var t ip "/" bits; if t~pos("/") > 0 then if bits == "" | bits~verify("0123456789") > 0 | bits > 32 then return .false
  p = ip~makeArray("."); if p~items \= 4 then return .false; do x over p; if x == "" | x~verify("0123456789") > 0 | x > 255 then return .false; end; return .true
::method drop          /* an Array keeps a hole where removeItem took something; this closes it */
  use strict arg r
  do k = 1 to self~rules~items; if self~rules[k] == r then do; self~rules~delete(k); return; end; end
::method text
  more = ""; if self~tables \== .nil then more = self~tables~text
  if \self~active, self~rules~items = 0 then return more
  t = more || "firewall" self~active self~policy; do r over self~rules; t = t || "0a"x || "  rule" r["action"] r["proto"] r["ports"] r["from"]; end; return t
/* a class of card -> the same class with a place for a wall. Made once for each class */
::method over class
  expose made
  use strict arg card
  if \var("MADE") then made = .identityTable~new
  if made[card] == .nil then do
    c = card~subclass(card~id || "Walled"); do k over .array~of("RECEIVEONPORT", "WALL", "WALL=", "REFUSED"); c~define(k, .CageWalledCard~method(k)~copy); end
    made[card] = c
  end
  return made[card]

/* the methods that are put into a class of card */
::class CageWalledCard
::method wall; expose wall; if \var("WALL") then return .nil; return wall
::method "wall="; expose wall; use strict arg wall
::method receiveOnPort
  expose wall
  use arg port, frame, past = .false
  if past | \var("WALL") then return self~receiveOnPort:super(port, frame)
  if wall == .nil then return self~receiveOnPort:super(port, frame)
  kind = ""; f = frame["payload"]
  /* iptables looks at every packet, also at the answers to what this machine asked: who drops them cannot ask any more */
  if wall~tables \== .nil, frame["proto"] \== "arp", frame["dstMac"]~upper == port~macAddress~upper, frame["dstIp"] == port~ipAddress then do
    v = wall~tables~packet(frame); if v == "deny" then do; self~count("dropped"); return "DROP firewall" self~name; end
    if v == "reject" then return self~refused(port, frame)
  end
  select
    when \wall~active | frame["dstMac"]~upper \== port~macAddress~upper | frame["dstIp"] \== port~ipAddress then nop
    when f == "tcp-syn" then kind = "tcp"
    when f~left(5) == "TCP1 " then do; s = .TcpSegment~decode(f); if s \== .nil then if .TcpSegment~hasFlag(s["flags"], "SYN"), \.TcpSegment~hasFlag(s["flags"], "ACK") then kind = "tcp"; end
    when f == "echo-request" then kind = "icmp"
    when frame["proto"] == "udp", frame["dstPort"] = 53 then kind = "udp"
    otherwise nop
  end
  if kind == "" then return self~receiveOnPort:super(port, frame)
  v = wall~verdict(kind, frame["srcIp"], frame["dstPort"]); if v == "allow" | v == "limit" then return self~receiveOnPort:super(port, frame)
  if v == "reject", kind == "tcp" then return self~refused(port, frame)
  self~count("dropped"); return "DROP firewall" self~name
/* as if nobody listened there */
::method refused
  use strict arg port, frame
  if frame["payload"] == "tcp-syn" then return self~replyFrame(port, frame, "tcp", port~ipAddress, frame["dstPort"], "tcp-rst")
  if frame["payload"]~left(5) \== "TCP1 " then do; self~count("dropped"); return "DROP firewall" self~name; end
  l = self~listeners; h = l~remove(frame["dstPort"]); out = self~receiveOnPort(port, frame, .true); if h \== .nil then l[frame["dstPort"]] = h; return out

/* ------------------------------------------------------------------ ufw */
::class CageUfw public subclass ShellCommand
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-02"
::constant services "ssh 22/tcp openssh 22/tcp http 80/tcp https 443/tcp domain 53 smtp 25/tcp mysql 3306/tcp postgresql 5432/tcp ftp 21/tcp telnet 23/tcp imap 143/tcp imaps 993/tcp pop3 110/tcp ldap 389 ldaps 636 ntp 123/udp snmp 161"
::method run
  expose w io wall
  use strict arg exec, argv, io
  w = exec~world; nl = "0a"x; host = .nil; if w~net \== .nil then host = w~net~machine~host
  if host == .nil then self~no("on a machine without a network card"); if \host~hasMethod("WALL") then self~no("on a machine that stands in no cage")
  words = .array~new; force = .false; do i = 2 to argv~items; if argv[i] == "--force" then force = .true; else if argv[i]~left(2) == "--" then self~no(argv[i]); else words~append(argv[i]); end
  if words~items = 0 then do; self~err(io, "ERROR: not enough args"); return 1; end
  if words[1] == "version" then self~no("version")
  if w~user \== "root" then do; self~err(io, "ERROR: You need to be root to run this script"); return 1; end
  wall = host~wall; if wall == .nil then do; wall = .CageWall~new; host~wall = wall; end
  verb = words[1]~lower
  select
    when verb == "enable" then do; wall~active = .true; return self~say("Firewall is active and enabled on system startup"); end
    when verb == "disable" then do; wall~active = .false; return self~say("Firewall stopped and disabled on system startup"); end
    when verb == "reload" then do; if wall~active then return self~say("Firewall reloaded"); return self~say("Firewall not enabled (skipping reload)"); end
    when verb == "reset" then do; if \force then self~no("reset without --force (it asks at the keyboard)"); wall~active = .false; wall~rules = .array~new; wall~policy = "deny"; return self~say("Resetting all rules to installed defaults."); end
    when verb == "status" then return self~status(words)
    when verb == "logging" then self~no("logging")
    when verb == "default" then do
      what = ""; if words~items >= 2 then what = words[2]~lower; dir = "incoming"; if words~items >= 3 then dir = words[3]~lower
      if wordpos(what, "allow deny reject") = 0 | wordpos(dir, "incoming outgoing routed") = 0 then return self~bad("Invalid syntax")
      if dir == "incoming" then wall~policy = what; else if dir \== "outgoing" | what \== "allow" then self~no("default" what dir "(only what comes in is filtered)")
      return self~say("Default" dir "policy changed to '" || what || "'" || nl || "(be sure to update your rules accordingly)")
    end
    when verb == "app" then do
      if words~items \= 2 | words[words~items]~lower \== "list" then self~no("app, other than app list")
      t = "Available applications:"; do a over self~apps; parse var a n "|" .; t = t || nl || "  " || n; end; return self~say(t)
    end
    when verb == "delete" then do
      if words~items = 2, words[2]~datatype("W") then do
        list = self~lines; if words[2] < 1 | words[2] > list~items then do; self~err(io, "ERROR: Could not find rule '" || words[2] || "'"); return 1; end
        if \force then self~no("delete" words[2] "without --force (it asks at the keyboard)")
        x = list[words[2]]; if x[2] == "6" then x[1]["v6"] = .false; else x[1]["v4"] = .false; if \x[1]["v6"], \x[1]["v4"] then wall~drop(x[1]); if x[2] == "6" then return self~say("Rule deleted (v6)"); return self~say("Rule deleted")
      end
      r = self~rule(words~section(2)); if r~isA(.String) then return self~bad(r)
      do q over wall~rules; if self~same(q, r) then do; wall~drop(q); self~say("Rule deleted"); if q["v6"] then self~say("Rule deleted (v6)"); return 0; end; end
      self~say("Could not delete non-existent rule"); if r["v6"] then self~say("Could not delete non-existent rule (v6)"); return 0
    end
    when verb == "insert" then do
      if words~items < 3 then return self~bad("Invalid syntax"); at = words[2]; if at~verify("0123456789") > 0 then return self~bad("Invalid position '" || at || "'")
      r = self~rule(words~section(3)); if r~isA(.String) then return self~bad(r); n = 0; do q over wall~rules; if q["v4"] then n = n + 1; end
      if at < 1 | at > n then return self~bad("Invalid position '" || at || "'")
      if at = 1 then wall~rules~insert(r, .nil); else wall~rules~insert(r, at - 1)
      if wall~active then word = "Rule inserted"; else word = "Rules updated"; self~say(word); if r["v6"] then self~say(word "(v6)"); return 0
    end
    when wordpos(verb, "allow deny reject limit") > 0 then do
      r = self~rule(words); if r~isA(.String) then return self~bad(r)
      do k = 1 to wall~rules~items
        q = wall~rules[k]; if \self~same(q, r, .false) then iterate
        if q["action"] == r["action"] then do; self~say("Skipping adding existing rule"); if r["v6"] then self~say("Skipping adding existing rule (v6)"); return 0; end
        wall~rules[k] = r; if wall~active then word = "Rule updated"; else word = "Rules updated"; self~say(word); if r["v6"] then self~say(word "(v6)"); return 0
      end
      wall~rules~append(r); if wall~active then word = "Rule added"; else word = "Rules updated"; self~say(word); if r["v6"] then self~say(word "(v6)"); return 0
    end
    when wordpos(verb, "route show") > 0 then self~no(verb)
    otherwise return self~bad("Invalid syntax")
  end
::method no private; use strict arg what; raise syntax 93.900 array("virtual shell: ufw" what "is not modelled")
::method say private; expose io; use strict arg t; self~out(io, t || "0a"x); return 0
::method bad private; expose io; use strict arg t; self~err(io, "ERROR:" t); return 1
::method apps private
  expose w
  out = .array~new; if w~net~machine~host~listeners \== .nil then if w~services~hasIndex("nginx.service") then out~appendAll(.array~of("Nginx Full|80,443/tcp", "Nginx HTTP|80/tcp", "Nginx HTTPS|443/tcp")); if w~services~hasIndex("ssh.service") then out~append("OpenSSH|22/tcp"); return out
::method same private
  use strict arg a, b, action = .true
  if action, a["action"] \== b["action"] then return .false
  return a["proto"] == b["proto"] & a["ports"] == b["ports"] & a["from"] == b["from"] & a["app"] == b["app"]
/* allow 80/tcp | allow ssh | allow 'Nginx HTTP' | allow [in] [proto tcp] [from ADDRESS] [to any] [port N] [proto tcp]  -> a rule, or why not */
::method rule private
  use strict arg words
  r = .directory~new; r["action"] = words[1]~lower; r["proto"] = "any"; r["ports"] = ""; r["from"] = ""; r["app"] = ""; r["v4"] = .true; r["v6"] = .true; r["comment"] = ""
  if wordpos(r["action"], "allow deny reject limit") = 0 then return "Invalid syntax"
  list = words~section(2); if list~items > 0 then if list[1]~lower == "in" then list = list~section(2); else if list[1]~lower == "out" then self~no("a rule for what goes out")
  if list~items >= 2 then if list[list~items - 1]~lower == "comment" then do; r["comment"] = list[list~items]; list = list~section(1, list~items - 2); end
  if list~items = 0 then return "Invalid syntax"
  if list~items = 1 then return self~simple(r, list[1])
  i = 1; side = "to"
  do while i <= list~items
    k = list[i]~lower; v = ""; if i < list~items then v = list[i + 1]
    select
      when v == "" then return "Invalid syntax"
      when k == "proto" then do; if wordpos(v~lower, "tcp udp any") = 0 then return "Unsupported protocol '" || v || "'"; r["proto"] = v~lower; end
      when k == "from" then do; side = "from"; if v~lower \== "any" then do; if \.CageWall~address(v) then return "Bad source address"; r["from"] = v; r["v6"] = .false; end; end
      when k == "to" then do; side = "to"; if v~lower \== "any" then self~no("a rule with an address after to"); end
      when k == "port" then do; if side == "from" then self~no("a rule with the port of the sender"); if \self~portOk(v) then do; n = wordpos(v~lower, self~services); if n = 0 then return "Bad port '" || v || "'"; parse value self~services~word(n + 1) with v "/" p; if p \== "" then r["proto"] = p; end; r["ports"] = v; end
      when k == "app" then return self~simple(r, v)
      when k == "on" then self~no("a rule with the name of a card (on)")
      otherwise return "Invalid syntax"
    end
    i = i + 2
  end
  if r["ports"]~verify(",:", "M") > 0, r["proto"] == "any" then return "Must specify 'tcp' or 'udp' with multiple ports"
  return r
::method portOk private
  use strict arg p
  if p == "" | p~verify("0123456789,:") > 0 then return .false
  do x over p~translate("  ", ",:")~makeArray(" "); if x == "" then iterate; if x < 1 | x > 65535 then return .false; end
  return .true
::method simple private
  use strict arg r, t
  do a over self~apps; parse var a n "|" p "/" proto; if n~caselessEquals(t) then do; r["ports"] = p; r["proto"] = proto; r["app"] = n; return r; end; end
  n = wordpos(t~lower, self~services); if n > 0, t~datatype("W") = 0 then t = self~services~word(n + 1)
  parse var t p "/" proto; if p~verify("0123456789,:") > 0 then return "Could not find a profile matching '" || t || "'"
  if \self~portOk(p) then return "Bad port '" || p || "'"
  if proto \== "" then do; if wordpos(proto~lower, "tcp udp") = 0 then return "Invalid syntax"; r["proto"] = proto~lower; end
  if p~verify(",:", "M") > 0, r["proto"] == "any" then return "Must specify 'tcp' or 'udp' with multiple ports"
  r["ports"] = p; return r
/* the lines of status: (rule, 4 or 6), first all of IPv4 */
::method lines private
  expose wall
  out = .array~new; do v over .array~of("4", "6"); do r over wall~rules; if r["v" || v] then out~append(.array~of(r, v)); end; end; return out
::method status private
  expose wall
  use strict arg words
  nl = "0a"x; how = ""; if words~items > 1 then how = words[2]~lower; if wordpos(how, "verbose numbered") = 0, how \== "" then return self~bad("Invalid syntax")
  if \wall~active then return self~say("Status: inactive")
  t = "Status: active"; if how == "verbose" then t = t || nl || "Logging: on (low)" || nl || "Default:" wall~policy "(incoming), allow (outgoing), disabled (routed)" || nl || "New profiles: skip"
  list = self~lines; if list~items = 0 then return self~say(t)
  pad = ""; if how == "numbered" then pad = "     "
  t = t || nl || nl || pad || "To"~left(26) || " Action      From" || nl || pad || "--"~left(26) || " ------      ----"; k = 0; last = ""
  do x over list
    r = x[1]; six = ""; if x[2] == "6" then six = " (v6)"; k = k + 1; if last == "4", x[2] == "6", how \== "numbered" then nop; last = x[2]
    to = r["ports"]; if r["proto"] \== "any", to \== "" then to = to || "/" || r["proto"]; if to == "" then do; to = "Anywhere"; if r["proto"] \== "any" then to = to || "/" || r["proto"]; end; if r["app"] \== "" then if how == "verbose" then to = to "(" || r["app"] || ")"; else to = r["app"]
    from = "Anywhere"; if r["from"] \== "" then from = r["from"]; act = r["action"]~upper; if how \== "" then act = act "IN"
    line = (to || six)~left(max(26, (to || six)~length)) act~left(11) (from || six)~left(26); if r["comment"] \== "" then line = line "#" r["comment"]
    if how == "numbered" then line = "[" || k~right(2) || "]" line; t = t || nl || line
  end
  return self~say(t || nl)

/* ------------------------------------------------------------------ iptables */
/* the chain INPUT. A rule: Directory proto, ports, from, in, states, icmp, target, and how it was typed */
::class CageTables public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-02"
::attribute rules
::attribute policy
::attribute others          /* the policies of FORWARD and OUTPUT: this machine passes nothing on, and OUTPUT stays ACCEPT */
::method init; self~rules = .array~new; self~policy = "ACCEPT"; self~others = "ACCEPT"
::method text
  if self~policy == "ACCEPT", self~rules~items = 0 then return ""
  t = "iptables" self~policy; do r over self~rules; t = t || "0a"x || " " self~spec(r); end; return t || "0a"x
::method packet
  use strict arg frame
  f = frame["payload"]; proto = frame["proto"]; state = "ESTABLISHED"; echo = f == "echo-request"
  select
    when f == "tcp-syn" | echo then state = "NEW"
    when f~left(5) == "TCP1 " then do; s = .TcpSegment~decode(f); if s \== .nil then if .TcpSegment~hasFlag(s["flags"], "SYN"), \.TcpSegment~hasFlag(s["flags"], "ACK") then state = "NEW"; end
    when proto == "udp", frame["dstPort"] = 53 then state = "NEW"
    otherwise nop
  end
  do r over self~rules
    if r["proto"] \== "all", r["proto"] \== proto then iterate; if r["in"] == "lo" then iterate
    if r["states"] \== "", wordpos(state, r["states"]~translate(" ", ",")) = 0 then iterate
    if r["icmp"] \== "" then if (r["icmp"] == "echo-request") \== echo then iterate
    if \.CageWall~fitsPort(r["ports"], frame["dstPort"]) then iterate; if \.CageWall~fitsFrom(r["from"], frame["srcIp"]) then iterate
    return self~means(r["target"])
  end
  return self~means(self~policy)
::method means private; use strict arg t; return word("allow deny reject", wordpos(t, "ACCEPT DROP REJECT"))
/* as -S writes it */
::method spec
  use strict arg r
  t = ""; if r["from"] \== "" then do; f = r["from"]; if f~pos("/") = 0 then f = f || "/32"; t = t "-s" f; end
  if r["in"] \== "" then t = t "-i" r["in"]; if r["proto"] \== "all" then t = t "-p" r["proto"]
  if r["ports"] \== "" then if r["multi"] then t = t "-m multiport --dports" r["ports"]; else t = t "-m" r["proto"] "--dport" r["ports"]
  if r["icmp"] \== "" then t = t "-m icmp --icmp-type 8"
  if r["states"] \== "" then t = t "-m" r["with"] "--" || word("state ctstate", 1 + (r["with"] == "conntrack")) r["states"]
  if r["comment"] \== "" then do; c = r["comment"]; if c~pos(" ") > 0 then c = '"' || c || '"'; t = t "-m comment --comment" c; end
  t = t "-j" r["target"]; if r["target"] == "REJECT" then t = t "--reject-with" r["with what"]; return t~strip("L")
::class CageIptables public subclass ShellCommand
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-02"
::method run
  expose io tab
  use strict arg exec, argv, io
  w = exec~world; host = .nil; if w~net \== .nil then host = w~net~machine~host
  if host == .nil then self~no("on a machine without a network card"); if \host~hasMethod("WALL") then self~no("on a machine that stands in no cage")
  if argv~items = 1 then return self~bad("no command specified")
  if w~user \== "root" then do; self~err(io, "iptables v1.8.9 (nf_tables): Could not fetch rule set generation id: Permission denied (you must be root)"); return 4; end
  if host~wall \== .nil then if host~wall~active then self~no("beside an active ufw (ufw writes its own chains)")
  tab = .nil; if host~wall \== .nil then tab = host~wall~tables; fresh = tab == .nil; if fresh then tab = .CageTables~new
  verb = ""; chain = ""; numeric = .false; numbered = .false; rest = .array~new; i = 2; full = .directory~of(.array~of("--append", "-A"), .array~of("--insert", "-I"), .array~of("--delete", "-D"), .array~of("--list", "-L"), .array~of("--list-rules", "-S"), .array~of("--flush", "-F"), .array~of("--policy", "-P"), .array~of("--check", "-C"))
  do while i <= argv~items
    a = argv[i]; i = i + 1; if full~hasIndex(a) then a = full[a]
    select
      when a == "-t" | a == "--table" then do; if argv~at(i) \== "filter" then self~no("-t" argv~at(i)~string); i = i + 1; end
      when a == "-n" | a == "--numeric" then numeric = .true
      when a == "--line-numbers" then numbered = .true
      when a == "-w" then nop
      when verb == "", a~length = 2, pos(a~subChar(2), "AIDLSFPC") > 0, a~left(1) == "-" then do; verb = a~subChar(2); if i <= argv~items then if argv[i]~left(1) \== "-" then do; chain = argv[i]; i = i + 1; end; end
      when verb == "", a~left(2) \== "--", a~left(1) == "-", a~verify("-Lnx") = 0, a~pos("L") > 0 then do; verb = "L"; numeric = a~pos("n") > 0; if i <= argv~items then if argv[i]~left(1) \== "-" then do; chain = argv[i]; i = i + 1; end; end
      when a == "-v" | a~abbrev("-v") | a == "-x" | a == "-Z" then self~no(a "(nothing counts packets here)")
      otherwise do; if verb == "", a~left(1) == "-" then self~no(a); rest~append(a); end
    end
  end
  if chain \== "", wordpos(chain, "INPUT FORWARD OUTPUT") = 0 then do; if verb == "L" | verb == "F" | verb == "S" | verb == "A" then do; self~err(io, "iptables: No chain/target/match by that name."); return 1; end; self~no("the chain" chain); end
  st = 0
  select
    when verb == "" then return self~bad("no command specified")
    when verb == "L" then do c over .array~of("INPUT", "FORWARD", "OUTPUT"); if chain \== "", chain \== c then iterate; self~show(c, numeric, numbered, chain == "" & c \== "OUTPUT"); end
    when verb == "S" then do
      do c over .array~of("INPUT", "FORWARD", "OUTPUT"); if chain \== "", chain \== c then iterate; p = "ACCEPT"; if c == "INPUT" then p = tab~policy; if c == "FORWARD" then p = tab~others; self~out(io, "-P" c p || "0a"x); end
      if chain == "" | chain == "INPUT" then do r over tab~rules; self~out(io, "-A INPUT" tab~spec(r) || "0a"x); end
    end
    when verb == "F" then if chain == "" | chain == "INPUT" then tab~rules = .array~new
    when verb == "P" then do
      if chain == "" | rest~items \= 1 then return self~bad("-P requires a chain and a policy"); if wordpos(rest[1], "ACCEPT DROP") = 0 then do; self~err(io, "iptables: Bad policy name. Run `dmesg' for more information."); return 1; end
      if chain == "OUTPUT", rest[1] == "DROP" then self~no("-P OUTPUT DROP (only what comes in is filtered)"); if chain == "INPUT" then tab~policy = rest[1]; if chain == "FORWARD" then tab~others = rest[1]
    end
    otherwise do
      if chain == "" then return self~bad("option """ || "-" || verb || """ requires an argument")
      if chain \== "INPUT" then self~no("a rule in the chain" chain); at = 1
      if (verb == "I" | verb == "D"), rest~items > 0 then if rest[1]~datatype("W") then do; at = rest[1]; rest = rest~section(2); if verb == "D" then do
        if at < 1 | at > tab~rules~items then do; self~err(io, "iptables: Index of deletion too big."); return 1; end; tab~rules~delete(at); return 0; end; end
      r = self~rule(rest); if \r~isA(.Directory) then return r
      select
        when verb == "A" then tab~rules~append(r)
        when verb == "I" then do; if at < 1 | at > tab~rules~items + 1 then do; self~err(io, "iptables: Index of insertion too big."); return 1; end; if at = 1 then tab~rules~insert(r, .nil); else tab~rules~insert(r, at - 1); end
        otherwise do
          k = 0; do n = 1 to tab~rules~items; if tab~spec(tab~rules[n]) == tab~spec(r) then do; k = n; leave; end; end
          if k = 0 then do; self~err(io, "iptables: Bad rule (does a matching rule exist in that chain?)."); return 1; end; if verb == "D" then tab~rules~delete(k)
        end
      end
    end
  end
  if fresh, tab~policy \== "ACCEPT" | tab~rules~items > 0 | tab~others \== "ACCEPT" then do; if host~wall == .nil then host~wall = .CageWall~new; host~wall~tables = tab; end
  return st
::method no private; use strict arg what; raise syntax 93.900 array("virtual shell: iptables" what "is not modelled")
::method bad private; expose io; use strict arg t; self~err(io, "iptables v1.8.9 (nf_tables):" t); self~err(io, "Try `iptables -h' or 'iptables --help' for more information."); return 2
::method rule private
  use strict arg words
  r = .directory~new; do k over .array~of("ports", "from", "in", "states", "icmp", "target", "comment"); r[k] = ""; end; r["proto"] = "all"; r["multi"] = .false; r["with"] = ""; r["with what"] = "icmp-port-unreachable"; i = 1
  do while i <= words~items
    k = words[i]; v = words~at(i + 1); if k == "!" then self~no("a rule with !"); if v == .nil then return self~bad('option "' || k || '" requires an argument'); i = i + 2
    select
      when k == "-p" | k == "--protocol" then do; v = v~lower; if wordpos(v, "tcp udp icmp all") = 0 then self~no("-p" v); r["proto"] = v; end
      when k == "-s" | k == "--source" | k == "--src" then do; if \.CageWall~address(v) then return self~bad("host/network `" || v || "' not found"); if v \== "0.0.0.0/0" then r["from"] = v; end
      when k == "-i" | k == "--in-interface" then r["in"] = v
      when k == "-m" | k == "--match" then do; if wordpos(v, "tcp udp icmp state conntrack multiport comment") = 0 then self~no("-m" v); if v == "state" | v == "conntrack" then r["with"] = v; if v == "multiport" then r["multi"] = .true; end
      when k == "--dport" | k == "--destination-port" | k == "--dports" then do
        if r["proto"] \== "tcp", r["proto"] \== "udp" then return self~bad('unknown option "' || k || '"'); if k == "--dports", \r["multi"] then return self~bad('unknown option "--dports"')
        n = wordpos(v~lower, .CageUfw~services); if n > 0, \v~datatype("W") then parse value .CageUfw~services~word(n + 1) with v "/" .
        if v~verify("0123456789:" || copies(",", r["multi"])) > 0 then return self~bad("invalid port/service `" || v || "' specified"); do x over v~translate("  ", ",:")~makeArray(" "); if x \== "" then if x > 65535 then return self~bad("invalid port/service `" || v || "' specified"); end; r["ports"] = v
      end
      when k == "--state" | k == "--ctstate" then do; if r["with"] == "" then return self~bad('unknown option "' || k || '"'); do x over v~makeArray(","); if wordpos(x, "NEW ESTABLISHED RELATED INVALID") = 0 then return self~bad("Bad" r["with"] "state """ || x || """"); end
        o = ""; do x over .array~of("INVALID", "NEW", "RELATED", "ESTABLISHED"); if wordpos(x, v~translate(" ", ",")) > 0 then o = o || "," || x; end; r["states"] = o~substr(2); end
      when k == "--icmp-type" then do; if wordpos(v, "8 echo-request") = 0 then self~no("--icmp-type" v); r["icmp"] = "echo-request"; end
      when k == "--comment" then r["comment"] = v
      when k == "-j" | k == "--jump" then do; if wordpos(v, "ACCEPT DROP REJECT") = 0 then self~no("-j" v); r["target"] = v; end
      when k == "--reject-with" then do; if wordpos(v, "tcp-reset icmp-port-unreachable") = 0 then self~no("--reject-with" v); r["with what"] = v; end
      otherwise self~no(k)
    end
  end
  if r["target"] == "" then self~no("a rule without -j")
  return r
::method show private
  expose io tab
  use strict arg c, numeric, numbered, gap
  nl = "0a"x; p = "ACCEPT"; rules = .array~new; if c == "INPUT" then do; p = tab~policy; rules = tab~rules; end; if c == "FORWARD" then p = tab~others
  head = ""; if numbered then head = "num  "; t = "Chain" c "(policy" p || ")" || nl || head || "target     prot opt source               destination         " || nl; any = word("anywhere 0.0.0.0/0", 1 + numeric)
  do k = 1 to rules~items
    r = rules[k]; from = r["from"]; if from == "" then from = any; ports = r["ports"]; x = ""
    if ports \== "" then do
      if \numeric then do; o = ""; do q over ports~makeArray(","); n = ""; do m = 1 to .CageUfw~services~words by 2; if .CageUfw~services~word(m) \== "openssh" then if .CageUfw~services~word(m + 1)~makeArray("/")[1] == q then n = .CageUfw~services~word(m); end; if n == "" then n = q; o = o || "," || n; end; ports = o~substr(2); end
      if r["multi"] then x = "multiport dports" ports; else do; s = "dpt:"; if ports~pos(":") > 0 then s = "dpts:"; x = r["proto"] s || ports; end
    end
    if r["icmp"] \== "" then x = x word("icmp", 1) word("echo-request type", 1 + numeric) || copies(" 8", numeric); if r["states"] \== "" then x = x word("state ctstate", 1 + (r["with"] == "conntrack")) r["states"]; if r["comment"] \== "" then x = x "/*" r["comment"] "*/"
    if r["target"] == "REJECT" then x = x "reject-with" r["with what"]
    if numbered then t = t || k~left(4) || " "; t = t || r["target"]~left(10) r["proto"]~left(4) "--  " || from~left(max(20, from~length)) any~left(20) x~strip || nl
  end
  self~out(io, t); if gap then self~out(io, nl)

/* ------------------------------------------------------------------ Windows: the cmdlets of NetFirewall */
::class CagePsFirewall public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2027-01-02"
::constant rulesKey "HKLM\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy"
::method cmdlets class
  t = .directory~new; own = "displayname name inputobject"
  t["new-netfirewallrule"] = "displayname name description direction action protocol localport remoteaddress profile enabled group"
  t["get-netfirewallrule"] = own "direction action enabled"; t["set-netfirewallrule"] = own "action enabled localport remoteaddress protocol newdisplayname"
  do v over .array~of("remove", "enable", "disable"); t[v || "-netfirewallrule"] = own; end
  t["get-netfirewallportfilter"] = "associatednetfirewallrule inputobject"; t["get-netfirewallprofile"] = "name profile all!"; t["set-netfirewallprofile"] = "name profile all! enabled defaultinboundaction defaultoutboundaction"
  return t
::method positionals class
  t = .directory~new; t["new-netfirewallrule"] = 0; do v over .array~of("get", "set", "remove", "enable", "disable"); t[v || "-netfirewallrule"] = 1; end; t["get-netfirewallprofile"] = 1; t["set-netfirewallprofile"] = 1; t["get-netfirewallportfilter"] = 0; return t
::method wallOf class
  use strict arg host
  if \host~hasMethod("WALL") then return .nil
  if host~wall == .nil then do; x = .CageWall~new; x~active = .true; x~policy = "allow"; x~ping = .false; x~first = .false; host~wall = x; end
  return host~wall
::method run
  expose shell wall host
  use strict arg shell, low, b, host
  wall = self~class~wallOf(host); if wall == .nil then shell~nm(b["name"] "on a machine that stands in no cage"); n = b["named"]
  if wordpos(low, "get-netfirewallrule get-netfirewallprofile get-netfirewallportfilter") = 0 then if \shell~mayChange("registry", self~rulesKey) then shell~perr(b["name"] || ": Access is denied.")
  select
    when low == "new-netfirewallrule" then do
      name = self~v(b, "displayname"); if name == "" then shell~nm("New-NetFirewallRule without -DisplayName (it asks for it)")
      dir = self~v(b, "direction", "Inbound")~lower; if dir == "outbound" then shell~nm("a firewall rule for what goes out"); if dir \== "inbound" then shell~perr("New-NetFirewallRule: Cannot bind parameter 'Direction'. Cannot convert value """ || dir || """.")
      act = self~v(b, "action", "Allow")~lower; if wordpos(act, "allow block") = 0 then shell~perr("New-NetFirewallRule: Cannot bind parameter 'Action'. Cannot convert value """ || act || """.")
      r = .directory~new; r["display"] = name; r["name"] = self~v(b, "name", "{" || "rule-" || (wall~rules~items + 1) || "}"); r["description"] = self~v(b, "description"); r["action"] = word("allow deny", 1 + (act == "block")); r["profile"] = self~v(b, "profile", "Any")
      if r["profile"]~lower \== "any" then shell~nm("a firewall rule for one profile (-Profile)")
      r["off"] = \self~yes(self~v(b, "enabled", "True")); self~ports(r, self~v(b, "protocol", "Any"), self~v(b, "localport", "")); self~sender(r, self~v(b, "remoteaddress", ""))
      wall~rules~append(r); return .array~of(self~object(r))
    end
    when low == "get-netfirewallprofile" | low == "set-netfirewallprofile" then return self~profiles(low, b)
    when low == "get-netfirewallportfilter" then do
      out = .array~new; list = .array~new; if b["input"] \== .nil then list = b["input"]; else if n~hasIndex("associatednetfirewallrule") then list = shell~enum(n["associatednetfirewallrule"]); else list = self~all
      do x over list; r = self~of(x); if r == .nil then iterate; o = .PsObj~new("custom"); o~set("Protocol", word("Any TCP UDP ICMPv4", wordpos(r["proto"], "any tcp udp icmp"))); p = r["ports"]; if p == "" then p = "Any"; o~set("LocalPort", p~changeStr(":", "-")); o~set("RemotePort", "Any"); out~append(o); end
      return out
    end
    otherwise nop
  end
  hits = self~chosen(b, low); out = .array~new
  do r over hits
    select
      when low == "get-netfirewallrule" then out~append(self~object(r))
      when low == "remove-netfirewallrule" then wall~drop(r)
      when low == "enable-netfirewallrule" then r["off"] = .false
      when low == "disable-netfirewallrule" then r["off"] = .true
      otherwise do
        if n~hasIndex("action") then r["action"] = word("allow deny", 1 + (self~v(b, "action")~lower == "block")); if n~hasIndex("enabled") then r["off"] = \self~yes(self~v(b, "enabled")); if n~hasIndex("newdisplayname") then r["display"] = self~v(b, "newdisplayname")
        if n~hasIndex("localport") | n~hasIndex("protocol") then self~ports(r, self~v(b, "protocol", word("Any TCP UDP ICMPv4", wordpos(r["proto"], "any tcp udp icmp"))), self~v(b, "localport", r["ports"])); if n~hasIndex("remoteaddress") then self~sender(r, self~v(b, "remoteaddress"))
      end
    end
  end
  return out
::method v private
  expose shell
  use strict arg b, key, default = ""
  x = b["named"]~at(key); if x == .nil then return default
  t = ""; do y over shell~enum(x); t = t || "," || shell~str(y); end; return t~substr(2)
::method yes private; use strict arg t; return wordpos(t~strip("L", "$")~lower, "true 1") > 0
::method all private; expose wall; out = .array~new; do r over wall~rules; out~append(self~object(r)); end; return out
::method ports private
  expose shell
  use strict arg r, proto, ports
  k = wordpos(proto~lower, "any tcp udp icmpv4 6 17 1"); if k = 0 then shell~nm("a firewall rule with -Protocol" proto); r["proto"] = word("any tcp udp icmp tcp udp icmp", k)
  if ports~lower == "any" then ports = ""; ports = ports~changeStr("-", ":")
  if ports \== "", r["proto"] \== "tcp", r["proto"] \== "udp" then shell~perr("New-NetFirewallRule: The protocol must be TCP or UDP when ports are given.")
  if ports~verify("0123456789,:") > 0 then shell~nm("a firewall rule with -LocalPort" ports); r["ports"] = ports
::method sender private
  expose shell
  use strict arg r, from
  if wordpos(from~lower, "any") > 0 then from = ""; do one over from~makeArray(","); if \.CageWall~address(one) then shell~nm("a firewall rule with -RemoteAddress" one); end; r["from"] = from
::method object private
  use strict arg r
  o = .PsObj~new("custom"); o~set("Name", r["name"]); o~set("DisplayName", r["display"]); o~set("Description", r["description"]); o~set("Enabled", word("True False", 1 + r["off"])); o~set("Profile", "Any"); o~set("Direction", "Inbound"); o~set("Action", word("Allow Block", 1 + (r["action"] == "deny"))); return o
::method of private
  expose wall
  use strict arg x; if \x~isA(.PsObj) then return .nil; do r over wall~rules; if r["name"] == x~get("Name") then return r; end; return .nil
::method chosen private
  expose shell wall
  use strict arg b, low
  out = .array~new; n = b["named"]
  if b["input"] \== .nil then do; do x over b["input"]; r = self~of(x); if r \== .nil then out~append(r); end; return out; end
  want = ""; key = "name"; if n~hasIndex("displayname") then do; want = self~v(b, "displayname"); key = "display"; end; else if n~hasIndex("name") then want = self~v(b, "name"); else if b["pos"]~items > 0 then want = shell~str(b["pos"][1])
  do r over wall~rules
    if want \== "" then if \psTruthy(shell~binop("like", r[key]~lower, want~lower, .false)) then iterate
    if low == "get-netfirewallrule" then do; if n~hasIndex("action") then if (self~v(b, "action")~lower == "block") \== (r["action"] == "deny") then iterate; if n~hasIndex("enabled") then if self~yes(self~v(b, "enabled")) == r["off"] then iterate; end
    out~append(r)
  end
  if out~items = 0, want \== "", want~verify("*?", "M") = 0 then shell~cmdErr(b, "No MSFT_NetFirewallRule objects found with property '" || word("InstanceID DisplayName", 1 + (key == "display")) || "' equal to '" || want || "'.  Verify the value of the property and retry.")
  return out
::method profiles private
  expose shell wall
  use strict arg low, b
  n = b["named"]; which = self~v(b, "name"); if which == "" then which = self~v(b, "profile"); if which == "", b["pos"]~items > 0 then do; do y over shell~enum(b["pos"][1]); which = which || "," || shell~str(y); end; which = which~strip("L", ","); end
  if low == "set-netfirewallprofile" then do
    /* this machine has one wall for its three profiles */
    if which \== "", \(which~lower~pos("domain") > 0 & which~lower~pos("private") > 0 & which~lower~pos("public") > 0) then shell~nm("Set-NetFirewallProfile for one of the three profiles (give Domain,Private,Public or -All)")
    if n~hasIndex("defaultoutboundaction") then if self~v(b, "defaultoutboundaction")~lower == "block" then shell~nm("a firewall for what goes out")
    if n~hasIndex("enabled") then wall~active = self~yes(self~v(b, "enabled")); if n~hasIndex("defaultinboundaction") then wall~policy = word("allow deny", 1 + (wordpos(self~v(b, "defaultinboundaction")~lower, "block notconfigured") > 0)); return .array~new
  end
  out = .array~new; do p over .array~of("Domain", "Private", "Public"); if which \== "", wordpos(p~lower, which~lower~translate(" ", ",")) = 0 then iterate; o = .PsObj~new("custom"); o~set("Name", p); o~set("Enabled", word("False True", 1 + wall~active)); o~set("DefaultInboundAction", word("Allow Block", 1 + (wall~policy \== "allow"))); o~set("DefaultOutboundAction", "Allow"); out~append(o); end
  return out
