/* SteelCage.cls - a network from a text file, real machines of the estate on it, and a rewind.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Switch, router, hosts and the network commands of the hosts: Muse.  bash: Claude (Opus 5.5).  PowerShell: Claude (Fable 5.2).  AlchemyOS4: Claude (Opus 5.6).  5250: ChatGPT. */
.SteelCage~kind("as400", .CageAs400); .SteelCage~kind("terminal", .CageTerminal); .SteelCage~kind("linux", .CageHost); .SteelCage~kind("windows", .CageWindows)
::requires "Lab.cls"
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
  expose model root builds things sw net cables notes gate order
  builds += 1; things = .directory~new; cables = .directory~new; notes = .array~new; gate = .directory~new; net = .Network~new("CAGE"); sw = .nil; router = .nil; roads = .array~new; order = .array~new
  do l over model
    parse var l l "#"; if l~strip == "" then iterate; parse value l~space with kind name rest; kind = kind~lower; name = name~upper
    if things~hasIndex(name) & kind \== "in" then raise syntax 93.900 array("two things are named" name)
    if kind \== "switch" & sw == .nil then raise syntax 93.900 array("the model begins with a switch")
    parse var rest ip "vlan" vlan "port" port more; ip = ip~strip; vlan = vlan~strip; port = port~strip; more = more~strip; if port~words > 1 then do; more = port~subword(2) more; port = port~word(1); end
    select case kind
      when "switch" then do; sw = .CiscoSwitch~new; things[name] = sw; self~cli("hostname" name); net~add(sw); end
      when "vlan" then do; self~cli("vlan" name, "name" rest~strip); end
      when "router" then do
        if router == .nil | \things~hasIndex(name) then do; router = .Router~new(name); things[name] = router; net~add(router); end
        k = 0
        do while rest \== ""                  /* address vlan N port N, and so on */
          parse var rest ip "vlan" v "port" p rest; k += 1; ip = ip~strip; v = v~strip; p = p~strip; self~access(p, v)
          net~link(router~addInterface("Gi0/"k, "0200.0E0E."d2x(k, 4), ip, "255.255.255.0", v), sw~port(p), .NetworkConnector~fibre); gate[self~subnet(ip)] = ip
        end
      end
      when "cloud" then do                   /* cloud NAME PROVIDER address vlan N port N  what lies behind it  who may come over the private line .. */
        parse var ip provider ip; ip = ip~strip; parse var more reach trusted; self~access(port, vlan)
        h = .CageCloud~new(name, self~mac(things~items), ip, vlan, provider, trusted); things[name] = h; self~plug(name, h, port); roads~append(ip reach)
      end
      when "in" then do; h = self~thing(name); if \h~isA(.CageCloud) then raise syntax 93.900 array(name "is not a cloud"); o = h~do(rest); if o~left(1) == "%" then raise syntax 93.900 array(name":" o); end
      when "uses" then self~load(l~space~subword(2))
      otherwise                              /* a machine: KIND NAME address vlan N port N words, or KIND NAME address cloud CLOUD words */
        if \.SteelCage~kinds~hasIndex(kind) then raise syntax 93.900 array("this cage knows no" kind"; it knows switch, vlan, router, cloud, in, uses" .SteelCage~kinds~allIndexes~sort~toString("L", ", "))
        if rest~word(2)~lower == "cloud" then do; o = self~thing(rest~word(3)); if \o~isA(.CageCloud) then raise syntax 93.900 array(rest~word(3) "is not a cloud"); self~inside(kind, name, rest~word(1), o, rest~subword(4)); end
        else do; if port == "" then raise syntax 93.900 array(name "has no port"); self~access(port, vlan); h = .SteelCage~kinds[kind]~new(self, name, self~mac(things~items), ip, vlan, more); things[name] = h; order~append(h); self~plug(name, self~end(h~nic), port); end
    end
  end
  do n over things~allIndexes
    t = things[n]; if t~isA(.CageCloud) then do; ignore = self~started(n, t); g = gate[self~subnet(t~ipAddress)]; if g \== .nil then t~gateway = g; t~announce; end
    else if self~machine(t) then if \self~end(t~nic)~connector~isA(.CloudSocket) then do      /* the way out of its own network */
      g = gate[self~subnet(self~end(t~nic)~ipAddress)]; if g == .nil then g = ""; t~gatewayIs(g); if t~nic~hasMethod("ANNOUNCE") then t~nic~announce
    end
  end
  do r over roads; parse var r ip net "/" bits; if router \== .nil then do i over router~interfaces~allIndexes; if self~subnet(router~interface(i)~ipAddress) == self~subnet(ip) then ignore = router~addRoute(net, self~mask(bits), ip, i); end; end
  do t over order~copy; if t~hasMethod("READY") then t~ready; end        /* now the whole network stands, and a machine may talk on it */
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
::method access private; use strict arg port, vlan; self~cli("interface GigabitEthernet0/"port, "switchport mode access", "switchport access vlan" vlan, "no shutdown")
::method plug private
  expose sw cables; use strict arg name, line, port; c = .NetworkConnector~new(name"-cable"); ignore = c~connect(line, sw~port(port), .NetworkConnector~fibre); cables[name] = c
::method cli private
  expose sw; c = .array~of("enable", "configure terminal")~~appendAll(arg(1, "A"))~~append("end"); do l over sw~cli(c); if l~left(1) == "%" then raise syntax 93.900 array("the switch says" l); end
::method thing; expose things; use strict arg name; t = things[name~upper]; if t == .nil then raise syntax 93.900 array("there is no" name~upper "in this cage"); return t
::method do                               /* "NAME: what is typed there", or "cut NAME", "mend NAME", "spoil NAME fault" */
  expose steps
  use strict arg step; o = self~carry(step); steps~append(step); return o
::method carry private
  expose cables
  use strict arg step
  parse var step w who how; w = w~lower
  if wordPos(w, "cut mend spoil") > 0 then do
    t = self~thing(who); if t~isA(.CageCloud) & how \== "" then do; parse var how fault params; if w == "mend" then return t~cloud~clearFault(fault, params~strip); return t~cloud~injectFault(fault, params~strip); end
    c = cables[who~upper]; if c == .nil then raise syntax 93.900 array("no cable at" who); parse var how fault params
    if w == "cut" then return c~injectFault("link-down", ""); if w == "mend" then return c~clearFault(""); return c~injectFault(fault, params~strip)
  end
  parse var step name ":" line; line = line~strip; t = self~thing(name~strip)
  if t~isA(.CiscoSwitch) then return self~console(t, line)
  o = t~do(line); if t~isA(.CageCloud) then o = o || self~started(name~strip~upper, t, "now"); return o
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
/* the machines */
::class CageAs400 public
::attribute line get
::attribute host get
::method init
  expose host line; use strict arg cage, name, mac, ip, vlan, words
  host = .LabAs400~new(cage~root(name), words); line = .ByteLine~new(name, mac, ip, vlan, "AlchemyOS4", "Host"); line~serves = "23"
::method nic; expose line; return line
::method gatewayIs; expose line; use strict arg line~gateway
::method about; return "AS/400"
::method do; expose host; use strict arg c; o = host~job~do(c); return o~text
::method holds; r = ""; do f over .array~of("CUSTOMER", "ITEM", "ORDERS"); r = r self~do("RUNSQL SQL('SELECT * FROM" f"')"); end; return r
::class CageTerminal public
::attribute line get
::method init; expose cage term line; use strict arg cage, name, mac, ip, vlan, words; term = .nil; line = .ByteLine~new(name, mac, ip, vlan, "5250", "Host")
::method nic; expose line; return line
::method gatewayIs; expose line; use strict arg line~gateway
::method holds; return ""
::method about; return "a 5250 terminal"
::method do                               /* connect NAME | show | KEY row col text / row col text */
  expose cage term
  use strict arg l; parse var l w rest
  if w~lower == "connect" then do
    h = cage~thing(rest~strip); if \h~isA(.CageAs400) then return rest "has no 5250 server"
    self~line~fresh; h~line~fresh; d = self~line~find(h~line~ipAddress); if d \== "" then return "NO CONNECTION" d; ignore = h~line~find(self~line~ipAddress)
    d = self~line~open(23); if d \== "" then return "NO CONNECTION" d
    term = .Lab5250~new(h~host, self~line, h~line); if term~lost \== "" then return "NO CONNECTION" term~lost; return term~text
  end
  if term == .nil then return "not connected"
  if term~lost \== "" then return "THE LINE IS GONE" term~lost
  if w~lower == "show" then return term~text
  a = .array~of(w~upper); do while rest \== ""; parse var rest r c t " / " rest; a~append(r); a~append(c); a~append(t~strip); end
  t = term~sendWith("KEY", a); if term~lost \== "" then return "THE LINE IS GONE" term~lost; return t
::class CageHost public                   /* Muse's host with a shell of the estate in it, by setShellSessionClass */
::attribute nic get
::method hostClass; return .VirtualLinux
::method shell; return .CageBash
::method about; return "Linux with bash"
::method init
  expose nic session; use strict arg cage, name, mac, ip, vlan, words
  nic = self~hostClass~new(name, mac, "", vlan); ignore = nic~setStatic(ip, "255.255.255.0", "", ""); nic~setShellSessionClass(self~shell, self~shell~id); .CageBash~words(nic, words); session = nic~newSession("user", "shell", self~shell)
::method gatewayIs; expose nic; use strict arg g; if g \== "" then nic~setGateway(g)
::method do; expose session; use strict arg l; return session~execute(l)
::method holds; expose session; return session~holds
::class CageWindows public subclass CageHost
::method hostClass; return .VirtualWindowsServer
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
