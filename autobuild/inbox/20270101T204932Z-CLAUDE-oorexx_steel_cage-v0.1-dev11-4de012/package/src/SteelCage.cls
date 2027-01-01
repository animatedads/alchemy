/* SteelCage.cls - a network from a text file, real machines of the estate on it, and a rewind.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Switch, router, hosts and the network commands of the hosts: Muse.  bash: Claude (Opus 5.5).  PowerShell: Claude (Fable 5.2).  AlchemyOS4: Claude (Opus 5.6).  5250: ChatGPT. */
.SteelCage~kind("as400", .CageAs400); .SteelCage~kind("terminal", .CageTerminal); .SteelCage~kind("terminal3270", .CageTerminal3270); .SteelCage~kind("linux", .CageHost); .SteelCage~kind("windows", .CageWindows)
::requires "ByteLine.cls"
::requires "Os4.cls"
::requires "NetworkDevices.cls"
::requires "VirtualHosts.cls"
::requires "ShellExec.cls"
::requires "PsShell.cls"
::requires "Clouds.cls"
::class SteelCage public
::attribute steps get
::attribute model get
::method fromFile class                   /* a model file; ./ in it means the folder that it lies in */
  use strict arg f, root; s = .stream~new(f); m = s~arrayIn; s~close; h = f~left(f~lastPos("/")); do i = 1 to m~items; if m[i]~left(1) \== "#" then m[i] = (" "m[i])~changeStr(" ./", " "h)~strip("L"); end; return self~new(m, root)
::method init                             /* the lines of a model, and a folder for the disks of the AS/400s */
  expose model root steps builds
  use strict arg model, root
  steps = .array~new; builds = 0; self~build
::method build private
  expose model root builds things sw net cables gate order switches vlans taken off ends late
  builds += 1; things = .directory~new; cables = .directory~new; switches = .directory~new; vlans = .array~new; taken = .directory~new; off = .directory~new; ends = .directory~new; late = .array~new; gate = .directory~new; net = .Network~new("CAGE"); sw = .nil; router = .nil; roads = .array~new; order = .array~new
  do l over model
    parse var l l "#"; if l~strip == "" then iterate; parse value l~space with kind name rest; kind = kind~lower; name = name~upper
    if things~hasIndex(name) & wordPos(kind, "in at pair cable user") = 0 then raise syntax 93.900 array("two things are named" name)
    if kind \== "switch" & sw == .nil then raise syntax 93.900 array("the model begins with a switch")
    parse var rest ip "vlan" vlan "port" port more; ip = ip~strip; vlan = vlan~strip; port = port~strip; more = more~strip; if port~words > 1 then do; more = port~subword(2) more; port = port~word(1); end
    select case kind
      when "switch" then do; s = .CiscoSwitch~new; if sw == .nil then sw = s; things[name] = s; switches[name] = s; self~cli(s, "hostname" name); net~add(s); do v over vlans; self~cli(s, v[1], v[2]); end; end
      when "vlan" then do; vlans~append(.array~of("vlan" name, "name" rest~strip)); do s over switches~allItems; self~cli(s, "vlan" name, "name" rest~strip); end; end
      when "cable" then do                   /* cable SWITCH:N SWITCH:N, a trunk between two switches */
        a = self~socket(name); z = self~socket(rest~word(1)); n = a[2]"-"z[2]; k = 1; do while cables~hasIndex(n); k += 1; n = a[2]"-"z[2]"-"k; end
        do e over .array~of(a, z); self~take(e, "the cable" n); self~cli(e[1], "interface GigabitEthernet0/"e[3], "switchport mode trunk", "no shutdown"); end; self~join(n, a[1]~port(a[3]), z, a[2])
      end
      when "at", "pair", "user" then late~append(l~space)
      when "gateway" then gate[self~subnet(name)] = name      /* the way out of a network when no router has it: an address that switches share */
      when "router" then do
        if router == .nil | \things~hasIndex(name) then do; router = .Router~new(name); things[name] = router; net~add(router); end
        k = 0
        do while rest \== ""                  /* address vlan N port N, and so on */
          parse var rest ip "vlan" v "port" p rest; k += 1; ip = ip~strip; v = v~strip; p = self~socket(p~strip); self~take(p, name); self~access(p, v)
          self~join(name":"k, router~addInterface("Gi0/"k, "0200.0E0E."d2x(k, 4), ip, "255.255.255.0", v), p, name); gate[self~subnet(ip)] = ip
        end
      end
      when "cloud" then do                   /* cloud NAME PROVIDER address vlan N port N  what lies behind it  who may come over the private line .. */
        parse var ip provider ip; ip = ip~strip; parse var more reach trusted; port = self~socket(port); self~take(port, name); self~access(port, vlan)
        h = .CageCloud~new(name, self~mac(things~items), ip, vlan, provider, trusted); things[name] = h; self~join(name, h, port); roads~append(ip reach)
      end
      when "in" then do; h = self~thing(name); if \h~isA(.CageCloud) then raise syntax 93.900 array(name "is not a cloud"); o = h~do(rest); if o~left(1) == "%" then raise syntax 93.900 array(name":" o); end
      when "uses" then self~load(l~space~subword(2))
      otherwise                              /* a machine: KIND NAME address vlan N port N words, or KIND NAME address cloud CLOUD words */
        if \.SteelCage~kinds~hasIndex(kind) then raise syntax 93.900 array("this cage knows no" kind"; it knows switch, vlan, cable, router, gateway, cloud, in, at, pair, uses" .SteelCage~kinds~allIndexes~sort~toString("L", ", "))
        if rest~word(2)~lower == "cloud" then do; o = self~thing(rest~word(3)); if \o~isA(.CageCloud) then raise syntax 93.900 array(rest~word(3) "is not a cloud"); self~inside(kind, name, rest~word(1), o, rest~subword(4)); end
        else do; if port == "" then raise syntax 93.900 array(name "has no port"); port = self~socket(port); self~take(port, name); self~access(port, vlan); h = .SteelCage~kinds[kind]~new(self, name, self~mac(things~items), ip, vlan, more); things[name] = h; order~append(h); self~join(name, self~end(h~nic), port); end
    end
  end
  self~calm
  do n over things~allIndexes
    t = things[n]; if t~isA(.CageCloud) then do; ignore = self~started(n, t); g = gate[self~subnet(t~ipAddress)]; if g \== .nil then t~gateway = g; t~announce; end
    else if self~machine(t) then if \self~end(t~nic)~connector~isA(.CloudSocket) then do      /* the way out of its own network */
      g = gate[self~subnet(self~end(t~nic)~ipAddress)]; if g == .nil then g = ""; t~gatewayIs(g); if t~nic~hasMethod("ANNOUNCE") then t~nic~announce
    end
  end
  do r over roads; parse var r ip net "/" bits; if router \== .nil then do i over router~interfaces~allIndexes; if self~subnet(router~interface(i)~ipAddress) == self~subnet(ip) then ignore = router~addRoute(net, self~mask(bits), ip, i); end; end
  do t over order~copy; if t~hasMethod("READY") then t~ready; end        /* now the whole network stands, and a machine may talk on it */
  do l over late                            /* and what is typed there before anybody comes: at NAME: line, pair NAME NAME address words, user NAME MACHINE... */
    if l~word(1)~lower == "pair" then do; parse var l . a z address words; a = self~thing(a); z = self~thing(z); if \a~hasMethod("PAIRWITH") | a~class \== z~class then raise syntax 93.900 array(l~subword(2, 2) "cannot be a pair: two machines of one kind that knows how"); a~pairWith(z, address, words); end
    else if l~word(1)~lower == "user" then do; parse var l . who places; if who == "" | places == "" then raise syntax 93.900 array(l": user NAME MACHINE..."); do p over places~makeArray(" "); m = self~thing(p); if \m~hasMethod("CAGEUSER") then raise syntax 93.900 array(l":" p~upper "is of a kind that has no users for people"); m~cageUser(who~upper); end; end
    else do; o = self~carry(l~subword(2)); do x over o~makeArray("0A"x); if x~left(1) == "%" then raise syntax 93.900 array(l":" x); end; end
  end
  if late~items > 0 then self~calm
::method kinds class                      /* word of a model -> class of the machine */
  expose k; if \var("k") then k = .directory~new; return k
::method kind class; use strict arg word, cls; self~kinds[word~lower] = cls; return "a" word "is a" cls~id      /* how another package adds one, or takes the place of one */
::method load private                     /* a class file by its plain name, from REXX_PATH; its first lines name its kinds */
  use strict arg f; f = f~strip
  if f~right(4) \== ".cls" | \f~left(f~length - 4)~translate("", "_-")~space(0)~datatype("A") then raise syntax 93.900 array("a class file is one plain name such as BoxMachine.cls, not" f)
  ignore = .context~package~loadPackage(f)
::method machine private; use strict arg t; return \(t~isA(.CiscoSwitch) | t~isA(.Router) | t~isA(.CageCloud))
::method end private; use strict arg nic; if nic~isA(.TestDevice) then return nic~port; return nic
::method nics; expose things; use strict arg n; return self~thing(n)~nic
::method has; expose things; use strict arg n; return things~hasIndex(n~upper)
::method root; expose root builds; use strict arg n; return root"/"builds"-"n      /* a folder on the disk for a machine that needs one */
::method inside private                   /* a machine at an address that a cloud gave out */
  expose things order; use strict arg kind, name, ip, cloud, words, when = ""
  if cloud~cloud~findInstanceByIp(ip) == .nil then raise syntax 93.900 array("this cloud has no machine at" ip)
  h = .SteelCage~kinds[kind]~new(self, name, self~mac(things~items), ip, 0, words); things[name] = h; cloud~holdNic(ip, self~end(h~nic)); h~gatewayIs(self~subnet(ip)".1"); if when == "now" then do; if h~hasMethod("READY") then h~ready; end; else order~append(h)
::method started private                  /* what was started in a cloud and is no machine yet becomes one: Linux, or Windows when its kind says so */
  expose things; use strict arg cname, cloud, when = ""; note = ""
  do l over cloud~holds~makeArray("0A"x)
    if l~word(1) \== "instance" then iterate; i = cloud~cloud~instance(l~word(2)); if i == .nil then iterate; ip = i["privateIp"]; if cloud~holdsNic(ip) then iterate
    n = l~word(2)~upper; if things~hasIndex(n) then do; note = note || "0A"x || "steel cage:" n "is a name that is taken here, so nobody can type at this one."; cloud~holdNic(ip, .nil); iterate; end
    k = "linux"; if i["kind"]~lower~pos("windows") > 0 then k = "windows"; self~inside(k, n, ip, cloud, "", when)
  end
  return note
::method mask private; use strict arg bits; m = copies("1", bits)~left(32, "0"); t = ""; do k = 1 to 25 by 8; t = t || "." || x2d(b2x(m~substr(k, 8))); end; return t~substr(2)
::method subnet private; use strict arg ip; return ip~left(ip~lastPos("."))
::method mac private; return "0200.0B00."d2x(arg(1), 4)
::method socket private                   /* "3" is port 3 of the first switch, "CORE2:3" one of another -> switch, its name, number */
  expose sw switches; use strict arg p; p = p~upper; if p~pos(":") > 0 then parse var p n ":" p; else n = switches~index(sw); s = switches[n]
  if s == .nil then raise syntax 93.900 array("there is no switch" n); if \p~datatype("W") then raise syntax 93.900 array("a port is a number, or SWITCH:number, not" p); if p < 1 | p > 24 then raise syntax 93.900 array("a switch here has the ports 1 to 24, not" p); return .array~of(s, n, p + 0)
::method take private; expose taken; use strict arg p, who; k = p[2]":"p[3]; if taken~hasIndex(k) then raise syntax 93.900 array("port" p[3] "of" p[2] "has the cable of" taken[k]", so" who "cannot use it"); taken[k] = who
::method access private; use strict arg p, vlan; self~cli(p[1], "interface GigabitEthernet0/"p[3], "switchport mode access", "switchport access vlan" vlan, "no shutdown")
::method join private                     /* a cable with a name, from anything to a port of a switch */
  expose cables ends; use strict arg name, line, p, whose = (name); c = .NetworkConnector~new(name"-cable"); o = c~connect(line, p[1]~port(p[3]), .NetworkConnector~fibre); if o~left(1) == "%" then raise syntax 93.900 array(name":" o); cables[name] = c; ends[name] = .array~of(whose, p[2], p)
::method calm private                     /* more than one switch: they agree which way is open */
  expose switches off; if switches~items < 2 then return; do 40; do n over switches~allIndexes~sort; if \off~hasIndex(n) then ignore = switches[n]~advanceTick; end; end
::method cli private
  use strict arg s, ...; c = .array~of("enable", "configure terminal")~~appendAll(arg(1, "A")~~delete(1))~~append("end"); do l over s~cli(c); if l~left(1) == "%" then raise syntax 93.900 array("the switch says" l); end
::method turn                             /* those machines that work by themselves get their turn -> how much was done */
  expose things off; n = 0; do k over things~allIndexes~sort; t = things[k]; if t~hasMethod("TURN") & \off~hasIndex(k) then n += t~turn; end; return n
::method beat; expose things off; do k over things~allIndexes~sort; t = things[k]; if t~hasMethod("BEAT") & \off~hasIndex(k) then t~beat; end
::method addressOf                        /* a machine's address, as the plan has it */
  use strict arg name; t = self~thing(name); if t~isA(.CageCloud) then return t~ipAddress; if t~hasMethod("ADDRESS") then return t~address; return self~end(t~nic)~ipAddress
::method cablesAt                         /* the names of all the cables that end at it */
  expose ends; use strict arg name; r = .array~new; do c over ends~allIndexes~sort; if ends[c][1] == name | ends[c][2] == name then r~append(c); end; return r
::method names; expose things; return things~allIndexes~sort
::method cableNames; expose cables; return cables~allIndexes~sort
::method cableState                       /* "" when it is well, else cut, dark (no power at one end) or spoiled */
  expose cables; use strict arg c; if self~dark(c) then return "dark"; if cables[c]~physicalDown then return "cut"; f = cables[c]~faultSummary; if f == "" | f~lower == "none" then return ""; return "spoiled"
::method isOff; expose off; use strict arg name; return off~hasIndex(name~upper)
::method power private                    /* off: nothing comes from it and nothing gets in. A machine that can lose what was in its memory does */
  expose off cables ends; use strict arg name, on; t = self~thing(name); if t~isA(.CageCloud) then raise syntax 93.900 array("the power of a cloud is not ours; cut its line")
  if on \== off~hasIndex(name) then return name "is" word("off on", 1 + on) "already."
  if on then do
    off~remove(name); if t~hasMethod("POWER") then do; t~power(.true); x = cables[name]~disconnect; p = ends[name][3]; self~join(name, self~end(t~nic), p); t~gatewayIs(self~way(t)); end
    do c over self~cablesAt(name); if self~dark(c) then iterate; ignore = cables[c]~clearFault("link-down"); end
  end
  else do; if t~hasMethod("POWER") then t~power(.false); do c over self~cablesAt(name); ignore = cables[c]~injectFault("link-down", ""); end; off[name] = .true; end
  self~calm; return name "is" word("off on", 1 + on)"."
::method dark private; expose off ends; use strict arg c; return off~hasIndex(ends[c][1]) | off~hasIndex(ends[c][2])
::method way private; expose gate; use strict arg t; g = gate[self~subnet(t~address)]; if g == .nil then return ""; return g
::method thing; expose things; use strict arg name; t = things[name~upper]; if t == .nil then raise syntax 93.900 array("there is no" name~upper "in this cage"); return t
::method do                               /* "NAME: what is typed there", or "cut NAME", "mend NAME", "spoil NAME fault" */
  expose steps
  use strict arg step; o = self~carry(step); steps~append(step); return o
::method carry private
  expose cables things
  use strict arg step
  parse var step w who how; w = w~lower
  if w == "power" then do; if wordPos(who~lower, "on off") = 0 then parse value who how with how who; return self~power(how~word(1)~upper, who~lower == "on"); end
  if wordPos(w, "cut mend spoil") > 0 then do
    if things~hasIndex(who~upper) then t = things[who~upper]; else t = .nil; if t~isA(.CageCloud) & how \== "" then do; parse var how fault params; if w == "mend" then return t~cloud~clearFault(fault, params~strip); return t~cloud~injectFault(fault, params~strip); end
    c = cables[who~upper]; if c == .nil then raise syntax 93.900 array("there is no cable" who~upper"; there are" cables~allIndexes~sort~toString("L", ", ")); parse var how fault params
    if w == "cut" then do; o = c~injectFault("link-down", ""); self~calm; return o; end; if w == "mend" then do; if self~dark(who~upper) then return "% one end of" who~upper "has no power"; o = c~clearFault(""); self~calm; return o; end; return c~injectFault(fault, params~strip)
  end
  parse var step name ":" line; line = line~strip; t = self~thing(name~strip); if self~isOff(name~strip) then return name~strip~upper "is off."
  if t~isA(.CiscoSwitch) then return self~console(t, line)
  if t~isA(.Router) then return self~atRouter(t, line)
  o = t~do(line); if t~isA(.CageCloud) then o = o || self~started(name~strip~upper, t, "now"); return o
::method atRouter private                   /* Muse's router has no command line: what it knows can be read, and nothing pretends to be typed */
  use strict arg r, line; l = line~lower~space; nl = "0A"x
  if l~abbrev("show ip int") then do; o = ""; do i over r~interfaces~allIndexes~sort; o = o || nl || i~left(8) r~interface(i)~ipAddress; end; return o~substr(2); end
  if l~abbrev("show ip ro") then do; o = ""; do i over r~interfaces~allIndexes~sort; o = o || nl"C" self~subnet(r~interface(i)~ipAddress)"0/24 is directly connected," i; end; return o~substr(2); end
  return "% steel cage: the router has no command line here; show ip interface and show ip route can be read. An access list goes on the switch, at the router's port."
::method nameOf                              /* the address of a machine by its name, as in a file of hosts that everybody has; "" if there is none */
  expose things; use strict arg n; t = things[n~upper]; if t == .nil | t~isA(.CiscoSwitch) | t~isA(.Router) | t~isA(.CageCloud) then return ""; signal on syntax name no; return self~addressOf(n)
no: return ""
::method console private                    /* one line after another; a line that the switch dies of is refused, and the rest goes on */
  use strict arg sw, line; out = .array~new
  do l over .array~of("enable")~~appendAll(line~makeArray(";")); out~appendAll(self~typed(sw, l~strip)); end
  return out~toString("L", "0A"x)
::method typed private
  use strict arg sw, l; signal on syntax name no; return sw~cli(.array~of(l))
no: return .array~of("% steel cage: this switch does not model:" l)
::method rematch                           /* undo the last n steps: all is built again, and what remains is done again */
  expose steps
  use strict arg n = 1
  old = steps~section(1, max(0, steps~items - n)); steps = .array~new; self~build; do s over old; ignore = self~do(s); end; return "back" n": built again," old~items "steps done again"
::method digest                           /* what the machines hold, as one text to compare */
  expose things
  t = ""; do n over things~allIndexes~sort; x = things[n]; if x~isA(.CiscoSwitch) then t = t n x~cli(.array~of("end", "enable", "show running-config"))~toString; else if x~isA(.CageCloud) then t = t n x~holds; else if self~machine(x) then t = t n x~holds; end; return t
/* the network cards of this package and of others: they know the names of the cage before they ask a DNS server.
   A class of another package names them in its hostClass, and gives them the cage: nic~cage = cage */
::class CageLinuxNic public subclass VirtualLinux
::attribute cage
::method resolveName; use arg n; if self~cage~isA(.SteelCage) then do; a = self~cage~nameOf(n~string); if a \== "" then return a; end; return self~resolveName:super(n)
::class CageWindowsNic public subclass VirtualWindowsServer
::attribute cage
::method resolveName; use arg n; if self~cage~isA(.SteelCage) then do; a = self~cage~nameOf(n~string); if a \== "" then return a; end; return self~resolveName:super(n)

/* the machines */
::class CageHost public                   /* Muse's host with a shell of the estate in it, by setShellSessionClass */
::attribute nic get
::method hostClass; return .CageLinuxNic
::method shell; return .CageBash
::method about; return "Linux with bash"
::method init
  expose nic session; use strict arg cage, name, mac, ip, vlan, words
  nic = self~hostClass~new(name, mac, "", vlan); nic~cage = cage; ignore = nic~setStatic(ip, "255.255.255.0", "", ""); nic~setShellSessionClass(self~shell, self~shell~id); .CageBash~words(nic, words); session = nic~newSession("user", "shell", self~shell)
::method gatewayIs; expose nic; use strict arg g; if g \== "" then nic~setGateway(g)
::method do; expose session; use strict arg l; return session~execute(l)
::method holds; expose session; return session~holds
::class CageWindows public subclass CageHost
::method hostClass; return .CageWindowsNic
::method shell; return .CagePowerShell
::method about; return "Windows with PowerShell"
::class CageBash public subclass BashSession
::method words class; expose w; if \var("w") then w = .identityTable~new; if arg() = 2 then w[arg(1)] = arg(2); return w[arg(1)]
::method init
  expose world; use strict arg host, user, name; self~init:super(host, user, name)
  world = .ShellWorld~fromContext(self~system(.CageBash~words(host)) "Working directory is /home/user."); .CageNet~at(world, self)
  do c over .array~of("ping", "ip", "ss", "dig", "curl", "traceroute", "hostname", "telnet", "nc"); world~system~commandSet[c] = .CageNet; end
  do c over "whoami which df du free top htop vi vim nano ssh scp yes uptime mount lsblk fdisk"~makeArray(" "); if world~system~commandSet[c] == .nil then world~system~commandSet[c] = .CageNot; end
::method wire; use strict arg l; return self~execute:super(l)
::method system private                   /* Debian 12, unless the words of the model name another */
  use strict arg w; do d over .array~of("debian", "ubuntu", "suse", "tumbleweed", "fedora", "arch", "macos"); if w~lower~pos(d) > 0 then return w"."~copies(w~right(1) \== "."); end; return "Debian 12." w
::method execute
  expose world; use strict arg l; self~host~recordShell(self~user, "bash", l); signal on syntax name no
  r = .ShellExec~new(world)~run(l); return (r~out || r~err)~strip("T", "0A"x)
no: return "steel cage: not modelled:" condition("O")~message
::method holds; return self~execute("ls -lR")
::class CageNet subclass ShellCommand       /* a network command in the estate's bash is answered by the wire */
::method at class; expose w; if \var("w") then w = .identityTable~new; if arg() = 2 then w[arg(1)] = arg(2); return w[arg(1)]
::method run
  use strict arg exec, argv, io
  s = .CageNet~at(exec~world); if argv[1] == "hostname" then do; self~out(io, s~host~name || "0A"x); return 0; end
  if wordPos(argv[1], "telnet nc") > 0 then do
    w = ""; do i = 2 to argv~items; if argv[i]~left(1) \== "-" then w = w argv[i]; end; parse var w ip port .; if port == "" then port = 23
    t = s~host~tcpConnect(ip, port); if t~abbrev("TCP CONNECTED") then do; self~out(io, "Connection to" ip port "port succeeded!" || "0A"x); return 0; end
    why = "Connection timed out"; if t~pos("refused") > 0 then why = "Connection refused"; self~err(io, argv[1]": connect to" ip "port" port":" why); return 1
  end
  t = s~wire(argv~toString("L", " ")); self~out(io, t || "0A"x); return t~lower~pos("100% packet loss") > 0 | t~lower~pos("could not") > 0 | t~lower~pos("unreachable") > 0 | t~left(1) == "%"
::class CageNot subclass ShellCommand       /* a real Debian has these. The shell does not model them, and to say "command not found" would send somebody the wrong way */
::method run
  use strict arg exec, argv, io
  if argv[1] == "whoami" then do; self~out(io, .CageNet~at(exec~world)~user || "0A"x); return 0; end
  self~err(io, "steel cage: not modelled:" argv[1]); return 2
::class CagePowerShell public subclass PowerShellSession
::method init
  expose pc; use strict arg host, user, name; self~init:super(host, user, name); pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4. Current directory C:\work." .CageBash~words(host)); pc~env["COMPUTERNAME"] = host~name
::method execute
  expose pc; use strict arg l; parse value l~lower with w .
  if wordPos(w, "ping ipconfig route test-netconnection test-connection resolve-dnsname invoke-webrequest get-netipaddress get-netadapter get-netroute") > 0 then return self~execute:super(l)
  self~host~recordShell(self~user, "powershell", l); signal on syntax name no; r = .PsShell~new(pc)~run(l); return (r~out || r~err)~strip("T", "0A"x)
no: return "steel cage: not modelled:" condition("O")~message
::method holds; return self~execute("Get-ChildItem -Recurse -Name")
