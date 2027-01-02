/* AdEvents.cls - the security log of a domain controller, and the cmdlets
   that read it. Each controller writes down what was done at it, and nothing
   of what it hears from its partners.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 30 Dec 2026. */
::requires "AdSchema.cls"
::requires "AdClient.cls"
::requires "PsShell.cls"
::options digits 20

::class AdEvents public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-01"
/* the fields of each event, in the order of Windows, and its first line */
::method table class
  expose table
  if var("table") then return table
  table = .directory~new; who = "SubjectUserSid SubjectUserName SubjectDomainName SubjectLogonId"; it = "TargetUserName TargetDomainName TargetSid"
  member = "MemberName MemberSid" it who; plain = it who
  table[1102] = who "| The audit log was cleared."
  table[4720] = plain "| A user account was created."
  table[4722] = plain "| A user account was enabled."
  table[4723] = plain "| An attempt was made to change an account's password."
  table[4724] = plain "| An attempt was made to reset an account's password."
  table[4725] = plain "| A user account was disabled."
  table[4726] = plain "| A user account was deleted."
  table[4738] = "Dummy" plain "Changed | A user account was changed."
  table[4740] = plain "| A user account was locked out."
  table[4767] = plain "| A user account was unlocked."
  table[4781] = "OldTargetUserName NewTargetUserName TargetDomainName TargetSid" who "| The name of an account was changed."
  table[4741] = plain "| A computer account was created."
  table[4742] = "ComputerAccountChange" plain "Changed | A computer account was changed."
  table[4743] = plain "| A computer account was deleted."
  table[4739] = "DomainPolicyChanged DomainName DomainSid" who "Changed | Domain Policy was changed."
  table[5138] = "ObjectDN" plain "| A directory service object was undeleted."
  do row over .array~of("global 4727 4728 4729 4730 4737", "local 4731 4732 4733 4734 4735", "universal 4754 4756 4757 4758 4755")
    parse var row scope a b c d e; g = "A security-enabled" scope "group was"
    table[a] = plain "|" g "created."; table[d] = plain "|" g "deleted."; table[e] = plain "Changed |" g "changed."
    table[b] = member "| A member was added to a security-enabled" scope "group."; table[c] = member "| A member was removed from a security-enabled" scope "group."
  end
  do row over .array~of("local 4744 4746 4747 4748 4745", "global 4749 4751 4752 4753 4750", "universal 4759 4761 4762 4763 4760")
    parse var row scope a b c d e; g = "A security-disabled" scope "group was"
    table[a] = plain "|" g "created."; table[d] = plain "|" g "deleted."; table[e] = plain "Changed |" g "changed."
    table[b] = member "| A member was added to a security-disabled" scope "group."; table[c] = member "| A member was removed from a security-disabled" scope "group."
  end
  /* of a machine that is no controller: AdMemberLog. The order is that of Windows, for scripts ask for Properties[5] and [8] */
  table[4624] = "SubjectUserSid SubjectUserName SubjectDomainName SubjectLogonId TargetUserSid TargetUserName TargetDomainName TargetLogonId LogonType LogonProcessName AuthenticationPackageName WorkstationName LogonGuid TransmittedServices LmPackageName KeyLength ProcessId ProcessName IpAddress IpPort | An account was successfully logged on."
  table[4625] = "SubjectUserSid SubjectUserName SubjectDomainName SubjectLogonId TargetUserSid TargetUserName TargetDomainName Status FailureReason SubStatus LogonType LogonProcessName AuthenticationPackageName WorkstationName TransmittedServices LmPackageName KeyLength ProcessId ProcessName IpAddress IpPort | An account failed to log on."
  table[4634] = "TargetUserSid TargetUserName TargetDomainName TargetLogonId LogonType | An account was logged off."
  table[4647] = "TargetUserSid TargetUserName TargetDomainName TargetLogonId | User initiated logoff:"
  table[4672] = "SubjectUserSid SubjectUserName SubjectDomainName SubjectLogonId PrivilegeList | Special privileges assigned to new logon."
  table[4764] = "GroupTypeChange" plain "| A group's type was changed."
  table[4768] = "TargetUserName TargetDomainName TargetSid ServiceName ServiceSid TicketOptions Status TicketEncryptionType PreAuthType IpAddress IpPort | A Kerberos authentication ticket (TGT) was requested."
  table[4769] = "TargetUserName TargetDomainName ServiceName ServiceSid TicketOptions TicketEncryptionType IpAddress IpPort Status | A Kerberos service ticket was requested."
  table[4771] = "TargetUserName TargetSid ServiceName TicketOptions Status PreAuthType IpAddress IpPort | Kerberos pre-authentication failed."
  table[4776] = "PackageName TargetUserName Workstation Status | The computer attempted to validate the credentials for an account."
  return table
::method fields class
  use strict arg id
  t = self~table[id]; if t == .nil then return ""
  parse var t names "|" .; return names~strip
::method typeText class
  use strict arg v
  kind = "Security Enabled"; if v < 0 then v = v + 4294967296; if v < 2147483648 then kind = "Security Disabled"
  return kind word("Global Local Universal", max(1, wordpos(v // 16, "2 4 8"))) "Group"
::method title class
  use strict arg id
  t = self~table[id]; if t == .nil then return "Event" id
  parse var t "|" text; return text~strip
/* who, by whom, from which computer and address, and which group: the same
   five things for every event, for one table of all of them */
::method gist class
  use strict arg id, v
  d = .directory~new; n = self~fields(id)~makeArray(" ")
  do i = 1 to n~items; d[n[i]] = v[i]; end
  g = .directory~new; g["account"] = self~pick(d, "TargetUserName NewTargetUserName DomainName"); g["actor"] = self~pick(d, "SubjectUserName"); g["pc"] = self~pick(d, "Workstation WorkstationName")
  g["address"] = self~pick(d, "IpAddress"); g["detail"] = self~pick(d, "Changed ObjectDN ServiceName Status"); s = self~pick(d, "Status")
  if d~hasIndex("MemberName") then do; g["detail"] = g["account"]; g["account"] = self~first(d["MemberName"]); end
  if id = 4740 then g["pc"] = d["TargetDomainName"]
  if id = 4781 then g["detail"] = d["OldTargetUserName"]
  if id = 1102 then g["account"] = ""
  if s <> "", s <> "0x0" then g["detail"] = s
  if id = 4624 then g["detail"] = "type" d["LogonType"] "id" d["TargetLogonId"]; if id = 4634 | id = 4647 then g["detail"] = "id" d["TargetLogonId"]
  if id = 4672 then do; g["account"] = d["SubjectUserName"]; g["detail"] = "id" d["SubjectLogonId"]; end
  if id = 4625 then g["detail"] = "type" d["LogonType"] s d["SubStatus"]
  return g
::method pick class private
  use strict arg d, names
  do n over names~makeArray(" "); if d~hasIndex(n) then if d[n] <> "" then return d[n]; end
  return ""
/* the first name in a DN */
::method first class
  use strict arg dn
  p = .LdapDn~parse(dn); if \p~ok then return dn
  return p~value~rdns[1]~avas[1]~value

::attribute limit                            /* so many records; then the oldest go */
::attribute caller                           /* the computer that the present question comes from */
::method init
  expose domain rows next limit actor touched order since caller
  use strict arg domain
  rows = .array~new; next = 1; limit = 5000; actor = ""; caller = ""; touched = .directory~new; order = .array~new; since = 0
/* an operation begins: whatever is stored now is done by this person. "" is
   the system: then only a lockout is written down */
::method begin
  expose actor
  use strict arg body
  self~flush; actor = body~word(1)
/* and ends */
::method flush
  expose domain actor touched order
  do id over order; self~tell(id, touched[id]); end
  actor = ""; touched = .directory~new; order = .array~new
/* a fact was stored here, as the first who stored it */
::method noted
  expose domain actor touched order since
  use strict arg id, key, was, now
  key = key~lower
  if key = "lockedat" then do
    if now <> "" then self~write(4740, .true, self~target(id, self~callerName) self~system)
    else if was <> "", actor <> "" then self~write(4767, .true, self~target(id) self~subject)
    return
  end
  if actor = "" then return
  if \touched~hasIndex(id) then do; touched[id] = .directory~new; order~append(id); touched[id][" sam"] = domain~get(id, "samaccountname"); touched[id][" dn"] = domain~dnOf(id); touched[id][" when"] = domain~time; end
  if \touched[id]~hasIndex(key) then touched[id][key] = .array~of(was, now); else touched[id][key][2] = now
::method callerName private; expose caller; return caller~strip("T", "$")
::method flat private; expose domain; return domain~netbios
/* the fields are kept apart by a character that no name has */
::method target private
  expose domain
  use strict arg id, flat = (self~flat), name = ""
  if name = "" then name = domain~get(id, "samaccountname")
  return c2x(name)"."c2x(flat)"."c2x(domain~sidOf(id))
::method subject private
  expose domain actor
  return c2x(domain~sidOf(actor))"."c2x(domain~get(actor, "samaccountname"))"."c2x(self~flat)"."c2x("0x3e8")
::method system private
  expose domain
  return c2x("S-1-5-18")"."c2x(domain~dcName"$")"."c2x(self~flat)"."c2x("0x3e7")
/* what became of one object in one operation */
::method tell private
  expose domain actor
  use strict arg id, t
  me = self~who; kind = domain~get(id, "kind"); at = t[" when"]
  sam = t[" sam"]; if t~hasIndex("samaccountname") then sam = t["samaccountname"][2]; if sam = "" then sam = domain~get(id, "samaccountname")
  it = c2x(sam)"."c2x(self~flat)"."c2x(domain~sidOf(id)); made = t~hasIndex("kind")
  scope = 0; if kind = "GROUP" then do; v = domain~get(id, "grouptype"); if v < 0 then v = v + 4294967296; scope = 1; if v % 4 // 2 = 1 then scope = 2; if v % 8 // 2 = 1 then scope = 3; if v < 2147483648 then scope = scope + 3; end
  if kind = "DOMAIN" then do
    list = ""; do k over t~allIndexes~sort; if k~left(1) <> " ", k~pos(":") = 0 then list = list .AdSchema~outside(k); end
    if list <> "" then self~write(4739, .true, c2x("-")"."c2x(self~flat)"."c2x(domain~sidOf(id))"."me"."c2x(list~strip), at); return
  end
  if wordpos(kind, "USER COMPUTER GROUP") = 0 then return
  if t~hasIndex("tombstone") then do
    if t["tombstone"][2] <> "" then do; self~write(self~by(kind, scope, "4726 4743 4730 4734 4758 4753 4748 4763"), .true, it"."me, at); return; end
    self~write(5138, .true, c2x(domain~dnOf(id))"."it"."me, at)
  end
  if made then self~write(self~by(kind, scope, "4720 4741 4727 4731 4754 4749 4744 4759"), .true, it"."me, at)
  if kind = "GROUP" then do k over t~allIndexes~sort
    if k~left(7) <> "member:" | t~hasIndex("tombstone") then iterate
    m = k~substr(8); dn = domain~dnOf(m); if dn = "" then iterate
    ids = word("4728,4729 4732,4733 4756,4757 4751,4752 4746,4747 4761,4762", scope)~translate(" ", ",")
    self~write(ids~word(2 - (t[k][2] = 1)), .true, c2x(dn)"."c2x(domain~sidOf(m))"."it"."me, at)
  end
  if t~hasIndex("enabled") then if t["enabled"][2] = 1 then self~write(4722, .true, it"."me, at); else if \made, t["enabled"][1] = 1 then self~write(4725, .true, it"."me, at)
  if t~hasIndex("key"), kind = "USER" then self~write(4724 - (actor = id), .true, it"."me, at)
  if t~hasIndex("samaccountname"), \made, t["samaccountname"][1] <> "" then self~write(4781, .true, c2x(t["samaccountname"][1])"."c2x(sam)"."c2x(self~flat)"."c2x(domain~sidOf(id))"."me, at)
  if made then return
  if t~hasIndex("grouptype"), kind = "GROUP" then self~write(4764, .true, c2x(.AdEvents~typeText(t["grouptype"][1]) "Changed to" .AdEvents~typeText(t["grouptype"][2]) || ".")"."it"."me, at)
  list = ""
  do k over t~allIndexes~sort
    if k~left(1) = " " | k~pos(":") > 0 | wordpos(k, "enabled key keyhistory pwdlastset samaccountname badcount badat tombstone binned place whenchanged epoch managed kdsid lastlogontimestamp") > 0 then iterate
    list = list .AdSchema~outside(k)
  end
  if list = "" then return
  fields = it"."me"."c2x(list~strip); if kind <> "GROUP" then fields = c2x("-")"."fields
  self~write(self~by(kind, scope, "4738 4742 4737 4735 4755 4750 4745 4760"), .true, fields, at)
::method who private; return self~subject
::method by private
  use strict arg kind, scope, ids
  if kind = "USER" then return ids~word(1)
  if kind = "COMPUTER" then return ids~word(2)
  return ids~word(2 + scope)                     /* scope: global, local, universal; 4 to 6 the same without security */
/* one record; fields: hex words with points between them */
::method write
  expose domain rows next limit
  use strict arg id, ok, fields, when = (self~now)
  fields = fields~translate(".", " ")
  rows~append(.array~of(next, when, id, ok, fields)); next = next + 1
  do while rows~items > limit; rows~delete(1); end
::method now private; expose domain; return domain~time
/* somebody asked for a ticket; code is the answer that he got */
::method logon
  expose domain
  use strict arg name, code, address, service = "krbtgt"
  if wordpos(code, "NO-DC NO-GC NO-PEER") > 0 then return              /* nobody was judged */
  id = ""; if domain~foreignPart(name) = "" then id = domain~idByLogon(name)
  sid = "S-1-0-0"; if id <> "" then do; sid = domain~sidOf(id); name = domain~get(id, "samaccountname"); end
  status = self~status(code); ip = "::ffff:"address; if address = "" then ip = "::1"
  if wordpos(status, "0x18 0x17 0x12") > 0, id <> "" then self~write(4771, .false, self~hex(name, sid, service || "/" || self~flat, "0x40810010", status, "2", ip, "50000"))
  else self~write(4768, status = "0x0", self~hex(name, domain~dnsName~upper, sid, service, domain~domainSid"-502", "0x40810010", status, "0x12", "2", ip, "50000"))
::method status private
  use strict arg code
  k = wordpos(code, "OK 52e 532 773 533 701 775 525 SKEW 1935 XTRUST")
  if k = 0 then return "0x3c"
  return word("0x0 0x18 0x17 0x17 0x12 0x12 0x12 0x6 0x25 0xc 0x3c", k)
::method service
  expose domain
  use strict arg name, host, code, address
  s = word("0x0 0x7 0x20 0x12 0x25 0x7 0xd 0xd", max(1, wordpos(code, "OK NAME TICKET 533 SKEW TWICE HOP SENSITIVE"))); ip = "::ffff:"address; if address = "" then ip = "::1"
  account = host"$"
  if host~pos("/") > 0 then do; a = domain~holdersOf(host); account = host; if a~items = 1 then account = domain~get(a[1], "samaccountname"); end
  self~write(4769, s = "0x0", self~hex(name"@"domain~dnsName~upper, domain~dnsName~upper, account, "-", "0x40810000", "0x12", ip, "50000", s))
/* name and password shown to this controller itself, as a simple bind does */
::method validated
  use strict arg name, workstation, code
  s = "0xc000006a"; k = wordpos(code, "OK 525 533 775 532 773 701 52f"); if k > 0 then s = word("0x0 0xc0000064 0xc0000072 0xc0000234 0xc0000071 0xc0000224 0xc0000193 0xc000006e", k)
  self~write(4776, s = "0x0", self~hex("MICROSOFT_AUTHENTICATION_PACKAGE_V1_0", name, workstation, s))
/* a person's own change that was refused */
::method notChanged
  expose domain
  use strict arg id
  self~write(4723, .false, self~target(id)"."c2x(domain~sidOf(id))"."c2x(domain~get(id, "samaccountname"))"."c2x(self~flat)"."c2x("0x3e8"))
::method hex private
  t = ""; do i = 1 to arg(); t = t"."c2x(arg(i)); end
  return t~substr(2)
/* rows after a record, of these events: "EV number time id ok fields", then
   the first and the last record that are here */
::method read
  expose rows next
  use strict arg after, ids = "", most = 100000
  self~flush; out = .array~new; last = after
  do r over rows
    if r[1] <= after then iterate
    if out~items >= most then leave
    last = r[1]; if ids <> "" then if wordpos(r[3], ids) = 0 then iterate
    out~append("EV" r[1] r[2] r[3] r[4] r[5])
  end
  first = next; if rows~items > 0 then first = rows[1][1]
  return out~~append("END OK" first last (next - 1))
::method clear
  expose rows
  use strict arg body
  self~begin(body); me = self~subject; self~flush; rows = .array~new; self~write(1102, .true, me)
::method shrink
  expose rows limit
  use strict arg n
  limit = max(1, n); do while rows~items > limit; rows~delete(1); end
::method freeze; expose rows next limit; self~flush; return .array~of(rows~copy, next, limit)
::method thaw; expose rows next limit actor touched order; use strict arg f; rows = f[1]~copy; next = f[2]; limit = f[3]; actor = ""; touched = .directory~new; order = .array~new
::method string; expose rows next; return "security log:" rows~items "of" (next - 1)

/* ------------------------------------------------------------ the reader */
::class AdEventCmdlets public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-01"
::method init
  expose client list
  use strict arg client
  list = .directory~new
  list["get-winevent"] = "logname maxevents filterhashtable computername oldest! listlog filterxpath filterxml providername credential path"
  list["get-eventlog"] = "logname newest instanceid computername entrytype after before source username message index list! asbaseobject! asstring!"
  list["clear-eventlog"] = "logname computername"
::method cmdlets; expose list; return list
::method natives; return "wevtutil"
::method runNative
  use strict arg shell, exe, words
  op = ""; if words~items > 0 then op = words[1]~lower
  if wordpos(op, "cl clear-log sl set-log") = 0 | words~items < 2 then shell~nm("wevtutil" words~makeString("L", " "))
  self~security(shell, words[2])
  if op = "cl" | op = "clear-log" then do; if words~items > 2 then shell~nm("wevtutil cl" words[3]); self~ask(shell, "CLEARLOG", ""); shell~exitOf(0); return .array~new; end
  n = ""; if words~items = 3 then if words[3]~lower~abbrev("/ms:") then n = words[3]~substr(5)
  if \n~datatype("W") then shell~nm("wevtutil sl with anything but /ms:BYTES")
  self~ask(shell, "SIZELOG" max(1, n % 1024), ""); shell~exitOf(0); return .array~new
::method security private
  use strict arg shell, name
  if \name~caselessEquals("Security") then shell~nm("the event log" name)
/* one line to the controller whose log it is */
::method ask private
  expose client
  use strict arg shell, line, server
  if client~post == .nil, client~log \== .nil, server = "" | server~caselessEquals(client~computer) then do
    if client~log~refuses <> "" then shell~perr("Attempted to perform an unauthorized operation.")
    return client~log~answer(line)
  end
  if server = "", client~post == .nil then shell~nm("the event log of a machine that is no domain controller; use -ComputerName with a controller")
  if server = "", client~post \== .nil then server = client~post~name
  t = ""; if client~session \== .nil then t = client~session~ticket
  a = client~askRpc(line~word(1) c2x(t) line~subWord(2), server)
  if a == .nil then shell~perr("The RPC server is unavailable")
  parse value a[a~items] with . yes why
  if yes = "OK" then return a
  shell~perr("Attempted to perform an unauthorized operation.")
::method run
  expose client
  use strict arg shell, name, b
  do k over .array~of("listlog", "filterxpath", "filterxml", "providername", "credential", "path", "list", "source", "username", "message", "index", "asbaseobject", "asstring")
    if b["named"]~hasIndex(k) then shell~nm(name "-"k)
  end
  server = shell~p(b, "computername"); if server == .nil then server = ""; else server = shell~str(server)
  if server <> "" then do; parse var server server "."; end
  ids = ""; after = -1; before = 99999999999; most = 100000; outcome = ""; want = ""
  f = shell~p(b, "filterhashtable"); logs = shell~p(b, "logname", 1)
  if f \== .nil then do
    if psKind(f) <> "obj" then shell~perr("Cannot bind parameter 'FilterHashtable'.")
    logs = .nil
    do k over f~keys
      v = f~get(k); low = k~lower
      select
        when low = "logname" then logs = v
        when low = "id" then do x over shell~enum(v); ids = ids shell~str(x); end
        when low = "starttime" then after = self~seconds(shell, v)
        when low = "endtime" then before = self~seconds(shell, v)
        when low = "data" then want = shell~str(v)
        otherwise shell~nm("Get-WinEvent -FilterHashtable with" k)
      end
    end
  end
  if logs == .nil then shell~perr("There is not an event log on the localhost computer that matches the request.")
  if name = "get-winevent", shell~str(logs)~caselessEquals("Microsoft-Windows-LAPS/Operational"), client~local \== .nil, server = "" | server~caselessEquals(client~computer) then do
    if client~local~rules <> "", client~local~elevated <> "" then shell~perr("Attempted to perform an unauthorized operation.")
    x = shell~p(b, "maxevents"); if x \== .nil then most = shell~str(x); out = .array~new; all = client~local~laps~events
    do i = all~items to 1 by -1 while out~items < most
      parse value all[i][3] all[i][2] with id when; if ids <> "", wordpos(id, ids) = 0 then iterate; if when < after | when > before then iterate
      o = .PsObj~new("adevent"); o~set("TimeCreated", .PsDate~new(when)); o~set("Id", .PsN~new(id)); o~set("RecordId", .PsN~new(all[i][1])); o~set("LogName", "Microsoft-Windows-LAPS/Operational"); o~set("ProviderName", "Microsoft-Windows-LAPS"); o~set("MachineName", client~computer)
      o~set("LevelDisplayName", word("Information Error", 1 + (wordpos(id, "10005 10043") > 0))); o~set("Message", all[i][4]); o~set("Properties", .array~new); out~append(o)
    end
    if shell~has(b, "oldest") then shell~nm("Get-WinEvent -Oldest with this log")
    if out~items = 0 then shell~cmdErr(b, "No events were found that match the specified selection criteria.")
    do i = 1 to out~items; out[i]~set("_first", psB(i = 1)); out[i]~set("_last", psB(i = out~items)); end
    return out
  end
  self~security(shell, shell~str(logs))
  if name = "clear-eventlog" then do; self~ask(shell, "CLEARLOG", server); return .array~new; end
  x = shell~p(b, "instanceid"); if x \== .nil then do y over shell~enum(x); ids = ids shell~str(y); end
  x = shell~p(b, "after"); if x \== .nil then after = self~seconds(shell, x)
  x = shell~p(b, "before"); if x \== .nil then before = self~seconds(shell, x)
  x = shell~p(b, "entrytype"); if x \== .nil then outcome = shell~str(x)~lower
  do k over .array~of("maxevents", "newest"); x = shell~p(b, k); if x \== .nil then most = shell~str(x); end
  a = self~ask(shell, "EVENTS 0 -" ids~space, server); a~delete(a~items); out = .array~new; host = server; if host = "" then host = self~hostName
  i = 0; n = a~items; if shell~has(b, "oldest") then step = 1; else step = -1
  at = 1; if step = -1 then at = n
  do i = 1 to n while out~items < most
    parse value a[at] with . number when id ok fields; at = at + step
    if when < after | when > before then iterate
    if outcome <> "" then if (outcome = "successaudit") <> ok then iterate
    v = .array~new; do h over fields~makeArray("."); v~append(x2c(h)); end
    if want <> "" then if \v~hasItem(want) then iterate
    out~append(self~object(id, number, when, ok, v, host, name))
  end
  if out~items = 0 then do; m = "No events were found that match the specified selection criteria."; if name = "get-eventlog" then m = "No matches found"; shell~cmdErr(b, m); end
  do i = 1 to out~items; out[i]~set("_first", psB(i = 1)); out[i]~set("_last", psB(i = out~items)); end
  return out
::method hostName private; expose client; return client~computer
::method object private
  use strict arg id, number, when, ok, v, host, name
  o = .PsObj~new("adevent"); title = .AdEvents~title(id); names = .AdEvents~fields(id)~makeArray(" "); text = title || "0a"x; props = .array~new
  do i = 1 to v~items
    p = .PsObj~new("custom"); p~set("Value", v[i]); props~append(p); text = text || "0a"x || (names[i]":")~left(24) v[i]
  end
  word = "Audit Failure"; if ok then word = "Audit Success"
  o~set("TimeCreated", .PsDate~new(when)); o~set("Id", .PsN~new(id)); o~set("RecordId", .PsN~new(number)); o~set("LogName", "Security"); o~set("ProviderName", "Microsoft-Windows-Security-Auditing")
  o~set("MachineName", host); o~set("LevelDisplayName", "Information"); o~set("KeywordsDisplayNames", word); o~set("Message", text); o~set("Properties", props)
  if name = "get-eventlog" then do; o~set("TimeGenerated", .PsDate~new(when)); o~set("InstanceID", .PsN~new(id)); o~set("EventID", .PsN~new(id)); o~set("Index", .PsN~new(number)); o~set("EntryType", word("FailureAudit SuccessAudit", 1 + ok)); end
  return o
/* a date, or a text as PowerShell reads it: 12/28/2026 09:00, month first, or 2026-12-28 09:00 */
::method seconds private
  use strict arg shell, v
  if v~isA(.PsDate) then return v~seconds
  t = shell~str(v)~strip; d = .PsDate~parse(t); if d \== .nil then return d~seconds
  shell~perr("Cannot convert value """t""" to type ""System.DateTime"". Error: ""String '"t"' was not recognized as a valid DateTime.""")
::method display
  use strict arg shell, o
  if o~type <> "adevent" then return .nil
  nl = "0a"x; t = ""; parse value o~get("Message") with title "0a"x .
  if psTruthy(o~get("_first")) then t = nl || nl || "   ProviderName:" o~get("ProviderName") || nl || nl || "TimeCreated"~left(23) "     Id LevelDisplayName Message" || nl || "-----------"~left(23) "     -- ---------------- -------" || nl
  t = t || shell~str(o~get("TimeCreated"))~left(23) shell~str(o~get("Id"))~right(7) o~get("LevelDisplayName")~left(16) title || nl
  if psTruthy(o~get("_last")) then t = t || nl
  return t
::method text; use strict arg shell, o; if o~type = "adevent" then return "System.Diagnostics.Eventing.Reader.EventLogRecord"; return .nil
