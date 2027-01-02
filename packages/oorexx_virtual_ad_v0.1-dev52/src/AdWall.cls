/* AdWall.cls - firewall rules that come by group policy, beside those of the
   machine itself. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2 Jan 2027.

   The rules, the verdict and the local cmdlets are Fable's (CageFirewall.cls of
   the machines package). Here: -PolicyStore DOMAIN\POLICY, which puts a rule into
   a policy; the stores ActiveStore (what counts) and RSOP (what came by policy);
   and a wall that knows both kinds and whether the local ones count.
   From Microsoft Learn (Open-NetGPO, New-NetFirewallRule, Windows Firewall
   rules): the names of the stores and the merging. From general knowledge: the
   place in the registry and the form of a rule there. */
::options digits 20

::class AdWall subclass CageWall public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::constant ROOT "HKLM\Software\Policies\Microsoft\WindowsFirewall\"
/* whose eyes: "" the network card; "all" everything that counts; "local" the
   machine's own; "gpo" what came by policy */
::attribute view
::attribute merge get                        /* do the machine's own rules count? */
::attribute told get                         /* what the policies say: active, policy, merge; "" nothing */
::method init
  expose mine theirs on way merge told view
  view = "local"; mine = .array~new; theirs = .array~new; merge = .true; told = .directory~new; on = .true; way = "allow"
  self~init:super; self~active = .true; self~policy = "allow"; self~ping = .false; self~first = .false; view = ""
::method "rules="; expose mine; use strict arg mine
::method rules
  expose mine theirs merge view
  if view = "local" then return mine
  if view = "gpo" then return theirs
  if \merge then return theirs
  return theirs~union(mine)
::method "policy="; expose way; use strict arg way
::method policy; expose way told view; if view <> "local", told~hasIndex("policy") then return told["policy"]; return way
::method "active="; expose on; use strict arg on
::method active
  expose on told view
  a = on; if view <> "local", told~hasIndex("active") then a = told["active"]
  /* a wall that stops nothing costs the card no time */
  if view = "", a then if self~policy = "allow", self~rules~items = 0 then return .false
  return a
/* the policies of this machine were read anew */
::method obey
  expose theirs merge told
  use strict arg pc
  theirs = .array~new; told = .directory~new; merge = .true
  do full over pc~registry~allIndexes~sort
    if \full~caselessAbbrev(self~ROOT) then iterate
    self~heed(full, pc~registry[full][2])
  end
/* one value of the registry */
::method heed
  expose theirs merge told
  use strict arg full, value
  rest = full~substr(self~ROOT~length + 1); parse var rest part "\" name
  select
    when part~caselessEquals("FirewallRules") then do; r = self~class~fromText(name, value); if r \== .nil then theirs~append(r); end
    when \part~caselessEquals("DomainProfile") then nop       /* a machine of a domain is in this profile */
    when name~caselessEquals("EnableFirewall") then told["active"] = value = 1
    when name~caselessEquals("DefaultInboundAction") then told["policy"] = word("allow deny", 1 + (value = 1))
    when name~caselessEquals("AllowLocalPolicyMerge") then do; merge = value <> 0; told["merge"] = merge; end
    otherwise nop
  end
/* v2.31|Action=Block|Active=TRUE|Dir=In|Protocol=6|LPort=389|Name=No LDAP| */
::method toText class
  use strict arg r
  t = "v2.31|Action=" || word("Allow Block", 1 + (r["action"] = "deny")) || "|Active=" || word("TRUE FALSE", 1 + (r~at("off") == .true)) || "|Dir=In|"
  if r["proto"] <> "any" then t = t || "Protocol=" || word("6 17 1", wordpos(r["proto"], "tcp udp icmp")) || "|"
  do p over r["ports"]~makeArray(","); if p = "" then iterate; if p~pos(":") > 0 then t = t || "LPort2_10=" || p~changeStr(":", "-") || "|"; else t = t || "LPort=" || p || "|"; end
  do a over r["from"]~makeArray(","); if a <> "" then t = t || "RA4=" || a || "|"; end
  t = t || "Name=" || r["display"] || "|"; if r["description"] <> "" then t = t || "Desc=" || r["description"] || "|"
  return t
::method fromText class
  use strict arg name, text
  r = .directory~new; r["name"] = name; r["display"] = name; r["description"] = ""; r["action"] = "allow"; r["proto"] = "any"; r["ports"] = ""; r["from"] = ""; r["off"] = .false; r["profile"] = "Any"; r["gpo"] = .true
  do part over text~makeArray("|")
    parse var part key "=" v
    select case key~lower
      when "action" then r["action"] = word("allow deny", 1 + v~caselessEquals("Block"))
      when "active" then r["off"] = v~caselessEquals("FALSE")
      when "dir" then if \v~caselessEquals("In") then return .nil
      when "protocol" then do; k = wordpos(v, "6 17 1"); if k = 0 then return .nil; r["proto"] = word("tcp udp icmp", k); end
      when "lport" then r["ports"] = (r["ports"]","v)~strip("L", ",")
      when "lport2_10" then r["ports"] = (r["ports"]","v~changeStr("-", ":"))~strip("L", ",")
      when "ra4" then r["from"] = (r["from"]","v)~strip("L", ",")
      when "name" then r["display"] = v
      when "desc" then r["description"] = v
      otherwise nop
    end
  end
  return r
/* for the digest: nothing, as long as nobody touched it */
::method text
  expose mine theirs on way told view
  if mine~items + theirs~items + told~items = 0, on, way = "allow" then return ""
  view = "local"; t = self~text:super; view = ""
  do k over told~allIndexes~sort; t = t || "0a"x || "  by policy" k"="told[k]; end
  do r over theirs; t = t || "0a"x || "  by policy" r["action"] r["proto"] r["ports"] r["from"]; end
  return t

/* the card of a policy: it has nothing but the wall */
::class AdWallPage
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::attribute wall
::method init; use strict arg wall; self~wall = wall

::class AdWallCmdlets subclass GpCmdlets public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::constant LOOKS "get-netfirewallrule get-netfirewallprofile get-netfirewallportfilter"
::method init
  expose table
  use strict arg client
  self~init:super(client); table = .directory~new; t = .CagePsFirewall~cmdlets
  do k over t~allIndexes; table[k] = t[k] "policystore"; end
  table["set-netfirewallprofile"] = table["set-netfirewallprofile"] "allowlocalfirewallrules"
::method cmdlets; expose table; return table
::method positionals; return .CagePsFirewall~positionals
::method unmodelled; use strict arg name; return "gposession cimsession program service interfacealias interfacetype remoteport localaddress asjob! throttlelimit"
::method natives; return "open-netgpo save-netgpo copy-netfirewallrule show-netfirewallrule get-netfirewallsetting set-netfirewallsetting get-netfirewalladdressfilter"
::method runNative; use strict arg shell, exe, words; shell~nm("the cmdlet" exe)
::method refuses; use strict arg name; return wordpos(name~lower, self~natives) > 0
::method text; use strict arg shell, o; return .nil
::method display; use strict arg shell, o; return .nil
::method run
  use strict arg shell, name, b
  low = name~lower; n = b["named"]; store = ""
  if n~hasIndex("policystore") then do; store = shell~str(n["policystore"]); n~remove("policystore"); end
  /* a rule from the pipe knows its policy */
  if store = "", b["input"] \== .nil then do x over b["input"]; if psKind(x) == "obj" then do; f = x~get("PolicyStoreSource"); if f \== .nil then if store = "" | store = f then store = f; else shell~nm("rules of several policies in one pipe"); end; end
  if store~pos("\") > 0 then do; b["store"] = store; b["low"] = low; return self~onLine(shell, "edit-wall", b, ""); end
  host = self~client~card; if host == .nil then shell~nm(b["name"] "here")
  if host~wall == .nil then host~wall = .AdWall~new
  wall = host~wall; looks = wordpos(low, self~LOOKS) > 0
  select
    when wordpos(store~lower, "activestore rsop") > 0 then do
      if \looks then shell~perr(b["name"] || ": The store" store "cannot be changed. Change the policy, or the store PersistentStore.")
      view = word("all gpo", wordpos(store~lower, "activestore rsop"))
    end
    when store = "" | store~caselessEquals("PersistentStore") then view = "local"
    otherwise shell~nm(b["name"] "with -PolicyStore" store)
  end
  if \looks, self~client~cardWorld \== shell~pc then shell~nm("whatif with" low)
  if low = "set-netfirewallprofile", n~hasIndex("allowlocalfirewallrules") then shell~nm("-AllowLocalFirewallRules without a policy (-PolicyStore DOMAIN\POLICY)")
  if low = "get-netfirewallprofile", view <> "local" then return self~profiles(shell, b, wall, view)
  out = self~hand(shell, low, b, host, view)
  if low = "get-netfirewallrule" then do o over out; self~source(o, wall); end
  return out
/* Fable's cmdlets do it, on the wall as these eyes see it */
::method hand private
  use strict arg shell, low, b, host, view
  wall = host~wall; signal on syntax name back
  wall~view = view; out = .CagePsFirewall~new~run(shell, low, b, host); wall~view = ""; return out
back:
  wall~view = ""; self~client~lenient = .false; raise propagate
/* whence a rule is */
::method source private
  use strict arg o, wall
  from = "PersistentStore"; was = wall~view; wall~view = "gpo"; do r over wall~rules; if r["name"] = o~get("Name") then from = "GroupPolicy"; end; wall~view = was
  o~set("PolicyStoreSourceType", word("Local GroupPolicy", 1 + (from = "GroupPolicy")))
::method profiles private
  use strict arg shell, b, wall, view
  which = self~which(shell, b); out = .array~new; told = wall~told
  do p over .array~of("Domain", "Private", "Public")
    if which <> "", wordpos(p~lower, which) = 0 then iterate
    o = .PsObj~new("custom"); o~set("Name", p); on = "NotConfigured"; way = on; merge = on
    if p = "Domain" then do
      if told~hasIndex("active") then on = word("False True", 1 + told["active"]); if told~hasIndex("policy") then way = word("Allow Block", 1 + (told["policy"] = "deny")); if told~hasIndex("merge") then merge = word("False True", 1 + told["merge"])
    end
    if view = "all" then do; wall~view = "all"; on = word("False True", 1 + wall~active); way = word("Allow Block", 1 + (wall~policy <> "allow")); wall~view = ""; if merge = "NotConfigured" then merge = "True"; end
    o~set("Enabled", on); o~set("DefaultInboundAction", way); o~set("AllowLocalFirewallRules", merge); out~append(o)
  end
  return out
::method which private
  use strict arg shell, b
  n = b["named"]; x = n~at("name"); if x == .nil then x = n~at("profile"); if x == .nil, b["pos"]~items > 0 then x = b["pos"][1]
  if x == .nil then return ""
  t = ""; do y over shell~enum(x); t = t shell~str(y)~lower; end; return t~translate(" ", ",")~strip
/* a policy: read its page, change it, write what is new and take out what went */
::method DO_EDIT_WALL
  use strict arg shell, link, b
  parse value b["store"] with domain "\" title; low = b["low"]; n = b["named"]
  if \domain~caselessEquals(self~client~dnsName) then shell~perr("Windows cannot find the domain" domain || ".")
  e = self~oneGpo(shell, link, title, .false); id = self~idOf(e); wall = .AdWall~new
  do line over self~ask(shell, "READ" id)
    if line~word(1) <> "SET" | line~word(2) <> "c" | line~word(3) <> "reg" then iterate
    parse value x2c(line~word(5)) with . "|" full "|" value; if full~caselessAbbrev(.AdWall~ROOT) then wall~heed(full, value)
  end
  if low = "get-netfirewallprofile" then return self~profiles(shell, b, wall, "gpo")
  if low = "set-netfirewallprofile" then return self~setProfiles(shell, b, id)
  page = .AdWall~new; wall~view = "gpo"; do r over wall~rules; page~view = "local"; page~rules~append(r); end; wall~view = ""
  was = .directory~new; page~view = "local"; do r over page~rules; was[r["name"]] = .AdWall~toText(r); end
  self~client~lenient = .true; out = self~hand(shell, low, b, .AdWallPage~new(page), "local"); self~client~lenient = .false
  page~view = "local"
  if low = "new-netfirewallrule" then do
    r = page~rules~lastItem; if (r["display"] || r["description"] || r["name"])~pos("|") > 0 then shell~perr(b["name"] || ": The name of a rule cannot contain |.")
    if r["name"]~abbrev("{rule-") then do; k = 1; do while was~hasIndex("{policy-rule-"k"}"); k = k + 1; end; r["name"] = "{policy-rule-"k"}"; out[1]~set("Name", r["name"]); end
    else if was~hasIndex(r["name"]) then shell~perr(b["name"] || ": Cannot create a file when that file already exists.")
  end
  do r over page~rules
    t = .AdWall~toText(r); if was~at(r["name"]) \== t then self~put(shell, id, "FirewallRules\" || r["name"], "String", t); was~remove(r["name"])
  end
  do k over was~allIndexes~sort; self~put(shell, id, "FirewallRules\"k, "", ""); end
  if wordpos(low, "get-netfirewallrule new-netfirewallrule") > 0 then do o over out; o~set("PolicyStoreSource", b["store"]); o~set("PolicyStoreSourceType", "GroupPolicy"); end
  return out
::method setProfiles private
  use strict arg shell, b, id
  n = b["named"]; which = self~which(shell, b); if which = "" then which = "domain private public"
  if n~hasIndex("defaultoutboundaction") then shell~nm("a firewall for what goes out")
  do p over which~makeArray(" ")
    if wordpos(p, "domain private public") = 0 then shell~perr("Set-NetFirewallProfile: No MSFT_NetFirewallProfile objects found with property 'Name' equal to '"p"'.")
    at = word("DomainProfile StandardProfile PublicProfile", wordpos(p, "domain private public"))"\"
    do x over .array~of("enabled EnableFirewall true 1 false 0", "defaultinboundaction DefaultInboundAction block 1 allow 0", "allowlocalfirewallrules AllowLocalPolicyMerge true 1 false 0")
      key = x~word(1); if \n~hasIndex(key) then iterate; v = shell~str(n[key])~strip("L", "$")~lower; k = wordpos(v, x~subWord(3))
      select
        when v = "notconfigured" then self~put(shell, id, at || x~word(2), "", "")
        when k = 0 | k // 2 = 0 then shell~perr("Set-NetFirewallProfile: Cannot bind parameter '"key"'. Cannot convert value """v""".")
        otherwise self~put(shell, id, at || x~word(2), "DWord", x~word(3 + k))
      end
    end
  end
  return .array~new
::method put private
  use strict arg shell, id, name, kind, value
  full = .AdWall~ROOT || name; v = ""; if kind <> "" then v = kind"|"full"|"value
  self~write(shell, id, .AdPolicy~keyOf("c", "reg", full), v)

::requires "GpCmdlets.cls"
::requires "AdPolicy.cls"
::requires "CageFirewall.cls"
