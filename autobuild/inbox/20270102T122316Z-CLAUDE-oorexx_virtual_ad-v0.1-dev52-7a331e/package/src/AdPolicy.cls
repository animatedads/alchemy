/* AdPolicy.cls - Group Policy for a virtual AD: which policies reach a person
   or a machine, which value wins, and why the others do not.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.

   AdPolicy reads one controller's copy of the domain. A policy (GPO) is an
   object below CN=Policies,CN=System. Its links are in gPLink of the domain,
   the OUs and the sites, in the form of AD; the last one in the string wins. What a
   policy sets, and who may have it, stand beside it as facts:
     gp:SIDE:TYPE:NAME(hex)   SIDE c or u; TYPE reg right svc script env
     gpacl:PRINCIPAL          GpoApply GpoRead GpoEdit GpoEditDeleteModifySecurity
   AdPolicyAgent is the member's side: it asks a controller by port 445,
   keeps what it was told, and acts on its machine. */
::options digits 20

::class AdPolicy public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-01"
::constant AU "au"                           /* Authenticated Users: all who have a ticket */
::constant LOOPBACK "hklm\software\policies\microsoft\windows\system\userpolicymode"
::constant LEVELS "None GpoRead GpoApply GpoEdit GpoEditDeleteModifySecurity"
::method init
  expose domain
  use strict arg domain

/* ------------------------------------------------------------ links */
/* gPLink: [LDAP://dn;options][...]; options 1 = disabled, 2 = enforced */
::method parseLinks class
  use strict arg text
  out = .array~new
  do while text~pos("[") > 0
    parse var text "[" one "]" text
    k = one~lastPos(";"); if k = 0 then iterate
    l = .directory~new; l["dn"] = one~left(k - 1)~substr(8); n = one~substr(k + 1)
    if \n~datatype("W") then iterate
    l["disabled"] = n // 2 = 1; l["enforced"] = n % 2 // 2 = 1
    out~append(l)
  end
  return out
::method linkText class
  use strict arg links
  t = ""
  do l over links; t = t || "[LDAP://" || l["dn"] || ";" || (l["disabled"] + 2 * l["enforced"]) || "]"; end
  return t
/* the places whose links count for an object: the site of the machine, then
   the domain, then the OUs down to the nearest. The site is the machine's, for
   a person too, and comes from the machine: it alone knows where it is */
::method chain
  expose domain
  use strict arg id, site = ""
  out = .array~new; where = .AdSites~new(domain)~idOf(site)
  if id = "" then do; if where <> "" then out~append(where); return out; end
  at = domain~parentId(id)
  do while at <> ""
    if wordpos(domain~kindOf(at), "DOMAIN OU") > 0 then out~insert(at, .nil)
    at = domain~parentId(at)
  end
  if where <> "" then out~insert(where, .nil)
  return out
/* what stands in the way or not, weakest first: rows of (gpo, state) where
   state is "", "Disabled (Link)" or "Blocked (SOM)" */
::method ordered private
  expose domain
  use strict arg id, site
  places = self~chain(id, site); floor = 1
  do i = 1 to places~items; if domain~get(places[i], "gPOptions") = 1 then floor = i; end
  plain = .array~new; strong = .array~new
  do i = 1 to places~items
    mine = .array~new
    do l over .AdPolicy~parseLinks(domain~get(places[i], "gPLink"))
      g = domain~idByDn(l["dn"]); if g = "" then iterate
      select
        when l["disabled"] then plain~append(.array~of(g, "Disabled (Link)"))
        when l["enforced"] then mine~append(.array~of(g, ""))
        when i < floor then plain~append(.array~of(g, "Blocked (SOM)"))
        otherwise plain~append(.array~of(g, ""))
      end
    end
    mine~appendAll(strong); strong = mine       /* the higher place wins among the enforced */
  end
  plain~appendAll(strong)
  return plain

/* ------------------------------------------------------------ who */
::method level
  expose domain
  use strict arg gpo, who, groups
  best = 1
  names = .array~of(self~AU, who); names~appendAll(groups~makeArray(" "))
  do p over names
    v = domain~get(gpo, "gpacl:" || p)
    if v <> "" then best = max(best, wordpos(v, self~LEVELS))
  end
  return best
/* to apply it, one entry must say so: the right to edit does not count */
::method applies
  expose domain
  use strict arg gpo, who, groups
  names = .array~of(self~AU, who); names~appendAll(groups~makeArray(" "))
  do p over names; if domain~get(gpo, "gpacl:" || p) = "GpoApply" then return .true; end
  return .false
::method groupsOf
  expose domain
  use strict arg id
  return domain~tokenGroups(id)~allIndexes~sort~makeString("L", " ")

/* ------------------------------------------------------------ what a policy sets */
/* rows of (type, name, value) */
::method settings
  expose domain
  use strict arg gpo, side
  out = .array~new; start = "gp:" || side~lower || ":"
  do key over domain~factNames(gpo)
    if key~left(5) \== start then iterate
    parse var key . ":" . ":" type ":" hex
    out~append(.array~of(type, x2c(hex), domain~get(gpo, key)))
  end
  return out
::method keyOf class
  use strict arg side, type, name
  return "gp:" || side~lower || ":" || type || ":" || c2x(name~lower)~lower
/* a value as a person reads it */
::method shown
  expose domain
  use strict arg type, name, value
  select
    when type = "reg" then do; parse var value kind "|" full "|" data; return full "=" data "("kind")"; end
    when type = "right" then do
      t = ""; do p over value~makeArray(" "); t = t || ", " || self~who(p); end
      if name = "deny" then return "Deny log on locally =" t~substr(3)
      return "Allow log on locally =" t~substr(3)
    end
    when type = "svc" then return "service" name "=" value
    when type = "lgrp" then do
      t = ""; do p over value~makeArray(" "); t = t || ", " || self~who(p); end
      return "local group" name "+=" t~substr(3)
    end
    when type = "script" then return name "script =" value
    when type = "cert" then do
      t = ""; do h over value~makeArray(" "); t = t || "; " || .AdCertificate~new(x2c(h))~subjectName; end
      return "certificates in" name || ":" t~substr(3)
    end
    otherwise do; parse var value n "=" v; return "environment" n "=" v; end
  end
::method who
  expose domain
  use strict arg p
  if p = self~AU then return "Authenticated Users"
  if \domain~exists(p) then return "(deleted account)"
  return domain~netbios || "\" || domain~get(p, "sAMAccountName")

/* ------------------------------------------------------------ the result */
/* side C: the machine's own policy; side U: that of a person on a machine.
   Answers gpos: rows of (gpo, "" or why not); sets: rows of (type, name,
   value, gpo), one for each thing that is set */
::method result
  expose domain
  use strict arg side, user, userGroups, computer, computerGroups, site = ""
  if side = "C" then do; who = computer; groups = computerGroups; rows = self~ordered(computer, site); end
  else do
    who = user; groups = userGroups; mode = 0
    do s over self~result("C", "", "", computer, computerGroups, site)["sets"]
      if s[1] = "reg", s[2] == self~LOOPBACK then parse value s[3] with . "|" . "|" mode
    end
    rows = .array~new
    if mode <> 2 then rows~appendAll(self~ordered(user, site))
    if mode = 1 | mode = 2 then rows~appendAll(self~ordered(computer, site))
  end
  bit = 1; if side = "C" then bit = 2
  gpos = .array~new; seen = .directory~new; sets = .directory~new; order = .array~new
  do r over rows
    g = r[1]; why = r[2]
    flags = domain~get(g, "flags"); if flags = "" then flags = 0
    if why = "", flags % bit // 2 = 1 then why = "Disabled (GPO)"
    if why = "", \self~applies(g, who, groups) then why = "Denied (Security)"
    /* since MS16-072 the machine fetches a person's policy, so the machine must be able to read it */
    if why = "", side = "U", self~level(g, computer, computerGroups) < 2 then why = "Not Applied (Unknown Reason)"
    list = .array~new; if why = "" then list = self~settings(g, side)
    if why = "", list~items = 0 then why = "Not Applied (Empty)"
    if \seen~hasIndex(g) then do; gpos~append(.array~of(g, why)); seen[g] = gpos~items; end
    else if why = "" then gpos[seen[g]] = .array~of(g, "")
    do s over list
      k = s[1]":"s[2]; if s[1] = "script" | s[1] = "cert" then k = k":"g     /* scripts and certificates add up */
      if sets~hasIndex(k) then order~delete(order~index(k))
      order~append(k)
      sets[k] = .array~of(s[1], s[2], s[3], g)
    end
  end
  out = .directory~new; out["gpos"] = gpos; out["sets"] = .array~new
  do k over order; out["sets"]~append(sets[k]); end
  return out
/* a person's side when no machine is named: any member machine that can read
   what all members can read, and no loopback */
::method personal
  expose domain
  use strict arg user, groups
  return self~result("U", user, groups, "", domain~idBySam("Domain Computers"))
/* what a site alone gives to everybody who signs on at a machine there */
::method ofSite
  expose domain
  use strict arg site
  return self~result("U", "", "", "", domain~idBySam("Domain Computers"), site)
/* may this person sign on at a machine with these settings? "" or the name
   of the policy that forbids it */
::method forbids class
  use strict arg sets, who, groups
  all = "au" who groups; allowed = ""; no = ""
  do s over sets
    if s[1] <> "right" then iterate
    hit = .false; do p over s[3]~makeArray(" "); if wordpos(p, all) > 0 then hit = .true; end
    if s[2] = "deny", hit then return s[4]
    if s[2] = "allow", \hit then no = s[4]
  end
  return no

/* what certificate authorities put into the directory (Public Key Services):
   "root" the certificates in hex, "ca" the names of the machines */
::method authorities
  expose domain
  use strict arg what
  out = .array~new; top = domain~idByDn(domain~baseDn)
  do key over domain~factNames(top); if key~abbrev("pki:"what":") then out~append(domain~get(top, key)); end
  return out
/* ------------------------------------------------------------ port 445 */
/* the policies of a domain are files on SYSVOL. Here they are asked for with
   lines of our own; a ticket says who asks */
::method answer
  expose domain
  use strict arg line
  parse var line verb hex rest
  body = domain~accept(x2c(hex))
  if body = "" then return .array~of("END NO TICKET")
  me = body~word(1); groups = body~word(4)~translate(" ", ",")
  out = .array~new
  select
    when verb = "RESULT" then do                 /* RESULT machineTicket personTicket|- site|- */
      parse var rest rest site .; if site = "-" then site = ""
      user = ""; userGroups = ""; side = "C"
      if rest <> "-" then do
        b = domain~accept(x2c(rest)); if b = "" then return .array~of("END NO TICKET")
        user = b~word(1); userGroups = b~word(4)~translate(" ", ","); side = "U"
      end
      if \domain~exists(me) | (side = "U" & \domain~exists(user)) then return .array~of("END NO TICKET")
      r = self~result(side, user, userGroups, me, groups, site)
      dn = domain~dnOf(me); if side = "U" then dn = domain~dnOf(user)
      out~append("DN" c2x(dn))
      do g over r["gpos"]; out~append("GPO" c2x(domain~get(g[1], "displayName")) g[2]); end
      if side = "C" then do root over self~authorities("root"); out~append("ROOT" root); end
      do s over r["sets"]
        out~append("SET" s[1] c2x(s[2]) c2x(s[3]) c2x(domain~get(s[4], "displayName")) c2x(self~shown(s[1], s[2], s[3])))
      end
    end
    when verb = "READ" then do                   /* READ ticket gpo */
      if domain~kindOf(rest) <> "GPO" then return .array~of("END NO GPO")
      if self~level(rest, me, groups) < 2, \domain~mayWrite(body) then return .array~of("END NO ACCESS")
      do key over domain~factNames(rest)
        if key~left(3) = "gp:" then do
          parse var key . ":" side ":" type ":" name
          out~append("SET" side type name c2x(domain~get(rest, key)) c2x(self~shown(type, x2c(name), domain~get(rest, key))))
        end
        if key~left(6) = "gpacl:" then do
          p = key~substr(7); kind = "WellKnownGroup"; if p <> self~AU then kind = domain~kindOf(p)
          if kind <> "" then out~append("ACL" p kind domain~get(rest, key) c2x(self~who(p)))
        end
      end
    end
    when verb = "PKI" then do host over self~authorities("ca"); out~append("CA" host); end      /* which machine issues certificates */
    when verb = "NAME" then do                   /* NAME ticket id: the DN, for who has the id already */
      if \domain~exists(rest) then return .array~of("END NO NAME")
      return .array~of("END OK" c2x(domain~dnOf(rest)))
    end
    when verb = "WHO" then do                    /* WHO ticket name */
      name = x2c(rest); if name~caselessPos(domain~netbios"\") = 1 then name = name~substr(domain~netbios~length + 2)
      if name~caselessEquals("Authenticated Users") then return .array~of("END OK" self~AU "WellKnownGroup")
      id = domain~idBySam(name); if id = "" then id = domain~idBySam(name || "$")
      if id = "" then return .array~of("END NO NAME")
      return .array~of("END OK" id domain~kindOf(id))
    end
    when verb = "WRITE" then do                  /* WRITE ticket gpo key value */
      parse var rest gpo key value
      if domain~kindOf(gpo) <> "GPO" then return .array~of("END NO GPO")
      if \domain~mayWrite(body), self~level(gpo, me, groups) < 4 then return .array~of("END NO ACCESS")
      if key~left(3) <> "gp:" & key~left(6) <> "gpacl:" then return .array~of("END NO KEY")
      domain~store(gpo, key, x2c(value))
      if key~left(3) = "gp:" then do
        v = domain~get(gpo, "versionNumber"); if v = "" then v = 0
        step = 1; if key~substr(4, 1) = "u" then step = 65536
        domain~store(gpo, "versionNumber", v + step)
      end
    end
    otherwise return .array~of("END NO WHAT")
  end
  out~append("END OK" domain~dcName)
  return out

/* ------------------------------------------------------------ the member's side */
::class AdPolicyAgent public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::constant CACHED "HKLM\Software\Microsoft\Windows NT\CurrentVersion\Winlogon\CachedLogonsCount"
::constant BANNER "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System\LegalNotice"
::constant RULE5 "\Software\Policies\Microsoft\Windows\PowerShell\"     /* "Turn on Script Execution", for Windows PowerShell */
::constant RULE7 "\Software\Policies\Microsoft\PowerShellCore\"          /* PowerShell 7 looks here, and nowhere else unless told so */
::constant EVERY 5400                        /* 90 minutes; the random part of Windows is left out */
::attribute held get                         /* side -> what the last refresh told */
::attribute wall                             /* the firewall of this machine, or .nil */
::attribute news                             /* what a person at the machine would not see, but should know here */
::method init
  expose client pc shell held news ticket tried known written
  use strict arg client, pc = .nil, shell = .nil
  held = .directory~new; news = .array~new; ticket = ""; tried = -1; known = .directory~new; written = .directory~new
  client~agent = self; self~wall = .nil
/* the machine starts: its ticket is new, so its groups are up to date */
::method start
  expose client ticket held tried
  ticket = ""; self~signedOff; tried = client~time
  if client~machineKey = "" then return
  if self~refresh("C") = "" then self~scripts("C", "startup")
/* ask for one side. Answers "" or why not; what was known before stays */
::method refresh
  expose client ticket held
  use strict arg side
  if client~machineKey = "" then return "this computer is in no domain"
  if ticket <> "" then if ticket~word(3) <= client~time then ticket = ""     /* tickets last ten hours */
  if ticket = "" then do
    parse value client~machineTicket with yes t
    if yes <> "OK" then return self~reason(t)
    ticket = t
  end
  person = "-"
  if side = "U" then do
    if client~session == .nil then return "nobody is signed on"
    if client~session~code = "LOCAL" then return ""                   /* no policy of the domain for him */
    if client~session~ticket = "" then return self~reason("NO-DC")
    person = c2x(client~session~ticket)
  end
  client~look; site = client~site; if site = "" then site = "-"
  a = client~askPolicy("RESULT" c2x(ticket) person site)
  if a == .nil then return self~reason("NO-DC")
  parse value a[a~items] with . yes from
  if yes <> "OK" then return self~reason(from)
  h = .directory~new; h["from"] = from; h["site"] = client~site; h["when"] = client~time; h["gpos"] = .array~new; h["sets"] = .array~new; h["shown"] = .array~new; h["roots"] = .array~new; h["dn"] = ""
  do line over a
    parse var line what one rest
    select
      when what = "DN" then h["dn"] = x2c(one)
      when what = "ROOT" then h["roots"]~append(one)
      when what = "GPO" then h["gpos"]~append(.array~of(x2c(one), rest))
      when what = "SET" then do
        parse var rest name value gpo text
        h["sets"]~append(.array~of(one, x2c(name), x2c(value), x2c(gpo))); h["shown"]~append(x2c(text))
      end
      otherwise nop
    end
  end
  held[side] = h
  self~act(side)
  return ""
::method reason private
  use strict arg code
  select
    when code = "NO-DC" then return "lack of network connectivity to a domain controller"
    when code = "SKEW" then return "the time difference between this computer and the domain controller"
    when code = "TICKET" then return "a ticket that has run out: sign on again"
    otherwise return "the domain controller does not accept this computer's account"
  end
/* what a virtual Windows machine can obey */
::method act private
  expose pc held
  use strict arg side
  if pc == .nil then return
  self~registry(side); self~scriptRule; if side = "C", self~wall \== .nil, pc~hasMethod("REGISTRY") then self~wall~obey(pc)
  do s over held[side]["sets"]
    if s[1] = "env" then do; parse value s[3] with n "=" v; pc~env[n~upper] = v; end
    if s[1] = "svc" then do
      o = pc~services~at(s[2]); if o == .nil then iterate
      o~set("StartType", s[3])
      if s[3] = "Disabled" then o~set("Status", "Stopped")
      if s[3] = "Automatic" then o~set("Status", "Running")
    end
  end
/* the values go into the registry of a machine that has one: pc~registry, full
   name -> (type, value). What stands below a Policies key goes when the policy
   goes; anything else stays, as in Windows */
::method registry private
  expose pc held written
  use strict arg side
  if \pc~hasMethod("REGISTRY") then return
  now = .directory~new
  if held~hasIndex(side) then do s over held[side]["sets"]
    if s[1] <> "reg" then iterate
    parse value s[3] with kind "|" full "|" value
    now[full~lower] = full
    was = self~regIndex(full); if was \== .nil then pc~registry~remove(was)
    pc~registry[full] = .array~of(kind, value)
  end
  if written~hasIndex(side) then do k over written[side]~allIndexes
    if now~hasIndex(k) then iterate
    if k~pos("\software\policies\") > 0 | k~pos("\currentversion\policies\") > 0 then pc~registry~remove(written[side][k])
    else now[k] = written[side][k]
  end
  written[side] = now
/* may scripts run? PowerShell reads the answer of Group Policy from the
   registry each time, so it is worked out anew before each line that is typed */
::method scriptRule private
  expose pc
  if pc == .nil then return
  if \pc~hasMethod("POLICIES") | \pc~hasMethod("REGISTRY") then return
  do pair over .array~of("HKLM machinepolicy", "HKCU userpolicy")
    parse var pair hive scope; key = hive || self~RULE5
    if pc~dialect <> "ps51" then if self~setting(hive || self~RULE7"UseWindowsPowerShellPolicySetting") <> 1 then key = hive || self~RULE7
    on = self~setting(key"EnableScripts"); name = ""
    if on = 0 then name = "Restricted"
    if on = 1 then do n over .array~of("AllSigned", "RemoteSigned", "Unrestricted", "Restricted", "Bypass"); if n~caselessEquals(self~setting(key"ExecutionPolicy")) then name = n; end
    if name = "" then pc~policies~remove(scope); else pc~policies[scope] = name
  end
/* the name under which a value stands in the registry, whatever its case */
::method regIndex private
  expose pc
  use strict arg full
  if pc~registry~hasIndex(full) then return full
  do k over pc~registry~allIndexes; if k~caselessEquals(full) then return k; end
  return .nil
/* a value of this machine's registry, or "" */
::method setting
  expose pc
  use strict arg full
  if pc == .nil then return ""
  if \pc~hasMethod("REGISTRY") then return ""
  k = self~regIndex(full); if k == .nil then return ""
  return pc~registry[k][2]
/* how many people this machine remembers for a time without a controller */
::method remembers
  n = self~setting(self~CACHED)
  if n~datatype("W") then if n >= 0 then return min(n, 50)
  return 10
/* what everybody must read before the sign-on */
::method notice
  t = self~setting(self~BANNER"Caption"); x = self~setting(self~BANNER"Text")
  if t = "" | x = "" then return t || x
  return t":" x
/* another person sits down: HKCU is his own */
::method newHive private
  expose pc written
  if pc == .nil then return
  if pc~hasMethod("REGISTRY"), written~hasIndex("U") then do k over written["U"]~allItems; pc~registry~remove(k); end
  written~remove("U"); self~scriptRule
::method scripts private
  expose shell held news
  use strict arg side, name
  if shell == .nil | \held~hasIndex(side) then return
  do s over held[side]["sets"]
    if s[1] <> "script" | s[2] <> name then iterate
    r = .AdPolicyAgent~quietly(shell, s[3])
    if r <> "" then news~append("policy '"s[4]"': the" name "script said:" r)
  end
/* a script that runs out of sight: only its errors come back */
::method quietly class
  use strict arg shell, script
  signal on syntax name stopped
  return shell~run(script)~err~strip("T", "0a"x)
stopped:
  c = condition("O"); m = c~message
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then m = c["ADDITIONAL"][1]~string
  return m
/* the machine decides who may sign on at it: "" or the policy that forbids */
::method forbids
  expose held known
  use strict arg user, ticket
  account = user                               /* as AdClient~accountOf has it */
  if ticket <> "" then do
    parse value ticket with id . . groups .
    if ticket~words = 4 then groups = ""         /* in no group at all */
    known[account] = id groups~translate(" ", ",")
  end
  if \held~hasIndex("C") then return ""
  who = known~at(account); if who == .nil then who = "?"
  return .AdPolicy~forbids(held["C"]["sets"], who~word(1), who~subWord(2))
/* and gets up: what was his goes with him */
::method signedOff
  expose held
  held~remove("U"); self~newHive
::method signedOn
  expose client held
  held~remove("U"); self~newHive
  if client~session~code <> "OK" | client~session~guest then return     /* no policy of a person from another domain, as Windows has it unless told otherwise */
  if self~refresh("U") = "" then self~scripts("U", "logon")
/* time went by: the refresh in the background */
::method tick
  expose client tried
  self~scriptRule
  if client~machineKey = "" then return
  if client~time - tried < self~EVERY then return
  tried = client~time
  self~refresh("C")
  if client~session \== .nil then if client~session~ticket <> "", \client~session~guest then self~refresh("U")
::method takeNews
  expose news
  n = news; news = .array~new
  return n
/* for a judge, and for the digest */
::method string
  expose held ticket tried
  t = "policy: machine ticket" (ticket <> "") "tried" tried
  do side over held~allIndexes~sort
    h = held[side]; t = t || "0a"x || side "from" h["from"] h["when"]
    do g over h["gpos"]; t = t || "0a"x || " " g[1] ":" g[2]; end
    do s over h["shown"]; t = t || "0a"x || "  " s; end
  end
  return t
::method freeze
  expose held ticket tried known
  return .array~of(held~copy, ticket, tried, known~copy)
::method thaw
  expose held ticket tried known
  use strict arg f
  held = f[1]~copy; ticket = f[2]; tried = f[3]; known = f[4]~copy

::requires "AdDomain.cls"
::requires "AdSites.cls"
::requires "AdPki.cls"
