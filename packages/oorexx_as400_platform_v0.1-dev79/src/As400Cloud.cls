/* As400Cloud.cls - an order for an IBM i in the emulated IBM Cloud, and what comes up: a system of this platform.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The cloud (networks, security groups, routes, faults) is Muse's oorexx_cloud_emulator.
 * Here are: the commands ibmcloud pi ... (workspace, subnet, image, instance), the guest, and the edge between the switch and the cloud.
 * The cloud judges each packet by its own evaluate; what it refuses is dropped without a word, as a firewall does.
 * There is one image, AlchemyOS4.  No image of IBM is here, and nothing goes to IBM: no account, no price, no real machine. */
::requires "As400System.cls"
::requires "As400Telnet.cls"
::requires "As400Ftp.cls"
::requires "As400Snmp.cls"
::requires "As400WireTcp.cls"
::requires "Providers.cls"

/* ---- the machine that was ordered ---- */
::class As400Guest public inherit As400Module
::attribute name get
::attribute address get
::attribute system get                     /* .nil while it is stopped */
::attribute password get                   /* As400RunPassword: of this start, for every user */
::attribute about get                      /* .Directory: what was ordered */
::method init
  expose name address folder gateway drop about system
  use strict arg name, address, gateway, folder, drop, about
  self~nameOf; system = .nil
::method nameOf                            /* a system name has 8 characters and no hyphen */
  expose name
  return name~upper~changeStr("-", "")~left(8)~strip
::method start                             /* the IPL.  The first one finds the network that the order gave it; no server is started by itself */
  expose system folder address gateway drop password
  new = \SysIsFileDirectory(folder"/QSYS.LIB"); system = .As400System~new(folder, self~nameOf); net = system~network; net~atHost = .false
  password = .As400RunPassword~new; net~server = .As400TelnetServer~new(system, password); net~server = .As400FtpServer~new(system, password); net~server = .As400SnmpServer~new(system); v = as400ImapServer(system, password); if v \== .nil then net~server = v; do v over as400HostServers(system, password); net~server = v; end; net~web = .As400Web~new(system, password)
  j = system~newJob("CLOUDINIT", "QSECOFR"); q = "'"
  if new then do c over .array~of("CRTLINETH ETHLINE TEXT('Virtual Ethernet')", "ADDTCPIFC" q || address || q "ETHLINE '255.255.255.0'", "ADDTCPRTE *DFTROUTE NEXTHOP("q || gateway || q")"); o = j~do(c); if \o~ok then call as400Escape "ALC0089", c":" o~text; end
  r = net~plug("ETHLINE", drop, "fibre"); if r~left(1) == "%" then call as400Escape "ALC0089", r
  if new then do c over .array~of("VRYCFG ETHLINE *LIN *ON", "STRTCPIFC" q || address || q); o = j~do(c); if \o~ok then call as400Escape "ALC0089", c":" o~text; end
  f = folder"/servers"; if SysIsFile(f) then do; s = .stream~new(f); all = s~arrayIn; s~close; do n over all; ignore = j~do("STRTCPSVR" n); end; end
  j~end; system~checkpoint
::method stop
  expose system folder
  if system == .nil then return; net = system~network; s = .stream~new(folder"/servers"); s~open("write replace"); do n over .array~of("*TELNET", "*FTP", "*SNMP", "*IMAP", "*SVRMAP", "*SIGNON", "*DATABASE"); if net~serving(n) then do; s~lineOut(n); net~stopServer(n); end; end; do k over net~servers; if k~abbrev("*HTTP/") & net~serving(k) then do; s~lineOut("*HTTP" word(k~substr(7) "*ADMIN", 1 + (k == "*HTTP/ADMIN"))); net~stopServer(k); end; end; s~close
  ignore = net~unplug("ETHLINE"); system~powerDown; system = .nil
::method do                                /* at its console, as QSECOFR -> As400Outcome */
  expose system console
  use strict arg command
  if \var("CONSOLE") then console = .nil; if console == .nil then console = system~newJob("CONSOLE", "QSECOFR"); else if console~system \== system then console = system~newJob("CONSOLE", "QSECOFR")
  o = console~do(command); if console~queueWait \== .nil then o = system~settle(console); system~checkpoint; return o
::method servers
  expose system
  if system == .nil then return .array~new; net = system~network; out = .array~new; do n over net~servers; out~append(net~server(n)); end; return out

/* ---- the edge: one side is in the switch, the other has a drop for each guest ---- */
::class As400CloudEdge public subclass NetworkEndpoint
::attribute cloud get
::attribute seen get                       /* the last verdicts, newest last */
::method init
  expose cloud drops macs flows seen near
  use strict arg mac, address, cloud
  self~init:super("CLOUDEDGE", mac, address, 0, "IBM Cloud edge", "Router")
  drops = .directory~new; macs = .directory~new; flows = .set~new; seen = .array~new; near = address~left(address~lastPos("."))"0/24"
::method near                              /* the network of the customer, which the cloud trusts */
  expose near
  return near
::method dropFor
  expose drops
  use strict arg address
  if \drops~hasIndex(address) then drops[address] = .As400CloudDrop~new(self, address, "0200.0C1D."drops~items~d2x(4)); return drops[address]
::method receiveFrame
  expose macs drops
  use strict arg f
  if f["proto"] == "arp" | f["dstIp"] == self~ipAddress | \drops~hasIndex(f["dstIp"]) then return self~receiveFrame:super(f)
  if f["dstMac"]~upper \== self~macAddress then return "FILTERED not-addressed" self~name
  macs[f["srcIp"]] = f["srcMac"]~upper; return self~into(f)
/* a TCP segment has its own port in it; words have none */
::method flow private
  use strict arg f, back
  a = 0; b = 0; seg = .TcpSegment~decode(f["payload"]); if seg \== .nil then do; a = seg["srcPort"]; b = f["dstPort"]; end
  if back then return f["proto"] f["dstIp"] b f["srcIp"] a; return f["proto"] f["srcIp"] a f["dstIp"] b
::method isReply private                   /* a ping has no port: the question itself is never a reply */
  expose flows
  use strict arg f
  return f["payload"] \== "echo-request" & flows~hasIndex(self~flow(f, .true))
::method into                              /* towards a guest */
  expose cloud drops flows
  use strict arg f
  v = cloud~evaluate(f["srcIp"], f["dstIp"], f["proto"], f["dstPort"]); k = self~flow(f, .false)
  if v~left(5) \== "ALLOW" then if v~word(2) \== "sg-ingress-deny" | \(f["proto"] == "tcp" & flows~hasIndex(k)) & \self~isReply(f) then return self~note(v)      /* a security group knows its connections; nothing else does */
  if v~left(5) == "ALLOW" & \flows~hasIndex(k) then do; flows~put(k); ignore = self~note(v); end
  return drops[f["dstIp"]]~give(f)
::method outOf                             /* from a guest */
  expose cloud drops macs flows near
  use strict arg f
  if drops~hasIndex(f["dstIp"]) then return self~into(f)
  if \self~isReply(f) then do
    if .Cloud~inCidr(f["dstIp"], near) then do
      i = cloud~instance(drops[f["srcIp"]]~owner); if i["sg"] \== "" then if \cloud~sgAllows(i["sg"], "out", f["proto"], f["dstIp"], f["dstPort"]) then return self~note("DROP sg-egress-deny" i["sg"])
      flows~put(self~flow(f, .false))
    end
    else do; v = cloud~evaluate(f["srcIp"], f["dstIp"], f["proto"], f["dstPort"]); if v~left(5) == "ALLOW" then v = "DROP nothing-behind" f["dstIp"] "(the emulated internet has no machines)"; return self~note(v); end
  end
  mac = macs[f["dstIp"]]; if mac == .nil then do
    self~clearQueue; ignore = self~sendFrame("FFFF.FFFF.FFFF", "arp", self~ipAddress, f["dstIp"], 0, 64, 0, "arp-request:"f["dstIp"]); self~pump
    do x over self~received; if x["payload"]~abbrev("arp-reply:"f["dstIp"]":") then mac = x["srcMac"]~upper; end; if mac == .nil then return self~note("DROP nobody-answers-for" f["dstIp"]); macs[f["dstIp"]] = mac
  end
  return self~sendFrame(mac, f["proto"], f["srcIp"], f["dstIp"], f["dstPort"], f["size"], 0, f["payload"])
::method pump
  do 64; w = 0; do c over .NetworkConnector~allConnectors; if c~pendingCount > 0 then do; w = 1; ignore = c~advanceTick; end; end; if w = 0 then return; end
::method note private
  expose seen
  use strict arg v
  seen~append(v); if seen~items > 50 then seen~delete(1); return v

/* the socket in the wall of the data centre, which one guest is plugged into; it is the guest's router, too */
::class As400CloudDrop public subclass NetworkEndpoint
::attribute owner                          /* the instance */
::method init
  expose edge guest
  use strict arg edge, guest, mac
  self~init:super("DROP-"guest, mac, "", 0, "IBM Cloud", "Router"); self~owner = ""
::method receiveFrame
  expose edge guest
  use strict arg f
  if f["proto"] == "arp" then do
    if \f["payload"]~abbrev("arp-request:") then return "QUEUED"; if f["dstIp"] == guest then return "QUEUED"                 /* nobody else has it */
    return self~sendFrame(f["srcMac"], "arp", f["dstIp"], f["srcIp"], 0, 64, 0, "arp-reply:"f["dstIp"]":"self~macAddress)
  end
  if f["srcIp"] \== guest then return "DROP not-its-address" f["srcIp"]                                                    /* an address that only the guest knows of */
  return edge~outOf(f)
::method give
  use strict arg f
  p = .nil; if self~connector \== .nil then p = self~connector~peerOfEnd(self); if p == .nil then return "DROP the guest is off"
  return self~sendFrame(p~macAddress, f["proto"], f["srcIp"], f["dstIp"], f["dstPort"], f["size"], 0, f["payload"])

/* ---- the account ---- */
::class As400IbmCloud public subclass IbmCloud
::constant IMAGE "AlchemyOS4"
::attribute guests get                     /* instance -> As400Guest */
::method init
  expose folder guests workspace nets
  use strict arg folder, region = "eu-gb"
  self~init:super("laboratory", region, "QSECOFR"); guests = .directory~new; workspace = ""; self~edge = .nil; nets = .directory~new
  if \SysIsFileDirectory(folder) then call SysMkDir folder
::method "edge="
  expose edge
  use strict arg e
  edge = e; if e \== .nil then ignore = self~addTrustedNetwork(e~near)
::method edge
  expose edge
  return edge
::method cli                               /* ibmcloud pi ... is here, ibmcloud is ... is Muse's */
  use strict arg text
  w = as400Shell(text); if w~items < 3 then return self~refuse("ibmcloud pi OBJECT VERB ..., or ibmcloud is VERB ...")
  if w[2]~lower \== "pi" then return self~cli:super(text)
  object = w[3]~lower; verb = ""; if w~items > 3 then verb = w[4]~lower; rest = w~section(5)
  if object == "instance" & verb == "console" then do; if rest~items < 2 then return self~refuse("ibmcloud pi instance console get INSTANCE"); return self~pi_instance_console(rest[2]); end
  m = "PI_"object~upper"_"verb~upper~changeStr("-", ""); if \self~hasMethod(m) | object~verify("abcdefghijklmnopqrstuvwxyz") > 0 then return self~refuse("ibmcloud-not-modelled pi" object verb)
  return self~sendWith(m, .array~of(rest))
::method options private                   /* -> .Directory with NAME (the first word) and the options, or the refusal */
  use strict arg words, known, needed = ""
  o = .directory~new; o["NAME"] = ""; i = 0
  do while i < words~items
    i += 1; w = words[i]; if w~left(2) \== "--" then do; if o["NAME"] \== "" then return self~refuse("one name only, not also" w); o["NAME"] = w; iterate; end
    parse var w "--" n "=" v; n = n~lower; if known~wordPos(n) = 0 then return self~refuse("unknown-option --"n "allowed:" known)
    if w~pos("=") = 0 then do; i += 1; if i > words~items then return self~refuse("missing-value --"n); v = words[i]; end
    o[n~upper] = v
  end
  if o["NAME"] == "" then return self~refuse("missing-argument name"); if o["NAME"]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then return self~refuse("bad-name" o["NAME"])
  do n over needed~makeArray(" "); if o[n~upper] == .nil then return self~refuse("missing-option --"n "required"); end
  return o
::method pi_workspace_create               /* a private network of its own: 10.0.0.0/8 */
  expose workspace
  use strict arg words
  o = self~options(words, "datacenter group plan parameters user-tags", "datacenter group plan"); if o~isA(.String) then return o
  if wordPos(o["PLAN"], "public off-prem") = 0 then return self~refuse("plan" o["PLAN"]": public or off-prem")
  r = self~createVpc(o["NAME"], "10.0.0.0/8"); if r~left(2) == "OK" then workspace = o["NAME"]; if r~left(2) \== "OK" then return r; return "OK workspace" o["NAME"] "in" o["DATACENTER"]", targeted"
::method pi_subnet_create
  expose workspace nets
  use strict arg words
  if workspace == "" then return self~refuse("no workspace: ibmcloud pi workspace create")
  o = self~options(words, "cidr-block net-type gateway dns-servers mtu ip-range user-tags advertise arp-broadcast", "cidr-block net-type"); if o~isA(.String) then return o
  if o["NET-TYPE"] \== "private" then return self~refuse("net-type" o["NET-TYPE"]": only private networks are here"); if o["CIDR-BLOCK"]~right(3) \== "/24" then return self~refuse("cidr-block" o["CIDR-BLOCK"]": /24 here")
  r = self~createSubnet(o["NAME"], workspace, o["CIDR-BLOCK"], "", "private"); if r~left(2) \== "OK" then return r
  net = o["CIDR-BLOCK"]; net = net~left(net~lastPos(".")); g = o["GATEWAY"]; if g == .nil then g = net"1"; nets[o["NAME"]] = .array~of(net, g); return "OK subnet" o["NAME"] o["CIDR-BLOCK"] "gateway" g
::method pi_subnet_list
  expose nets
  out = .array~of("Name             Network          Gateway"); do n over nets~allIndexes~sort; out~append(n~left(16) (nets[n][1]"0/24")~left(16) nets[n][2]); end; return out~makeString("L", "0A"x)
::method pi_image_list
  return "ID           Name         OS     State"||"0A"x || "alchemyos4   "self~IMAGE"   ibmi   active"
::method pi_image_listcatalog
  return self~pi_image_list || "0A"x || "This is the catalogue.  No image of IBM is in it."
::method pi_instance_create
  expose workspace nets guests folder
  use strict arg words
  o = self~options(words, "image subnets memory processors processor-type sys-type storage-tier storage-pool key-name user-tags pin-policy", "image subnets"); if o~isA(.String) then return o
  if self~edge == .nil then return self~refuse("nothing leads to the cloud: edge ADDRESS PORT first")
  if \o["IMAGE"]~caselessEquals(self~IMAGE) then return self~refuse("no image" o["IMAGE"] "in the catalogue; there is" self~IMAGE)
  if o["PROCESSOR-TYPE"] \== .nil then if wordPos(o["PROCESSOR-TYPE"], "shared dedicated capped") = 0 then return self~refuse("processor-type" o["PROCESSOR-TYPE"]": shared, dedicated or capped")
  if o["SYS-TYPE"] \== .nil then if wordPos(o["SYS-TYPE"], "s922 e980 s1022 e1080 s1122 e1150 e1180") = 0 then return self~refuse("sys-type" o["SYS-TYPE"])
  do n over .array~of("MEMORY", "PROCESSORS"); if o[n] == .nil then o[n] = word("4 0.25", 1 + (n == "PROCESSORS")); if \o[n]~datatype("N") then return self~refuse(n~lower o[n]); if o[n] <= 0 then return self~refuse(n~lower o[n]); end
  if o["SUBNETS"]~pos(",") > 0 then return self~refuse("one subnet for each instance here"); parse value o["SUBNETS"] with subnet a group .; if nets[subnet] == .nil then return self~refuse("no-subnet" subnet)
  if a \== "" & a~verify("0123456789.") > 0 then do; group = a; a = ""; end; net = nets[subnet][1]
  if a == "" then do i = 10 to 250; a = net || i; if self~findInstanceByIp(a) == .nil then leave; end; if a == nets[subnet][2] then return self~refuse(a "is the gateway")
  n = o["NAME"]; do g over guests~allIndexes; if guests[g]~nameOf == n~upper~changeStr("-", "")~left(8)~strip & g \== n then return self~refuse("the system name of" n "is that of" g); end
  r = self~createPowerVsIbmi(n, subnet, a, group); if r~left(2) \== "OK" then return r
  d = self~edge~dropFor(a); d~owner = n; g = .As400Guest~new(n, a, nets[subnet][2], folder"/"n, d, o); guests[n] = g; g~start
  return "OK instance" n a "in" subnet "status ACTIVE: AlchemyOS4, system name" g~nameOf || "0A"x || "No server is started.  The console: on" n "STRTCPSVR *TELNET"
::method pi_instance_list
  expose guests
  out = .array~of("Name             Status     Address          Processors  Memory"); do n over guests~allIndexes~sort; g = guests[n]; out~append(n~left(16) self~stateOf(n)~left(10) g~address~left(16) g~about["PROCESSORS"]~left(11) g~about["MEMORY"]); end; return out~makeString("L", "0A"x)
::method pi_instance_get
  expose guests
  use strict arg words
  g = self~guest(words); if g~isA(.String) then return g; i = self~instance(g~name); a = g~about; t = "none"; if g~servers~items > 0 then do; t = ""; do v over g~servers; if v~places~items > 0 then t = t v~NAME; end; if t == "" then t = "none"; end
  return .array~of("Name             " g~name, "Image            " self~IMAGE, "Status           " self~stateOf(g~name), "Address          " g~address, "Subnet           " i["subnet"], "Security group   " word(i["sg"] "(none)", 1), "Processors       " a["PROCESSORS"], "Memory           " a["MEMORY"], "Servers          " t~strip)~makeString("L", "0A"x)
::method pi_instance_console
  use strict arg name
  g = self~guest(.array~of(name)); if g~isA(.String) then return g; if g~system == .nil then return self~refuse("instance" name "is stopped")
  return "The console of" name": on" name "COMMAND, as QSECOFR."||"0A"x || "Over the network every user has the password of this start:" g~password~text
::method pi_instance_action
  use strict arg words
  o = self~options(words, "operation", "operation"); if o~isA(.String) then return o; g = self~guest(.array~of(o["NAME"])); if g~isA(.String) then return g
  op = o["OPERATION"]; on = g~system \== .nil
  select
    when wordPos(op, "stop immediate-shutdown") > 0 then do; if \on then return self~refuse("instance" g~name "is stopped"); g~stop; return self~stopInstance(g~name); end
    when op == "start" then do; if on then return self~refuse("instance" g~name "is active"); r = self~startInstance(g~name); if r~left(2) == "OK" then g~start; return r; end
    when wordPos(op, "soft-reboot hard-reboot") > 0 then do; if \on then return self~refuse("instance" g~name "is stopped"); g~stop; g~start; return "OK" op g~name; end
    otherwise return self~refuse("operation" op": start stop immediate-shutdown soft-reboot hard-reboot")
  end
::method guest private
  expose guests
  use strict arg words
  if words~items = 0 then return self~refuse("missing-argument instance"); g = guests[words[1]]; if g == .nil then return self~refuse("no-instance" words[1]); return g
::method stateOf private
  use strict arg name
  if self~instance(name)["state"] == "running" then return "ACTIVE"; return "SHUTOFF"
::method servers
  expose guests
  out = .array~new; do g over guests~allItems; out~appendAll(g~servers); end; return out
::method powerDown                         /* the emulator ends; the instances are as they were at its next start */
  expose guests
  do g over guests~allItems; g~stop; end

/* words as a shell parts them: "one word" */
::routine as400Shell public
  use strict arg t
  out = .array~new; w = ""; in = ""; is = .false
  do c over t~makeArray("")
    select
      when in \== "" then if c == in then in = ""; else w = w || c
      when c == '"' | c == "'" then do; in = c; is = .true; end
      when c == " " then do; if w \== "" | is then out~append(w); w = ""; is = .false; end
      otherwise w = w || c
    end
  end
  if w \== "" | is then out~append(w); return out
