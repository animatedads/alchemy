/* GpCmdlets.cls - the GroupPolicy module for a virtual PowerShell, with
   gpupdate and gpresult, and gpme for what Windows edits in a window.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.

   Links, status and names go over LDAP; the content of a policy and who may
   have it go to SYSVOL, port 445. Add this module BEFORE AdCmdlets: both
   know the name gpupdate, and AdCmdlets says of it "not modelled".

   gpme POLICY computer|user THING WORDS     the editor's window, as a line:
     computer  deny-logon | allow-logon  GROUP-OR-PERSON ...
     computer  service NAME disabled|automatic|manual
     computer  trusted-publisher | trusted-root  FILE.cer ...
     computer  startup-script 'POWERSHELL'      user  logon-script 'POWERSHELL'
     either    environment NAME VALUE
   and "none" in place of the words takes it out again. */
::options digits 20

::class GpCmdlets subclass AdCmdlets public
::constant module_version "0.1-dev51"
::constant module_lastChanged "2027-01-01"
::method init
  expose list gaps
  use strict arg client
  self~init:super(client)
  t = .directory~new; g = .directory~new; which = "name guid server"
  t["new-gpo"] = "name comment server"; g["new-gpo"] = "domain startergpoguid startergponame"
  t["get-gpo"] = which "all!"; t["remove-gpo"] = which "keeplinks!"; t["rename-gpo"] = which "targetname"
  t["new-gplink"] = which "target linkenabled enforced order"; t["set-gplink"] = t["new-gplink"]; t["remove-gplink"] = which "target"
  t["get-gpinheritance"] = "target server"; t["set-gpinheritance"] = "target isblocked server"
  t["set-gpregistryvalue"] = which "key valuename type value"; g["set-gpregistryvalue"] = "domain additive! disable! valueprefix"
  t["get-gpregistryvalue"] = which "key valuename"; t["remove-gpregistryvalue"] = which "key valuename"
  t["get-gppermission"] = which "all! targetname targettype"; t["set-gppermission"] = which "targetname targettype permissionlevel replace! all!"
  t["get-gppermissions"] = t["get-gppermission"]; t["set-gppermissions"] = t["set-gppermission"]
  g["set-gppermission"] = "domain domainname"; g["get-gppermission"] = "domain domainname"
  do n over t~allIndexes; if \g~hasIndex(n) then g[n] = "domain"; end
  list = t; gaps = g
::method cmdlets
  expose list
  return list
::method unmodelled
  expose gaps
  use strict arg name
  if gaps~hasIndex(name~lower) then return gaps[name~lower]
  return ""
::method natives
  return "gpupdate gpresult gpme backup-gpo restore-gpo import-gpo copy-gpo get-gporeport get-gpresultantsetofpolicy invoke-gpupdate" -
    "get-gpprefregistryvalue set-gpprefregistryvalue remove-gpprefregistryvalue get-gpstartergpo new-gpstartergpo"
::method family; return "gp"
::method text
  use strict arg shell, o
  if o~type = "gpo" | o~type = "gplink" then return o~get("DisplayName")
  if o~type = "gpinheritance" then return o~get("Path")
  if o~type = "gppermission" then return o~get("Trustee")
  return .nil

/* ------------------------------------------------------------ SYSVOL */
/* one question on port 445. Answers the lines; an error ends the cmdlet */
::method ask private
  use strict arg shell, line, name = ""
  a = self~client~askPolicy(line~word(1) c2x(self~client~session~ticket) line~subWord(2))
  if a == .nil then shell~perr("The network path was not found. (SYSVOL, port 445)")
  parse value a[a~items] with . yes why
  if yes = "OK" then return a
  select
    when why = "ACCESS" then shell~perr("Access is denied.")
    when why = "NAME" then shell~perr("The" name "account was not found in the domain.")
    when why = "TICKET" then shell~perr("The server has rejected the client credentials.")
    otherwise shell~perr("The policy could not be read or written (" || why || ").")
  end
::method write private
  use strict arg shell, gpo, key, value
  self~ask(shell, "WRITE" gpo key c2x(value))
::method root private
  return "CN=Policies,CN=System," || self~base

/* ------------------------------------------------------------ policies */
::method allGpos private
  use strict arg shell, link, filter = ""
  r = link~search(self~root, "SUB", "(&(objectClass=groupPolicyContainer)" || filter || ")")
  if \r~ok then shell~perr("Unable to contact the server.")
  return r~value
::method gpoShape private
  use strict arg shell, e
  a = e~attributes; o = .PsObj~new("gpo"); flags = a~first("flags"); if flags = "" then flags = 0
  v = a~first("versionNumber"); if v = "" then v = 0
  parse value self~client~dnsName~upper with dom "."
  o~set("DisplayName", a~first("displayName")); o~set("DomainName", self~client~dnsName); o~set("Owner", dom"\Domain Admins")
  o~set("Id", self~guid(e)); o~set("GpoStatus", word("AllSettingsEnabled UserSettingsDisabled ComputerSettingsDisabled AllSettingsDisabled", flags + 1))
  o~set("Description", a~first("description")); o~set("CreationTime", self~date(a~first("whenCreated"))); o~set("ModificationTime", self~date(a~first("whenChanged")))
  o~set("UserVersion", .PsN~new(v % 65536)); o~set("ComputerVersion", .PsN~new(v // 65536)); o~set("Path", e~dn)
  return o
::method guid private
  use strict arg e
  return e~attributes~first("cn")~strip("B", "{")~strip("T", "}")~lower
/* the name by which SYSVOL knows it: the objectGUID */
::method idOf private
  use strict arg e
  return e~attributes~first("objectGUID")
::method date private
  use strict arg t
  parse var t y 5 m 7 d 9 hh 11 mm 13 ss 15 .
  return .PsDate~of(y, m, d, hh, mm, ss)
/* the policies that a command is about: by name, by GUID, or from the pipe */
::method gposOf private
  use strict arg shell, link, b
  out = .array~new; n = b["named"]
  select
    when n~hasIndex("guid") then out~append(self~oneGpo(shell, link, shell~str(n["guid"]), .true))
    when shell~p(b, "name", 1) \== .nil then out~append(self~oneGpo(shell, link, shell~str(shell~p(b, "name", 1)), .false))
    when b["input"] \== .nil then do x over b["input"]
      if psKind(x) \== "obj" then do; out~append(self~oneGpo(shell, link, shell~str(x), .false)); iterate; end
      id = x~get("Id"); if id == .nil then id = x~get("GpoId")
      if id == .nil then shell~perr("The input object cannot be bound to any parameters for the command.")
      e = self~oneGpo(shell, link, id, .true)
      out~append(e)
    end
    otherwise shell~perr("Cannot process command because of one or more missing mandatory parameters: Name.")
  end
  return out
::method oneGpo private
  use strict arg shell, link, what, isGuid
  if isGuid then f = "(cn=" || self~esc("{" || what~strip("B", "{")~strip("T", "}")~upper || "}") || ")"
  else f = "(displayName=" || self~esc(what) || ")"
  r = self~allGpos(shell, link, f)
  if r~items > 0 then return r[1]
  if isGuid then shell~perr("A GPO with ID {" || what || "} was not found in the" self~client~dnsName "domain.")
  shell~perr("A GPO named '" || what || "' was not found in the" self~client~dnsName "domain.")
::method DO_GET_GPO
  use strict arg shell, link, b
  if \shell~has(b, "all") then do
    out = .array~new; do e over self~gposOf(shell, link, b); out~append(self~gpoShape(shell, e)); end
    return out
  end
  byName = .directory~new
  do e over self~allGpos(shell, link); byName[e~attributes~first("displayName") || e~dn] = e; end
  out = .array~new; do k over byName~allIndexes~sort; out~append(self~gpoShape(shell, byName[k])); end
  return out
::method DO_NEW_GPO
  use strict arg shell, link, b
  name = shell~p(b, "name", 1); if name == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name.")
  name = shell~str(name)
  if self~allGpos(shell, link, "(displayName=" || self~esc(name) || ")")~items > 0 then shell~perr("The command cannot be completed because a GPO named '" || name || "' already exists in the" self~client~dnsName "domain.")
  if \self~may(shell, b, "New", name) then return .array~new
  h = .DirectoryCanonical~hash("virtual-gpo:" || name || ":" || self~client~time)~upper
  dn = "CN={" || h~substr(1, 8)"-"h~substr(9, 4)"-4"h~substr(14, 3)"-A"h~substr(18, 3)"-"h~substr(21, 12) || "}," || self~root
  a = .LdapAttributeSet~new; a~add("objectClass", "groupPolicyContainer"); a~put("displayName", name)
  if b["named"]~hasIndex("comment") then a~put("description", shell~str(b["named"]["comment"]))
  r = link~add(.LdapEntry~new(dn, a))
  if \r~ok then do; self~sayError(shell, b, r); return .array~new; end
  return .array~of(self~gpoShape(shell, self~oneGpo(shell, link, name, .false)))
::method DO_RENAME_GPO
  use strict arg shell, link, b
  to = shell~p(b, "targetname", 2); if to == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: TargetName.")
  out = .array~new
  do e over self~gposOf(shell, link, b)
    if \self~may(shell, b, "Rename", e~attributes~first("displayName")) then iterate
    if self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "displayName", shell~str(to)))) then out~append(self~gpoShape(shell, self~oneGpo(shell, link, self~guid(e), .true)))
  end
  return out
/* the links in the domain go with it, unless -KeepLinks. No question is asked,
   as in Windows. Links at sites are in another partition and stay, dead */
::method DO_REMOVE_GPO
  use strict arg shell, link, b
  do e over self~gposOf(shell, link, b)
    if \self~may(shell, b, "Delete", e~attributes~first("displayName")) then iterate
    r = link~delete(e~dn)
    if \r~ok then do; self~sayError(shell, b, r); iterate; end
    if shell~has(b, "keeplinks") then iterate
    s = link~search(self~base, "SUB", "(gPLink=*)")
    if \s~ok then do; self~sayError(shell, b, s); iterate; end
    do place over s~value
      was = .AdPolicy~parseLinks(place~attributes~first("gPLink")); now = .array~new
      do l over was; if \l["dn"]~caselessEquals(e~dn) then now~append(l); end
      if now~items < was~items then self~putLinks(shell, link, b, place~dn, now)
    end
  end
  return .array~new

/* ------------------------------------------------------------ links */
::method place private
  use strict arg shell, link, b, siteToo = .false
  t = b["named"]~at("target"); if t == .nil, b["pos"]~items > 0 then t = b["pos"][b["pos"]~items]
  if t == .nil, b["input"] \== .nil then if b["input"]~items > 0 then if psKind(b["input"][1]) == "obj" then t = b["input"][1]~get("Target")
  if t == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Target.")
  if psKind(t) == "obj" then t = t~get("DistinguishedName")
  t = shell~str(t)
  if t~pos("=") = 0 then do                    /* a site may be given by its name alone */
    if \siteToo then shell~perr("The target" t "is not a domain or an organizational unit.")
    t = "CN=" || .LdapDn~escapeValue(t) || "," || .AdSites~homeOf("SITE", self~configBase)
  end
  r = link~search(t, "BASE")
  if \r~ok then shell~perr("There is no such object on the server.")
  e = r~value[1]; c = e~attributes~get("objectClass")
  if c~hasItem("site"), siteToo then return e
  if c~hasItem("site") then shell~perr("The target" t "is a site. Inheritance is shown and blocked for a domain or an organizational unit only.")
  if \c~hasItem("organizationalUnit"), \c~hasItem("domainDNS") then shell~perr("The target" t "is not a site, a domain or an organizational unit; a GPO cannot be linked to it.")
  return e
::method putLinks private
  use strict arg shell, link, b, dn, links
  values = .array~new; if links~items > 0 then values~append(.AdPolicy~linkText(links))
  return self~apply(shell, link, b, dn, .array~of(.LdapModification~new("REPLACE", "gPLink", values)))
::method yes private
  use strict arg shell, b, name
  v = b["named"][name]; if psKind(v) == "bool" then return psTruthy(v)
  t = shell~str(v)~lower
  if t = "yes" | t = "true" then return .true
  if t = "no" | t = "false" | t = "unspecified" then return .false
  shell~perr("Cannot bind parameter '" || name || "'. Specify one of the following enumerator names and try again: Unspecified, No, Yes")
::method linkShape private
  use strict arg e, l, target, order
  o = .PsObj~new("gplink")
  o~set("GpoId", self~guid(e)); o~set("DisplayName", e~attributes~first("displayName")); o~set("Enabled", psB(\l["disabled"])); o~set("Enforced", psB(l["enforced"]))
  o~set("Target", target); o~set("Order", .PsN~new(order))
  return o
/* order 1 is the strongest, and stands last in gPLink */
::method setLink private
  use strict arg shell, link, b, new
  out = .array~new; place = self~place(shell, link, b, .true)
  do e over self~gposOf(shell, link, b)
    links = .AdPolicy~parseLinks(self~attr(shell, link, place~dn, "gPLink")); at = 0
    do i = 1 to links~items; if links[i]["dn"]~caselessEquals(e~dn) then at = i; end
    name = e~attributes~first("displayName")
    if new, at > 0 then shell~perr("The GPO named '"name"' is already linked to the scope of management with path '"place~dn"'.")
    if \new, at = 0 then shell~perr("There is no GPO link for the GPO named '"name"' in the scope of management with path '"place~dn"'.")
    if new then do; l = .directory~new; l["dn"] = e~dn; l["disabled"] = .false; l["enforced"] = .false; links~insert(l, .nil); at = 1; end
    l = links[at]
    if b["named"]~hasIndex("linkenabled") then l["disabled"] = \self~yes(shell, b, "linkenabled")
    if b["named"]~hasIndex("enforced") then l["enforced"] = self~yes(shell, b, "enforced")
    if b["named"]~hasIndex("order") then do
      n = shell~str(b["named"]["order"])
      ok = n~datatype("W"); if ok then ok = n >= 1 & n <= links~items
      if \ok then shell~perr("The value of the Order parameter must be between 1 and" links~items || ".")
      links~delete(at); at = links~items + 2 - n
      if at = 1 then links~insert(l, .nil); else links~insert(l, at - 1)
    end
    if \self~may(shell, b, word("Set New", new + 1), name "->" place~dn) then iterate
    if self~putLinks(shell, link, b, place~dn, links) then out~append(self~linkShape(e, l, place~dn, links~items + 1 - at))
  end
  return out
::method attr private
  use strict arg shell, link, dn, name
  r = link~search(dn, "BASE"); if \r~ok then shell~perr("There is no such object on the server.")
  return r~value[1]~attributes~first(name)
::method DO_NEW_GPLINK; use strict arg s, l, b; return self~setLink(s, l, b, .true)
::method DO_SET_GPLINK; use strict arg s, l, b; return self~setLink(s, l, b, .false)
::method DO_REMOVE_GPLINK
  use strict arg shell, link, b
  out = .array~new; place = self~place(shell, link, b, .true)
  do e over self~gposOf(shell, link, b)
    was = .AdPolicy~parseLinks(self~attr(shell, link, place~dn, "gPLink")); now = .array~new
    do l over was; if \l["dn"]~caselessEquals(e~dn) then now~append(l); end
    name = e~attributes~first("displayName")
    if now~items = was~items then shell~perr("There is no GPO link for the GPO named '"name"' in the scope of management with path '"place~dn"'.")
    if \self~may(shell, b, "Unlink", name "->" place~dn) then iterate
    if self~putLinks(shell, link, b, place~dn, now) then out~append(self~gpoShape(shell, e))
  end
  return out
::method DO_GET_GPINHERITANCE
  use strict arg shell, link, b
  place = self~place(shell, link, b); a = place~attributes; at = place~dn; blocked = .false; closed = .false
  plain = .array~new; strong = .array~new; own = .array~new
  do forever
    e = place; if at \== place~dn then e = link~search(at, "BASE")~value[1]
    c = e~attributes~get("objectClass"); links = .AdPolicy~parseLinks(e~attributes~first("gPLink")); mine = .array~new
    do i = links~items to 1 by -1
      l = links[i]; r = self~allGpos(shell, link, "(distinguishedName=" || self~esc(l["dn"]) || ")"); if r~items = 0 then iterate
      o = self~linkShape(r[1], l, at, links~items + 1 - i)
      if at == place~dn then own~append(o)
      if l["disabled"] then iterate
      if l["enforced"] then mine~append(o)
      else if \closed then plain~append(o)
    end
    mine~appendAll(strong); strong = mine
    if e~attributes~first("gPOptions") = 1 then do; closed = .true; if at == place~dn then blocked = .true; end
    if c~hasItem("domainDNS") then leave
    at = .LdapDn~parse(at)~value~parentText
  end
  /* the farther enforced link is the stronger one */
  strong~appendAll(plain)
  do i = 1 to strong~items
    o = .PsObj~new("gplink"); do k over strong[i]~keys; o~set(k, strong[i]~get(k)); end
    o~set("Order", .PsN~new(i)); strong[i] = o
  end
  o = .PsObj~new("gpinheritance"); name = a~first("name")
  kind = "OU"; if a~get("objectClass")~hasItem("domainDNS") then kind = "Domain"
  o~set("Name", name); o~set("ContainerType", kind); o~set("Path", place~dn); o~set("GpoInheritanceBlocked", psB(blocked))
  o~set("GpoLinks", own); o~set("InheritedGpoLinks", strong)
  return .array~of(o)
::method DO_SET_GPINHERITANCE
  use strict arg shell, link, b
  if \b["named"]~hasIndex("isblocked") then shell~perr("Cannot process command because of one or more missing mandatory parameters: IsBlocked.")
  place = self~place(shell, link, b)
  if \self~may(shell, b, "Set", place~dn) then return .array~new
  if place~attributes~get("objectClass")~hasItem("domainDNS") then shell~perr("Inheritance cannot be blocked on a domain.")
  v = 0; if self~yes(shell, b, "isblocked") then v = 1
  if \self~apply(shell, link, b, place~dn, .array~of(self~mod("REPLACE", "gPOptions", v))) then return .array~new
  return self~DO_GET_GPINHERITANCE(shell, link, b)

/* ------------------------------------------------------------ registry */
::method side private
  use strict arg shell, b
  key = b["named"]~at("key"); if key == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Key.")
  key = shell~str(key)~strip("T", "\"); parse var key hive "\" rest
  select
    when hive~caselessEquals("HKLM") | hive~caselessEquals("HKEY_LOCAL_MACHINE") then return .array~of("c", "HKLM\" || rest)
    when hive~caselessEquals("HKCU") | hive~caselessEquals("HKEY_CURRENT_USER") then return .array~of("u", "HKCU\" || rest)
    otherwise shell~perr("The key path does not begin with a valid hive: HKLM, HKEY_LOCAL_MACHINE, HKCU or HKEY_CURRENT_USER.")
  end
::method DO_SET_GPREGISTRYVALUE
  use strict arg shell, link, b
  k = self~side(shell, b); n = b["named"]
  do p over .array~of("valuename", "type", "value"); if \n~hasIndex(p) then shell~nm("Set-GPRegistryValue without -"p); end
  if psKind(n["valuename"]) == "arr" | psKind(n["value"]) == "arr" then shell~nm("Set-GPRegistryValue with several values at once")
  kind = shell~str(n["type"]); value = shell~str(n["value"])
  at = wordpos(kind~lower, "string expandstring dword qword")
  if at = 0 then shell~nm("the registry type" kind)
  kind = word("String ExpandString DWord QWord", at)
  if at > 2, \value~datatype("W") then shell~perr("The value" value "cannot be converted to" kind".")
  full = k[2] || "\" || shell~str(n["valuename"]); out = .array~new
  do e over self~gposOf(shell, link, b)
    if \self~may(shell, b, "Set", full) then iterate
    self~write(shell, self~idOf(e), .AdPolicy~keyOf(k[1], "reg", full), kind"|"full"|"value)
    out~append(self~gpoShape(shell, self~oneGpo(shell, link, self~guid(e), .true)))
  end
  return out
::method regRows private
  use strict arg shell, link, b
  k = self~side(shell, b); start = (k[2]"\")~lower; out = .array~new
  want = ""; if b["named"]~hasIndex("valuename") then want = shell~str(b["named"]["valuename"])
  do e over self~gposOf(shell, link, b)
    hits = 0
    do line over self~ask(shell, "READ" self~idOf(e))
      if line~word(1) <> "SET" | line~word(2) <> k[1] | line~word(3) <> "reg" then iterate
      parse value x2c(line~word(5)) with kind "|" full "|" value
      leaf = full~substr(full~lastPos("\") + 1)
      if (full~left(full~lastPos("\")))~lower \== start then iterate
      if want <> "", \leaf~caselessEquals(want) then iterate
      out~append(.array~of(e, k[1], line~word(4), k[2], leaf, kind, value)); hits = hits + 1
    end
    if hits = 0 then shell~perr("The following Group Policy registry setting was not found: """k[2]"""")
  end
  return out
::method DO_GET_GPREGISTRYVALUE
  use strict arg shell, link, b
  out = .array~new
  do r over self~regRows(shell, link, b)
    o = .PsObj~new("gpregistry"); hive = "LocalMachine"; if r[2] = "u" then hive = "CurrentUser"
    v = r[7]; if r[6]~right(4)~lower = "word" then v = .PsN~new(v)
    o~set("KeyPath", r[4]~substr(6)); o~set("Hive", hive); o~set("PolicyState", "Set"); o~set("Value", v); o~set("Type", r[6]); o~set("ValueName", r[5]); o~set("HasValue", .PsTrue)
    out~append(o)
  end
  return out
::method DO_REMOVE_GPREGISTRYVALUE
  use strict arg shell, link, b
  do r over self~regRows(shell, link, b)
    if self~may(shell, b, "Set", r[4]"\"r[5]) then self~write(shell, self~idOf(r[1]), "gp:" || r[2] || ":reg:" || r[3], "")
  end
  return .array~new

/* ------------------------------------------------------------ who may have it */
::method permissions private
  use strict arg shell, gpo
  byName = .directory~new
  do line over self~ask(shell, "READ" gpo)
    if line~word(1) <> "ACL" then iterate
    parse var line . p kind level name; name = x2c(name)
    if level = "None" then iterate
    o = .PsObj~new("gppermission"); o~set("Trustee", name~substr(name~pos("\") + 1)); o~set("TrusteeType", self~kind(kind)); o~set("Permission", level); o~set("Inherited", .PsFalse)
    byName[name] = o
  end
  out = .array~new; do n over byName~allIndexes~sort; out~append(byName[n]); end
  return out
::method kind private
  use strict arg k
  if k = "USER" then return "User"
  if k = "COMPUTER" then return "Computer"
  if k = "GROUP" then return "Group"
  return k
::method DO_GET_GPPERMISSIONS; use strict arg s, l, b; return self~DO_GET_GPPERMISSION(s, l, b)
::method DO_SET_GPPERMISSIONS; use strict arg s, l, b; return self~DO_SET_GPPERMISSION(s, l, b)
::method DO_GET_GPPERMISSION
  use strict arg shell, link, b
  out = .array~new; want = b["named"]~at("targetname")
  if want == .nil, \shell~has(b, "all") then shell~perr("Parameter set cannot be resolved using the specified named parameters.")
  do e over self~gposOf(shell, link, b)
    hit = .false
    do o over self~permissions(shell, self~idOf(e))
      if want \== .nil then if \o~get("Trustee")~caselessEquals(shell~str(want)) then iterate
      out~append(o); hit = .true
    end
    if \hit, want \== .nil then shell~perr("The security principal" shell~str(want) "does not have permissions on the '"e~attributes~first("displayName")"' GPO.")
  end
  return out
::method DO_SET_GPPERMISSION
  use strict arg shell, link, b
  n = b["named"]; out = .array~new
  if shell~has(b, "all") then shell~nm("Set-GPPermission -All")
  do p over .array~of("targetname", "targettype", "permissionlevel"); if \n~hasIndex(p) then shell~perr("Cannot process command because of one or more missing mandatory parameters:" p); end
  level = shell~str(n["permissionlevel"]); at = 0
  do i = 1 to .AdPolicy~LEVELS~words; if .AdPolicy~LEVELS~word(i)~caselessEquals(level) then at = i; end
  if at = 0 then shell~perr("Cannot bind parameter 'PermissionLevel'. Specify one of the following enumerator names and try again:" .AdPolicy~LEVELS)
  name = shell~str(n["targetname"])
  parse value self~ask(shell, "WHO" c2x(name), name)~lastItem with . . p kind
  if \shell~str(n["targettype"])~caselessEquals(self~kind(kind)), \(kind = "WellKnownGroup" & shell~str(n["targettype"])~caselessEquals("Group")) then shell~perr("The" name "account is not of the type" shell~str(n["targettype"])".")
  do e over self~gposOf(shell, link, b)
    have = 1
    do line over self~ask(shell, "READ" self~idOf(e)); if line~word(1) = "ACL", line~word(2) = p then have = wordpos(line~word(4), .AdPolicy~LEVELS); end
    if \self~may(shell, b, "Set", e~attributes~first("displayName")) then iterate
    /* a lower level does not replace a higher one, unless -Replace */
    if at > have | shell~has(b, "replace") | at = 1 then self~write(shell, self~idOf(e), "gpacl:"p, .AdPolicy~LEVELS~word(at))
    else shell~print("(virtual) nothing was changed:" name "has" .AdPolicy~LEVELS~word(have) "already; -Replace lowers it")
    out~append(self~gpoShape(shell, e))
  end
  return out

/* ------------------------------------------------------------ programs */
::method runNative
  use strict arg shell, exe, words
  if exe = "gpme" then do
    b = .directory~new; b["words"] = words; b["named"] = .directory~new; b["pos"] = .array~new; b["input"] = .nil; b["name"] = "gpme"
    shell~exitOf(0)
    return self~onLine(shell, "gpme", b)
  end
  if exe~pos("-") > 0 then shell~nm("the cmdlet" exe)
  if self~client~agent == .nil then shell~nm(exe "on a domain controller")
  if exe = "gpupdate" then return self~gpupdate(shell, words)
  return self~gpresult(shell, words)
::method gpupdate private
  use strict arg shell, words
  sides = "C U"; force = .false
  do w over words
    select
      when wordpos(w~lower, "/force -force") > 0 then force = .true
      when w~lower = "/wait:0" then nop
      when w~lower = "/target:computer" then sides = "C"
      when w~lower = "/target:user" then sides = "U"
      otherwise shell~nm("gpupdate" w)
    end
  end
  out = .array~of("Updating policy...", ""); bad = 0
  do s over sides~makeArray(" ")
    name = "Computer"; if s = "U" then name = "User"
    if s = "U", self~client~session == .nil then iterate
    r = self~client~agent~refresh(s)
    if r = "" then out~append(name "Policy update has completed successfully.")
    else do
      bad = 1; out~append(name "policy could not be updated successfully. The following errors were encountered:"); out~append("")
      out~append("The processing of Group Policy failed because of" r || "."); out~append("")
    end
  end
  /* only the forced one wakes LAPS, as the page has it */
  if force, sides~pos("C") > 0, self~client~local \== .nil then ignore = self~client~local~laps~process
  shell~exitOf(bad)
  return out
::method gpresult private
  use strict arg shell, words
  sides = "C U"; mode = ""; i = 1
  do while i <= words~items
    w = words[i]~lower; if w~left(1) = "-" then w = "/" || w~substr(2)
    select
      when w = "/r" then mode = "r"
      when w = "/v" then mode = "v"
      when w = "/scope", i < words~items then do
        i = i + 1; if words[i]~lower = "computer" then sides = "C"; else if words[i]~lower = "user" then sides = "U"; else shell~nm("gpresult /scope" words[i])
      end
      otherwise shell~nm("gpresult" words[i])
    end
    i = i + 1
  end
  if mode = "" then shell~nm("gpresult without /r or /v")
  c = self~client; who = "nobody"; if c~session \== .nil then who = c~session~user
  out = .array~of("", "RSOP data for" who "on" c~computer ": Logging Mode")
  site = c~site; if site = "" then site = "N/A"
  out~append(""); out~append("Site Name:" copies(" ", 10) site)
  do s over sides~makeArray(" ")
    title = "COMPUTER SETTINGS"; if s = "U" then title = "USER SETTINGS"
    out~append(""); out~append(title); out~append(copies("-", title~length))
    if \c~agent~held~hasIndex(s) then do; out~append("    INFO: there is no policy data for this" title~word(1)~lower "yet."); iterate; end
    h = c~agent~held[s]
    out~append("    "h["dn"]); out~append("    Last time Group Policy was applied:" .AdClock~shown(h["when"])); out~append("    Group Policy was applied from:     " h["from"]~lower"."c~dnsName)
    yes = .array~new; no = .array~new
    do g over h["gpos"]; if g[2] = "" then yes~insert("        "g[1], .nil); else do; no~append("        "g[1]); no~append("            Filtering: " g[2]); end; end
    out~append(""); out~append("    Applied Group Policy Objects"); out~append("    -----------------------------")
    if yes~items = 0 then out~append("        N/A"); out~appendAll(yes)
    if no~items > 0 then do; out~append(""); out~append("    The following GPOs were not applied because they were filtered out"); out~append("    -------------------------------------------------------------------"); out~appendAll(no); end
    if mode = "v" then do
      out~append(""); out~append("    Resultant Set Of Policies"); out~append("    --------------------------")
      if h["sets"]~items = 0 then out~append("        N/A")
      do i = 1 to h["sets"]~items; out~append("        "h["shown"][i] "   ("h["sets"][i][4]")"); end
    end
  end
  shell~exitOf(0)
  return out
/* the Group Policy Management Editor is a window; here it is one line */
::method DO_GPME
  use strict arg shell, link, b
  w = b["words"]; usage = "gpme (virtual): POLICY computer|user deny-logon|allow-logon|local-group|service|trusted-publisher|trusted-root|startup-script|logon-script|environment WORDS, or none"
  if w~items < 4 then shell~perr(usage)
  side = w[2]~lower; thing = w[3]~lower
  if wordpos(side, "computer user") = 0 then shell~perr(usage)
  onlyC = "deny-logon allow-logon local-group service startup-script trusted-publisher trusted-root"
  if wordpos(thing, onlyC) > 0 & side = "user" | thing = "logon-script" & side = "computer" then shell~perr("gpme (virtual):" thing "is not on the" side "side of a policy")
  e = self~oneGpo(shell, link, w[1], .false); c = side~left(1); last = w[w~items]
  select
    when thing = "deny-logon" | thing = "allow-logon" then do
      type = "right"; name = thing~left(thing~pos("-") - 1); value = ""
      if last~lower <> "none" | w~items > 4 then do i = 4 to w~items; value = value self~ask(shell, "WHO" c2x(w[i]), w[i])~lastItem~word(3); end
      value = value~strip
    end
    when thing = "local-group" then do                 /* the group on every machine that the policy reaches gets these members too */
      if w~items < 5 then shell~perr(usage)
      type = "lgrp"; name = ""; do n over .AdLocal~NAMES~makeArray(","); if n~caselessEquals(w[4]) then name = n; end; value = ""
      if name = "" then shell~nm("gpme local-group with another group than" .AdLocal~NAMES~changestr(",", ", "))
      if last~lower <> "none" | w~items > 5 then do i = 5 to w~items; value = value self~ask(shell, "WHO" c2x(w[i]), w[i])~lastItem~word(3); end
      value = value~strip
    end
    when thing = "trusted-publisher" | thing = "trusted-root" then do      /* Public Key Policies: the certificates in these files are added */
      type = "cert"; name = word("TrustedPublisher Root", 1 + (thing = "trusted-root")); value = ""
      if last~lower <> "none" | w~items > 4 then do
        do line over self~ask(shell, "READ" self~idOf(e)); if line~word(1) = "SET", line~word(2) = c, line~word(3) = type, x2c(line~word(4))~caselessEquals(name) then value = x2c(line~word(5)); end
        m = shell~moduleFor("import-certificate"); if m == .nil then shell~nm("gpme" thing "at a domain controller (type it at a machine of the domain)")
        do i = 4 to w~items; h = c2x(m~fromFile(shell, shell~pc~norm(w[i]))~der); if value~wordpos(h) = 0 then value = value h; end
        value = value~strip
      end
    end
    when thing = "service" then do
      if w~items <> 5 then shell~perr(usage)
      type = "svc"; name = w[4]; k = wordpos(last~lower, "disabled automatic manual none")
      if k = 0 then shell~perr(usage)
      value = word("Disabled Automatic Manual", k)
    end
    when thing = "startup-script" | thing = "logon-script" then do
      if w~items <> 4 then shell~perr("gpme (virtual): put the script between single quotes")
      type = "script"; name = thing~left(thing~pos("-") - 1); value = last; if value~lower = "none" then value = ""
    end
    when thing = "environment" then do
      if w~items <> 5 then shell~perr(usage)
      type = "env"; name = w[4]; value = w[4]"="last; if last~lower = "none" then value = ""
    end
    otherwise shell~perr(usage)
  end
  self~write(shell, self~idOf(e), .AdPolicy~keyOf(c, type, name), value)
  if value = "" then return .array~of(e~attributes~first("displayName") || ":" side thing "is not configured")
  key = c2x(name~lower)~lower
  do line over self~ask(shell, "READ" self~idOf(e))
    if line~word(1) = "SET", line~word(2) = c, line~word(3) = type, line~word(4) = key then return .array~of(e~attributes~first("displayName") || ":" side x2c(line~word(6)))
  end
  shell~perr("The change was not found again.")

::requires "AdCmdlets.cls"
::requires "AdPolicy.cls"
::requires "AdRemote.cls"
::requires "AdSites.cls"
