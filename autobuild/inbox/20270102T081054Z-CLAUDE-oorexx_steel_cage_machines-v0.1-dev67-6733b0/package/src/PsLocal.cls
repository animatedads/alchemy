/* PsLocal.cls -- the accounts of a Windows machine itself: Get-LocalUser, New-LocalUser, Get-LocalGroup, Add-LocalGroupMember and
 * their sisters, net user and net localgroup.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
 *
 * .PsAccounts is the store; each WinPC has one (pc~accounts), made when it is first asked for. .PsLocal is the door of the cmdlets;
 * WinNet hands over to it. A module with the same cmdlets comes first (yields): virtual AD has Get-LocalGroup for the machines of a
 * domain. Its program net may hand over what it does not have: shell~localAccounts(words) -> the lines, or .nil.
 *
 * NO PASSWORD IS KEPT, and none is taken: -Password and "net user NAME WORD" are refused, and the word is not repeated.
 * -NoPassword makes an account. There are no numbers (SID) of users and no days of a logon here: these say [not modelled].
 * What Windows writes is from general knowledge; no Windows machine was at hand.
 */
::class PsAccounts public
::constant module_version "0.1-dev67"
::constant module_lastChanged "2027-01-01"
::attribute users get      /* name in small letters -> a Directory: name full description enabled builtin */
::attribute groups get     /* name in small letters -> a Directory: name description number members (an Array of names) */
::method of class          /* the accounts of a WinPC */
  use strict arg pc
  if pc~accounts == .nil then pc~accounts = self~new(pc~env["USERNAME"])
  return pc~accounts
::method init
  expose users groups
  use strict arg first
  users = .directory~new; groups = .directory~new
  if first == .nil then first = "user"
  self~addUser("Administrator", "Built-in account for administering the computer/domain", .false, .true)
  self~addUser("DefaultAccount", "A user account managed by the system.", .false, .true)
  self~addUser("Guest", "Built-in account for guest access to the computer/domain", .false, .true)
  self~addUser("WDAGUtilityAccount", "A user account managed and used by the system for Windows Defender Application Guard scenarios.", .false, .true)
  if \users~hasIndex(first~lower) then self~addUser(first, "", .true, .false); else users[first~lower]["enabled"] = .true
  do l over self~class~standard
    parse var l number "|" name "|" text "|" members
    g = self~addGroup(name, text, number); do while members \== ""; parse var members m "," members; g["members"]~append(m); end
  end
  a = groups["administrators"]["members"]; if \a~hasItem(first) then a~append(first)
  groups["users"]["members"]~append(first)
::method standard class
  return .array~of("579|Access Control Assistance Operators|Members of this group can remotely query authorization attributes and permissions for resources on this computer.|", -
    "544|Administrators|Administrators have complete and unrestricted access to the computer/domain|Administrator", -
    "551|Backup Operators|Backup Operators can override security restrictions for the sole purpose of backing up or restoring files|", -
    "569|Cryptographic Operators|Members are authorized to perform cryptographic operations.|", -
    "583|Device Owners|Members of this group can change system-wide settings.|", -
    "562|Distributed COM Users|Members are allowed to launch, activate and use Distributed COM objects on this machine.|", -
    "573|Event Log Readers|Members of this group can read event logs from local machine|", -
    "546|Guests|Guests have the same access as members of the Users group by default, except for the Guest account which is further restricted|Guest", -
    "578|Hyper-V Administrators|Members of this group have complete and unrestricted access to all features of Hyper-V.|", -
    "568|IIS_IUSRS|Built-in group used by Internet Information Services.|NT AUTHORITY\IUSR", -
    "556|Network Configuration Operators|Members in this group can have some administrative privileges to manage configuration of networking features|", -
    "559|Performance Log Users|Members of this group may schedule logging of performance counters, enable trace providers, and collect event traces both locally and via remote access to this computer|", -
    "558|Performance Monitor Users|Members of this group can access performance counter data locally and remotely|", -
    "547|Power Users|Power Users are included for backwards compatibility and possess limited administrative powers|", -
    "555|Remote Desktop Users|Members in this group are granted the right to logon remotely|", -
    "580|Remote Management Users|Members of this group can access WMI resources over management protocols (such as WS-Management via the Windows Remote Management service). This applies only to WMI namespaces that grant access to the user.|", -
    "552|Replicator|Supports file replication in a domain|", -
    "581|System Managed Accounts Group|Members of this group are managed by the system.|DefaultAccount", -
    "545|Users|Users are prevented from making accidental or intentional system-wide changes and can run most applications|NT AUTHORITY\Authenticated Users,NT AUTHORITY\INTERACTIVE")
::method addUser
  expose users
  use strict arg name, text, enabled, builtin
  u = .directory~new; u["name"] = name; u["full"] = ""; u["description"] = text; u["enabled"] = enabled; u["builtin"] = builtin
  users[name~lower] = u; return u
::method addGroup
  expose groups
  use strict arg name, text, number = ""
  g = .directory~new; g["name"] = name; g["description"] = text; g["number"] = number; g["members"] = .array~new
  groups[name~lower] = g; return g
::method copy
  expose users groups
  n = self~class~new("user")
  n~take(users, groups); return n
::method take
  expose users groups
  use strict arg us, gs
  users = .directory~new; groups = .directory~new
  do k over us~allIndexes; users[k] = us[k]~copy; end
  do k over gs~allIndexes; g = gs[k]~copy; g["members"] = g["members"]~copy; groups[k] = g; end
/* the name as the store has it: ann, PC\ann, .\ann -> ann; "" when there is none */
::method nameOf
  expose users
  use strict arg text, pcName
  if text~pos("\") > 0 then do
    parse var text before "\" after
    if before~caselessEquals(pcName) | before == "." then text = after
    else do; do w over .array~of("NT AUTHORITY\Authenticated Users", "NT AUTHORITY\INTERACTIVE", "NT AUTHORITY\IUSR"); if w~caselessEquals(text) then return w; end; return ""; end
  end
  u = users~at(text~lower); if u == .nil then return ""
  return u["name"]
::method dropUser
  expose users groups
  use strict arg name
  users~remove(name~lower)
  do k over groups~allIndexes; self~leave(groups[k], name); end
::method renameUser
  expose users groups
  use strict arg name, to
  u = users~remove(name~lower); was = u["name"]; u["name"] = to; users[to~lower] = u
  do k over groups~allIndexes; m = groups[k]["members"]; do i = 1 to m~items; if m[i]~caselessEquals(was) then m[i] = to; end; end
::method has
  use strict arg g, name
  do m over g["members"]; if m~caselessEquals(name) then return .true; end
  return .false
::method leave            /* -> .true when it was a member */
  use strict arg g, name
  m = g["members"]
  do i = 1 to m~items; if m[i]~caselessEquals(name) then do; m~delete(i); return .true; end; end
  return .false

::class PsLocal public
::constant module_version "0.1-dev67"
::constant module_lastChanged "2027-01-01"
::method cmdlets class
  t = .directory~new
  t["get-localuser"] = "name sid"; t["enable-localuser"] = "name inputobject sid"; t["disable-localuser"] = "name inputobject sid"; t["remove-localuser"] = "name inputobject sid"
  t["new-localuser"] = "name password description fullname nopassword! disabled! accountexpires accountneverexpires! passwordneverexpires! usermaynotchangepassword!"
  t["set-localuser"] = "name inputobject sid password description fullname accountexpires accountneverexpires! passwordneverexpires usermaychangepassword"
  t["rename-localuser"] = "name newname inputobject sid"
  t["get-localgroup"] = "name sid"; t["new-localgroup"] = "name description"; t["set-localgroup"] = "name description inputobject sid"; t["remove-localgroup"] = "name inputobject sid"; t["rename-localgroup"] = "name newname inputobject sid"
  t["get-localgroupmember"] = "group name member sid"; t["add-localgroupmember"] = "group name member sid"; t["remove-localgroupmember"] = "group name member sid"
  return t
::method run
  use strict arg shell, low, b
  pc = shell~pc; store = .PsAccounts~of(pc); pcName = pc~env["COMPUTERNAME"]; named = b["named"]
  do k over .array~of("sid", "accountexpires", "passwordneverexpires", "usermaynotchangepassword", "usermaychangepassword"); if named~hasIndex(k) then shell~nm("-" || k "of" b["name"]); end
  if named~hasIndex("password") then shell~nm("-Password (no password is kept here; New-LocalUser -NoPassword makes an account without one)")
  out = .array~new
  if low~pos("localgroupmember") > 0 then return self~member(shell, low~left(low~pos("-") - 1), b, store, pcName)
  one = low~right(5) == "group"; table = store~users; word = "User"; if one then do; table = store~groups; word = "Group"; end
  verb = low~left(low~pos("-") - 1)
  if verb == "new" then do
    name = self~needed(shell, b, "name", 1, "Name"); text = named~at("description"); if text == .nil then text = ""; else text = shell~str(text)
    if table~hasIndex(name~lower) then do; shell~cmdErr(b, word name "already exists."); return out; end
    if store~users~hasIndex(name~lower) | store~groups~hasIndex(name~lower) then do; shell~cmdErr(b, "The name" name "is already in use."); return out; end
    if name~verify('"/\[]:;|=,+*?<>', "M") > 0 | name~strip == "" | (\one & name~length > 20) | name~length > 256 then shell~perr("Cannot validate argument on parameter 'Name'.")
    if one then return .array~of(self~groupObject(store~addGroup(name, text)))
    if \shell~has(b, "nopassword") then shell~nm("asking at the keyboard for a password (-NoPassword makes an account without one)")
    u = store~addUser(name, text, \shell~has(b, "disabled"), .false); if named~hasIndex("fullname") then u["full"] = shell~str(named["fullname"])
    return .array~of(self~userObject(u))
  end
  want = shell~p(b, "name", 1); if want == .nil then want = named~at("inputobject")
  if want == .nil, b["input"] \== .nil then want = b["input"]
  if want == .nil then do
    if verb \== "get" then shell~perr("Cannot process command because of one or more missing mandatory parameters: Name.")
    want = .array~of("*")
  end
  do w over shell~enum(want)
    if psKind(w) == "obj" then w = w~get("Name")
    w = shell~str(w); hits = .array~new; wild = w~verify("*?[", "M") > 0
    if wild, verb == "get" then do k over table~allIndexes~sort; if psTruthy(shell~binop("like", k, w~lower, .false)) then hits~append(table[k]); end
    else if table~hasIndex(w~lower) then hits~append(table[w~lower])
    if hits~items = 0, \wild then do; shell~cmdErr(b, word w "was not found."); iterate; end
    do u over hits
      select
        when verb == "get" then if one then out~append(self~groupObject(u)); else out~append(self~userObject(u))
        when verb == "enable" then u["enabled"] = .true
        when verb == "disable" then u["enabled"] = .false
        when verb == "set" then do
          if named~hasIndex("description") then u["description"] = shell~str(named["description"])
          if named~hasIndex("fullname") then u["full"] = shell~str(named["fullname"])
        end
        when verb == "remove" then do
          if one then do; if u["number"] \== "" then shell~nm("removing a group of Windows itself"); table~remove(u["name"]~lower); end
          else do; if u["builtin"] then shell~nm("removing an account of Windows itself"); store~dropUser(u["name"]); end
        end
        when verb == "rename" then do
          to = self~needed(shell, b, "newname", 2, "NewName")
          if store~users~hasIndex(to~lower) | store~groups~hasIndex(to~lower) then do; shell~cmdErr(b, "The name" to "is already in use."); iterate; end
          if one then do; table~remove(u["name"]~lower); u["name"] = to; table[to~lower] = u; end
          else store~renameUser(u["name"], to)
        end
        otherwise nop
      end
      if verb \== "get" then shell~pc~effect("accounts" verb word~lower u["name"])
    end
  end
  return out
::method needed private
  use strict arg shell, b, name, place, word
  v = shell~p(b, name, place)
  if v == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters:" word || ".")
  return shell~str(v)
::method member private
  use strict arg shell, verb, b, store, pcName
  named = b["named"]; at = 1; g = named~at("group"); if g == .nil then g = named~at("name")
  if g == .nil then do; g = shell~p(b, "group", 1); at = 2; end
  if g == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Group.")
  if psKind(g) == "obj" then g = g~get("Name")
  g = shell~str(g); group = store~groups~at(g~lower); out = .array~new
  if group == .nil then do; shell~cmdErr(b, "Group" g "was not found."); return out; end
  who = shell~p(b, "member", at); if who == .nil, verb \== "get" then who = b["input"]
  if verb == "get" then do
    do m over group["members"]~sortWith(.CaselessComparator~new)
      full = m; kind = "User"; if m~pos("\") = 0 then full = pcName || "\" || m; else if m \== "NT AUTHORITY\IUSR" then kind = "Group"
      if who \== .nil then do; w = shell~str(who)~lower; if \psTruthy(shell~binop("like", m~lower, w, .false)), \psTruthy(shell~binop("like", full~lower, w, .false)) then iterate; end
      o = .PsObj~new("localprincipal"); o~set("Name", full); o~set("ObjectClass", kind); o~set("PrincipalSource", "Local"); o~set("SID", "[not modelled]")
      if m~pos("\") > 0 then o~set("PrincipalSource", "Unknown")
      o~columns = .array~of("ObjectClass", "Name", "PrincipalSource"); out~append(o)
    end
    if out~items = 0, who \== .nil then if shell~str(who)~verify("*?", "M") = 0 then shell~cmdErr(b, "Principal" shell~str(who) "was not found.")
    return out
  end
  if who == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters: Member.")
  do w over shell~enum(who)
    if psKind(w) == "obj" then w = w~get("Name")
    w = shell~str(w); name = store~nameOf(w, pcName)
    if name == "" then do; shell~cmdErr(b, "Principal" w "was not found."); iterate; end
    full = name; if name~pos("\") = 0 then full = pcName || "\" || name
    if verb == "add" then do
      if store~has(group, name) then do; shell~cmdErr(b, full "is already a member of group" group["name"] || "."); iterate; end
      group["members"]~append(name)
    end
    else if \store~leave(group, name) then do; shell~cmdErr(b, "Member" full "was not found in group" group["name"] || "."); iterate; end
    shell~pc~effect("accounts" verb "member" name "of" group["name"])
  end
  return out
::method userObject private
  use strict arg u
  o = .PsObj~new("localuser"); o~set("Name", u["name"]); o~set("Enabled", psB(u["enabled"])); o~set("FullName", u["full"]); o~set("Description", u["description"])
  o~set("LastLogon", "[not modelled]"); o~set("PasswordLastSet", "[not modelled]"); o~set("SID", "[not modelled]"); o~set("PrincipalSource", "Local"); o~set("ObjectClass", "User")
  o~columns = .array~of("Name", "Enabled", "Description"); return o
::method groupObject private
  use strict arg g
  o = .PsObj~new("localgroup"); o~set("Name", g["name"]); o~set("Description", g["description"])
  sid = "[not modelled]"; if g["number"] \== "" then sid = "S-1-5-32-" || g["number"]
  o~set("SID", sid); o~set("PrincipalSource", "Local"); o~set("ObjectClass", "Group"); o~columns = .array~of("Name", "Description"); return o

/* ------------------------------------------------------------ net user, net localgroup */
/* -> the lines, or .nil for another word than user, users and localgroup */
::method net
  use strict arg shell, words
  if words~items = 0 then return .nil
  what = words[1]~lower; if wordpos(what, "user users localgroup") = 0 then return .nil
  store = .PsAccounts~of(shell~pc); pcName = shell~pc~env["COMPUTERNAME"]; plain = .array~new; op = ""; set = .directory~new
  do i = 2 to words~items
    w = words[i]; if w~left(1) \== "/" then do; plain~append(w); iterate; end
    parse var w "/" k ":" v; k = k~lower
    select
      when k == "add" | k == "delete" then op = k
      when k == "comment" | (what \== "localgroup" & wordpos(k, "fullname active") > 0) then set[k] = v
      when k == "domain" then shell~nm("net" what "/domain on a machine that is in no domain")
      otherwise shell~nm("net" what "/" || k)
    end
  end
  if what == "localgroup" then return self~netGroup(shell, store, pcName, plain, op, set)
  if plain~items > 1 then shell~nm("net user with a password (none is kept here; net user NAME /add makes an account without one)")
  if plain~items = 0 then do
    if op \== "" | set~items > 0 then shell~nm("net user without a name")
    list = .array~of("", "User accounts for \\" || pcName, "", copies("-", 79)); names = .array~new; do k over store~users~allIndexes; names~append(store~users[k]["name"]); end
    line = ""; n = 0
    do name over names~sortWith(.CaselessComparator~new); line = line || name~left(max(25, name~length + 1)); n = n + 1; if n // 3 = 0 then do; list~append(line); line = ""; end; end
    if line \== "" then list~append(line)
    return self~well(shell, list)
  end
  name = plain[1]; u = store~users~at(name~lower)
  if op == "add" then do
    if u \== .nil then return self~ill(shell, "The account already exists.", 2224)
    if store~groups~hasIndex(name~lower) then return self~ill(shell, "The specified local group already exists.", "1379")
    if name~verify('"/\[]:;|=,+*?<>', "M") > 0 | name~length > 20 then shell~nm("net user /add with this name")
    u = store~addUser(name, "", .true, .false); store~groups["users"]["members"]~append(name)
  end
  if u == .nil then return self~ill(shell, "The user name could not be found.", 2221)
  if op == "delete" then do
    if u["builtin"] then return self~ill(shell, "Cannot perform this operation on built-in accounts.", "1371")
    store~dropUser(name); shell~pc~effect("accounts remove user" name); return self~well(shell, .array~new)
  end
  if set~hasIndex("comment") then u["description"] = set["comment"]
  if set~hasIndex("fullname") then u["full"] = set["fullname"]
  if set~hasIndex("active") then do
    a = set["active"]~lower; if wordpos(a, "yes no") = 0 then shell~nm("net user /active:" || a); u["enabled"] = (a == "yes")
  end
  if op == "add" | set~items > 0 then do; shell~pc~effect("accounts set user" name); return self~well(shell, .array~new); end
  mine = ""; do k over store~groups~allIndexes~sort; if store~has(store~groups[k], name) then mine = mine || ("*" || store~groups[k]["name"])~left(21); end
  none = "[not modelled]"
  return self~well(shell, .array~of("User name                   " u["name"], "Full Name                   " u["full"], "Comment                     " u["description"], "User's comment", -
    "Country/region code          000 (System Default)", "Account active              " word("No Yes", 1 + u["enabled"]), "Account expires              Never", "", -
    "Password last set           " none, "Password expires            " none, "Password changeable         " none, "Password required           " none, "User may change password    " none, "", -
    "Workstations allowed         All", "Logon script", "User profile", "Home directory", "Last logon                  " none, "", "Logon hours allowed          All", "", -
    "Local Group Memberships     " mine, "Global Group memberships     *None"))
::method netGroup private
  use strict arg shell, store, pcName, plain, op, set
  if plain~items = 0 then do
    if op \== "" | set~items > 0 then shell~nm("net localgroup without a name")
    list = .array~of("", "Aliases for \\" || pcName, "", copies("-", 79)); names = .array~new; do k over store~groups~allIndexes; names~append(store~groups[k]["name"]); end
    do name over names~sortWith(.CaselessComparator~new); list~append("*" || name); end
    return self~well(shell, list)
  end
  name = plain[1]; g = store~groups~at(name~lower)
  if plain~items = 1, op == "add" then do
    if g \== .nil then return self~ill(shell, "The specified local group already exists.", "1379")
    if store~users~hasIndex(name~lower) then return self~ill(shell, "The account already exists.", 2224)
    g = store~addGroup(name, ""); if set~hasIndex("comment") then g["description"] = set["comment"]
    shell~pc~effect("accounts new group" name); return self~well(shell, .array~new)
  end
  if g == .nil then return self~ill(shell, "The specified local group does not exist.", "1376")
  if plain~items = 1 then do
    if op == "delete" then do
      if g["number"] \== "" then return self~ill(shell, "Cannot perform this operation on built-in accounts.", "1371")
      store~groups~remove(name~lower); shell~pc~effect("accounts remove group" name); return self~well(shell, .array~new)
    end
    if set~hasIndex("comment") then do; g["description"] = set["comment"]; return self~well(shell, .array~new); end
    return self~well(shell, .array~of("Alias name    " g["name"], "Comment       " g["description"], "", "Members", "", copies("-", 79))~~appendAll(g["members"]~sortWith(.CaselessComparator~new)))
  end
  if op == "" then shell~nm("net localgroup with a name and without /add or /delete")
  do i = 2 to plain~items
    who = store~nameOf(plain[i], pcName)
    if who == "" then return self~ill(shell, "There is no such global user or group:" plain[i] || ".", 3783)
    if op == "add" then do; if store~has(g, who) then return self~ill(shell, "The specified account name is already a member of the group.", "1378"); g["members"]~append(who); end
    else if \store~leave(g, who) then return self~ill(shell, "The specified account name is not a member of the group.", "1377")
    shell~pc~effect("accounts" op "member" who "of" g["name"])
  end
  return self~well(shell, .array~new)
::method well private
  use strict arg shell, list
  shell~exitOf(0); return list~~append("The command completed successfully.")~~append("")
/* an error of net goes to the error stream: those of Windows as "System error N", those of net itself with NET HELPMSG */
::method ill private
  use strict arg shell, text, number
  nl = "0a"x
  if number < 2100 then shell~said("System error" number "has occurred." || nl || nl || text || nl || nl)
  else shell~said(text || nl || nl || "More help is available by typing NET HELPMSG" number || "." || nl || nl)
  shell~exitOf(2); return .array~new

::requires "PsShell.cls"
