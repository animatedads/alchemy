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
     ca    CA1   10.0.10.70 vlan 10 port 6  shop.example    a certificate authority
     (sqlserver, a database for people of the domain: uses AdSql.cls)
     pair  DC1 DC2                          both hold the domain, and each PC without "dns" asks both
   Controllers stand before the machines that use them. The words end with
   those of the Windows machine, if any: Windows 11 with PowerShell 7.4.
   What is typed at a controller: status | replicate | wait 3h | skew SECONDS |
   logon USER PASSWORD | whatif POWERSHELL (what would it do? nothing is kept) |
   anything else is PowerShell. Stop-Service NTDS stops the directory. At a
   machine: logon USER PASSWORD | logoff | restart | trust |
   join DOMAIN USER PASSWORD | skew SECONDS | PowerShell */
.SteelCage~kind("dc", .CageDc); .SteelCage~kind("adpc", .CageAdPc); .SteelCage~kind("ca", .CageCa)
::requires "SteelCage.cls"
::requires "AdLab.cls"
::requires "GpCmdlets.cls"
::requires "AdDiag.cls"
::requires "AdTrust.cls"
::requires "AdDsTools.cls"
::requires "AdExchange.cls"
::requires "AdLaps.cls"
::requires "AdWall.cls"
::requires "CageMachine.cls"
::requires "AdRemote.cls"
::requires "AdMemberLog.cls"
::requires "AdCerts.cls"
::options digits 20

/* the labs of a cage: one for each domain. A rematch builds the cage again;
   then the labs of the time before are closed */
::class CageAd public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-31"
::method of class
  expose table
  use strict arg cage
  if \var("table") then table = .identityTable~new
  build = cage~root("")
  t = table[cage]
  if t == .nil | (t \== .nil & build <> self~buildOf(t)) then do
    if t \== .nil then do d over t["labs"]~allIndexes; t["labs"][d]~close; end
    t = .directory~new
    t["build"] = build; t["labs"] = .directory~new; t["founder"] = .directory~new; t["room"] = .MachineRoom~new; t["admin"] = .directory~new; t["pcs"] = .array~new; t["people"] = .identityTable~new; t["collectors"] = .array~new; t["pki"] = .AdKeyRing~new; t["clock"] = .AdClock~new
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
/* ... Folder C:\tools from ./programs.   at the end of the words, once or more,
   as Fable's machines have it: the files of a real folder on this machine */
::method folders class
  use strict arg name, words
  out = .array~new
  do while words~caselessPos("Folder ") > 0
    at = words~caselessLastPos("Folder "); parse value words~substr(at) with . there " from " here
    here = here~strip; if here~right(1) = "." then here = here~left(here~length - 1)
    if there = "" | here = "" then raise syntax 93.900 array("virtual AD: write 'Folder PATH-THERE from REAL-FOLDER.' at the end of the line of" name)
    if \SysIsFileDirectory(here) then raise syntax 93.900 array("virtual AD:" name "wants the folder" here || ", and it is not there")
    out~append(.array~of(there~strip~strip("T", "\"), here)); words = words~left(at - 1)~strip
  end
  return .array~of(words, out)
::method fill class
  use strict arg pc, folders
  do f over folders
    from = .File~new(f[2])~absolutePath                /* SysFileTree gives such names: a ".." in ours would be gone */
    call SysFileTree from || "/*", "found.", "FSO"
    do i = 1 to found.0
      s = .stream~new(found.i); if s~open("read") <> "READY:" then iterate
      ignore = pc~file(f[1] || "\" || found.i~substr(from~length + 2)~changestr("/", "\"), s~charIn(1, s~chars)); s~close
    end
  end
::method seconds class
  use strict arg text
  n = text~strip; unit = 1
  p = "smhd"~pos(n~right(1)~lower)
  if p > 0 then do; unit = word("1 60 3600 86400", p); n = n~left(n~length - 1); end
  if \n~datatype("W") then return -1
  return n * unit

::class CageDc public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::attribute nic get
::attribute founder get
::attribute domain get
::method init
  expose nic lab client shell pc user password name founder cage domain booted gate door trip
  use strict arg cage, name, mac, ip, vlan, words
  f = .CageAd~folders(name, words); words = f[1]; folders = f[2]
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
  .CageAd~fill(pc, folders); pc~env["COMPUTERNAME"] = name~upper; pc~service("NTDS", "Active Directory Domain Services", "Running")
  pc~clock = nic~domain
  /* Windows Server listens for remoting from the start */
  s = pc~services["winrm"]; s~set("StartType", "Automatic"); s~set("Status", "Running")
  nic~listen(5985, .AdLinePort~new(nic, "WINRM"))
  gate = .AdRemoteGate~new(client, pc, at["people"], nic); door = .CageDcDoor~new(nic, client, pc, at["room"], self); client~card = door; client~cardWorld = pc
  at["people"][door] = client; at["room"]~addRemoteSeat(door); trip = .nil
  shell = .PsShell~new(pc); shell~keep = .true; .CageDc~teach(shell, client); shell~addModule(.CageDcNet~new(door))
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
  shell~addModule(.AdEventCmdlets~new(client)); shell~addModule(.GpCmdlets~new(client)); shell~addModule(.AdDiag~new(client)); shell~addModule(.AdTrust~new(client)); shell~addModule(.AdDsTools~new(client)); shell~addModule(.AdExchange~new(client)); shell~addModule(.AdLaps~new(client)); shell~addModule(.AdWallCmdlets~new(client)); shell~addModule(.AdCmdlets~new(client))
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
  expose nic pc client shell lab booted door trip
  use strict arg on
  trip = .nil
  if \on then do; if nic~running then nic~stop; lab~close; return; end
  shell = .PsShell~new(pc); shell~keep = .true; .CageDc~teach(shell, client); shell~addModule(.CageDcNet~new(door))
  s = pc~services["winrm"]; if s~get("StartType") = "Automatic" then s~set("Status", "Running")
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
  expose nic lab shell pc user password booted door trip cage
  use strict arg line
  parse var line verb rest; verb = verb~lower; rest = rest~strip
  self~rouse
  if trip \== .nil then do                        /* Enter-PSSession was typed here: the lines go there */
    if line~strip~caselessEquals("exit") | line~strip~caselessEquals("Exit-PSSession") then do; trip[1]~leave(trip[2]); trip = .nil; out = ""; end
    else do; r = trip[1]~run(line, "Administrator"); out = (r~out || r~err)~strip("T", "0a"x); end
    lab~close; return out
  end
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
      n = .CageAd~seconds(rest); late = .CageAd~of(cage)["collectors"]
      if n < 0 then out = "wait NUMBER and s, m, h or d, such as: wait 3h"
      else do
        bad = lab~pass(n)
        out = "it is now" .AdClock~shown(lab~clock~now)
        do b over bad; out = out || "0a"x || b~subword(1, 3)":" self~told(b~word(4)); end
        do k over late; k~tick; end                 /* who collects the logs does so every quarter of an hour */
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
        if door~login \== .nil then do; t = door~login[1]; trip = .array~of(t, t~enter("Administrator")); door~login = .nil; end
        self~services
      end
    end
  end
  lab~close
  return out
/* the power came back: what did the partners do meanwhile? */
::method rouse private
  expose nic booted
  if booted then do; booted = .false; if nic~running then do p over nic~partners; ignore = nic~pull(p); end; end
/* what was done to a service of Windows is done to the directory and to the port */
::method services private
  expose nic pc
  on = pc~services["ntds"]~get("Status") = "Running"
  if on, \nic~running then nic~start
  if \on, nic~running then nic~stop
  h = .nil; if pc~services["winrm"]~get("Status") = "Running" then h = .AdLinePort~new(nic, "WINRM")
  nic~listen(5985, h)
/* somebody works here from another machine: a block of statements, or a line */
::method hostsGuest
  expose nic lab shell client gate
  use strict arg from, what, args = .nil
  gate~arrive(from, self); signal on syntax name out
  if args == .nil then got = .CageDc~shellLine(shell, what); else got = shell~runBlock(what, args)
  gate~depart(from, self); self~services; lab~close
  return got
out:
  gate~depart(from, self); lab~close
  raise propagate
::method mayGuest
  expose gate
  use strict arg from
  self~rouse
  if \self~nic~awake then return .AdRemoteGate~DOWN
  return gate~mayRemote(from, self)
/* the line runs on copies: the directory is put back, and so is this machine */
::method whatIf private
  expose lab nic client pc
  use strict arg line
  s = .PsShell~new(pc~copy); .CageDc~teach(s, client); s~addModule(.CageNoNet~new)
  synced = client~synced; impact = lab~rehearse(.CageWhatIf~new(s, line), nic~name); client~synced = synced; client~skew = nic~domain~skew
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
  return "running="nic~running "skew="nic~domain~skew "quarantined="nic~quarantined "usn="nic~domain~usn || "0a"x || nic~events~string || "0a"x || nic~domain~inventory || "0a"x || "catalog of" nic~catalog~held~allIndexes~sort~makeString("L", " ") || "0a"x || .CageDc~wallText(nic) || pc~snapshot
/* the rules of its firewall, when it has one */
::method wallText class
  use strict arg nic
  if nic~wall == .nil then return ""
  t = nic~wall~text; if t = "" then return ""
  return t || "0a"x

/* A controller in the room of Fable's machines: they come in by it (a seat),
   and its own remoting cmdlets see it as their machine */
::class CageDcDoor public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::attribute room get
::attribute login                            /* set by Enter-PSSession */
::attribute loginName
::attribute asked get                        /* the name that was looked up last, as it was typed */
::method init
  expose nic client pc room dc asked
  use strict arg nic, client, pc, room, dc
  self~login = .nil; self~loginName = ""; asked = ""
/* as a seat */
::method remoteMay; expose dc; use strict arg from; return dc~mayGuest(from)
::method remoteBlock; expose dc; use strict arg from, stmts, args; return dc~hostsGuest(from, stmts, args)
::method remoteLine; expose dc; use strict arg from, line; return dc~hostsGuest(from, line)
::method remoteCwd; expose pc; return pc~cwd
/* as a machine, and as its card */
::method host; return self
::method world; expose pc; return pc
::method kind; return "windows"
::method resolver; expose client; return client~net
::method toolNames; return ""
::method tool; return .nil
/* the firewall stands at the card */
::method wall; expose nic; return nic~wall
::method "wall="; expose nic; use strict arg wall; nic~wall = wall
::method name; expose nic; return nic~name
::method ipAddress; expose nic; return nic~ipAddress
::method defaultUser; return "Administrator"
::method ping; expose nic; use strict arg ip; return nic~ping(ip)
::method resolveName
  expose client asked
  use strict arg name
  asked = name; if name~verify("0123456789.") = 0 then return name
  if name~pos(".") = 0 then name = name"."client~dnsName
  a = client~net~lookup(name); if a~isA(.Array) then return a[1]
  return "% unknown host" name
::method tcpProbe
  expose client
  use strict arg ip, port
  s = client~net~open(ip, port); if s~isA(.String) then return s
  s~close; return "OPEN"

/* those of Fable's network cmdlets that a controller has */
::class CageDcNet public subclass WinNet
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::constant HERE "enter-pssession exit-pssession invoke-command resolve-dnsname test-netconnection new-netfirewallrule get-netfirewallrule set-netfirewallrule remove-netfirewallrule enable-netfirewallrule disable-netfirewallrule get-netfirewallportfilter get-netfirewallprofile set-netfirewallprofile"
::method cmdlets
  expose mine
  if var("mine") then return mine
  all = self~cmdlets:super; mine = .directory~new
  do n over self~HERE~makeArray(" "); mine[n] = all[n]; end
  return mine
::method natives; return "hostname"
/* a rehearsal cannot undo what is done at another machine */
::class CageNoNet public subclass CageDcNet
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-30"
::method init; self~init:super(.nil)
::method natives; return ""
::method run; use strict arg shell, name, b; shell~nm("whatif with" name)

/* the card of a machine of a domain: a short name gets the domain behind it */
::class CageAdCard public subclass VirtualWindowsServer
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-30"
::attribute suffix
::attribute resolver                         /* the DNS client of the domain member: it follows a referral to a child domain */
::attribute asked get                        /* the name that was looked up last, as it was typed */
::method init
  expose suffix asked resolver
  use strict arg name, mac, ip, vlan, suffix
  asked = ""; resolver = .nil; self~init:super(name, mac, ip, vlan)
::method resolveName
  expose suffix asked resolver
  use strict arg name
  asked = name
  if name~pos(".") = 0, suffix <> "" then do; ip = self~resolveName:super(name"."suffix); if ip~left(1) \== "%" then return ip; end
  ip = self~resolveName:super(name); if ip~left(1) \== "%" | resolver == .nil | name~pos(".") = 0 then return ip
  a = resolver~lookup(name); if a~isA(.Array) then if a~items > 0 then return a[1]
  return ip

::class CageWhatIf public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-29"
::method init; expose shell line; use strict arg shell, line
::method run; expose shell line; return .CageDc~shellLine(shell, line)

::class CageAdPc public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::attribute nic get
::attribute client get
::attribute machine get
::attribute agent get
::attribute domain get
::attribute lab get
/* a module for the PowerShell of each machine, from another file of a model */
::method extra class; expose more; if \var("more") then more = .array~new; if arg() = 1 then more~append(arg(1)); return more
::method init
  expose nic lab client machine session agent domain booted gate
  use strict arg cage, name, mac, ip, vlan, words
  f = .CageAd~folders(name, words); words = f[1]; folders = f[2]
  w = .CageAd~words(words, "site dns skew workgroup"); at = .CageAd~of(cage); domain = w["domain"]
  lab = at["labs"][domain]
  if lab == .nil then raise syntax 93.900 array("virtual AD:" name "needs a controller of" domain "above it in the model")
  site = ""; if w~hasIndex("site") then site = w["site"]
  founder = at["founder"][domain]
  servers = lab~controllers[founder~upper]~ipAddress; if w~hasIndex("dns") then servers = w["dns"]~translate(" ", ",")
  nic = .CageWall~over(.CageAdCard)~new(name, mac, "", vlan, domain)
  nic~setStatic(ip, "255.255.255.0", "", servers~word(1))
  if \w~hasIndex("dns") then at["pcs"]~append(self)
  booted = .false
  what = w[""]; if what = "" then what = "Windows 11 with PowerShell 7.4."
  machine = at["room"]~windows(nic, what); session = machine~session; .CageAd~fill(machine~world, folders)
  client = lab~member(nic, servers, , , site)
  nic~resolver = client~net
  if w~hasIndex("skew") then client~skew = w["skew"]
  if \w~hasIndex("workgroup") then lab~preJoin(client, founder)
  .CageDc~teach(machine~powershell, client)
  if machine~hasMethod("resolver=") then machine~resolver = client~net      /* Resolve-DnsName -Type SRV, from machines v0.1-dev52 on */
  agent = .AdPolicyAgent~new(client, machine~world, machine~powershell)
  nic~wall = .AdWall~new; agent~wall = nic~wall; client~card = nic; client~cardWorld = machine~world
  ignore = .AdLocal~new(client, machine~world); client~log = .AdMemberLog~new(client); machine~powershell~addModule(.AdLocalCmdlets~new(client, machine~world))
  s = .AdStores~new(client, at["pki"]); machine~powershell~addModule(.AdCertCmdlets~new(client)); machine~world~signatures = s; machine~world~clock = client      /* the client knows the time of this machine, right or wrong */
  do x over .CageAdPc~extra; machine~powershell~addModule(x~new(client)); end
  /* remoting: on in Windows Server, off in Windows 11 until somebody switches it on */
  s = machine~world~services["winrm"]; if what~caselessPos("Server") > 0 then do; s~set("StartType", "Automatic"); s~set("Status", "Running"); .PsAccounts~of(machine~world)~users["administrator"]["enabled"] = .true; end
  gate = .AdRemoteGate~new(client, machine~world, at["people"], .nil, self); at["people"][machine] = client; machine~remotingGate = gate
  self~port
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
  expose client agent machine booted gate
  use strict arg on
  if \on then do; gate~cleared; client~logoff(.false); client~forget; agent~signedOff; return; end
  self~startServices
  booted = .true
/* the port of remoting is open while its service runs */
::method port
  expose nic machine client
  on = "Stopped"; if machine~world~services["winrm"]~get("Status") = "Running" then on = "Running"
  if nic~services["winrm"]["status"] <> on then nic~addService("WinRM", "Windows Remote Management", on, 5985)
  else return
  /* a collector asks at the same port for the log of this machine */
  if on = "Running", client~log \== .nil then nic~listen(5985, .AdLinePort~new(client~log, "LOGS"))
::method startServices private
  expose machine
  do n over machine~world~services~allIndexes
    s = machine~world~services[n]
    if s~get("StartType") = "Automatic" then s~set("Status", "Running")
    if s~get("StartType") = "Disabled" then s~set("Status", "Stopped")
  end
/* the whole network stands: the machine starts, and asks for its policy */
::method ready
  expose agent lab client
  agent~start; client~local~laps~tick; self~port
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
  expose client session lab agent booted gate
  use strict arg line
  parse var line verb rest; verb = verb~lower
  held = gate~atKeyboard
  if booted then do; booted = .false; agent~start; client~local~laps~start; end
  agent~tick; client~local~laps~tick
  select
    when verb = "logon", rest~words = 2 then do
      out = client~logon(rest~word(1), rest~word(2))~text; n = agent~notice
      if n <> "" then out = "[" || n || "]" || "0a"x || out
    end
    when verb = "passwd", rest~words = 3 then out = .AdClient~changeText(client~changePassword(rest~word(1), rest~word(2), rest~word(3)))
    when verb = "logoff", rest = "" then do; client~logoff; agent~signedOff; out = "signed out"; end
    when verb = "restart", rest = "" then do; client~logoff; client~forget; client~forgive; self~startServices; agent~start; client~local~laps~start; out = "restarted; nobody is signed on"; end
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
  gate~fromKeyboard(held); self~port
  lab~close
  return out
::method holds
  expose client machine agent nic
  s = client~session; who = "nobody"
  if s \== .nil then who = s~user "("s~code")"
  joined = client~machineKey <> ""
  return "signed on:" who "| joined:" joined "| skew:" client~skew || "0a"x || agent~string || "0a"x || client~local~string || copies("0a"x, client~local~laps~string <> "") || client~local~laps~string || "0a"x || client~stores~string || "0a"x || .CageDc~wallText(nic) || machine~world~snapshot

/* a server that issues certificates; its root and its name stand in the
   directory from the start, as after the installation of the role */
::class CageCa public subclass CageAdPc
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-31"
::attribute role get
::method init
  expose role
  use strict arg cage, name, mac, ip, vlan, words
  if words~caselessPos("Windows") = 0 then do; f = words~caselessPos("Folder "); if f = 0 then words = words "Windows Server 2022 with Windows PowerShell 5.1."; else words = words~left(f - 1) || "Windows Server 2022 with Windows PowerShell 5.1." words~substr(f); end
  self~init:super(cage, name, mac, ip, vlan, words)
  at = .CageAd~of(cage); role = .CageCaRole~new(self~client, at["pki"], name); self~machine~powershell~addModule(.AdCaCmdlets~new(role, self~client))
  d = at["labs"][self~domain]~first~domain; top = d~idByDn(d~baseDn)
  d~store(top, "pki:root:" || role~root~thumbprint~lower, c2x(role~root~der)); d~store(top, "pki:ca:" || name~lower, name)
  self~open
::method open private
  expose role
  self~nic~listen(role~PORT, .AdLinePort~new(role, "ENROLL")); self~nic~listen(80, .AdLinePort~new(role, "TIME"))
::method about; return "certificate authority of a domain"
::method do
  expose role
  use strict arg line
  if line~strip~caselessEquals("issued") then return role~list
  return self~do:super(line)
::method holds; expose role; return self~holds:super || "0a"x || role~string
