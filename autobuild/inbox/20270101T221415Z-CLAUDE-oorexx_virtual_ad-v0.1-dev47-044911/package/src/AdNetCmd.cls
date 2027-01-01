/* AdNetCmd.cls - net user, net group and net accounts, with /domain at any
   machine of the domain, and without it at a controller.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.

   These are the old commands of LAN Manager. They need no module, so they work
   where Get-ADUser does not, and they keep the limits of their time:
   - a group of a person is shown when he stands in it himself, not by a
     second group; distribution groups are not shown ([MS-SAMR] 3.1.5.9.1)
   - a name of a group is cut after 21 letters in what is shown
   - /add with a name of more than 20 letters prints the syntax, and nothing
     is done (Microsoft's article on NET.EXE /ADD)
   - what is read comes from one controller, also the last logon
   The words of the program are from general knowledge. */
::options digits 20

::class AdNetCmd subclass AdCmdlets public
::constant module_version "0.1-dev47"
::constant module_lastChanged "2027-01-01"
::constant GOOD "The command completed successfully."
::constant LINE "-------------------------------------------------------------------------------"
::constant LONGEST 20
::method done private
  use strict arg shell, lines, code = 0
  shell~exitOf(code); return lines
::method helpmsg private
  use strict arg shell, number, text
  return self~done(shell, .array~of(text, "", "More help is available by typing NET HELPMSG" number"."), 2)
::method system private
  use strict arg shell, number, text
  return self~done(shell, .array~of("System error" number "has occurred.", "", text), 2)
/* net VERB WORDS: what is printed */
::method go
  use strict arg shell, words
  verb = words[1]~lower; if verb~right(1) = "s" & verb \= "accounts" then verb = verb~left(verb~length - 1)
  plain = .array~new; o = .directory~new; c = self~client; member = c~local \== .nil
  do i = 2 to words~items
    w = words[i]; if w~left(1) <> "/" then do; plain~append(w); iterate; end
    parse var w "/" key ":" value; key = key~lower
    if "domain"~abbrev(key, 2) then key = "domain"; else if "delete"~abbrev(key, 3) then key = "delete"
    o[key] = value
  end
  if member, \o~hasIndex("domain") then do
    if verb = "group" then return self~helpmsg(shell, 3515, "This command can be used only on a Windows Domain Controller.")
    return self~here(shell, verb, words, plain, o)
  end
  o~remove("domain"); known = word("add./delete./active./expires./comment./fullname./logonpasswordchg./homedir./scriptpath add./delete./comment minpwlen./maxpwage./minpwage./uniquepw./lockoutthreshold./lockoutduration./lockoutwindow", wordpos(verb, "user group accounts"))~changeStr("./", " ")
  do k over o~allIndexes~sort; if wordpos(k, known) = 0 then shell~nm("net" verb "/"k); end
  if o~hasIndex("add") & o~hasIndex("delete") then return self~syntax(shell, verb)
  if o~hasIndex("add") then do x over plain
    if verb = "user", x == plain~at(2) then iterate                 /* that is the password */
    if x~length > self~LONGEST then return self~syntax(shell, verb)
  end
  link = c~directory
  if link~isA(.String) then return self~system(shell, 1355, "The specified domain either does not exist or could not be contacted.")
  select
    when verb = "user" then out = self~user(shell, link, plain, o)
    when verb = "group" then out = self~group(shell, link, plain, o)
    otherwise out = self~accounts(shell, link, plain, o)
  end
  link~unbind
  if out~isA(.String) then shell~nm(out)
  if member then do; if out[1] \== "" then out~insert("", .nil); out~insert("The request will be processed at a domain controller for domain" c~dnsName".", .nil); end
  return out
/* net user at a PC without /domain: an account of the machine itself. Fable's
   package has the accounts and prints; who may do it, and the passwords, is ours */
::method here private
  use strict arg shell, verb, words, plain, o
  if verb <> "user" then shell~nm("net" verb "for this machine itself (with /domain it is)")
  local = self~client~local; change = plain~items > 1 | o~items > 0; word = .nil
  if change, local~rules <> "" then return self~system(shell, 5, "Access is denied.")
  if plain~items > 2 then return self~syntax(shell, verb)
  name = ""; if plain~items > 0 then name = local~accountName(plain[1])
  send = .array~new; n = 0
  do w over words; if w~left(1) <> "/" then do; n = n + 1; if n = 3 then do; word = w; iterate; end; end; send~append(w); end
  if word \== .nil then do
    if word == "*" then shell~nm("net user with * (asking at the keyboard)")
    if o~hasIndex("delete") then return self~syntax(shell, verb)
    if \o~hasIndex("add") then do
      if name = "" then return self~helpmsg(shell, 2221, "The user name could not be found.")
      if local~laps~guards(name) then do; local~laps~blocked; return self~system(shell, 8654, "The account is controlled by external policy and cannot be modified."); end
      local~setKey(name, word); if o~items = 0 then return self~done(shell, .array~of(self~GOOD))
    end
  end
  out = shell~localAccounts(send); if out == .nil then shell~nm("net user for this machine itself (with /domain it is)")
  if o~hasIndex("add"), name = "", word \== .nil then do; name = local~accountName(plain[1]); if name <> "" then local~setKey(name, word); end
  if o~hasIndex("delete"), name <> "", local~accountName(name) = "" then local~dropKey(name)
  return out
::method syntax private
  use strict arg shell, verb
  out = .array~of("The syntax of this command is:", "")
  select
    when verb = "user" then out~appendAll(.array~of("NET USER", "[username [password | *] [options]] [/DOMAIN]", "         username {password | *} /ADD [options] [/DOMAIN]", "         username [/DELETE] [/DOMAIN]"))
    when verb = "group" then out~appendAll(.array~of("NET GROUP", "[groupname [/COMMENT:""text""]] [/DOMAIN]", "          groupname {/ADD [/COMMENT:""text""] | /DELETE}  [/DOMAIN]", "          groupname username [...] {/ADD | /DELETE} [/DOMAIN]"))
    otherwise out~appendAll(.array~of("NET ACCOUNTS", "[/MINPWLEN:length] [/MAXPWAGE:{days | UNLIMITED}] [/MINPWAGE:days] [/UNIQUEPW:number] [/DOMAIN]"))
  end
  return self~done(shell, out, 1)
/* a change was refused: in the words of net */
::method refused private
  use strict arg shell, r, what = ""
  d = r~detail; c = r~code
  select
    when d~abbrev("AD_PASSWORD_RESTRICTION") then return self~helpmsg(shell, 2245, "The password does not meet the password policy requirements. Check the minimum password length, password complexity and password history requirements.")
    when d~abbrev("AD_ACCOUNT_EXISTS") | c = "LDAP_RESULT_68" then do
      if what = "group" then return self~helpmsg(shell, 2223, "The group already exists.")
      return self~helpmsg(shell, 2224, "The account already exists.")
    end
    when d~abbrev("AD_MEMBER_IN_GROUP") then return self~helpmsg(shell, 2236, "The user already belongs to this group.")
    when d~abbrev("AD_MEMBER_NOT_IN_GROUP") then return self~helpmsg(shell, 2237, "The user does not belong to this group.")
    when c = "LDAP_RESULT_50" | d~abbrev("AD_ACCESS_DENIED") then return self~system(shell, 5, "Access is denied.")
    when d~abbrev("AD_CRITICAL_OBJECT") then return self~system(shell, 1371, "Cannot perform this operation on built-in accounts.")
    when d~abbrev("AD_READ_ONLY") then return "net at a read-only controller, for a change"
    when c~pos("CLOSED") > 0 | c~pos("SEND") > 0 | c~pos("NOT_CONNECTED") > 0 then return self~system(shell, 64, "The specified network name is no longer available.")
    otherwise return self~system(shell, 1325, "Unable to update. The server said:" c d)
  end
/* one account or one group by its name, or .nil */
::method one private
  use strict arg link, name, filter
  if name~pos("\") > 0 then parse var name . "\" name
  r = link~search(self~base, "SUB", "(&" || filter || "(sAMAccountName=" || self~esc(name) || "))")
  if r~ok then if r~value~items = 1 then return r~value[1]
  return .nil
::method rows private                     /* three names in a line, 25 letters each */
  use strict arg names
  out = .array~new; t = ""; n = 0
  do x over names~sortWith(.CaselessComparator~new); n = n + 1; t = t || x~left(max(25, x~length + 1)); if n // 3 = 0 then do; out~append(t); t = ""; end; end
  if t <> "" then out~append(t)
  return out
::method there private                    /* \\DC1.shop.example, and \\DC1 at DC1 itself */
  c = self~client; name = c~controller~word(1); if c~local == .nil | name = "" then return "\\"c~computer
  if name~pos(".") = 0 then name = name"."c~dnsName
  return "\\"name
/* global and universal, and for rights: the two kinds that net group knows */
::method wide private
  use strict arg e
  g = e~attributes~first("groupType"); if g < 0 then g = g + 4294967296
  return g >= 2147483648 & (g % 2 // 2 = 1 | g % 8 // 2 = 1)
::constant PEOPLE "(objectClass=user)"

/* ------------------------------------------------------------ net user */
::method user private
  use strict arg shell, link, plain, o
  if plain~items > 2 then return self~syntax(shell, "user")
  if plain~items = 0 then do
    if o~items > 0 then return self~syntax(shell, "user")
    r = link~search(self~base, "SUB", "(&(objectClass=user)(!(objectClass=computer)))"); names = .array~new
    do e over r~value; names~append(e~attributes~first("sAMAccountName")); end
    out = .array~of("", "User accounts for" self~there, "", self~LINE)
    return self~done(shell, out~~appendAll(self~rows(names))~~append(self~GOOD)~~append(""))
  end
  name = plain[1]; secret = .nil; if plain~items = 2 then secret = plain[2]
  if secret \== .nil then do
    if secret = "*" then return "net user with *, which asks for the password"
    if secret~length > 14 then return "net user with a password of more than 14 letters, which asks a question first"
  end
  e = self~one(link, name, self~PEOPLE)
  if o~hasIndex("add") then return self~newUser(shell, link, name, secret, o, e)
  if e == .nil then return self~helpmsg(shell, 2221, "The user name could not be found.")
  if o~hasIndex("delete") then do
    if o~items > 1 | secret \== .nil then return self~syntax(shell, "user")
    r = link~delete(e~dn); if \r~ok then return self~refused(shell, r)
    return self~done(shell, .array~of(self~GOOD, ""))
  end
  if o~items = 0, secret == .nil then return self~shown(shell, link, e)
  mods = self~options(shell, o, e); if \mods~isA(.array) then return mods~firstItem
  if secret \== .nil then mods~insert(self~mod("REPLACE", "unicodePwd", secret), .nil)
  do m over mods; r = link~modify(e~dn, .array~of(m)); if \r~ok then return self~refused(shell, r); end
  return self~done(shell, .array~of(self~GOOD, ""))
/* the options as changes; a list with one answer in it when one is wrong */
::method options private
  use strict arg shell, o, e
  mods = .array~new
  do pair over .array~of("comment description", "fullname displayName", "homedir homeDirectory", "scriptpath scriptPath")
    parse var pair k ldap; if \o~hasIndex(k) then iterate
    if o[k] == "" then mods~append(.LdapModification~new("REPLACE", ldap, .array~new)); else mods~append(self~mod("REPLACE", ldap, o[k]))
  end
  if o~hasIndex("expires") then do
    v = o["expires"]; ends = 0
    if \v~caselessEquals("never") then do; d = .PsDate~parse(v); if d == .nil then return .list~of(self~helpmsg(shell, 3952, "The date is not correct for your country/region.")); ends = .AdClock~fileTime(d~seconds); end
    mods~append(self~mod("REPLACE", "accountExpires", ends))
  end
  if o~hasIndex("logonpasswordchg") then do
    if wordpos(o["logonpasswordchg"]~lower, "yes no") = 0 then return .list~of(self~syntax(shell, "user"))
    set = 0; if o["logonpasswordchg"]~lower = "no" then set = -1; mods~append(self~mod("REPLACE", "pwdLastSet", set))
  end
  if o~hasIndex("active") then do
    v = o["active"]~lower; if wordpos(v, "yes no y n") = 0 then return .list~of(self~syntax(shell, "user")); on = v~left(1) = "y"
    uac = 512; if e \== .nil then uac = e~attributes~first("userAccountControl"); off = uac % 2 // 2 = 1
    if on & off then mods~append(self~mod("REPLACE", "userAccountControl", uac - 2))
    if \on & \off then mods~append(self~mod("REPLACE", "userAccountControl", uac + 2))
    /* "yes" opens a locked account too */
    if on, e \== .nil then if e~attributes~has("lockoutTime") then mods~append(self~mod("REPLACE", "lockoutTime", 0))
  end
  return mods
::method newUser private
  use strict arg shell, link, name, secret, o, e
  if e \== .nil then return self~helpmsg(shell, 2224, "The account already exists.")
  mods = self~options(shell, o, .nil); if \mods~isA(.array) then return mods~firstItem
  dn = "CN=" || .LdapDn~escapeValue(name) || ",CN=Users," || self~base
  a = .LdapAttributeSet~new; a~add("objectClass", "user"); a~put("sAMAccountName", name)
  r = link~add(.LdapEntry~new(dn, a)); if \r~ok then return self~refused(shell, r)
  /* all or nothing: when the password is refused, no account is left behind */
  if secret == .nil then secret = ""
  r = link~modify(dn, .array~of(self~mod("REPLACE", "unicodePwd", secret)))
  if r~ok then do
    off = .false; if o~hasIndex("active") then off = o["active"]~lower~left(1) = "n"
    if \off then r = link~modify(dn, .array~of(self~mod("REPLACE", "userAccountControl", 512)))
    do m over mods; if r~ok, m~attributeName <> "userAccountControl" then r = link~modify(dn, .array~of(m)); end
  end
  if \r~ok then do; ignore = link~delete(dn); return self~refused(shell, r); end
  return self~done(shell, .array~of(self~GOOD, ""))
::method label class
  use strict arg text, value
  return text~left(29) || value
::method day private                       /* a file time as net shows it */
  use strict arg ticks
  return .AdTime~shownUs(.AdClock~fromFileTime(ticks))
::method shown private
  use strict arg shell, link, e
  a = e~attributes; L = self~class; out = .array~new; uac = a~first("userAccountControl")
  say1 = "Yes"; if uac % 2 // 2 = 1 then say1 = "No"; else if a~has("lockoutTime") then say1 = "Locked"
  ends = "Never"; n = a~first("accountExpires"); if n <> "", n <> 0, n <> .AdSchema~NEVER then ends = self~day(n)
  set = a~first("pwdLastSet"); lastSet = "Never"; old = "Never"; may = "Never"
  if set <> 0 then do
    lastSet = self~day(set); x = a~first("msDS-UserPasswordExpiryTimeComputed"); if x <> "", x <> .AdSchema~NEVER then old = self~day(x)
    where = self~base; attr = "minPwdAge"; if a~has("msDS-ResultantPSO") then do; where = a~first("msDS-ResultantPSO"); attr = "msDS-MinimumPasswordAge"; end
    least = 0; r = link~search(where, "BASE"); if r~ok then if r~value~items = 1 then least = r~value[1]~attributes~first(attr)
    if least = "" then least = 0; may = self~day(set - least)
  end
  seen = "Never"; if a~first("lastLogon") <> "", a~first("lastLogon") <> 0 then seen = self~day(a~first("lastLogon"))
  out~append(L~label("User name", a~first("sAMAccountName"))); out~append(L~label("Full Name", a~first("displayName"))); out~append(L~label("Comment", a~first("description"))); out~append("User's comment"); out~append(L~label("Country/region code", "000 (System Default)"))
  out~append(L~label("Account active", say1)); out~append(L~label("Account expires", ends)); out~append("")
  out~append(L~label("Password last set", lastSet)); out~append(L~label("Password expires", old)); out~append(L~label("Password changeable", may)); out~append(L~label("Password required", "Yes")); out~append(L~label("User may change password", "Yes")); out~append("")
  out~append(L~label("Workstations allowed", "All")); out~append(L~label("Logon script", a~first("scriptPath"))); out~append("User profile"); out~append(L~label("Home directory", a~first("homeDirectory"))); out~append(L~label("Last logon", seen)); out~append("")
  out~append(L~label("Logon hours allowed", "All")); out~append("")
  /* those that he stands in himself, and the primary group */
  sid = a~first("objectSid"); near = .array~new; far = .array~new
  r = link~search(self~base, "SUB", "(&(objectClass=group)(|(member=" || self~esc(e~dn) || ")(objectSid=" || sid~left(sid~lastPos("-")) || a~first("primaryGroupID") || ")))")
  do g over r~value
    t = g~attributes~first("groupType"); if t < 0 then t = t + 4294967296; if t < 2147483648 then iterate
    if self~wide(g) then far~append(g~attributes~first("sAMAccountName")); else near~append(g~attributes~first("sAMAccountName"))
  end
  out~appendAll(self~starred("Local Group Memberships", near)); out~appendAll(self~starred("Global Group memberships", far))
  return self~done(shell, out~~append(self~GOOD)~~append(""))
/* two in a line, each cut after 21 letters */
::method starred private
  use strict arg head, names
  out = .array~new; if names~items = 0 then names = .array~of("None")
  names = names~sortWith(.CaselessComparator~new)
  do i = 1 to names~items by 2
    t = "*"names[i]~left(21); if names~hasIndex(i + 1) then t = t || "*"names[i + 1]~left(21)
    out~append(self~class~label(head, t)); head = ""
  end
  return out

/* ------------------------------------------------------------ net group */
::method group private
  use strict arg shell, link, plain, o
  if plain~items = 0 then do
    if o~items > 0 then return self~syntax(shell, "group")
    r = link~search(self~base, "SUB", "(objectClass=group)"); names = .array~new; do e over r~value; if self~wide(e) then names~append("*"e~attributes~first("sAMAccountName")); end
    return self~done(shell, .array~of("", "Group Accounts for" self~there, "", self~LINE)~~appendAll(names~sortWith(.CaselessComparator~new))~~append(self~GOOD)~~append(""))
  end
  name = plain[1]; e = self~one(link, name, "(objectClass=group)"); if e \== .nil then if \self~wide(e) then e = .nil
  add = o~hasIndex("add"); drop = o~hasIndex("delete")
  if add, plain~items = 1 then do
    if self~one(link, name, "(objectClass=*)") \== .nil then return self~helpmsg(shell, 2223, "The group already exists.")
    a = .LdapAttributeSet~new; a~add("objectClass", "group"); a~put("sAMAccountName", name); a~put("groupType", -2147483646); if o~hasIndex("comment") then a~put("description", o["comment"])
    r = link~add(.LdapEntry~new("CN=" || .LdapDn~escapeValue(name) || ",CN=Users," || self~base, a))
    if \r~ok then return self~refused(shell, r, "group"); return self~done(shell, .array~of(self~GOOD, ""))
  end
  if e == .nil then return self~helpmsg(shell, 2220, "The group name could not be found.")
  if plain~items > 1 then do
    if \add & \drop | o~items > 1 then return self~syntax(shell, "group")
    dns = .array~new
    do i = 2 to plain~items; u = self~one(link, plain[i], self~PEOPLE); if u == .nil then return self~helpmsg(shell, 2221, "The user name could not be found."); dns~append(u~dn); end
    op = "ADD"; if drop then op = "DELETE"
    do dn over dns; r = link~modify(e~dn, .array~of(self~mod(op, "member", dn))); if \r~ok then return self~refused(shell, r); end
    return self~done(shell, .array~of(self~GOOD, ""))
  end
  if drop then do; r = link~delete(e~dn); if \r~ok then return self~refused(shell, r); return self~done(shell, .array~of(self~GOOD, "")); end
  if o~hasIndex("comment") then do
    r = link~modify(e~dn, .array~of(.LdapModification~new("REPLACE", "description", .array~of(o["comment"])))); if \r~ok then return self~refused(shell, r)
    return self~done(shell, .array~of(self~GOOD, ""))
  end
  /* people and machines only: a group in the group is not told of */
  sid = e~attributes~first("objectSid"); names = .array~new
  r = link~search(self~base, "SUB", "(&" || self~PEOPLE || "(|(memberOf=" || self~esc(e~dn) || ")(primaryGroupID=" || sid~substr(sid~lastPos("-") + 1) || ")))")
  do m over r~value; names~append(m~attributes~first("sAMAccountName")); end
  out = .array~of("Group name    " e~attributes~first("sAMAccountName"), "Comment       " e~attributes~first("description"), "", "Members", "", self~LINE)
  return self~done(shell, out~~appendAll(self~rows(names))~~append(self~GOOD)~~append(""))

/* ------------------------------------------------------------ net accounts */
/* the rules of the domain. Fine-grained rules are not told of */
::method accounts private
  use strict arg shell, link, plain, o
  if plain~items > 0 then return self~syntax(shell, "accounts")
  if o~items > 0 then do
    mods = .array~new
    do row over .array~of("minpwlen minPwdLength 1", "uniquepw pwdHistoryLength 1", "lockoutthreshold lockoutThreshold 1", "maxpwage maxPwdAge -864000000000", "minpwage minPwdAge -864000000000", "lockoutduration lockoutDuration -600000000", "lockoutwindow lockOutObservationWindow -600000000")
      parse var row k attr factor; if \o~hasIndex(k) then iterate; v = o[k]
      if k = "maxpwage", v~caselessEquals("unlimited") then v = 0
      if k = "lockoutthreshold", v~caselessEquals("never") then v = 0
      if v = "" | v~verify("0123456789") > 0 then return self~syntax(shell, "accounts")
      mods~append(self~mod("REPLACE", attr, v * factor))
    end
    r = link~modify(self~base, mods); if \r~ok then return self~refused(shell, r)
    return self~done(shell, .array~of(self~GOOD, ""))
  end
  a = link~search(self~base, "BASE")~value[1]~attributes; out = .array~new
  days = 0 - a~first("maxPwdAge") % 864000000000; if days = 0 then days = "Unlimited"; kept = a~first("pwdHistoryLength"); if kept = 0 then kept = "None"
  tries = a~first("lockoutThreshold"); if tries = 0 then tries = "Never"; lock = 0 - a~first("lockoutDuration") % 600000000
  role = "BACKUP"; roles = self~client~askRpc("ROLES"); if roles \== .nil then do; parse value self~there with "\\" me "."; if roles[1]~word(3)~caselessEquals(me) then role = "PRIMARY"; end
  do pair over .array~of("Force user logoff how long after time expires?:,Never", "Minimum password age (days):,"0 - a~first("minPwdAge") % 864000000000, "Maximum password age (days):,"days, "Minimum password length:,"a~first("minPwdLength"), "Length of password history maintained:,"kept, "Lockout threshold:,"tries, "Lockout duration (minutes):,"lock, "Lockout observation window (minutes):,"0 - a~first("lockOutObservationWindow") % 600000000, "Computer role:,"role)
    parse var pair k "," v; out~append(k~left(54) || v)
  end
  return self~done(shell, out~~append(self~GOOD)~~append(""))
::requires "AdCmdlets.cls"
::requires "AdTime.cls"
