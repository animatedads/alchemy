/* AdDsTools.cls - dsquery, dsget, dsmod, dsadd, dsrm and dsmove: the programs
   of Windows Server 2003 that find objects and change them, one handing its
   answer to the next.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.

   Their limits are kept, because scripts stumble over them:
   - dsquery stops after 100 objects, unless -limit says another number
   - -inactive counts weeks, and goes by lastLogonTimestamp: up to 14 days too
     old, and whoever never signed on is not found
   - without -c a program stops at the first object that fails
   What the programs print is after the real ones, from general knowledge. */
::options digits 20

::class AdDsTools subclass AdCmdlets public
::constant module_version "0.1-dev49"
::constant module_lastChanged "2027-01-01"
::constant LIMIT 100
::method natives; return "dsquery dsget dsmod dsadd dsrm dsmove"
::method cmdlets; return .directory~new
::method unmodelled; return ""
::method refuses; return .false
::method family; return "adds"
::method text; use strict arg shell, o; return .nil
::method runNative; use strict arg shell, exe, words; return self~runPiped(shell, exe, words, .nil)
/* input: what came down the pipe, an array of texts or objects, or .nil */
::method runPiped
  use strict arg shell, exe, words, input
  given = .array~new; if input \== .nil then do x over input; t = shell~str(x)~strip; if t <> "" then given~append(self~bare(t)); end
  shell~exitOf(0); out = self~send("do_"exe, shell, words, given)
  if out~isA(.String) then shell~nm(out)
  return out
::method bare private; use strict arg t; if t~left(1) = '"', t~right(1) = '"', t~length > 1 then return t~substr(2, t~length - 2); return t
/* the words as plain ones and options: an option takes all up to the next. A
   DN may begin with anything but "-". Answers a directory; "" is the plain ones */
::method sorted private
  use strict arg words, from, single, many, none
  o = .directory~new; o[""] = .array~new; key = ""
  do i = from to words~items
    w = self~bare(words[i])
    if w~left(1) = "-", w~length > 1, \w~datatype("W") then do
      key = w~substr(2)~lower; o[key] = .array~new
      if wordpos(key, single many none) = 0 then return "-"key
      iterate
    end
    if wordpos(key, none) > 0 then key = ""                        /* a switch takes nothing */
    if wordpos(key, single) > 0 then if o[key]~items > 0 then key = ""
    o[key]~append(w)
  end
  do k over single~makeArray(" "); if o~hasIndex(k) then if o[k]~items = 0 then o["!"] = k; end
  return o
::constant WAYS "s d"
::constant QUIET "q uc uco uci r gc c l"
/* a conversation, or the lines that say why not */
::method way private
  use strict arg shell, exe, o
  server = ""; if o~hasIndex("s") then server = o["s"][1]; if o~hasIndex("d") then server = o["d"][1]
  if o~hasIndex("gc") then server = server":3268"
  link = self~client~directory(9389, server)
  if link~isA(.String) then return self~bad(shell, exe, "The specified domain either does not exist or could not be contacted.")
  return link
::method bad private
  use strict arg shell, exe, text, dn = ""
  shell~fail(exe "failed:" || self~head(dn) || text || "0a"x || "type" exe "/? for help."); shell~exitOf(1); return .array~new
::method head private; use strict arg dn; if dn = "" then return ""; return dn":"
::method here private
  use strict arg link
  r = link~search("", "BASE"); a = r~value[1]~attributes; return .array~of(a~first("defaultNamingContext"), a~first("rootDomainNamingContext"))
/* the words of Windows for a refusal */
::method saying private
  use strict arg r
  d = r~detail; c = r~code
  select
    when d~abbrev("AD_PASSWORD_RESTRICTION") then return "Unable to update the password. The value provided for the new password does not meet the length, complexity, or history requirements of the domain."
    when d~abbrev("AD_ACCOUNT_EXISTS") then return "The specified account already exists."
    when c = "LDAP_RESULT_68" then return "An attempt was made to add an object to the directory with a name that is already in use."
    when d~abbrev("AD_MEMBER_IN_GROUP") then return "The specified account name is already a member of the group."
    when d~abbrev("AD_MEMBER_NOT_IN_GROUP") then return "The specified account name is not a member of the group."
    when d~abbrev("AD_GROUP_NESTING") then return "A group of this scope cannot have that group as a member."
    when d~abbrev("AD_NOT_ALLOWED_ON_NON_LEAF") then return "The operation cannot be performed because child objects exist. This operation can only be performed on a leaf object."
    when d~abbrev("AD_CRITICAL_OBJECT") then return "Cannot perform this operation on built-in accounts."
    when c = "LDAP_RESULT_50" | d~abbrev("AD_ACCESS_DENIED") then return "Access is denied."
    when c = "LDAP_RESULT_32" | d~abbrev("LDAP_NO_SUCH_MEMBER") then return "Directory object not found."
    when d~abbrev("AD_READ_ONLY") then return "A referral was returned from the server."
    when d~abbrev("LDAP_CONSTRAINT_VIOLATION") then return "A value in the request is invalid."
    otherwise return "The server is unwilling to process the request. ("c d")"
  end
/* one object by its DN, or the text that says why not */
::method entry private
  use strict arg link, dn
  if dn~pos("=") = 0 then return "A value for '"dn"' has an invalid format: a distinguished name is wanted, such as CN=ann,OU=Finance,DC=shop,DC=example. In PowerShell it needs quotation marks."
  r = link~search(dn, "BASE"); if r~ok then if r~value~items = 1 then return r~value[1]
  return "Directory object not found."
/* does it have the class that the word after the program names? */
::method fits private
  use strict arg e, kind
  c = e~attributes~get("objectClass"); last = c[c~items]; do x over c; if x~caselessEquals("computer") then last = "computer"; end
  return last~caselessEquals(word("user computer group organizationalUnit", wordpos(kind, "user computer group ou")))
::method wrongClass private; use strict arg kind; return "The object type is not valid: this is no" kind"."

/* ------------------------------------------------------------ dsquery */
::method do_dsquery private
  use strict arg shell, words, given
  if words~items = 0 then return "dsquery without the kind of object"
  kind = words[1]~lower; if wordpos(kind, "user computer group ou *") = 0 then return "dsquery" words[1]
  single = self~WAYS "o scope name desc limit" word("upn.samid.inactive.stalepwd samid.inactive.stalepwd samid - filter", wordpos(kind, "user computer group ou *"))~translate(" ", ".")
  o = self~sorted(words, 2, single, "attr", self~QUIET "disabled attrsonly"); if o~isA(.String) then return "dsquery" kind o
  if o~hasIndex("!") then return self~bad(shell, "dsquery", "A value is missing for -"o["!"]".")
  if kind <> "*", o~hasIndex("attr") | o~hasIndex("attrsonly") then return "dsquery" kind "-attr"
  if kind = "*", o~hasIndex("disabled") | o~hasIndex("name") | o~hasIndex("desc") | o~hasIndex("attrsonly") then return "dsquery * with -disabled, -name, -desc or -attrsonly"
  if wordpos(kind, "user computer") = 0, o~hasIndex("disabled") then return self~bad(shell, "dsquery", "-disabled is an unknown parameter.")
  start = "domainroot"; if o[""]~items > 1 then return self~bad(shell, "dsquery", "'"o[""][2]"' is an unknown parameter."); if o[""]~items = 1 then start = o[""][1]
  if start~caselessEquals("forestroot") then o["gc"] = .array~new
  if o~hasIndex("gc"), o~hasIndex("inactive") | o~hasIndex("stalepwd") then return "dsquery" kind "in the global catalog with -inactive or -stalepwd"
  do k over .array~of("inactive", "stalepwd", "limit"); if o~hasIndex(k) then if \o[k][1]~datatype("W") | o[k][1] < 0 then return self~bad(shell, "dsquery", "'"o[k][1]"' is not a number for -"k"."); end
  link = self~way(shell, "dsquery", o); if link~isA(.array) then return link
  where = self~here(link)
  if start~caselessEquals("domainroot") then start = where[1]; else if start~caselessEquals("forestroot") then start = where[2]
  scope = "SUB"; if o~hasIndex("scope") then do
    at = wordpos(o["scope"][1]~lower, "subtree onelevel base"); if at = 0 then do; link~unbind; return self~bad(shell, "dsquery", "'"o["scope"][1]"' is not a scope."); end; scope = word("SUB ONE BASE", at)
  end
  f = word("(objectClass=user)(!(objectClass=computer)) (objectClass=computer) (objectClass=group) (objectClass=organizationalUnit) (objectClass=*)", wordpos(kind, "user computer group ou *"))
  if kind = "*" then if o~hasIndex("filter") then f = o["filter"][1]; else f = "(objectClass=*)"
  do pair over .array~of("name name", "desc description", "upn userPrincipalName", "samid sAMAccountName"); parse var pair k ldap; if o~hasIndex(k) then f = f || "(" || ldap || "=" || self~esc(o[k][1])~changeStr("\2a", "*") || ")"; end
  now = self~client~time
  if o~hasIndex("inactive") then f = f || "(lastLogonTimestamp<=" || .AdClock~fileTime(now - o["inactive"][1] * 604800) || ")"
  if o~hasIndex("stalepwd") then f = f || "(pwdLastSet<=" || .AdClock~fileTime(now - o["stalepwd"][1] * 86400) || ")"
  if o~hasIndex("disabled") then f = f || "(userAccountControl:" || .AdSchema~BIT_AND || ":=2)"
  r = link~search(start, scope, "(&"f")"); link~unbind
  if \r~ok then return self~bad(shell, "dsquery", self~saying(r))
  rows = r~value; most = self~LIMIT; if o~hasIndex("limit") then most = o["limit"][1]
  cut = most > 0 & rows~items > most; if cut then rows = rows~section(1, most)
  if o~hasIndex("q") then return .array~new
  how = "dn"; if o~hasIndex("o") then how = o["o"][1]~lower
  if wordpos(how, "dn rdn upn samid") = 0 then return self~bad(shell, "dsquery", "'"how"' is not a format for -o.")
  if kind = "*", o~hasIndex("attr") then out = self~attrs(rows, o["attr"], o~hasIndex("l"))
  else do
    out = .array~new
    do e over rows
      select
        when how = "dn" then t = e~dn
        when how = "rdn" then t = .AdDomain~parsed(e~dn)~value~rdns[1]~avas[1]~value
        when how = "upn" then t = e~attributes~first("userPrincipalName")
        otherwise t = e~attributes~first("sAMAccountName")
      end
      if t <> "" then out~append('"'t'"')
    end
  end
  if cut then shell~fail("Dsquery has reached the specified limit on number of results to display; use a different value for the -limit option to display more results.")
  shell~exitOf(0); return out
::method attrs private
  use strict arg rows, names, list
  if names~items = 1, names[1] = "*" then do
    out = .array~new; do e over rows; if out~items > 0 then out~append(""); do n over e~attributes~names~sort; do v over e~attributes~get(n); out~append(.AdSchema~spelled(n)":" v); end; end; end
    return out
  end
  cells = .array~new; do e over rows; c = .array~new; do n over names; v = e~attributes~get(n); t = ""; do x over v; t = t || x";"; end; if v~items = 1 then t = v[1]; if n~caselessEquals("distinguishedName") then t = e~dn; c~append(t); end; cells~append(c); end
  return self~table(names, cells, list)
/* a table with two blanks before each column, or -l: one line for each value */
::method table private
  use strict arg names, cells, list
  out = .array~new
  if list then do
    do c over cells; do i = 1 to names~items; out~append(names[i]":" c[i]); end; out~append(""); end
    return out
  end
  wide = .array~new; do i = 1 to names~items; w = names[i]~length; do c over cells; w = max(w, c[i]~length); end; wide[i] = w; end
  t = ""; do i = 1 to names~items; t = t"  "names[i]~left(wide[i]); end; out~append(t)
  do c over cells; t = ""; do i = 1 to names~items; t = t"  "c[i]~left(wide[i]); end; out~append(t); end
  return out

/* ------------------------------------------------------------ dsget */
::constant PLAINLY "dn distinguishedName samid sAMAccountName sid objectSid upn userPrincipalName fn givenName ln sn display displayName empid employeeID desc description office physicalDeliveryOfficeName tel telephoneNumber email mail title title dept department company company mgr manager hmdir homeDirectory loscr scriptPath loc location"
::constant USERS "dn samid sid upn fn ln display empid desc office tel email title dept company mgr hmdir loscr mustchpwd canchpwd pwdneverexpires disabled acctexpires"
::method do_dsget private
  use strict arg shell, words, given
  if words~items = 0 then return "dsget without the kind of object"
  kind = words[1]~lower; at = wordpos(kind, "user computer group ou"); if at = 0 then return "dsget" words[1]
  props = self~USERS; if at = 2 then props = "dn samid sid desc loc disabled"; if at = 3 then props = "dn samid sid desc secgrp scope"; if at = 4 then props = "dn desc"
  crowd = word("memberof.expand memberof.expand memberof.members.expand -", at)~translate(" ", ".")
  o = self~sorted(words, 2, self~WAYS, "", self~QUIET props crowd); if o~isA(.String) then return "dsget" kind o
  list = o[""]; if list~items = 0 then list = given
  if list~items = 0 then return self~bad(shell, "dsget", "The parameter '<"kind"DN>' is missing.")
  link = self~way(shell, "dsget", o); if link~isA(.array) then return link
  if o~hasIndex("memberof") | o~hasIndex("members") then do
    if list~items > 1 then do; link~unbind; return self~bad(shell, "dsget", "Only one object can be given with -memberof or -members."); end
    e = self~entry(link, list[1]); if \e~isA(.String), \self~fits(e, kind) then e = self~wrongClass(kind)
    if e~isA(.String) then do; link~unbind; return self~bad(shell, "dsget", e, list[1]); end
    out = self~crowd(link, e, o~hasIndex("members"), o~hasIndex("expand")); link~unbind; return out
  end
  names = .array~new; do i = 2 to words~items; w = words[i]; if w~left(1) = "-" then if wordpos(w~substr(2)~lower, props) > 0 then names~append(w~substr(2)~lower); end
  if names~items = 0 then names = word("dn.samid.desc dn.samid.desc.disabled dn.samid.desc dn.desc", at)~translate(" ", ".")~makeArray(" ")
  cells = .array~new; failed = .false
  do dn over list
    e = self~entry(link, dn); if \e~isA(.String) then if \self~fits(e, kind) then e = self~wrongClass(kind)
    if e~isA(.String) then do; failed = .true; ignore = self~bad(shell, "dsget", e, dn); if o~hasIndex("c") then iterate; leave; end
    c = .array~new; do n over names; c~append(self~value(e, n)); end; cells~append(c)
  end
  link~unbind; if cells~items = 0 | o~hasIndex("q") then return .array~new
  out = self~table(names, cells, o~hasIndex("l")); if \failed then out~append("dsget succeeded"); return out
::method value private
  use strict arg e, n
  a = e~attributes; uac = a~first("userAccountControl"); g = a~first("groupType"); if g <> "", g < 0 then g = g + 4294967296
  select
    when n = "dn" then return e~dn
    when n = "mustchpwd" then return word("no yes", 1 + (a~first("pwdLastSet") = 0))
    when n = "canchpwd" then return "yes"
    when n = "pwdneverexpires" then return word("no yes", 1 + uac % 65536 // 2)
    when n = "disabled" then return word("no yes", 1 + uac % 2 // 2)
    when n = "acctexpires" then do
      x = a~first("accountExpires"); if x = "" | x = 0 | x = .AdSchema~NEVER then return "never"
      return .AdTime~shownUs(.AdClock~fromFileTime(x))
    end
    when n = "secgrp" then return word("no yes", 1 + (g >= 2147483648))
    when n = "scope" then do; if g % 8 // 2 = 1 then return "universal"; if g % 4 // 2 = 1 then return "domain local"; return "global"; end
    otherwise return a~first(word(self~PLAINLY, wordpos(n, self~PLAINLY) + 1))
  end
/* the groups he is in, or the members; -expand: and theirs, and so on. The
   primary group counts both ways */
::method crowd private
  use strict arg link, e, down, all
  base = self~here(link)[1]; todo = .array~of(e); known = .set~new; out = .array~new
  do while todo~items > 0
    x = todo[1]; todo~delete(1); a = x~attributes; sid = a~first("objectSid"); dn = self~esc(x~dn)
    if down then f = "(memberOf="dn")(primaryGroupID="sid~substr(sid~lastPos("-") + 1)")"
    else do; f = "(member="dn")"; if a~has("primaryGroupID") then f = f || "(objectSid="sid~left(sid~lastPos("-")) || a~first("primaryGroupID")")"; end
    r = link~search(base, "SUB", "(|"f")"); if \r~ok then leave
    do y over r~value; if known~hasIndex(y~dn) then iterate; known~put(y~dn); out~append('"'y~dn'"'); if all, \down | y~attributes~get("objectClass")~hasItem("group") then todo~append(y); end
    if \all then leave
  end
  return out

/* ------------------------------------------------------------ dsmod, dsadd */
::constant TEXTS "upn fn ln display empid desc office tel email title dept company mgr hmdir loscr"
/* the plain options as changes of attributes, or the text of what is wrong */
::method changes private
  use strict arg o, kind, sam
  mods = .array~new
  do k over .array~of("upn", "fn", "ln", "display", "empid", "desc", "office", "tel", "email", "title", "dept", "company", "mgr", "hmdir", "loscr", "loc")
    if \o~hasIndex(k) then iterate; v = o[k][1]; if wordpos(k, "hmdir email") > 0 then v = v~caselessChangeStr("$username$", sam)
    ldap = word(self~PLAINLY, wordpos(k, self~PLAINLY) + 1)
    if v == "" then mods~append(.LdapModification~new("REPLACE", ldap, .array~new)); else mods~append(self~mod("REPLACE", ldap, v))
  end
  if o~hasIndex("acctexpires") then do
    v = o["acctexpires"][1]; t = 0
    if \v~caselessEquals("never") then do; if \v~datatype("W") then return "'"v"' is not a number of days for -acctexpires."; now = self~client~time; t = .AdClock~fileTime(now - now // 86400 + (v + 1) * 86400); end      /* 0: at the end of today */
    mods~append(self~mod("REPLACE", "accountExpires", t))
  end
  do k over .array~of("disabled", "mustchpwd", "pwdneverexpires", "secgrp"); if o~hasIndex(k) then if wordpos(o[k][1]~lower, "yes no") = 0 then return "-"k "takes yes or no."; end
  return mods
::method bits private                        /* -disabled and -pwdneverexpires on top of what is there */
  use strict arg o, uac
  do pair over .array~of("disabled 2", "pwdneverexpires 65536"); parse var pair k bit; if \o~hasIndex(k) then iterate; on = o[k][1]~caselessEquals("yes"); if on, uac % bit // 2 = 0 then uac = uac + bit; if \on, uac % bit // 2 = 1 then uac = uac - bit; end
  return uac
/* groupType out of -secgrp and -scope, or "" */
::method groupKind private
  use strict arg o, g
  if g < 0 then g = g + 4294967296; safe = g >= 2147483648; n = g // 16
  if o~hasIndex("secgrp") then safe = o["secgrp"][1]~caselessEquals("yes")
  if o~hasIndex("scope") then do; at = wordpos(o["scope"][1]~lower, "g l u"); if at = 0 then return ""; n = word("2 4 8", at); end
  if safe then n = n - 2147483648; return n
::method do_dsmod private
  use strict arg shell, words, given
  if words~items = 0 then return "dsmod without the kind of object"
  kind = words[1]~lower; at = wordpos(kind, "user computer group ou"); if at = 0 then return "dsmod" words[1]
  single = self~WAYS word("upn.fn.ln.display.empid.desc.office.tel.email.title.dept.company.mgr.hmdir.loscr.pwd.mustchpwd.pwdneverexpires.acctexpires.disabled desc.loc.disabled samid.desc.secgrp.scope desc", at)~translate(" ", ".")
  many = ""; if at = 3 then many = "addmbr rmmbr chmbr"
  o = self~sorted(words, 2, single, many, self~QUIET); if o~isA(.String) then return "dsmod" kind o
  if o~hasIndex("!") then return self~bad(shell, "dsmod", "A value is missing for -"o["!"]".")
  if o~hasIndex("pwd") then if o["pwd"][1] = "*" then return "dsmod user -pwd *, which asks for the password"
  list = o[""]; if list~items = 0 then list = given; else if many <> "" then do k over many~makeArray(" "); if o~hasIndex(k) then if o[k]~items = 0 then o[k] = given; end
  if list~items = 0 then return self~bad(shell, "dsmod", "The parameter '<"kind"DN>' is missing.")
  link = self~way(shell, "dsmod", o); if link~isA(.array) then return link
  out = .array~new; code = 0
  do dn over list
    why = self~modOne(link, dn, kind, o)
    if why = "" then out~append("dsmod succeeded:"dn); else do; code = 1; ignore = self~bad(shell, "dsmod", why, dn); if \o~hasIndex("c") then leave; end
  end
  link~unbind; shell~exitOf(code); if o~hasIndex("q") then return .array~new; return out
::method modOne private
  use strict arg link, dn, kind, o
  e = self~entry(link, dn); if e~isA(.String) then return e; if \self~fits(e, kind) then return self~wrongClass(kind)
  a = e~attributes; mods = self~changes(o, kind, a~first("sAMAccountName")); if mods~isA(.String) then return mods
  if o~hasIndex("samid") then mods~append(self~mod("REPLACE", "sAMAccountName", o["samid"][1]))
  if o~hasIndex("pwd") then mods~insert(self~mod("REPLACE", "unicodePwd", o["pwd"][1]), .nil)
  if o~hasIndex("mustchpwd") then mods~append(self~mod("REPLACE", "pwdLastSet", word("0 -1", wordpos(o["mustchpwd"][1]~lower, "yes no"))))
  if wordpos(kind, "user computer") > 0 then do; was = a~first("userAccountControl"); new = self~bits(o, was); if new <> was then mods~append(self~mod("REPLACE", "userAccountControl", new)); end
  if kind = "group" then do
    was = a~first("groupType"); new = self~groupKind(o, was); if new = "" then return "-scope takes l, g or u."; if new <> was then mods~append(self~mod("REPLACE", "groupType", new))
    do pair over .array~of("chmbr REPLACE", "rmmbr DELETE", "addmbr ADD"); parse var pair k op; if o~hasIndex(k) then mods~append(.LdapModification~new(op, "member", o[k])); end
  end
  do m over mods; r = link~modify(e~dn, .array~of(m)); if \r~ok then return self~saying(r); end
  return ""
::method do_dsadd private
  use strict arg shell, words, given
  if words~items = 0 then return "dsadd without the kind of object"
  kind = words[1]~lower; at = wordpos(kind, "user computer group ou"); if at = 0 then return "dsadd" words[1]
  single = self~WAYS word("samid.upn.fn.ln.display.empid.desc.office.tel.email.title.dept.company.mgr.hmdir.loscr.pwd.mustchpwd.pwdneverexpires.acctexpires.disabled samid.desc.loc samid.desc.secgrp.scope desc", at)~translate(" ", ".")
  many = word("memberof memberof memberof.members -", at)~translate(" ", ".")
  o = self~sorted(words, 2, single, many, self~QUIET); if o~isA(.String) then return "dsadd" kind o
  if o~hasIndex("!") then return self~bad(shell, "dsadd", "A value is missing for -"o["!"]".")
  if o~hasIndex("pwd") then if o["pwd"][1] = "*" then return "dsadd user -pwd *, which asks for the password"
  list = o[""]; if list~items = 0 then list = given
  if list~items = 0 then return self~bad(shell, "dsadd", "The parameter '<"kind"DN>' is missing.")
  link = self~way(shell, "dsadd", o); if link~isA(.array) then return link
  out = .array~new; code = 0
  do dn over list
    why = self~addOne(link, dn, kind, o)
    if why = "" then out~append("dsadd succeeded:"dn); else do; code = 1; ignore = self~bad(shell, "dsadd", why, dn); leave; end
  end
  link~unbind; shell~exitOf(code); if o~hasIndex("q") then return .array~new; return out
::method addOne private
  use strict arg link, dn, kind, o
  p = .AdDomain~parsed(dn); if \p~ok then return "A value for '"dn"' has an invalid format."
  name = p~value~rdns[1]~avas[1]~value; sam = name~left(min(20, name~length)); if kind = "computer" then sam = name~left(min(15, name~length))"$"
  if o~hasIndex("samid") then sam = o["samid"][1]
  mods = self~changes(o, kind, sam); if mods~isA(.String) then return mods
  a = .LdapAttributeSet~new; a~add("objectClass", word("user computer group organizationalUnit", wordpos(kind, "user computer group ou"))); if kind <> "ou" then a~put("sAMAccountName", sam)
  if kind = "group" then do; g = self~groupKind(o, -2147483646); if g = "" then return "-scope takes l, g or u."; a~put("groupType", g); if o~hasIndex("members") then do m over o["members"]; if self~entry(link, m)~isA(.String) then return m": Directory object not found."; end; end
  if o~hasIndex("memberof") then do g over o["memberof"]; if self~entry(link, g)~isA(.String) then return g": Directory object not found."; end
  r = link~add(.LdapEntry~new(dn, a)); if \r~ok then return self~saying(r)
  /* from here on the object is there, whatever comes after it */
  if kind = "user" then do
    if o~hasIndex("pwd") then mods~insert(self~mod("REPLACE", "unicodePwd", o["pwd"][1]), .nil)
    if \o~hasIndex("disabled") then o["disabled"] = .array~of(word("yes no", 1 + o~hasIndex("pwd")))      /* without a password it is closed */
    mods~append(self~mod("REPLACE", "userAccountControl", self~bits(o, 514)))
    if o~hasIndex("mustchpwd") then if o["mustchpwd"][1]~caselessEquals("yes") then mods~append(self~mod("REPLACE", "pwdLastSet", 0))
  end
  if o~hasIndex("members") then mods~append(.LdapModification~new("ADD", "member", o["members"]))
  do m over mods; r = link~modify(dn, .array~of(m)); if \r~ok then return self~saying(r); end
  if o~hasIndex("memberof") then do g over o["memberof"]; r = link~modify(g, .array~of(self~mod("ADD", "member", dn))); if \r~ok then return self~saying(r); end
  return ""

/* ------------------------------------------------------------ dsrm, dsmove */
::method do_dsrm private
  use strict arg shell, words, given
  o = self~sorted(words, 1, self~WAYS, "", self~QUIET "noprompt subtree exclude"); if o~isA(.String) then return "dsrm" o
  list = o[""]; if list~items = 0 then list = given; if list~items = 0 then return self~bad(shell, "dsrm", "The parameter '<ObjectDN>' is missing.")
  if o~hasIndex("exclude"), \o~hasIndex("subtree") then return self~bad(shell, "dsrm", "-exclude can only be used with -subtree.")
  if \o~hasIndex("noprompt") then return "dsrm without -noprompt, which asks ""Are you sure you wish to delete"" each object,"
  link = self~way(shell, "dsrm", o); if link~isA(.array) then return link
  out = .array~new; code = 0
  do dn over list
    e = self~entry(link, dn); why = ""; if e~isA(.String) then why = e
    /* the whole tree is asked for at once: a guard on its top stops it before anything is gone */
    if why = "", \o~hasIndex("exclude") then if e~attributes~first("protectedFromAccidentalDeletion") = "TRUE" then why = "Access is denied."
    if why = "" then do
      rows = .array~new
      if o~hasIndex("subtree") then do
        r = link~search(e~dn, "SUB"); if r~ok then do x over r~value; if x~dn \== e~dn then rows~append(right(9999 - .LdapDn~parse(x~dn)~value~depth, 4, 0) x~dn); end      /* the deepest first */
        rows = rows~sort
      end
      if \o~hasIndex("exclude") then rows~append("9999" e~dn)
      do row over rows; r = link~delete(row~substr(6)); if \r~ok then do; why = self~saying(r); leave; end; end
    end
    if why = "" then out~append("dsrm succeeded:"dn); else do; code = 1; ignore = self~bad(shell, "dsrm", why, dn); if \o~hasIndex("c") then leave; end
  end
  link~unbind; shell~exitOf(code); if o~hasIndex("q") then return .array~new; return out
::method do_dsmove private
  use strict arg shell, words, given
  o = self~sorted(words, 1, self~WAYS "newname newparent", "", self~QUIET); if o~isA(.String) then return "dsmove" o
  if o~hasIndex("!") then return self~bad(shell, "dsmove", "A value is missing for -"o["!"]".")
  list = o[""]; if list~items = 0 then list = given; if list~items = 0 then return self~bad(shell, "dsmove", "The parameter '<ObjectDN>' is missing.")
  if list~items > 1 then return self~bad(shell, "dsmove", "Only one object can be moved at a time.")
  if \o~hasIndex("newname"), \o~hasIndex("newparent") then return self~bad(shell, "dsmove", "-newname or -newparent is missing.")
  link = self~way(shell, "dsmove", o); if link~isA(.array) then return link
  dn = list[1]; e = self~entry(link, dn); why = ""; if e~isA(.String) then why = e
  if why = "" then do
    rdn = .AdDomain~rdnOf(e~dn); up = .LdapDn~parse(e~dn)~value~parentText
    if o~hasIndex("newname") then rdn = rdn~left(rdn~pos("=")) || .LdapDn~escapeValue(o["newname"][1]); if o~hasIndex("newparent") then up = o["newparent"][1]
    r = link~modifyDn(e~dn, rdn, up); if \r~ok then why = self~saying(r)
  end
  link~unbind; if why <> "" then return self~bad(shell, "dsmove", why, dn)
  if o~hasIndex("q") then return .array~new; return .array~of("dsmove succeeded:"dn)
::requires "AdCmdlets.cls"
::requires "AdTime.cls"
