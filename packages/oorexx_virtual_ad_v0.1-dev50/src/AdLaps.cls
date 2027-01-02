/* AdLaps.cls - Windows LAPS with the directory as its store: each machine gives
   its local administrator a password of his own, and a new one when it is due.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.

   Two parts. AdLapsAgent lives in a machine: it reads the policy from the
   registry, makes the password, writes it to the domain with the machine's own
   ticket, and only then changes the account. AdLaps has the cmdlets.
   From Microsoft Learn (Windows LAPS: concepts, policy settings, event log,
   technical reference): the names and defaults of the settings, the hour between
   two looks, the numbers of the events, the shape of msLAPS-Password, error 8654.
   From general knowledge: the codes in event 10005, and how the cmdlets print. */
::options digits 20

::class AdLapsAgent public
::constant module_version "0.1-dev50"
::constant module_lastChanged "2027-01-02"
::constant ROOT "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\LAPS\"
::constant EVERY 3600                        /* the page: once an hour, and no setting for it */
::attribute events get
::method init
  expose client local events next tried ours ends count
  use strict arg client, local
  events = .array~new; next = 1; tried = -1; ours = ""; ends = ""; count = 0
::method setting private
  expose client
  use strict arg name, least, most, default
  v = ""; if client~agent \== .nil then v = client~agent~setting(self~ROOT || name)
  if \v~datatype("W") then return default
  if v < least | v > most then return default
  return v + 0
::method text private
  expose client
  use strict arg name
  if client~agent == .nil then return ""
  return client~agent~setting(self~ROOT || name)~strip
/* does a policy say that the passwords of this machine go to the directory? */
::method on
  return self~setting("BackupDirectory", 0, 2, 0) = 2
::method account
  n = self~text("AdministratorAccountName"); if n = "" then n = "Administrator"
  return n
/* may nobody else change this password? */
::method guards
  expose ours
  use strict arg name
  if \self~on then return .false
  return ours <> "" & name~caselessEquals(ours)
::method write
  expose client events next
  use strict arg id, text
  events~append(.array~of(next, client~time, id, text)); next = next + 1
  if events~items > 2000 then events~delete(1)
::method blocked
  self~write(10031, "LAPS blocked an external request that tried to modify the password of the current managed account.")
/* time went by: is it an hour again, or is the day over that the password may be used? */
::method tick
  expose client tried ends
  if client~machineKey = "" then return
  if ends <> "" then if client~time >= ends then do
    self~write(10042, "The post-authentication grace period has expired per policy. The configured post-authentication actions will now be executed.")
    if self~process(.true) <> "" then do
      self~write(10043, "LAPS failed to reset the password for the currently managed account. LAPS will continue retrying.")
      ends = client~time + 900; return
    end
    ends = ""; self~write(10044, "LAPS successfully reset the password for the currently managed account and completed all configured post-authentication actions.")
    s = client~session
    if s \== .nil then if s~code = "LOCAL", s~user~substr(s~user~pos("\") + 1)~caselessEquals(self~account), self~setting("PostAuthenticationActions", 1, 11, 3) >= 3 then do
      client~logoff; client~agent~signedOff; client~agent~news~append("LAPS: the password of" s~user "is a new one, and he was signed out")
    end
    return
  end
  if tried >= 0, client~time - tried < self~EVERY then return
  ignore = self~process
/* somebody signed on with it. From now on it may be used for some hours only */
::method used
  expose client ends
  use strict arg name
  if \self~guards(name) | ends <> "" then return
  hours = self~setting("PostAuthenticationResetDelay", 0, 24, 24); if hours = 0 then return
  ends = client~time + hours * 3600
  self~write(10041, "LAPS detected a successful authentication for the currently managed account. A background task has been scheduled to execute the configured post-authentication actions after the grace period of" hours "hours.")
/* the machine starts: it looks at once */
::method start; expose tried; tried = -1; self~tick
/* one look: "" when all is well, or why not */
::method process
  expose client local tried ours ends count
  use strict arg force = .false
  tried = client~time
  if \self~on then do; ours = ""; ends = ""; return "OFF"; end         /* no policy, no care: what comes later begins anew */
  self~write(10003, "LAPS policy processing is now starting.")
  days = self~setting("PasswordAgeDays", 1, 365, 30); long = self~setting("PasswordLength", 8, 64, 14); kind = self~setting("PasswordComplexity", 1, 8, 4); hidden = self~setting("ADPasswordEncryptionEnabled", 0, 1, 1); keep = self~setting("ADEncryptedPasswordHistorySize", 0, 12, 0)
  self~write(10021, "The current LAPS policy is configured as follows:" || "0a"x || " Policy source: GPO" || "0a"x || " Backup directory: Active Directory" || "0a"x || " Local administrator account name:" self~account || "0a"x || " Password age in days:" days || "0a"x || " Password complexity:" kind || "0a"x || " Password length:" long || "0a"x || " Password encryption enabled:" word("No Yes", 1 + hidden))
  if kind > 4 then return self~failed("80070032", "KIND")               /* 5 to 8: passphrases and readable ones are not made here */
  name = local~accountName(self~account); if name = "" then return self~failed("80070534", "ACCOUNT")
  parse value client~machineTicket with yes ticket; if yes <> "OK" then return self~failed("8007203a", ticket)
  parse value self~ask("LAPS" c2x(ticket)) with yes until; if yes <> "OK" then return self~failed(self~codeOf(until), until)
  now = client~time; due = force | ours = "" | \name~caselessEquals(ours)
  if \due then do
    if until = 0 then due = .true
    else do
      at = .AdClock~fromFileTime(until); due = at <= now
      /* a later end than the policy allows is not accepted */
      if at > now + days * 86400, self~setting("PasswordExpirationProtectionEnabled", 0, 1, 1) = 1 then due = .true
    end
  end
  if due then do
    count = count + 1; word = self~make(client~machineKey":"now":"count, long, kind); stamp = .AdClock~fileTime(now)
    json = '{"n":"'name'","t":"'d2x(stamp)~lower'","p":"'word'"}'
    way = "CLEAR"; if hidden then do; way = self~text("ADPasswordEncryptionPrincipal"); if way = "" then way = "Domain Admins"; end
    parse value self~ask("LAPSSET" c2x(ticket) .AdClock~fileTime(now + days * 86400) c2x(way) c2x(json) keep) with yes why
    if yes <> "OK" then return self~failed(self~codeOf(why), why)       /* the old password stays in force */
    self~write(10018, "LAPS successfully updated Active Directory with the new password.")
    local~setKey(name, word); ours = name; if force then ends = ""
    self~write(10020, "LAPS successfully updated the local admin account with the new password.")
  end
  self~write(10004, "LAPS policy processing succeeded.")
  return ""
::method failed private
  use strict arg code, why
  self~write(10005, "LAPS policy processing failed with the error code below." || "0a"x || " Error code:" code)
  return why
::method codeOf private
  use strict arg why
  select
    when why = "SCHEMA" then return "8007200a"
    when why = "ACCESS" then return "80070005"
    when why = "PRINCIPAL" then return "80070534"
    otherwise return "8007203a"
  end
::method ask private
  expose client
  use strict arg line
  s = client~reach(88); if s == .nil then return "NO NO-DC"
  a = s~ask(line); s~close; if a == .nil then return "NO NO-DC"
  return a[a~items]~subWord(2)
/* at least one letter of each sort. What looks like chance comes from the key
   of this machine, so that a cage that is played again is the same */
::constant SETS "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 ,.-+;!#&@{}[]()$%?=:"
::method make private
  use strict arg seed, long, kind
  sorts = self~SETS~subWord(1, kind); all = sorts~space(0); n = 0
  do forever
    n = n + 1; bits = ""; do i = 1 to long % 8 + 1; bits = bits || .DirectoryCanonical~hash("laps:" || seed || ":" || n || ":" || i)~left(32); end
    t = ""; do i = 1 to long; t = t || all~substr(x2d(bits~substr(i * 4 - 3, 4)) // all~length + 1, 1); end
    good = .true; do s over sorts~makeArray(" "); if t~verify(s, "M") = 0 then good = .false; end
    if good then return t
  end
::method freeze; expose events next tried ours ends count; return .array~of(events~copy, next, tried, ours, ends, count)
::method thaw; expose events next tried ours ends count; use strict arg f; events = f[1]~copy; next = f[2]; tried = f[3]; ours = f[4]; ends = f[5]; count = f[6]
::method string
  expose ours ends count
  if ours = "" then return ""
  return "LAPS:" ours "has password" count copies("until" ends, ends <> "")

/* ------------------------------------------------------------ the cmdlets */
::class AdLaps subclass AdCmdlets public
::constant module_version "0.1-dev50"
::constant module_lastChanged "2027-01-02"
::constant PW "mslaps-password"
::constant UNTIL "mslaps-passwordexpirationtime"
::method cmdlets
  t = .directory~new
  t["update-lapsadschema"] = "confirm whatif! verbose!"
  t["set-lapsadcomputerselfpermission"] = "identity"; t["set-lapsadreadpasswordpermission"] = "identity allowedprincipals"; t["set-lapsadresetpasswordpermission"] = "identity allowedprincipals"
  t["find-lapsadextendedrights"] = "identity"
  t["get-lapsadpassword"] = "identity asplaintext! includehistory! server"; t["set-lapsadpasswordexpirationtime"] = "identity wheneffective server"
  t["invoke-lapspolicyprocessing"] = ""; t["reset-lapspassword"] = ""
  return t
::method unmodelled
  use strict arg name
  select
    when wordpos(name~lower, "update-lapsadschema") > 0 then return "credential"
    when wordpos(name~lower, "get-lapsadpassword") > 0 then return "credential domain domaincontroller recoverymode! port decryptioncredential"
    when name~lower~pos("lapsad") > 0 then return "credential domain domaincontroller"
    otherwise return "-"
  end
::method positionals
  d = .directory~new; do k over self~cmdlets~allIndexes; d[k] = 1; end
  d["update-lapsadschema"] = 0; d["invoke-lapspolicyprocessing"] = 0; d["reset-lapspassword"] = 0
  do k over .array~of("set-lapsadreadpasswordpermission", "set-lapsadresetpasswordpermission", "set-lapsadpasswordexpirationtime"); d[k] = 2; end
  return d
/* the last three: at a PC AdLocalCmdlets has them; a controller has no accounts of its own */
::method natives; return "get-lapsaadpassword get-lapsdiagnostics set-lapsadauditing get-localuser new-localuser set-localuser"
::method runNative; use strict arg shell, exe, words; shell~nm("the cmdlet" exe copies("at a controller", exe~right(9) = "localuser"))
::method refuses; use strict arg name; return wordpos(name~lower, self~natives) > 0
::method text; use strict arg shell, o; return .nil
::method display; use strict arg shell, o; return .nil
::method run
  use strict arg shell, name, b
  c = self~client; low = name~lower
  if low = "invoke-lapspolicyprocessing" | low = "reset-lapspassword" then return self~atHome(shell, low)
  server = ""; if b["named"]~hasIndex("server") then server = shell~str(b["named"]["server"])
  return self~onLine(shell, low, b, server)
/* what the machine itself does */
::method atHome private
  use strict arg shell, low
  c = self~client
  if c~local == .nil then shell~nm(low "at a controller (the password of its restore mode)")
  if c~local~elevated <> "" then shell~perr("Access is denied. To run this cmdlet, start Windows PowerShell with the ""Run as administrator"" option.")
  r = c~local~laps~process(low = "reset-lapspassword"); if r = "" then return .array~new
  if r = "OFF" then do; if low = "invoke-lapspolicyprocessing" then return .array~new; shell~perr("Windows LAPS is not configured to manage a password on this machine."); end
  if r = "KIND" then shell~nm("LAPS with a PasswordComplexity above 4")
  shell~perr("LAPS policy processing failed. See the log Microsoft-Windows-LAPS/Operational, event 10005.")
::method needed private
  use strict arg shell, b, key, place
  v = shell~p(b, key~lower, place); if v == .nil then shell~perr("Cannot process command because of one or more missing mandatory parameters:" key".")
  return v
/* the OU, by its name or its DN */
::method place private
  use strict arg shell, link, b
  who = self~needed(shell, b, "Identity", 1); if psKind(who) == "obj" then who = who~get("DistinguishedName"); who = shell~str(who)
  if who~pos("=") > 0 then r = link~search(who, "BASE"); else r = link~search(self~base, "SUB", "(&(|(objectClass=organizationalUnit)(objectClass=container))(name=" || self~esc(who) || "))")
  if r~ok then do; if r~value~items = 1 then return r~value[1]; if r~value~items > 1 then shell~perr("More than one object has the name '"who"'. Use the distinguished name."); end
  shell~perr("Failed to find an organizational unit with the identity '"who"'.")
::method machine private
  use strict arg shell, link, who
  if psKind(who) == "obj" then do; d = who~get("DistinguishedName"); if d == .nil then d = who~get("Name"); who = d; end
  who = shell~str(who); parse var who bare "."; ask = .array~of("sAMAccountName", "objectGUID", "msLAPS-Password", "msLAPS-EncryptedPassword", "msLAPS-EncryptedPasswordHistory", "msLAPS-PasswordExpirationTime")
  if who~pos("=") > 0 then r = link~search(who, "BASE", "(objectClass=computer)", ask); else r = link~search(self~base, "SUB", "(&(objectClass=computer)(sAMAccountName=" || self~esc(bare~strip("T", "$")) || "$))", ask)
  if r~ok then if r~value~items = 1 then return r~value[1]
  return .nil
::method known private
  use strict arg shell
  a = self~client~askRpc("LAPSKNOWN"); if a == .nil then shell~perr("The RPC server is unavailable")
  if a[a~items]~word(2) <> "OK" then shell~perr("The Windows LAPS attributes are not in the schema of this forest. Run Update-LapsADSchema first.")
::method shown private
  use strict arg e
  o = .PsObj~new("custom"); o~set("Name", e~attributes~first("name")); o~set("DistinguishedName", e~dn); return .array~of(o)
::method grant private
  use strict arg shell, b, link, e, rows
  return self~apply(shell, link, b, e~dn, .array~of(.LdapModification~new("ADD", "nTSecurityDescriptor", rows)))
::method DO_UPDATE_LAPSADSCHEMA
  use strict arg shell, link, b
  if shell~has(b, "whatif") then do; shell~print('What if: Performing the operation "Update-LapsADSchema" on the schema of the forest.'); return .array~new; end
  sure = b["named"]~at("confirm"); if sure == .nil then yes = .true; else yes = psTruthy(sure)
  a = self~client~askRpc("LAPSKNOWN"); if a == .nil then shell~perr("The RPC server is unavailable"); if a[a~items]~word(2) = "OK" then return .array~new
  if yes then shell~perr("Windows PowerShell is in NonInteractive mode. Read and Prompt functionality is not available. (This command asks before each attribute; -Confirm:$false answers it. There is no way back.)")
  a = self~client~askRpc("LAPSADD" c2x(self~client~session~ticket)); if a == .nil then shell~perr("The RPC server is unavailable")
  parse value a[a~items] with . yes why; if yes = "OK" then return .array~new
  if why = "READONLY" then shell~perr("A referral was returned from the server.")
  shell~perr("The user has insufficient access rights.")
::method DO_SET_LAPSADCOMPUTERSELFPERMISSION
  use strict arg shell, link, b
  self~known(shell); e = self~place(shell, link, b)
  if \self~grant(shell, b, link, e, .array~of("A self S.computer wp:"self~PW, "A self S.computer wp:"self~UNTIL)) then return .array~new
  return self~shown(e)
::method DO_SET_LAPSADREADPASSWORDPERMISSION; use strict arg s, l, b; return self~others(s, l, b, "rp:"self~PW)
::method DO_SET_LAPSADRESETPASSWORDPERMISSION; use strict arg s, l, b; return self~others(s, l, b, "wp:"self~UNTIL)
::method others private
  use strict arg shell, link, b, right
  self~known(shell); e = self~place(shell, link, b); rows = .array~new
  do w over shell~enum(self~needed(shell, b, "AllowedPrincipals", 2))
    w = shell~str(w); id = self~sidName(link, w); if id = "" then shell~perr("The principal '"w"' could not be found.")
    rows~append("A" id "S.computer" right)
  end
  if \self~grant(shell, b, link, e, rows) then return .array~new
  return self~shown(e)
/* who may read the passwords of the machines below this OU */
::method DO_FIND_LAPSADEXTENDEDRIGHTS
  use strict arg shell, link, b
  e = self~place(shell, link, b); flat = self~client~dnsName~makeArray(".")[1]~upper; all = .array~of("NT AUTHORITY\SYSTEM", flat"\Domain Admins")
  do v over e~attributes~get("nTSecurityDescriptor")
    below = v~word(1) = "BELOW"; if below then parse var v . sign who scope right; else do; parse var v sign who right .; scope = "S.*"; end
    if sign <> "A" | wordpos(right, "ga rp:"self~PW) = 0 | wordpos(scope~lower, "s.* s.computer") = 0 then iterate
    r = link~search(self~base, "SUB", "(objectGUID=" || who || ")"); if \r~ok then iterate; if r~value~items <> 1 then iterate
    n = flat"\" || r~value[1]~attributes~first("sAMAccountName"); if \all~hasItem(n) then all~append(n)
  end
  o = .PsObj~new("custom"); o~set("ObjectDN", e~dn); o~set("ExtendedRightHolders", all); return .array~of(o)
::method DO_GET_LAPSADPASSWORD
  use strict arg shell, link, b
  self~known(shell); out = .array~new; c = self~client; who = shell~p(b, "identity", 1); if who == .nil then who = b["input"]; if who == .nil then who = self~needed(shell, b, "Identity", 1)
  do w over shell~enum(who)
    e = self~machine(shell, link, w); if e == .nil then do; if psKind(w) == "obj" then w = w~get("Name"); shell~cmdErr(b, "Failed to find a computer with the identity '"shell~str(w)"'."); iterate; end
    a = e~attributes; until = a~first("msLAPS-PasswordExpirationTime"); json = a~first("msLAPS-Password"); blob = a~first("msLAPS-EncryptedPassword")
    past = .array~new; if shell~has(b, "includehistory") then past = a~get("msLAPS-EncryptedPasswordHistory")
    now = json || blob <> ""
    if \now & past~items = 0 then do; shell~cmdErr(b, "No password is stored for" a~first("sAMAccountName")~strip("T", "$")", or you may not read it."); iterate; end
    do n = 1 - now to past~items
    if n > 0 then do; until = ""; json = ""; blob = past[n]; end
    o = .PsObj~new("custom"); o~set("ComputerName", a~first("sAMAccountName")~strip("T", "$")); o~set("DistinguishedName", e~dn)
    source = "CleartextPassword"; state = "NotApplicable"; reader = "NotApplicable"
    if json = "", blob <> "" then do
      source = "EncryptedPassword" || copies("History", n > 0); state = "Unauthorized"; reader = c~dnsName~makeArray(".")[1]~upper"\" || x2c(blob~word(1))
      x = c~askRpc("LAPSOPEN" c2x(c~session~ticket) a~first("objectGUID") n); if x \== .nil then do; parse value x[x~items] with . yes hex; if yes = "OK" then do; json = x2c(hex); state = "Success"; end; end
    end
    parse value "" with p t; account = ""
    parse var json '"n":"' account '"' . '"t":"' t '"' . '"p":"' p '"}'
    o~set("Account", account)
    select
      when p = "" then o~set("Password", "")
      when shell~has(b, "asplaintext") then o~set("Password", p)
      otherwise s = .PsObj~new("securestring"); s~set("Hidden", p); o~set("Password", s)
    end
    o~set("PasswordUpdateTime", .PsNull); if t <> "" then o~set("PasswordUpdateTime", .PsDate~new(.AdClock~fromFileTime(x2d(t))))
    o~set("ExpirationTimestamp", .PsNull); if until <> "" then o~set("ExpirationTimestamp", .PsDate~new(.AdClock~fromFileTime(until)))
    o~set("Source", source); o~set("DecryptionStatus", state); o~set("AuthorizedDecryptor", reader); out~append(o)
    end
  end
  return out
/* the machine makes a new one when it looks next: within the hour */
::method DO_SET_LAPSADPASSWORDEXPIRATIONTIME
  use strict arg shell, link, b
  self~known(shell); at = self~client~time; out = .array~new
  if b["named"]~hasIndex("wheneffective") then do; v = b["named"]["wheneffective"]; if \v~isA(.PsDate) then v = .PsDate~parse(shell~str(v)); if v == .nil then shell~perr("Cannot bind parameter 'WhenEffective'."); at = v~seconds; end
  do w over shell~enum(self~needed(shell, b, "Identity", 1))
    e = self~machine(shell, link, w); if e == .nil then do; shell~cmdErr(b, "Failed to find a computer with the identity '"shell~str(w)"'."); iterate; end
    if \self~apply(shell, link, b, e~dn, .array~of(self~mod("REPLACE", "msLAPS-PasswordExpirationTime", .AdClock~fileTime(at)))) then iterate
    o = .PsObj~new("custom"); o~set("DistinguishedName", e~dn); o~set("Status", "PasswordReset"); out~append(o)
  end
  return out

::requires "AdCmdlets.cls"
::requires "AdDomain.cls"
