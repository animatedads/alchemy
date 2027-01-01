/* AdTrust.cls - tools for two domains: netdom trust, net localgroup, the
   conditional forwarders of the DNS server, and Get-ADTrust.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.

   netdom trust TRUSTING /d:TRUSTED: the first lets the people of the second
   in. Both domains keep an object for the trust, and one key that must be the
   same; each side is written by an administrator of its own. Messages are from
   general knowledge. Add this module BEFORE AdCmdlets. */
::options digits 20

::class AdTrust subclass AdCmdlets public
::constant module_version "0.1-dev44"
::constant module_lastChanged "2027-01-01"
::method init
  expose list gaps
  use strict arg client
  self~init:super(client)
  list = .directory~new; gaps = .directory~new; dns = "cimsession computername throttlelimit asjob!"
  list["get-adtrust"] = "identity filter server"; gaps["get-adtrust"] = "authtype credential inputobject intreeonly! ldapfilter properties"
  list["add-dnsserverconditionalforwarderzone"] = "name masterservers replicationscope passthru!"; gaps["add-dnsserverconditionalforwarderzone"] = dns "forwardertimeout userecursion directorypartitionname zonefile"
  list["remove-dnsserverzone"] = "name force!"; gaps["remove-dnsserverzone"] = dns
  list["get-dnsserverzone"] = "name"; gaps["get-dnsserverzone"] = dns "virtualizationinstance"
::method cmdlets
  expose list
  return list
::method unmodelled
  expose gaps
  use strict arg name
  if gaps~hasIndex(name~lower) then return gaps[name~lower]
  return ""
::method natives; return "netdom net"
::method refuses
  use strict arg name
  return wordpos(name~lower, "new-adtrust set-adtrust add-dnsserverforwarder get-dnsserverforwarder add-dnsserverprimaryzone add-dnsserversecondaryzone add-dnsserverstubzone add-dnsserverresourcerecord add-dnsserverresourcerecorda get-dnsserverresourcerecord remove-dnsserverresourcerecord set-dnsserverconditionalforwarderzone") > 0
::method family; return "adtr"
::method text
  use strict arg shell, o
  if o~type = "adtrust" | o~type = "adtrzone" then return o~get("Name")
  return .nil
::method ticketHex private
  s = self~client~session; if s == .nil then return "-"
  if s~ticket = "" then return "-"
  return c2x(s~ticket)
::method done private
  use strict arg shell, lines, code = 0
  shell~exitOf(code); return lines
::method runNative
  use strict arg shell, exe, words
  if exe = "netdom" then return self~netdom(shell, words)
  if words~items = 0 then shell~nm("net")
  if wordpos(words[1]~lower, "user users group groups accounts") > 0 then return .AdNetCmd~new(self~client)~go(shell, words)
  if \words[1]~caselessEquals("localgroup") then shell~nm("net" words[1])
  return self~localgroup(shell, words)

/* ------------------------------------------------------------ netdom trust */
::constant BAD "The command failed to complete successfully."
::constant KIN "This is a trust between a parent domain and its child. The forest made it, and it cannot be removed."
::constant GOOD "The command completed successfully."
::method fails private
  use strict arg shell, text
  return self~done(shell, .array~of(text, "", self~BAD), 1)
::method netdom private
  use strict arg shell, words
  if words~items > 0 then if wordpos(words[1]~lower, "add computername join move movent4bdc query remove renamecomputer reset resetpwd verify") > 0 then shell~nm("netdom" words[1])
  c = self~client; if words~items < 2 then return self~done(shell, .array~of("The syntax of this command is:", "", "NETDOM TRUST trusting_domain_name /Domain:trusted_domain_name [/Add] [/Remove] [/Twoway] [/Verify] [/Reset] ..."), 1)
  if \words[1]~caselessEquals("trust") then shell~nm("netdom" words[1])
  o = .directory~new; trusting = ""; known = "add remove twoway verify reset resetoneside force selectiveauth"
  do i = 2 to words~items
    w = words[i]; if w~left(1) <> "/" then do; trusting = w~lower; iterate; end
    parse var w "/" key ":" value; key = key~lower
    select
      when wordpos(key, "d domain") > 0 then o["d"] = value~lower
      when wordpos(key, "ud userd") > 0 then o["ud"] = value
      when wordpos(key, "pd passwordd") > 0 then o["pd"] = value
      when wordpos(key, "uo usero po passwordo") > 0 then nop           /* the one who is signed on does it */
      when wordpos(key, "pt passwordt") > 0 then o["pt"] = value
      when wordpos(key, known) > 0 then o[key] = value~lower
      otherwise shell~nm("netdom trust /"key)
    end
  end
  if trusting = "" | \o~hasIndex("d") then return self~fails(shell, "The syntax is: netdom trust TRUSTING /d:TRUSTED ...")
  me = c~dnsName; trusted = o["d"]; here = c~askRpc("DOMAIN"); if here == .nil then return self~fails(shell, "The RPC server is unavailable.")
  parse value here[1] with . . . myFlat mySid
  if trusting~caselessEquals(myFlat) then trusting = me; if trusted~caselessEquals(myFlat) then trusted = me
  if trusting <> me & trusted <> me then return self~fails(shell, "Run this at a controller of" trusting "or of" trusted".")
  other = trusted; mine = 2; if trusted = me then do; other = trusting; mine = 1; end
  if other = me then return self~fails(shell, "A domain cannot trust itself.")
  two = o~hasIndex("twoway"); if two then mine = 3
  theirs = 3 - mine; if two then theirs = 3
  a = c~askRpc("TRUSTS"); mark = .nil; if a \== .nil then do row over a; if row~word(1) = "TRUST", row~word(2)~caselessEquals(other) | row~word(3)~caselessEquals(other) then mark = row; end
  if other~pos(".") = 0 then do; if mark == .nil then return self~fails(shell, "The specified domain either does not exist or could not be contacted."); other = mark~word(2); end
  local = "TRUST" self~ticketHex
  select
    when o~hasIndex("selectiveauth") then do
      if mark == .nil then return self~fails(shell, "The trust with" other "does not exist.")
      if mine // 2 = 1, \two then return self~fails(shell, "Selective authentication is set at the trusting domain.")
      attr = mark~word(6); on = attr % 16 // 2 = 1; want = o["selectiveauth"] = "yes"
      if o["selectiveauth"] = "" then return self~done(shell, .array~of("Selective authentication is" word("disabled enabled", 1 + on)".", "", self~GOOD))
      if want, \on then attr = attr + 16; if \want, on then attr = attr - 16
      return self~wrote(shell, c~askRpc(local "SET" other "- - 0 -" attr))
    end
    when o~hasIndex("verify") then do
      if mark == .nil then return self~fails(shell, "The trust with" other "does not exist.")
      if mark~word(5) < 2 then return self~fails(shell, "This is the trusted side. Verify it at a controller of" other".")
      a = c~askRpc(local "TEST" other); if a == .nil then return self~fails(shell, "The RPC server is unavailable.")
      parse value a[1] with . yes code
      if yes = "OK" then return self~done(shell, .array~of("The trust between" me "and" other "has been successfully verified", "", self~GOOD))
      return self~fails(shell, self~why(code, other))
    end
    when o~hasIndex("resetoneside") then do
      if \o~hasIndex("pt") then return self~fails(shell, "/resetOneSide needs /passwordT:PASSWORD")
      if mark == .nil then return self~fails(shell, "The trust with" other "does not exist.")
      return self~wrote(shell, c~askRpc(local "SET" other "- - 0" self~keyOf(o["pt"])))
    end
    when o~hasIndex("remove") then do
      if mark == .nil then return self~fails(shell, "The trust with" other "does not exist.")
      if mark~word(6) % 32 // 2 = 1 then if other~right(me~length + 1) = "."me | me~right(other~length + 1) = "."other then return self~fails(shell, self~KIN)
      if \o~hasIndex("force") then do
        far = self~farSide(o, other); if far~isA(.String) then return self~fails(shell, far)
        a = c~askAt(far[1], "TRUST" far[2] "DROP" me theirs); if a == .nil then return self~fails(shell, "The RPC server is unavailable."); if a[1]~word(2) <> "OK", a[1]~word(3) <> "NOTRUST" then return self~fails(shell, "Access is denied.")
      end
      a = c~askRpc(local "DROP" other mine); if a \== .nil then if a[1]~word(3) = "KIN" then return self~fails(shell, self~KIN)
      return self~wrote(shell, a)
    end
    when o~hasIndex("add") | o~hasIndex("reset") then do
      if o~hasIndex("reset"), mark == .nil then return self~fails(shell, "The trust with" other "does not exist.")
      far = self~farSide(o, other); if far~isA(.String) then return self~fails(shell, far)
      b = c~askAt(far[1], "DOMAIN"); if b == .nil then return self~fails(shell, "The RPC server is unavailable."); parse value b[1] with . . . flat sid
      if o~hasIndex("pt") then key = self~keyOf(o["pt"]); else key = self~keyOf(c~time":"me":"other":"c2x(c~session~ticket))
      if o~hasIndex("reset") then do; mine = 0; theirs = 0; end
      a = c~askAt(far[1], "TRUST" far[2] "SET" me myFlat mySid theirs key); if a == .nil then return self~fails(shell, "The RPC server is unavailable."); if a[1]~word(2) <> "OK" then return self~fails(shell, "Access is denied.")
      return self~wrote(shell, c~askRpc(local "SET" other flat sid mine key))
    end
    otherwise return self~fails(shell, "Say what to do: /add, /remove, /verify, /reset, /resetOneSide or /SelectiveAUTH:")
  end
::method keyOf private; use strict arg text; return .DirectoryCanonical~hash("virtual-ad-trust:" || text)
::method wrote private
  use strict arg shell, a
  if a == .nil then return self~fails(shell, "The RPC server is unavailable.")
  if a[1]~word(2) <> "OK" then return self~fails(shell, "Access is denied.")
  return self~done(shell, .array~of(self~GOOD))
::method why private
  use strict arg code, other
  select
    when code = "NO-PEER" then return "The specified domain" other "could not be contacted. Check the name in DNS, and port 88."
    when code = "XTRUST" then return "The trust relationship between the primary domain and the trusted domain failed."
    when code = "SKEW" then return "There is a time and/or date difference between the client and server."
    otherwise return "Access is denied."
  end
/* the controller of the other domain, and a ticket there for /ud and /pd */
::method farSide private
  use strict arg o, other
  if \o~hasIndex("ud") | \o~hasIndex("pd") then return "An administrator of" other "must agree: /ud:USER /pd:PASSWORD. (/remove /force does this side only.)"
  if o["pd"] = "*" then return "netdom cannot ask for a password here: /pd:PASSWORD"
  ips = self~client~peersOf(other); if ips~items = 0 then return "The specified domain either does not exist or could not be contacted."
  user = o["ud"]; if user~pos("\") > 0 then parse var user . "\" user
  why = "NO-DC"
  do ip over ips
    parse value self~client~ticketAt(ip, user, .AdDomain~keyOf(other, o["pd"])) with yes ticket
    if yes = "OK" then return .array~of(ip, c2x(ticket))
    why = ticket; if why <> "NO-DC" then leave
  end
  if why = "NO-DC" then return "The specified domain either does not exist or could not be contacted."
  return .AdLogon~new(why, user)~text

/* ------------------------------------------------------------ net localgroup */
/* net localgroup GROUP [WHO] [/add | /delete] [/domain]: here WHO may stand in a
   domain that this one trusts, as CORP\ann */
::method localgroup private
  use strict arg shell, words
  plain = .array~new; op = ""
  do i = 2 to words~items
    low = words[i]~lower; if low = "/add" then op = "ADD"; else if low = "/delete" then op = "DELETE"; else if low = "/domain" then nop
    else if low~left(1) = "/" then shell~nm("net localgroup" words[i]); else plain~append(words[i])
  end
  if plain~items = 0 then shell~nm("net localgroup without a name")
  c = self~client
  if c~local \== .nil, wordpos("/domain", words~makeString("L", " ")~lower) = 0 then if c~local~nameOf(plain[1]) <> "" then return self~ownGroup(shell, plain, op)
  link = c~directory(389); if link~isA(.String) then return self~done(shell, .array~of("System error 1355 has occurred.", "", "The specified domain either does not exist or could not be contacted."), 1)
  out = self~localWork(shell, link, plain, op); link~unbind; return out
/* a group of this machine itself */
::method ownGroup private
  use strict arg shell, plain, op
  local = self~client~local; group = local~nameOf(plain[1])
  if op = "" then do
    if plain~items > 1 then shell~nm("net localgroup with a name and without /add or /delete")
    out = .array~of("Alias name    " group, "Comment       ", "", "Members", "", copies("-", 79))
    out~appendAll(local~members(group)~allItems~sort); return self~done(shell, out~~append(self~GOOD))
  end
  if local~rules <> "" then return self~done(shell, .array~of("System error 5 has occurred.", "", "Access is denied."), 1)
  do i = 2 to plain~items
    r = local~change(group, plain[i], op = "ADD")
    if r = "NAME" then return self~done(shell, .array~of("There is no such global user or group:" plain[i]"."), 1)
    if r = "IN" then return self~done(shell, .array~of("System error 1378 has occurred.", "", "The specified account name is already a member of the group."), 1)
    if r = "OUT" then return self~done(shell, .array~of("System error 1377 has occurred.", "", "The specified account name is not a member of the group."), 1)
  end
  return self~done(shell, .array~of(self~GOOD))
::method localWork private
  use strict arg shell, link, plain, op
  c = self~client; r = link~search(self~base, "SUB", "(&(objectClass=group)(sAMAccountName=" || self~esc(plain[1]) || "))")
  if r~ok then do; n = r~value~items; if n = 1 then do; v = r~value[1]~attributes~first("groupType"); if v < 0 then v = v + 4294967296; if v % 4 // 2 = 0 then n = 0; end; end; else n = 0
  if n = 0 then return self~done(shell, .array~of("System error 1376 has occurred.", "", "The specified local group does not exist."), 1)
  e = r~value[1]
  if op = "" then do
    if plain~items > 1 then shell~nm("net localgroup with a name and without /add or /delete")
    out = .array~of("Alias name    " plain[1], "Comment       " e~attributes~first("description"), "", "Members", "", copies("-", 79))
    do dn over e~attributes~get("member")
      m = link~search(dn, "BASE")
      if \m~ok then do; w = c~askRpc("WHOIS" c2x(dn)); if w \== .nil then if w[1]~word(2) = "OK" then out~append(w[1]~subWord(6)); iterate; end
      if m~value~items = 0 then iterate
      a = m~value[1]~attributes; name = a~first("sAMAccountName"); if name = "" then name = a~first("msDS-PrincipalName"); if name = "" then name = a~first("cn"); out~append(name)
    end
    return self~done(shell, out~~append(self~GOOD))
  end
  mods = .array~new
  do i = 2 to plain~items
    a = c~askRpc("NAME" self~ticketHex c2x(plain[i])); if a == .nil then return self~done(shell, .array~of("System error 1722 has occurred.", "", "The RPC server is unavailable."), 1)
    parse value a[1] with . yes where rest
    if yes <> "OK" then do
      if where = "NAME" then return self~done(shell, .array~of("There is no such global user or group:" plain[i]"."), 1)
      if where = "XTRUST" then return self~done(shell, .array~of("System error 1789 has occurred.", "", "The trust relationship between this workstation and the primary domain failed."), 1)
      return self~done(shell, .array~of("System error 1788 has occurred.", "", "The trust relationship between the primary domain and the trusted domain failed."), 1)
    end
    if where = "HERE" then mods~append(x2c(rest)); else if where = "FOREST" then do; parse var rest sid scope class hexDn label; mods~append("<SID="sid";"label";"scope";"class";"hexDn">"); end; else do; parse var rest sid label; mods~append("<SID="sid";"label">"); end
  end
  if mods~items = 0 then return self~done(shell, .array~of("The syntax of this command is: net localgroup GROUP NAME /add"), 1)
  r = link~modify(e~dn, .array~of(.LdapModification~new(op, "member", mods)))
  if r~ok then return self~done(shell, .array~of(self~GOOD))
  d = r~detail; code = 5; text = "Access is denied."
  if d~abbrev("AD_MEMBER_IN_GROUP") then do; code = 1378; text = "The specified account name is already a member of the group."; end
  if d~abbrev("AD_MEMBER_NOT_IN_GROUP") then do; code = 1377; text = "The specified account name is not a member of the group."; end
  return self~done(shell, .array~of("System error" code "has occurred.", "", text), 1)

/* ------------------------------------------------------------ cmdlets */
::method run
  use strict arg shell, name, b
  c = self~client; server = ""; if b["named"]~hasIndex("server") then server = shell~str(b["named"]["server"])
  if name = "get-adtrust" then do
    a = c~askRpc("TRUSTS", server); if a == .nil then shell~perr("Unable to contact the server.")
    want = ""; w = shell~p(b, "identity", 1); if w \== .nil then want = shell~str(w)
    else do; if \b["named"]~hasIndex("filter") then shell~perr("Cannot process command because of one or more missing mandatory parameters: Filter."); if shell~str(b["named"]["filter"])~strip \== "*" then shell~nm("Get-ADTrust with a -Filter"); end
    out = .array~new
    do row over a
      parse var row type dns flat sid dir attr id; if type <> "TRUST" then iterate
      if want <> "", \want~caselessEquals(dns), \want~caselessEquals(flat) then iterate
      o = .PsObj~new("adtrust"); o~set("Direction", word("Inbound Outbound BiDirectional", dir)); o~set("DisallowTransivity", .PsFalse); o~set("DistinguishedName", "CN="dns",CN=System,"self~base); o~set("ForestTransitive", .PsFalse); o~set("IntraForest", psB(attr % 32 // 2 = 1))
      o~set("Name", dns); o~set("ObjectClass", "trustedDomain"); o~set("ObjectGUID", id); o~set("SelectiveAuthentication", psB(attr % 16 // 2 = 1)); o~set("SIDFilteringQuarantined", psB(attr % 4 // 2 = 1)); o~set("Source", self~base); o~set("Target", dns); o~set("TrustAttributes", .PsN~new(attr)); o~set("TrustType", "Uplevel")
      out~append(o)
    end
    if want <> "", out~items = 0 then shell~perr("Cannot find an object with identity: '"want"' under: '"self~base"'.")
    return out
  end
  if name = "get-dnsserverzone" then do
    a = c~askRpc("TRUSTS"); if a == .nil then shell~perr("Failed to enumerate the zones."); want = ""; w = shell~p(b, "name", 1); if w \== .nil then want = shell~str(w)
    rows = .array~of("PRIMARY" c~dnsName); do row over a; if row~word(1) = "FORWARD" then rows~append(row); end; out = .array~new
    do row over rows
      parse var row type zone ips; if want <> "", \want~caselessEquals(zone) then iterate
      o = .PsObj~new("adtrzone"); if type = "FORWARD" then do; o~set("MasterServers", ips~makeArray(" ")); type = "Forwarder"; end; else type = "Primary"
      o~set("Name", zone); o~set("ZoneName", zone); o~set("ZoneType", type); o~set("IsDsIntegrated", .PsTrue); out~append(o)
    end
    return out
  end
  zone = shell~p(b, "name", 1); if zone == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name."); zone = shell~str(zone)~lower~strip("T", ".")
  if zone = c~dnsName then shell~perr("The zone" zone "is a primary zone of this server.")
  if name = "add-dnsserverconditionalforwarderzone" then do
    m = shell~p(b, "masterservers", 2); if m == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: MasterServers."); ips = ""
    do ip over shell~enum(m); ip = shell~str(ip); if ip~countStr(".") <> 3 | ip~verify("0123456789.") > 0 then shell~perr("Cannot bind parameter 'MasterServers'. Cannot convert value """ip""" to type ""System.Net.IPAddress""."); ips = ips ip; end
    if b["named"]~hasIndex("replicationscope") then if wordpos(shell~str(b["named"]["replicationscope"])~lower, "forest domain") = 0 then shell~nm("-ReplicationScope" shell~str(b["named"]["replicationscope"]))
    line = "ADD" zone ips
  end
  else do; if \shell~has(b, "force"), \b["named"]~hasIndex("confirm") then shell~perr("Windows PowerShell is in NonInteractive mode. Read and Prompt functionality is not available. (This command asks for confirmation; -Force answers it.)"); line = "DROP" zone; end
  if shell~has(b, "whatif") then do; shell~print('What if:' line); return .array~new; end
  a = c~askRpc("FORWARD" self~ticketHex line); if a == .nil then shell~perr("Failed to reach the DNS server.")
  if a[1]~word(2) <> "OK" then do; if a[1]~word(3) = "ZONE" then shell~perr("The zone" zone "was not found on server" c~controller~word(1)"."); shell~perr("Failed to change the zone" zone": Access is denied."); end
  return .array~new

::requires "AdCmdlets.cls"
::requires "AdNetCmd.cls"
::requires "AdClient.cls"
::requires "AdDomain.cls"
::requires "PsShell.cls"
