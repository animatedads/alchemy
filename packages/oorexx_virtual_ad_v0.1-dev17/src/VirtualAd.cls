/* VirtualAd.cls - a virtual Active Directory in a Steel Cage.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026.
   The cage: Claude (Opus 5.6), lane steel-cage. The Windows machine and its
   PowerShell: Claude (Fable 5.2). The switch and its hosts: Muse.
   In a model:
     uses  VirtualAd.cls
     dc    DC1   10.0.10.5 vlan 10 port 1   shop.example admin PASSWORD site HQ load ./people.ps1
     dc    DC2   10.0.20.5 vlan 20 port 2   shop.example site BRANCH
     dc    DC3   10.3.1.5 cloud IBMC        shop.example site CLOUD
     dc    UDC1  10.0.30.5 vlan 30 port 5   uk.shop.example parent shop.example catalog no
     adpc  PC1   10.0.10.50 vlan 10 port 3  shop.example site HQ dns 10.0.10.5,10.0.20.5
     pair  DC1 DC2                          both hold the domain, and each PC without "dns" asks both
   Controllers stand before the machines that use them. The words end with
   those of the Windows machine, if any: Windows 11 with PowerShell 7.4.
   What is typed at a controller: status | replicate | wait 3h | skew SECONDS |
   logon USER PASSWORD | whatif POWERSHELL (what would it do? nothing is kept) |
   anything else is PowerShell. Stop-Service NTDS stops the directory. At a
   machine: logon USER PASSWORD | logoff | restart | trust |
   join DOMAIN USER PASSWORD | skew SECONDS | PowerShell */
.SteelCage~kind("dc", .CageDc); .SteelCage~kind("adpc", .CageAdPc)
::requires "SteelCage.cls"
::requires "AdLab.cls"
::requires "GpCmdlets.cls"
::requires "AdDiag.cls"
::requires "AdTrust.cls"
::requires "CageMachine.cls"
::options digits 20

/* the labs of a cage: one for each domain. A rematch builds the cage again;
   then the labs of the time before are closed */
::class CageAd public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-29"
::method of class
  expose table
  use strict arg cage
  if \var("table") then table = .identityTable~new
  build = cage~root("")
  t = table[cage]
  if t == .nil | (t \== .nil & build <> self~buildOf(t)) then do
    if t \== .nil then do d over t["labs"]~allIndexes; t["labs"][d]~close; end
    t = .directory~new
    t["build"] = build; t["labs"] = .directory~new; t["founder"] = .directory~new; t["room"] = .MachineRoom~new; t["admin"] = .directory~new; t["pcs"] = .array~new; t["clock"] = .AdClock~new
    table[cage] = t
  end
  return t
::method buildOf class
  use strict arg t
  if t == .nil then return ""
  return t["build"]
/* NAME word pairs at the front of the words; the rest is given back in "" */
::method words class
  use strict arg text, known
  d = .directory~new; d[""] = ""
  parse var text first text
  d["domain"] = first~lower
  if first~pos(".") = 0 then raise syntax 93.900 array("virtual AD: the first word is the domain, such as shop.example, not" first)
  do while text <> ""
    if wordpos(text~word(1)~lower, known) = 0 then do; d[""] = text~strip; leave; end
    parse var text key value text
    if value = "" then raise syntax 93.900 array("virtual AD:" key "needs a value")
    d[key~lower] = value
  end
  return d
::method seconds class
  use strict arg text
  n = text~strip; unit = 1
  p = "smhd"~pos(n~right(1)~lower)
  if p > 0 then do; unit = word("1 60 3600 86400", p); n = n~left(n~length - 1); end
  if \n~datatype("W") then return -1
  return n * unit

::class CageDc public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-30"
::attribute nic get
::attribute founder get
::attribute domain get
::method init
  expose nic lab client shell pc user password name founder cage domain booted
  use strict arg cage, name, mac, ip, vlan, words
  w = .CageAd~words(words, "admin site skew load parent catalog readonly"); at = .CageAd~of(cage); domain = w["domain"]
  if w[""] <> "" then raise syntax 93.900 array("virtual AD:" name "does not know the word" w[""]~word(1))
  site = "Default-First-Site-Name"; if w~hasIndex("site") then site = w["site"]
  if vlan = 0 then vlan = ""
  only = .false; if w~hasIndex("readonly") then only = w["readonly"]~lower = "yes"
  lab = at["labs"][domain]
  if lab == .nil, only then raise syntax 93.900 array("virtual AD: the first controller of" domain "cannot be read-only; put a writable one above" name)
  if lab == .nil then do
    password = "Lab-Admin-1"; if w~hasIndex("admin") then password = w["admin"]
    lab = .AdLab~new(domain, at["clock"]); do o over at["labs"]~allItems; lab~peers~append(o); o~peers~append(lab); end; at["labs"][domain] = lab; at["founder"][domain] = name; at["admin"][domain] = password
    above = .nil
    if w~hasIndex("parent") then do
      up = w["parent"]~lower; above = at["labs"][up]; parse var domain . "." rest
      if above == .nil then raise syntax 93.900 array("virtual AD:" domain "needs a controller of" up "above it in the model")
      if rest <> up then raise syntax 93.900 array("virtual AD: a child of" up "has a name such as uk."up", not" domain)
    end
    nic = lab~firstController(name, mac, ip, vlan, password, , , site, above); founder = ""
  end
  else do
    founder = at["founder"][domain]; password = at["admin"][domain]
    nic = lab~nextController(name, mac, ip, vlan, founder, , , site, only)
    nic~waker = self
  end
  if w~hasIndex("catalog") then if w["catalog"]~lower = "no" then do; d = lab~controllers[word(founder name, 1)~upper]~domain; d~store(d~idBySam(name"$"), "isgc", "FALSE"); end
  user = "Administrator"; booted = .false
  if w~hasIndex("skew") then nic~domain~skew = w["skew"]
  client = .AdClient~new(nic~net, lab~clock, name); client~joined(domain, ""); client~post = nic
  client~controller = name ip
  pc = .WinPC~fromContext("Windows Server 2022 with Windows PowerShell 5.1.")
  pc~env["COMPUTERNAME"] = name~upper; pc~service("NTDS", "Active Directory Domain Services", "Running")
  shell = .PsShell~new(pc); shell~keep = .true; .CageDc~teach(shell, client)
  if w~hasIndex("load") then do
    if founder <> "" then raise syntax 93.900 array("virtual AD: only the first controller of a domain can load")
    f = .stream~new(w["load"]); if f~query("exists") = "" then raise syntax 93.900 array("virtual AD: there is no" w["load"])
    script = f~arrayIn~makeString("L", "0a"x); f~close
    self~enter
    r = shell~run(script); lab~close
    if r~err <> "" then raise syntax 93.900 array("virtual AD:" w["load"]":" r~err~strip("T", "0a"x))
  end
::method teach class
  use strict arg shell, client
  shell~addModule(.GpCmdlets~new(client)); shell~addModule(.AdDiag~new(client)); shell~addModule(.AdTrust~new(client)); shell~addModule(.AdCmdlets~new(client))
::method gatewayIs
  expose nic
  use strict arg g
  nic~net~gateway = g
/* the cage asks for it when the power comes back */
::method address
  expose nic
  return nic~ipAddress
::method about; return "domain controller"
/* The cage calls this once, when the whole network stands: a second controller
   fetches its copy. If the founder cannot be reached, it tries again at each
   piece of work, and "replicate" says so */
::method ready
  expose nic lab
  if nic~awake then do row over nic~domain~forest; if row~word(1) <> nic~domain~dnsName then ignore = nic~pullForest(row~word(1)); end
  lab~close
::method wake
  expose nic lab founder waking
  if var("waking") then if waking then return
  waking = .true
  if nic~pull(founder, lab~controllers[founder~upper]~ipAddress) = 0 then do
    if \nic~domain~readOnly then lab~controllers[founder~upper]~pull(nic~name)
    nic~topUp                                  /* its first block of account numbers */
  end
  waking = .false
/* The power goes: what is on the disk stays, which is the directory. It comes
   back: the services start, the shell is new, and before its first work it
   asks its partners what it missed. The cable is only there after this */
::method power
  expose nic pc client shell lab booted
  use strict arg on
  if \on then do; if nic~running then nic~stop; lab~close; return; end
  shell = .PsShell~new(pc); shell~keep = .true; .CageDc~teach(shell, client)
  s = pc~services["ntds"]
  if s~get("StartType") <> "Disabled" then do; s~set("Status", "Running"); nic~start; end
  booted = .true
/* Two controllers of one domain are a pair as they stand: each has the whole
   directory, and a client looks for one that answers. What a pair still needs
   is that every machine knows both as its DNS servers */
::method pairWith
  expose nic lab cage domain
  use strict arg other, address = "", words = ""
  if domain <> other~domain then raise syntax 93.900 array("virtual AD: a pair is two controllers of one domain;" nic~name "has" domain "and" other~nic~name "has" other~domain)
  do c over .array~of(nic, other~nic); if c~domain~readOnly then raise syntax 93.900 array("virtual AD:" c~name "is read-only; a pair is two that can be written"); end
  if address <> "" | words <> "" then raise syntax 93.900 array("virtual AD: a pair of domain controllers has no address of its own. Clients find the one that answers. Write: pair" nic~name other~nic~name)
  do c over .array~of(nic, other~nic)
    if \c~awake then raise syntax 93.900 array("virtual AD:" c~name "has no copy of the domain; the two cannot reach each other")
  end
  bad = nic~pull(other~nic~name) + other~nic~pull(nic~name)
  if bad > 0 then raise syntax 93.900 array("virtual AD:" nic~name "and" other~nic~name "cannot replicate")
  both = nic~ipAddress other~nic~ipAddress
  do pc over .CageAd~of(cage)["pcs"]; if pc~domain = domain then pc~asksAt(both); end
  lab~close
/* the person at the console signs on again for each line, as the ticket of a
   controller's own console is never old */
::method enter private
  expose client user password nic
  client~skew = nic~domain~skew
  return client~logon(user, password)
::method do
  expose nic lab shell pc user password booted
  use strict arg line
  parse var line verb rest; verb = verb~lower; rest = rest~strip
  if booted then do; booted = .false; if nic~running then do p over nic~partners; ignore = nic~pull(p); end; end
  asleep = \nic~awake
  select
    when verb = "status", rest = "" then out = self~status
    when verb = "replicate", rest = "" then do
      out = .array~new
      if asleep then out~append("no copy of the domain yet: the first controller does not answer")
      do p over nic~partners
        out~append(nic~name "<-" p":" self~told(nic~pull(p)))
      end
      if \asleep then do row over nic~domain~forest
        if row~word(1) <> nic~domain~dnsName then out~append(nic~name "<-" row~word(1) "(" || word("configuration global_catalog", 1 + nic~isCatalog)~changestr("_", " ") || "):" self~told(nic~pullForest(row~word(1))))
      end
      out = out~makeString("L", "0a"x)
    end
    when verb = "wait" then do
      n = .CageAd~seconds(rest)
      if n < 0 then out = "wait NUMBER and s, m, h or d, such as: wait 3h"
      else do
        bad = lab~pass(n)
        out = "it is now" .AdClock~shown(lab~clock~now)
        do b over bad; out = out || "0a"x || b~subword(1, 3)":" self~told(b~word(4)); end
      end
    end
    when verb = "skew", rest~datatype("W") then do
      nic~domain~skew = rest; out = "the clock of" nic~name "is now wrong by" rest "seconds"
    end
    when verb = "whatif", rest <> "" then do
      if asleep then out = "no copy of the domain yet: the first controller does not answer"
      else do; r = self~enter; out = r~text; if r~ok then out = self~whatIf(rest); end
    end
    when verb = "secrets", rest = "" then out = self~secrets
    when verb = "logon" then do
      parse var rest u p .
      old = user; oldPassword = password; user = u; password = p
      r = self~enter; out = r~text
      if \r~ok then do; user = old; password = oldPassword; end
    end
    otherwise do
      if asleep then out = "no copy of the domain yet: the first controller does not answer"
      else do
        r = self~enter
        log = nic~netlogonLog
        if log~items > 0 then pc~file("C:\Windows\debug\netlogon.log", log~makeString("L", "0d0a"x) || "0d0a"x)
        out = .CageDc~shellLine(shell, line)
        on = pc~services["ntds"]~get("Status") = "Running"
        if on, \nic~running then nic~start
        if \on, nic~running then nic~stop
      end
    end
  end
  lab~close
  return out
/* the line runs on copies: the directory is put back, and so is this machine */
::method whatIf private
  expose lab nic client pc
  use strict arg line
  s = .PsShell~new(pc~copy); .CageDc~teach(s, client)
  impact = lab~rehearse(.CageWhatIf~new(s, line), nic~name)
  t = "What would happen (nothing was changed):" || "0a"x || impact~string
  if impact~output <> "" then t = "The command would say:" || "0a"x || impact~output || "0a"x || t
  return t
/* one line of PowerShell; what is not modelled is an answer too */
::method shellLine class
  use strict arg shell, line
  signal on syntax name refused
  r = shell~run(line)
  return (r~out || r~err)~strip("T", "0a"x)
refused:
  c = condition("O"); m = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then m = c["ADDITIONAL"][1]~string
  if m~pos("not modelled") = 0 then do
    say "virtual AD: unexpected condition rc" c~rc "line" c~position condition("C") condition("D") c~message
    raise propagate
  end
  return m || "; nothing was done"
/* what a thief reads who carries this machine away */
::method secrets private
  expose nic lab
  d = nic~domain; if d~top = "" then return "it has no copy of the domain yet"
  rows = .array~new; own = d~get(d~me, "krbtgtlink"); true = .nil
  if d~readOnly then do c over lab~controllers~allItems; if \c~domain~readOnly, c~domain~top <> "" then true = c~domain; end
  do id over d~ofKind("USER")~union(d~ofKind("COMPUTER"))~makeArray
    if d~get(id, "key") = "" | id = own | id = d~me then iterate
    t = d~get(id, "sAMAccountName")
    if true \== .nil then if true~get(id, "key") \== d~get(id, "key") then t = t "(an old one)"
    rows~append(t)
  end
  if d~readOnly then all = "It has a key for tickets of its own. The key of the domain is not here."
  else all = "It has the key of the domain's tickets: whoever reads it can be anybody."
  if rows~items = 0 then text = "no password of anybody"; else text = "the passwords of" rows~items": " || rows~sort~makeString("L", ", ")
  return "Who carries" nic~name "away finds" text || "0a"x || all
::method told private
  use strict arg code
  if code = 0 then return "the last attempt was successful."
  if code = 1722 then return "failed, result 1722: The RPC server is unavailable."
  if code = 8453 then return "failed, result 8453: Replication access was denied."
  if code = 8456 then return "failed, result 8456: The source server is currently rejecting replication requests."
  return "failed, result" code
::method status private
  expose nic lab
  d = nic~domain; on = "running"; if \nic~running then on = "stopped"
  out = .array~of(nic~name "directory" on || ", time" .AdClock~shown(d~time) || ", USN" d~usn)
  if d~top = "" then out~append("it has no copy of the domain yet")
  if nic~quarantined then out~append("QUARANTINED: it was put back to an old copy (USN rollback)")
  do p over nic~links~allIndexes~sort
    l = nic~links[p]; t = "never"; if l["success"] <> "" then t = .AdClock~shown(l["success"])
    out~append("from" p": last success" t || ", failures since then" l["failures"] || ";" self~told(l["result"]))
  end
  return out~makeString("L", "0a"x)
::method holds
  expose nic pc
  return "running="nic~running "skew="nic~domain~skew "quarantined="nic~quarantined "usn="nic~domain~usn || "0a"x || nic~domain~inventory || "0a"x || "catalog of" nic~catalog~held~allIndexes~sort~makeString("L", " ") || "0a"x || pc~snapshot

::class CageWhatIf public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-29"
::method init; expose shell line; use strict arg shell, line
::method run; expose shell line; return .CageDc~shellLine(shell, line)

::class CageAdPc public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-30"
::attribute nic get
::attribute client get
::attribute machine get
::attribute agent get
::attribute domain get
::method init
  expose nic lab client machine session agent domain booted
  use strict arg cage, name, mac, ip, vlan, words
  w = .CageAd~words(words, "site dns skew workgroup"); at = .CageAd~of(cage); domain = w["domain"]
  lab = at["labs"][domain]
  if lab == .nil then raise syntax 93.900 array("virtual AD:" name "needs a controller of" domain "above it in the model")
  site = ""; if w~hasIndex("site") then site = w["site"]
  founder = at["founder"][domain]
  servers = lab~controllers[founder~upper]~ipAddress; if w~hasIndex("dns") then servers = w["dns"]~translate(" ", ",")
  nic = .VirtualWindowsServer~new(name, mac, "", vlan)
  nic~setStatic(ip, "255.255.255.0", "", servers~word(1))
  if \w~hasIndex("dns") then at["pcs"]~append(self)
  booted = .false
  what = w[""]; if what = "" then what = "Windows 11 with PowerShell 7.4."
  machine = at["room"]~windows(nic, what); session = machine~session
  client = lab~member(nic, servers, , , site)
  if w~hasIndex("skew") then client~skew = w["skew"]
  if \w~hasIndex("workgroup") then lab~preJoin(client, founder)
  .CageDc~teach(machine~powershell, client)
  if machine~hasMethod("resolver=") then machine~resolver = client~net      /* Resolve-DnsName -Type SRV, from machines v0.1-dev21 on */
  agent = .AdPolicyAgent~new(client, machine~world, machine~powershell)
/* the DNS servers, the nearest controller first */
::method asksAt
  expose client nic
  use strict arg both
  near = nic~ipAddress~left(nic~ipAddress~lastPos(".")); a = both~word(1); b = both~word(2)
  if a~left(near~length) \== near, b~left(near~length) == near then both = b a
  client~net~dnsServer = both
  nic~setStatic(nic~ipAddress, "255.255.255.0", client~net~gateway, both~word(1))
/* The power goes: nobody is signed on any more. It comes back: the machine
   starts, and before its first work it asks for its policy */
::method power
  expose client agent machine booted
  use strict arg on
  if \on then do; client~logoff; client~forget; agent~held~remove("U"); return; end
  self~startServices
  booted = .true
::method startServices private
  expose machine
  do n over machine~world~services~allIndexes
    s = machine~world~services[n]
    if s~get("StartType") = "Automatic" then s~set("Status", "Running")
    if s~get("StartType") = "Disabled" then s~set("Status", "Stopped")
  end
/* the whole network stands: the machine starts, and asks for its policy */
::method ready
  expose agent lab
  agent~start
  lab~close
::method gatewayIs
  expose nic client
  use strict arg g
  if g <> "" then nic~setGateway(g)
  client~net~gateway = g
/* the cage asks for it when the power comes back */
::method address
  expose nic
  return nic~ipAddress
::method about; return "Windows machine of a domain"
::method do
  expose client session lab agent booted
  use strict arg line
  parse var line verb rest; verb = verb~lower
  if booted then do; booted = .false; agent~start; end
  agent~tick
  select
    when verb = "logon", rest~words = 2 then do
      out = client~logon(rest~word(1), rest~word(2))~text; n = agent~notice
      if n <> "" then out = "[" || n || "]" || "0a"x || out
    end
    when verb = "passwd", rest~words = 3 then out = .AdClient~changeText(client~changePassword(rest~word(1), rest~word(2), rest~word(3)))
    when verb = "logoff", rest = "" then do; client~logoff; agent~held~remove("U"); out = "signed out"; end
    when verb = "restart", rest = "" then do; client~logoff; client~forget; self~startServices; agent~start; out = "restarted; nobody is signed on"; end
    when verb = "trust", rest = "" then do
      t = client~trusted
      select
        when t = "OK" then out = "True"
        when t = "NO-DC" then out = "no domain controller answers"
        when t = "NOT-JOINED" then out = "this machine is in no domain"
        otherwise out = "False"
      end
    end
    when verb = "join", rest~words = 3 then out = client~join(rest~word(1), rest~word(2), rest~word(3))~text
    when verb = "skew", rest~datatype("W") then do; client~skew = rest~strip; out = "the clock is now wrong by" rest~strip "seconds"; end
    otherwise out = session~execute(line)
  end
  do n over agent~takeNews; out = out || "0a"x || "(" || n || ")"; end
  lab~close
  return out
::method holds
  expose client machine agent
  s = client~session; who = "nobody"
  if s \== .nil then who = s~user "("s~code")"
  joined = client~machineKey <> ""
  return "signed on:" who "| joined:" joined "| skew:" client~skew || "0a"x || agent~string || "0a"x || machine~world~snapshot
