/* AdRemote.cls - who may come in by PowerShell remoting, and as whom: the
   local groups of a machine, the gate at port 5985, and their cmdlets.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 30 Dec 2026. The remoting
   itself, and the door in it for this gate: Claude (Fable 5.2). */
::requires "AdClient.cls"
::requires "AdPolicy.cls"
::requires "PsShell.cls"
::options digits 20

/* The local groups of a machine that is no controller. In them stand accounts
   of the domain, by the id that is in a ticket. DA and DU are Domain Admins
   and Domain Users, which come in when the machine joins */
::class AdLocal public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-01"
::constant NAMES "Administrators,Event Log Readers,Remote Management Users,Remote Desktop Users,Users"
::method init
  expose client groups kinds
  use strict arg client
  kinds = .directory~new; groups = .directory~new; client~local = self
  do n over self~NAMES~makeArray(","); groups[n~lower] = .directory~new; end
  groups["administrators"]["DA"] = "Domain Admins"; groups["users"]["DU"] = "Domain Users"
::method nameOf
  use strict arg group
  do n over self~NAMES~makeArray(","); if n~caselessEquals(group) then return n; end
  return ""
::method flat private
  expose client
  parse value client~dnsName with f "."; return f~upper
/* id -> name; what a policy adds is there too */
::method members
  expose client groups
  use strict arg group
  out = .directory~new
  if client~machineKey = "" then return out
  do id over groups[group~lower]~allIndexes; out[id] = self~flat || "\" || groups[group~lower][id]; end
  a = client~agent; if a == .nil then return out
  if \a~held~hasIndex("C") then return out
  h = a~held["C"]
  do i = 1 to h["sets"]~items
    s = h["sets"][i]; if s[1] <> "lgrp" then iterate
    if \s[2]~caselessEquals(group) then iterate
    names = h["shown"][i]; names = names~substr(names~pos(" += ") + 4)~changestr(", ", "0a"x)~makeArray("0a"x)
    do id over s[3]~makeArray(" "); j = s[3]~wordPos(id); out[id] = names[j]; end
  end
  return out
/* is one of these ids in the group? */
::method has
  use strict arg group, ids
  m = self~members(group)
  do i = 1 to ids~words; if m~hasIndex(ids~word(i)) then return .true; end
  return .false
/* add and take away. "" or why not */
::method change
  expose client groups
  use strict arg group, who, on
  parse value self~find(who) with id name; if id = "" then return "NAME"
  g = groups[group~lower]
  if on then do; if g~hasIndex(id) then return "IN"; g[id] = name; end
  else do; if \g~hasIndex(id) then return "OUT"; g~remove(id); end
  return ""
/* the machine asks its domain about a name, whoever sits in front of it */
::method find private
  expose client kinds
  use strict arg who
  f = self~flat; if who~caselessPos(f"\") = 1 then who = who~substr(f~length + 2)
  if who~caselessEquals("Domain Admins") then return "DA Domain Admins"
  if who~caselessEquals("Domain Users") then return "DU Domain Users"
  if who~pos("\") > 0 | who~pos("@") > 0 then return ""
  parse value client~machineTicket with yes t; if yes <> "OK" then return ""
  a = client~askPolicy("WHO" c2x(t) c2x(who)); if a == .nil then return ""
  parse value a[a~items] with . ok id kind .; if ok <> "OK" then return ""
  kinds[self~flat || "\" || who] = kind; return id who
/* the id of a name that a ticket would carry, or "" */
::method idOf
  use strict arg who
  parse value self~find(who) with id .; return id
/* what the domain said it was, when it was put in */
::method isGroup
  expose kinds
  use strict arg label
  if label~pos("\Domain ") > 0 then return .true
  if \kinds~hasIndex(label) then ignore = self~find(label)        /* it came by policy: ask the domain */
  return kinds[label] = "GROUP"
/* may the one who is signed on change this machine? "", or why not */
::method rules
  expose client
  if client~session == .nil then return "NONE"
  if client~session~network then ids = client~session~ids
  else do; t = client~serviceFor(client~computer, client~dnsName); if t~isA(.String) then return t; ids = t[1]; end
  if self~has("Administrators", ids) then return ""
  return "ACCESS"
/* the same from the token of the logon: nobody is asked, so it can be answered
   without a controller and with a wrong clock */
::method elevated
  expose client
  s = client~session; if s == .nil then return "NONE"
  ids = s~token; if s~network then ids = s~ids
  if self~has("Administrators", ids) then return ""
  return "ACCESS"
::method string
  expose groups
  t = "local groups:"
  do g over groups~allIndexes~sort; if groups[g]~items > 0 then t = t g"("groups[g]~allItems~sort~makeString("L", ",")")"; end
  return t

/* The gate of one machine. Fable's remoting asks it who may come in, and tells
   it when a guest arrives and leaves. nic: a controller, which has the groups
   of its domain; .nil: a machine with local groups */
::class AdRemoteGate public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2027-01-01"
::constant KERB "WinRM cannot process the request. The following error with errorcode"
::constant DOWN "WinRM cannot complete the operation. Verify that the specified computer name is valid, that the computer is accessible over the network, and that a firewall exception for the WinRM service is enabled and allows access from this computer."
::method init
  expose client pc nic people coming away after
  use strict arg client, pc, people, nic = .nil, after = .nil      /* after~port is called when a guest has left */
  coming = .nil; away = .array~new
/* "" or the words of the refusal */
::method mayRemote
  expose client pc nic people coming
  use strict arg from, to
  coming = .nil; his = people[from]
  if his == .nil then return "Access is denied."                       /* a machine that is in no domain of this cage */
  s = pc~services~at("winrm"); if s \== .nil then if s~get("Status") <> "Running" then return self~DOWN
  mine = client~machineKey; if nic \== .nil then mine = "-"
  if (his~machineKey = "" & his~post == .nil) | mine = "" then return "WinRM cannot process the request. If the authentication scheme is different from Kerberos, or if the client computer is not joined to a domain, then HTTPS transport must be used or the destination machine must be added to the TrustedHosts configuration setting."
  if from~host~asked~verify("0123456789.") = 0 then return "The WinRM client cannot process the request. Default authentication may be used with an IP address under the following conditions: the transport is HTTPS or the destination is in the TrustedHosts list, and explicit credentials are provided."
  t = his~serviceFor(client~computer, client~dnsName)
  if t~isA(.String) then select
    when t = "NONE" | t = "HOP" then return self~KERB "0x8009030e occurred while using Kerberos authentication: A specified logon session does not exist. It may already have been terminated."
    when t = "NO-DC" | t = "NO-PEER" then return self~KERB "0x80090311 occurred while using Kerberos authentication: There are currently no logon servers available to service the logon request."
    when t = "SKEW" then return self~KERB "0x80090324 occurred while using Kerberos authentication: There is a time and/or date difference between the client and server."
    when t = "NAME" then return self~KERB "0x80090322 occurred while using Kerberos authentication: An unknown security error occurred."
    otherwise return "The user name or password is incorrect."
  end
  ids = t[1]; who = .AdLogon~new("OK", his~session~user, "", his~session~controller); who~guest = his~session~guest
  who~ids = ids; who~proof = t[4]
  if nic == .nil then do
    /* only the true machine can open what the domain sealed for it */
    if .DirectoryCanonical~hash(mine":"c2x(ids)":"t[3]) \== t[2] then return self~KERB "0x80090322 occurred while using Kerberos authentication: An unknown security error occurred."
    who~network = .true; who~evidence = c2x(ids) t[3] t[2]
    /* the logon is good; whether he may work here is another question */
    if client~log \== .nil then who~seat = client~log~came(his~session~user, 3, "Kerberos", his~net~endpoint~ipAddress, client~local~has("Administrators", ids))
    may = client~local~has("Administrators", ids) | client~local~has("Remote Management Users", ids)
  end
  else do
    if nic~domain~accept(t[4]) = "" then return "The user name or password is incorrect."
    who = .AdLogon~new("OK", his~session~user, t[4], nic~name); who~guest = his~session~guest; who~bound = .true
    may = .false; do g over .array~of("Administrators", "Remote Management Users"); if wordpos(nic~domain~idBySam(g), ids) > 0 then may = .true; end
  end
  if \may then do
    if client~log \== .nil then client~log~left(who~user, who~seat)
    return "Access is denied."
  end
  coming = who; return ""
/* the guest is the user here until he leaves; who sat here comes back then */
::method arrive
  expose client coming away
  use strict arg from, to
  away~append(client~session); client~sitDown(coming)
::method depart
  expose client away after
  use strict arg from, to
  if away~items = 0 then return
  if client~log \== .nil, client~session \== .nil then client~log~left(client~session~user, client~session~seat)
  client~sitDown(away~lastItem); away~delete(away~items)
  if after \== .nil then after~port
/* a line at the machine's own keyboard while a guest is in: the owner works,
   and what he does to his own session stays his */
::method atKeyboard
  expose client away
  if away~items = 0 then return .nil
  now = client~session; client~sitDown(away[1]); return .array~of(now)
::method fromKeyboard
  expose client away
  use strict arg held
  if held == .nil then return
  if away~items > 0 then away[1] = client~session
  client~sitDown(held[1])
/* the power went: nobody sits here any more */
::method cleared
  expose away client
  client~forgive                               /* and no refusal is remembered */
  do i = 1 to away~items; away[i] = .nil; end

/* the cmdlets of a machine's own groups, and the switch for remoting */
::class AdLocalCmdlets public
::constant module_version "0.1-dev39"
::constant module_lastChanged "2026-12-30"
::method init
  expose client pc table
  use strict arg client, pc
  table = .directory~new
  table["get-localgroup"] = "name"; table["get-localgroupmember"] = "group name member"
  table["add-localgroupmember"] = "group name member"; table["remove-localgroupmember"] = "group name member"
  table["enable-psremoting"] = "force! skipnetworkprofilecheck!"; table["disable-psremoting"] = "force!"
::method cmdlets; expose table; return table
::method natives; return ""
::method runNative; use strict arg shell, exe, words; shell~nm("the program" exe)
/* one table: the first object has the heading, the last the empty line */
::method display
  use strict arg shell, obj
  nl = "0a"x
  if wordpos(obj~type, "localgroup localprincipal") = 0 then return .nil
  one = obj~type = "localgroup"; name = shell~str(obj~get("Name")); wide = shell~str(obj~get("_width")); t = ""
  if psTruthy(obj~get("_first")) then do
    if one then t = nl || "Name" || nl || "----" || nl
    else t = nl || "ObjectClass" "Name"~left(wide) "PrincipalSource" || nl || "-----------" "----"~left(wide) "---------------" || nl
  end
  if one then t = t || name || nl; else t = t || shell~str(obj~get("ObjectClass"))~left(11) name~left(wide) "ActiveDirectory" || nl
  if psTruthy(obj~get("_last")) then t = t || nl
  return t
::method framed private
  use strict arg out
  wide = 4; do o over out; wide = max(wide, o~get("Name")~length); end
  do i = 1 to out~items; out[i]~set("_first", psB(i = 1)); out[i]~set("_last", psB(i = out~items)); out[i]~set("_width", .PsN~new(wide)); end
  return out
::method text; use strict arg shell, obj; return .nil
::method run
  expose client pc
  use strict arg shell, name, b
  local = client~local
  if name~pos("psremoting") > 0 then do
    if local~rules <> "" then shell~perr("Access is denied. To run this cmdlet, start Windows PowerShell with the ""Run as administrator"" option.")
    s = pc~services["winrm"]
    if name~abbrev("enable") then do; s~set("StartType", "Automatic"); s~set("Status", "Running"); end
    else do; s~set("StartType", "Disabled"); s~set("Status", "Stopped"); end
    return .array~new
  end
  if name = "get-localgroup" then do
    want = shell~p(b, "name", 1); out = .array~new
    do n over local~NAMES~makeArray(",")
      if want \== .nil then if \n~caselessEquals(shell~str(want)) then iterate
      o = .PsObj~new("localgroup"); o~set("Name", n); out~append(o)
    end
    if out~items = 0 then shell~perr("Group" shell~str(want) "was not found.")
    return self~framed(out)
  end
  g = shell~p(b, "group"); if g == .nil then g = shell~p(b, "name"); at = 2
  if g == .nil then g = shell~p(b, "group", 1); else at = 1
  if g == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Group.")
  group = local~nameOf(shell~str(g)); if group = "" then shell~perr("Group" shell~str(g) "was not found.")
  who = shell~p(b, "member", at)
  if name = "get-localgroupmember" then do
    out = .array~new; m = local~members(group)
    do one over m~allItems~sort
      if who \== .nil then if \one~caselessEquals(shell~str(who)) then iterate
      o = .PsObj~new("localprincipal"); o~set("Name", one); o~set("PrincipalSource", "ActiveDirectory"); o~set("ObjectClass", word("User Group", 1 + local~isGroup(one))); out~append(o)
    end
    return self~framed(out)
  end
  if who == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Member.")
  if local~rules <> "" then shell~perr("Access denied.")
  do x over shell~enum(who)
    x = shell~str(x); r = local~change(group, x, name~abbrev("add"))
    if r = "NAME" then shell~cmdErr(b, "Principal" x "was not found.")
    if r = "IN" then shell~cmdErr(b, x "is already a member of group" group".")
    if r = "OUT" then shell~cmdErr(b, "Member" x "was not found in group" group".")
  end
  return .array~new
