/* AdClient.cls - a domain member's side: find a controller, log on, talk to
   the directory. It needs an AdNet, that is, any machine on the switch.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdLogon public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-01"
::attribute code get                         /* OK, CACHED, or why not */
::attribute text get                         /* what the logon screen shows */
::attribute user get
::attribute ticket get
::attribute controller get
::attribute ok get
::attribute guest                            /* somebody of another domain */
::attribute network                          /* came over the network: known here, and with nothing to show elsewhere */
::attribute bound                            /* the same at a controller: it is good for this controller's own directory only */
::attribute ids                              /* of such a one: the person and the groups */
::attribute guarded                          /* in Protected Users: the ticket was given for four hours */
::attribute token                            /* the groups in it, once a program has asked for them */
::attribute evidence                         /* what he brought, as this machine can show it to a controller */
::attribute agentName                        /* a service with an account of its own: that one asks for him, and not the computer */
::attribute agentKey
::attribute direct                           /* came with a ticket to a service that is no remoting: a web page */
::attribute seat                             /* type and number of the logon in the log of this machine, or "" */
::attribute borrowed                         /* his own ticket, on a server that is trusted for every service */
::attribute proof                            /* the ticket that was shown at the door; nobody here can use it */
::method init
  expose code user ticket controller ok text network bound ids proof token evidence borrowed guarded agentName agentKey direct seat
  seat = ""
  agentName = ""; agentKey = ""; direct = .false
  network = .false; bound = .false; ids = ""; proof = ""; token = ""; evidence = ""; borrowed = ""
  use strict arg code, user, ticket = "", controller = ""
  ok = wordpos(code, "OK CACHED LOCAL") > 0; guest = .false; guarded = .false; if ticket~words > 3 then guarded = ticket~word(3) - ticket~word(2) = .AdDomain~PROTECTED_LIFE
  select
    when code = "OK" then text = "Signed in as" user "by" controller
    when code = "CACHED" then text = "Signed in as" user "with stored credentials. No domain controller answered."
    when code = "LOCAL" then text = "Signed in as" user "with an account of this machine. The domain does not know him."
    when code = "NO-DC" then text = "We can't sign you in with this credential because your domain isn't available."
    when code = "SKEW" then text = "There is a time and/or date difference between the client and server."
    when code = "DENIED" then text = "The sign-in method you're trying to use isn't allowed. For more info, contact your network administrator."
    when code = "TRUST" then text = "The trust relationship between this workstation and the primary domain failed."
    when code = "NO-PEER" then text = "There are currently no logon servers available to service the logon request."
    when code = "NO-GC" then text = "There are currently no logon servers available to service the logon request."
    when code = "XTRUST" then text = "The trust relationship between the primary domain and the trusted domain failed."
    when code = "1935" then text = "The computer you are signing into is protected by an authentication firewall. The specified account is not allowed to authenticate to the computer."
    when code = "533" then text = "Your account has been disabled. Please see your system administrator."
    when code = "775" then text = "The referenced account is currently locked out and may not be logged on to."
    when code = "532" then text = "The password for this account has expired."
    when code = "773" then text = "The user's password must be changed before signing in."
    when code = "701" then text = "The user's account has expired."
    otherwise text = "The user name or password is incorrect."
  end

::class AdClient public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2027-01-02"
::attribute net get
::attribute dnsName get
::attribute computer get
::attribute pinned                           /* a site that somebody wrote into this machine's registry */
::attribute lastSite                         /* the site that a controller told us */
::attribute post                             /* the controller that this console belongs to, or .nil */
::attribute card                             /* what has the firewall of this machine: wall, wall= */
::attribute cardWorld                        /* and the Windows that belongs to it; a rehearsal has another one */
::attribute lenient                          /* a cmdlet writes to a policy, and not to this machine */
::attribute near get                         /* is the controller in use one of those of our site? */
::attribute skew
::attribute synced                           /* when w32tm last set the clock right, or "" */
::attribute session get                      /* the AdLogon in force */
::attribute machineKey
::attribute controller                       /* the controller in use, "name ip" */
::attribute visiting                         /* another domain, while a cmdlet works there */
::attribute agent                            /* Group Policy of this machine, or .nil */
::attribute stores                           /* its certificates, or .nil */
::attribute local                            /* the local groups of this machine, or .nil: a controller has none */
::attribute log                              /* the security log of this machine; .nil at a controller, which has its own */
::method init
  expose log net clock computer dnsName pinned lastSite post near lookedAt skew session machineKey controller stored agent recent homes visiting local synced tokens
  synced = ""; tokens = .directory~new
  self~stores = .nil; local = .nil; agent = .nil; recent = .array~new; homes = .directory~new; visiting = ""
  use strict arg net, clock, computer, pinned = ""
  self~card = .nil; self~cardWorld = .nil; self~lenient = .false
  log = .nil
  lastSite = ""; post = .nil; near = .true; lookedAt = clock~now
  dnsName = ""; skew = 0; session = .nil; machineKey = ""; controller = ""; stored = .directory~new
::method time
  expose clock skew
  return clock~now + skew
/* w32tm /resync: the clock goes to that of the source, right or wrong */
::method setClock
  expose skew synced post
  use strict arg by
  skew = skew + by; synced = self~time
  if post \== .nil then post~domain~skew = skew
/* where this machine is, as far as it knows; "" = no site */
::method site
  expose pinned lastSite post
  if post \== .nil then return post~siteHere(post~domain~dcName)
  if pinned <> "" then return pinned
  return lastSite
/* "name ip" of each controller that DNS knows, those of the own site first */
::method discover
  use strict arg only = .false                 /* only: of the own site alone */
  owners = .array~new; site = self~site
  if site <> "" then owners~append("_ldap._tcp." || site || "._sites.dc._msdcs.")
  if \only then owners~append("_ldap._tcp.dc._msdcs.")
  return self~found(owners)
::method found private
  expose net dnsName
  use strict arg owners
  out = .array~new
  do owner over owners
    rows = net~lookup(owner || dnsName, "SRV")
    if rows~isA(.String) then iterate
    do row over rows~sort
      host = row~word(4); ip = net~lookup(host)
      if ip~isA(.String) then iterate
      parse var host name "."
      line = name~upper ip[1]
      if \out~hasItem(line) then out~append(line)
    end
  end
  return out
/* open a port of a controller: the one in use, else the next that answers.
   Answers a stream, or .nil */
::method reach
  expose net controller post session dnsName
  use strict arg port, server = ""
  /* who came over the network has nothing to show at a second machine */
  if session \== .nil then if session~bound then do
    if server <> "" then do; parse var server name "."; if \name~caselessEquals(post~name), \server~caselessEquals(dnsName) then return .nil; end
    s = net~open(post~ipAddress, port); if s~isA(.String) then return .nil
    return s
  end
  if server <> "" then do
    parse var server name "."
    do line over self~discover
      if line~word(1)~caselessEquals(name) then do
        s = net~open(line~word(2), port)
        if s~isA(.String) then return .nil
        return s
      end
    end
    /* a read-only controller of another site stands in DNS as a machine only */
    ip = net~lookup(name"."self~dnsName); if ip~isA(.String) then return .nil
    s = net~open(ip[1], port); if s~isA(.String) then return .nil
    return s
  end
  tried = ""
  /* a controller's own console asks its own directory, as soon as that answers */
  if post \== .nil then controller = post~name post~ipAddress
  if controller <> "", \self~looksAgain then do
    s = net~open(controller~word(2), port)
    if \s~isA(.String) then return s
    tried = controller
  end
  do line over self~discover
    if line = tried then iterate
    s = net~open(line~word(2), port)
    if s~isA(.String) then iterate
    return self~settleOn(line, s, port)
  end
  return .nil
/* A controller answers. It knows from the address in which site we are, and
   whether it is one of those that look after it. If not, the right one is
   asked for once; if that does not answer, this one is good enough */
::method settleOn private
  expose net controller pinned lastSite post near lookedAt computer clock
  use strict arg line, s, port
  controller = line; lookedAt = clock~now
  if post \== .nil then return s
  if pinned <> "" then do; near = self~discover(.true)~hasItem(line); return s; end
  parse value self~whereAmI(line~word(2)) with here there close .
  if there = "" then do; near = .false; return s; end        /* it did not tell */
  if here = "-" then do; lastSite = ""; near = .false; return s; end
  lastSite = here; near = close = 1; if near then return s
  do other over self~discover(.true)
    if other = line then iterate
    o = net~open(other~word(2), port); if o~isA(.String) then iterate
    s~close; controller = other; near = .true
    return o
  end
  return s
/* "our-site its-site 1": what a controller says of our address, port 88. The
   real question goes by LDAP over UDP 389, before anybody is signed on */
::method whereAmI private
  expose net computer
  use strict arg ip
  s = net~open(ip, 88); if s~isA(.String) then return ""
  a = s~ask("SITE" net~endpoint~ipAddress computer); s~close
  if a == .nil then return ""
  if a[1]~word(2) <> "OK" then return ""
  return a[1]~subWord(3)
/* Windows keeps a controller of its site for twelve hours, and one of another
   site for a quarter of an hour; then it looks again */
::method looksAgain private
  expose clock lookedAt near post
  if post \== .nil then return .false
  age = clock~now - lookedAt
  if age < 0 then return .true
  if near then return age >= 43200
  return age >= 900
/* find a controller now, if there is none or it is time to look again */
::method whereNow
  s = self~reach(389); if s \== .nil then s~close
/* the same, but only when it is due: the controller in use is not tried */
::method look
  expose controller
  if controller <> "" then if \self~looksAgain then return
  self~whereNow
/* the machine starts anew, or is told to look: nltest /dsgetdc /force */
::method forget
  expose controller post
  if post == .nil then controller = ""
::method prove private
  expose dnsName computer
  use strict arg name, key
  s = self~reach(88)
  if s == .nil then return "NO NO-DC"
  now = self~time
  a = s~ask("AS" c2x(name) now .DirectoryCanonical~hash(key || ":" || now) computer); s~close
  if a == .nil then return "NO NO-DC"
  return a[1]~subWord(2)
/* the same for an account that a service of this machine runs as */
::method vouch; use strict arg name, key; return self~prove(name, key)
/* NTLM. The one who is signed on answers for himself with name, time and a
   proof; the server hands it to a controller, and gets the ids of the person
   and his groups, or "NO why" */
::method challenge
  expose session stored
  if session == .nil then return ""
  if session~network | session~bound then return ""
  account = self~accountOf(session~user); if \stored~hasIndex(account) then return ""
  now = self~time; return c2x(session~user) now .DirectoryCanonical~hash(stored[account]":"now)
::method passThrough
  expose computer
  use strict arg name, when, proof
  s = self~reach(88); if s == .nil then return "NO NO-DC"
  a = s~ask("AS" c2x(name) when proof computer "NTLM"); s~close; if a == .nil then return "NO NO-DC"
  parse value a[1] with . yes ticket; if yes <> "OK" then return "NO" ticket
  s = self~reach(88); if s == .nil then return "NO NO-DC"
  a = s~ask("SVC" c2x(ticket) self~time computer); s~close; if a == .nil then return "NO NO-DC"
  parse value a[a~items] with . yes ids .; if yes <> "OK" then return "NO" ids
  return x2c(ids)
/* a service writes its name to its own account, or takes it away: "" or the
   number that Windows would give */
::method nameService
  expose dnsName
  use strict arg name, ticket, op, spn
  s = self~reach(9389); if s == .nil then return "0x54b"
  c = .AdLdapClient~new(s, 9389); if \c~connect~ok then return "0x54b"
  if \c~bind("TICKET", ticket)~ok then do; s~close; return "0x52e"; end
  code = "0x2098"; r = c~search("DC=" || dnsName~changestr(".", ",DC="), "SUB", "(sAMAccountName=" || .LdapFilter~escapeAssertionValue(name) || ")")
  if r~ok then if r~value~items = 1 then do
    e = r~value[1]; there = .false; do v over e~attributes~get("servicePrincipalName"); if v~caselessEquals(spn) then there = .true; end
    if there = (op = "ADD") then code = ""
    else do
      r = c~modify(e~dn, .array~of(.LdapModification~new(op, "servicePrincipalName", .array~of(spn)))); d = r~detail
      select; when r~ok then code = ""; when d~abbrev("AD_SPN_NOT_UNIQUE") then code = "0x21c7"; when d~abbrev("AD_READ_ONLY") then code = "0x202b"; otherwise nop; end
    end
  end
  c~unbind; return code
/* "OK ticket" for the machine itself, or "NO why" */
::method machineTicket
  expose machineKey computer
  return self~prove(computer || "$", machineKey)
/* a ticket for another machine, in the name of this machine and not of a person:
   "OK ids time seal", or "NO why" */
::method machineServiceFor
  use strict arg host
  parse value self~machineTicket with yes t; if yes <> "OK" then return "NO" t
  s = self~reach(88); if s == .nil then return "NO NO-DC"
  now = self~time; a = s~ask("SVC" c2x(t) now host); s~close; if a == .nil then return "NO NO-DC"
  parse value a[a~items] with . yes ids seal .; if yes <> "OK" then return "NO" ids
  return "OK" ids now seal
/* one line to SYSVOL, port 445. Answers the lines, or .nil */
::method askPolicy
  use strict arg line, server = ""
  s = self~reach(445, server)
  if s == .nil then return .nil
  a = s~ask(line); s~close
  return a
/* one line to the RPC port of one controller, by name. Answers the lines, or .nil */
::method askRpc
  use strict arg line, server = ""
  s = self~reach(49667, server)
  if s == .nil then return .nil
  a = s~ask(line); s~close
  return a
/* are the credentials of this person among those that the machine still has?
   Windows keeps the last ten people, or as many as CachedLogonsCount says */
::method remembered private
  expose stored recent agent
  use strict arg account, key
  if stored~at(account) \== key then return .false
  n = 10; if agent \== .nil then n = agent~remembers
  at = recent~index(account)
  if at == .nil then return .false
  return recent~items - at < n
/* under which name is this person kept here? ann, or corp\ann for a guest */
::method accountOf
  expose homes
  use strict arg user
  account = user~lower~changestr("\", " ")~translate(" ", "@"); dom = ""
  if user~pos("\") > 0 then parse var account dom account
  else parse var account account dom
  if dom <> "" then if homes~hasIndex(dom) then if homes[dom]~word(3) = 1 then return homes[dom]~word(2)~lower"\"account~strip
  return account~strip
/* the DNS name of the domain that the one who is signed on belongs to */
::method homeDns
  expose dnsName homes session
  if session \== .nil then if session~guest then do h over homes~allItems; if h~word(3) = 1, session~user~abbrev(h~word(2)"\") then return h~word(1); end
  return dnsName
/* the domain of a name, asked for when the name has one: "dns flat foreign" */
::method homeOf
  expose dnsName homes
  use strict arg user
  dom = ""; if user~pos("\") > 0 then parse lower var user dom "\" .; else if user~pos("@") > 0 then parse lower var user "@" dom
  if dom = "" | dom = dnsName | dom = dnsName~makeArray(".")[1] then return dnsName "- 0"
  s = self~reach(88)
  if s \== .nil then do
    a = s~ask("SALT" c2x(user)); s~close
    if a \== .nil then do; if a[1]~word(2) <> "OK" then return "NO" a[1]~word(3); homes[dom] = a[1]~subWord(3); end
  end
  if homes~hasIndex(dom) then return homes[dom]
  return dnsName "- 0"
::method logon
  expose log
  use strict arg user, password
  was = self~session; r = self~enter(user, password); if log == .nil then return r
  if r~ok, was \== .nil then log~left(was~user, was~seat)      /* who sat here before is signed off */
  r~seat = log~atConsole(user, r~code)
  return r
::method enter private
  expose dnsName session machineKey controller stored computer agent recent local tokens
  use strict arg user, password
  /* .\Administrator, or PC\Administrator: the machine answers itself */
  if local \== .nil, user~pos("\") > 0 then do
    parse var user place "\" who
    if place = "." | place~caselessEquals(computer) then do; r = local~opens(who, password); user = computer"\"who; if r~word(1) = "OK" then do; s = .AdLogon~new("LOCAL", computer"\"r~subWord(2)); s~guest = .false; s~token = "L:"r~subWord(2)~lower; session = s; if agent \== .nil then agent~signedOn; local~laps~used(r~subWord(2)); return s; end; s = .AdLogon~new(r, user); s~guest = .false; return s; end
  end
  parse value self~homeOf(user) with home flat foreign .
  if home = "NO" then return .AdLogon~new(flat, user)
  key = .AdDomain~keyOf(home, password); account = self~accountOf(user); foreign = foreign = 1
  if foreign then user = flat"\" || account~substr(account~pos("\") + 1)
  if machineKey <> "" then do
    parse value self~prove(computer || "$", machineKey) with yes code
    if yes <> "OK", code <> "NO-DC", code <> "SKEW" then return .AdLogon~new("TRUST", user)
  end
  parse value self~prove(user, key) with yes rest
  if agent \== .nil then do
    /* the password is right; now the machine's own policy is asked */
    told = ""; if yes = "OK" then told = rest
    if yes = "OK" | (wordpos(rest, "NO-DC NO-GC NO-PEER") > 0 & self~remembered(account, key)) then if agent~forbids(account, told) <> "" then return .AdLogon~new("DENIED", user)
  end
  if yes = "OK" then do
    session = .AdLogon~new("OK", user, rest, controller~word(1))
    stored[account] = key
    at = recent~index(account); if at \== .nil then recent~delete(at)
    if \session~guarded then recent~append(account)               /* of Protected Users nothing is kept for a day without a controller */
  end
  else do
    if wordpos(rest, "NO-DC NO-GC NO-PEER") > 0 then if self~remembered(account, key) then rest = "CACHED"
    r = .AdLogon~new(rest, user)
    if \r~ok then return r
    session = r
  end
  session~guest = foreign
  /* Windows makes the token at the logon, from the ticket for this machine, and
     keeps the groups with the stored credentials. So who is an administrator
     here is still known when no ticket can be had */
  if local \== .nil, machineKey <> "" then do
    if yes = "OK" then do; t = self~serviceFor(computer, dnsName); if t~isA(.Array) then tokens[account] = t[1]; end
    if tokens~hasIndex(account) then session~token = tokens[account]
  end
  if agent \== .nil then agent~signedOn
  return session
/* a person changes the own password, port 464. Answers OK or why not */
::method changePassword
  expose dnsName stored
  use strict arg user, old, new, server = ""
  s = self~reach(464, server); if s == .nil then return "NO-DC"
  now = self~time; key = .AdDomain~keyOf(dnsName, old)
  a = s~ask("CHANGE" c2x(user) now .DirectoryCanonical~hash(key || ":" || now) c2x(new)); s~close
  if a == .nil then return "NO-DC"
  parse value a[1] with . yes code
  if yes <> "OK" then return code
  account = self~accountOf(user)
  if stored~hasIndex(account) then stored[account] = .AdDomain~keyOf(dnsName, new)
  return "OK"
/* what Windows says; it does not tell which of the rules it was */
::method changeText class
  use strict arg code
  select
    when code = "OK" then return "Your password has been changed."
    when code = "NO-DC" then return "Configuration information could not be read from the domain controller, either because the machine is unavailable, or access has been denied."
    when wordpos(code, "AGE WEAK HISTORY") > 0 then return "Unable to update the password. The value provided for the new password does not meet the length, complexity, or history requirements of the domain."
    otherwise return .AdLogon~new(code, "")~text
  end
::method joined
  expose dnsName machineKey
  use strict arg dnsName, machineKey
/* the ticket is thrown away and a new one fetched, with the groups of now.
   Windows does the second half when the next service is asked for */
::method purge
  expose session stored
  if session == .nil then return .false
  if session~network | session~bound | session~code = "LOCAL" then return .true
  user = session~user; account = self~accountOf(user); was = session~guest; token = session~token
  /* of somebody in Protected Users Windows keeps no key: when the ticket is
     gone or over, only a new logon helps */
  guarded = session~guarded
  yes = "NO"; if \guarded, stored~hasIndex(account) then parse value self~prove(user, stored[account]) with yes ticket
  if yes = "OK" then session = .AdLogon~new("OK", user, ticket, self~controller~word(1))
  else session = .AdLogon~new(session~code, user, "", session~controller)
  session~guest = was; session~token = token; session~guarded = guarded
  return .true
/* the four hours of somebody in Protected Users are over */
::method spent private
  expose session
  if \session~guarded then return .false
  if session~ticket = "" then return .true
  return session~ticket~word(3) < self~time
::method sitDown
  expose session
  use strict arg session
/* a ticket for one machine, HOST in the domain DNS: Array of the person's ids,
   the seal that only that machine can check, the time in it, and the ticket;
   or a word: NONE, HOP, NO-DC, SKEW, NAME, TICKET */
::method serviceFor
  expose session stored dnsName net
  use strict arg host, dns, again = .true
  if session == .nil then return "NONE"
  if session~code = "LOCAL" then return "NONE"                        /* he has nothing that the domain would know */
  if session~network then return self~onBehalf(host, dns)
  if session~bound then return "HOP"
  now = self~time; a = .nil
  if dns = dnsName then do
    if session~ticket = "" then ignore = self~purge
    ticket = session~ticket; if ticket = "" then return "NO-DC"
    s = self~reach(88); if s == .nil then return "NO-DC"
    a = s~ask("SVC" c2x(ticket) now host); s~close
  end
  else do
    if self~spent then return "TICKET"
    account = self~accountOf(session~user); if \stored~hasIndex(account) then return "NO-DC"
    name = account"@"dnsName; if session~guest then name = session~user
    do ip over self~peersOf(dns)
      parse value self~ticketAt(ip, name, stored[account]) with yes ticket
      if yes <> "OK" then do; if ticket = "NO-DC" then iterate; return ticket; end
      s = net~open(ip, 88); if s~isA(.String) then iterate
      a = s~ask("SVC" c2x(ticket) now host); s~close; if a \== .nil then leave
    end
  end
  if a == .nil then return "NO-DC"
  parse value a[a~items] with . yes ids seal
  if yes = "OK" then return .array~of(x2c(ids), seal, now, ticket)
  if ids = "TICKET", again, dns = dnsName then do; ignore = self~purge; return self~serviceFor(host, dns, .false); end
  return ids
/* The second hop. Somebody came to this machine over the network and wants to
   go on to a service. The machine asks for a ticket on his behalf. Remoting
   itself has no service name here, and cannot be the second hop (Microsoft
   Learn). A refusal is remembered for a quarter of an hour, whatever an
   administrator changes meanwhile: klist purge -li 0x3e7, or a restart */
::method onBehalf private
  expose session dnsName denied
  use strict arg service, dns
  if service~pos("/") = 0 | dns <> dnsName | session~evidence = "" then return "HOP"
  /* trusted for every service: his own ticket is here, and nobody asks further */
  his = self~forwarded
  if his <> "" then do
    s = self~reach(88); if s == .nil then return "NO-DC"
    now = self~time; a = s~ask("SVC" c2x(his) now service); s~close; if a == .nil then return "NO-DC"
    parse value a[a~items] with . yes ids seal .; if yes = "OK" then return .array~of(x2c(ids), seal, now, ""); return ids
  end
  if \var("denied") then denied = .directory~new
  k = session~user~lower service~lower; now = self~time; if denied~hasIndex(k) then if now - denied[k] < 900 then return "HOP"
  a = self~forHim("PROXY", service); if a == .nil then return "NO-DC"
  parse var a yes ids seal .; if yes = "OK" then return .array~of(x2c(ids), seal, self~time, "")
  if ids = "HOP" | ids = "SENSITIVE" then do; denied[k] = now; return "HOP"; end
  return ids
::method forHim private
  expose session
  use strict arg verb, service = ""
  if session~agentName <> "" then parse value self~vouch(session~agentName, session~agentKey) with yes t
  else parse value self~machineTicket with yes t
  if yes <> "OK" then return "NO" t
  s = self~reach(88); if s == .nil then return .nil
  a = s~ask(space(verb c2x(t) self~time service session~evidence word("KERBEROS", 2 - session~direct))); s~close; if a == .nil then return .nil
  return a[a~items]~subWord(2)
/* the machine forgets what it was refused: klist purge -li 0x3e7 */
::method forgive; expose denied hostTicket; denied = .directory~new; hostTicket = ""
/* The password of a managed service account, for this machine: "OK key until old"
   or "NO why"; old is the password before, or "-". The machine keeps what it
   fetched, as Windows does in its secrets: so a service starts again when no
   writable controller answers. A clear no from a controller wipes that out.
   fresh: only what a controller says now */
::method managedKey
  expose kept
  use strict arg name, fresh = .false
  if \var("kept") then kept = .directory~new
  a = self~fetchKey(name); k = name~lower
  if a~word(1) = "OK" then kept[k] = a
  else if wordpos(a~word(2), "NO-DC SKEW") = 0 then kept~remove(k)
  else if \fresh, kept~hasIndex(k) then return kept[k]
  return a
/* The machine shows the ticket that it has; so a group into which it was put
   counts after the next one: klist purge -li 0x3e7, or a restart */
::method fetchKey private
  expose hostTicket
  use strict arg name
  if \var("hostTicket") then hostTicket = ""
  if hostTicket <> "" then if hostTicket~word(3) < self~time then hostTicket = ""
  if hostTicket = "" then do; parse value self~machineTicket with yes t; if yes <> "OK" then return "NO" t; hostTicket = t; end
  s = self~reach(88); if s == .nil then return "NO NO-DC"
  a = s~ask("GMSA" c2x(hostTicket) c2x(name)); s~close; if a == .nil then return "NO NO-DC"
  return a[a~items]~subWord(2)
/* a service under such an account starts: an Array of its password, until when
   it is good, the one before, and "OK ticket" or "NO why" of its sign-on. A
   read-only controller may still have the password of before */
::method managedStart
  use strict arg name
  parse value self~managedKey(name) with yes key until old
  if yes <> "OK" then return .array~of("-", "", "-", "NO" word("52e NO-KEY", 1 + (wordpos(key, "NO-DC SKEW") > 0)))
  r = self~vouch(name, key); if r~word(1) <> "OK", r~word(2) = "52e", old <> "-" then do; r2 = self~vouch(name, old); if r2~word(1) = "OK" then r = r2; end
  return .array~of(key, until, old, r)
/* is that the name of such an account, and not of this computer? */
::method isManaged
  expose computer
  use strict arg name
  return name~right(1) = "$" & \name~caselessEquals(computer"$")
/* his own ticket, when this server is trusted for every service; or "" */
::method forwarded
  expose session
  if session == .nil then return ""; if \session~network | session~evidence = "" then return ""
  if session~borrowed = "" then do; a = self~forHim("FORWARD"); if a \== .nil then if a~word(1) = "OK" then session~borrowed = x2c(a~word(2)); end
  return session~borrowed
::method logoff
  expose session log
  use strict arg orderly = .true                 /* .false: the power went */
  if orderly, log \== .nil, session \== .nil then log~left(session~user, session~seat)
  session = .nil
/* the machine joins: an account for it, and a secret that both know */
::method join
  expose net dnsName computer machineKey session
  use strict arg domain, user, password
  dnsName = domain~lower; machineKey = ""
  r = self~logon(user, password)
  if r~code <> "OK" then return r
  /* a new account needs a controller that can be written */
  link = "NO-DC"
  do line over self~found(.array~of("_ldap._tcp.dc._msdcs."))
    link = self~directory(9389, line~word(1)); if \link~isA(.String) then leave
  end
  if link~isA(.String) then return .AdLogon~new("NO-DC", user)
  base = "DC=" || dnsName~changestr(".", ",DC=")
  secret = "Machine-1" || .DirectoryCanonical~hash(computer || ":" || self~time)~left(40)
  a = .LdapAttributeSet~new
  a~add("objectClass", "computer"); a~put("sAMAccountName", computer || "$"); a~put("unicodePwd", secret)
  a~put("ipAddress", net~endpoint~ipAddress); a~put("dNSHostName", computer~lower || "." || dnsName)
  done = link~add(.LdapEntry~new("CN=" || computer || ",CN=Computers," || base, a))
  link~unbind
  if \done~ok then return .AdLogon~new("JOIN" done~detail, user)
  machineKey = .AdDomain~keyOf(dnsName, secret)
  return r
/* does the machine's secret still fit? */
::method trusted
  expose machineKey computer
  if machineKey = "" then return "NOT-JOINED"
  parse value self~prove(computer || "$", machineKey) with yes code
  if yes = "OK" then return "OK"
  return code
/* is this the name of a server or of a domain somewhere else? Its domain, or "" */
::method elsewhere
  expose dnsName
  use strict arg server
  parse lower var server low ":"; low = low~strip("T", "."); if low~pos(".") = 0 | low = dnsName then return ""
  if self~net~lookup("_ldap._tcp.dc._msdcs."low, "SRV")~isA(.Array) then return low
  parse var low . "." rest; if rest~pos(".") = 0 | rest = dnsName then return ""
  if self~net~lookup("_ldap._tcp.dc._msdcs."rest, "SRV")~isA(.Array) then return rest
  return ""
/* the addresses of the controllers of another domain */
::method peersOf
  use strict arg dns
  out = .array~new; rows = self~net~lookup("_ldap._tcp.dc._msdcs."dns, "SRV"); if rows~isA(.String) then return out
  do row over rows~sort; ip = self~net~lookup(row~word(4)); if ip~isA(.Array) then out~append(ip[1]); end
  return out
/* a ticket of another domain, from its own controller: "OK ticket" or "NO why" */
::method ticketAt
  expose computer
  use strict arg ip, user, key
  s = self~net~open(ip, 88); if s~isA(.String) then return "NO NO-DC"
  now = self~time; a = s~ask("AS" c2x(user) now .DirectoryCanonical~hash(key || ":" || now) computer); s~close
  if a == .nil then return "NO NO-DC"
  return a[1]~subWord(2)
/* one line to the RPC port of a controller, by address */
::method askAt
  use strict arg ip, line
  s = self~net~open(ip, 49667); if s~isA(.String) then return .nil
  a = s~ask(line); s~close; return a
/* an LDAP client of the estate, bound with the ticket; or a word */
::method directory
  expose session dnsName stored
  use strict arg port = 9389, server = ""
  if session == .nil then return "NOT-LOGGED-ON"
  ticket = session~ticket; if session~network then do; ticket = self~forwarded; if ticket = "" then return "NO-DC"; end      /* the second hop */
  if ticket = "" then return "NO-TICKET"
  parse var server server ":" gc; if gc = 3268 then port = 3268
  there = ""; if server <> "" then there = self~elsewhere(server)
  if there = "" then s = self~reach(port, server)
  else do
    /* the other domain gives a ticket of its own, if it trusts ours */
    if self~spent then return "NO-TICKET"
    s = .nil; account = self~accountOf(session~user); if \stored~hasIndex(account) then return "NO-TICKET"
    name = account"@"dnsName; if session~guest then name = session~user
    do ip over self~peersOf(there)
      parse value self~ticketAt(ip, name, stored[account]) with yes ticket
      if yes <> "OK" then do; if ticket = "NO-DC" then iterate; return "TICKET-EXPIRED"; end
      s = self~net~open(ip, port); if s~isA(.String) then s = .nil; else leave
    end
  end
  if s == .nil then return "NO-DC"
  c = .AdLdapClient~new(s, port)
  r = c~connect
  if \r~ok then return "NO-DC"
  r = c~bind("TICKET", ticket)
  if \r~ok then do
    s~close
    if r~code = "LDAP_RESULT_49" then return "TICKET-EXPIRED"
    return "NO-DC"
  end
  return c

/* back to a frozen state; stored credentials are kept, as a disk keeps them */
::method recall
  expose dnsName machineKey skew session controller
  use strict arg f
  dnsName = f[1]; machineKey = f[2]; skew = f[3]; session = f[4]; controller = f[5]
::method whereabouts
  expose lastSite near lookedAt synced
  if arg() = 1 then do; use arg f; lastSite = f[1]; near = f[2]; lookedAt = f[3]; synced = f[4]; return f; end
  return .array~of(lastSite, near, lookedAt, synced)

/* the estate's LDAP client; only the moment of sending and waiting differs */
::class AdLdapClient subclass LdapWireClient public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-31"
::method init
  expose stream
  use strict arg stream, port
  self~init:super("virtual", port, .AdStreamProvider~new(stream), "ad")
/* a filter that is no filter: sent as it is, the estate's client raises an
   error; Windows gives a number. A bracket in a value has to be written \28, so "((" is wrong */
::method search
  use strict arg base, scope = "SUB", filter = "(objectClass=*)", wanted = .nil
  if filter~pos("((") > 0 then return .DirectoryResult~failure("LDAP_RESULT_87", filter)
  if \.LdapFilter~parse(filter)~ok then return .DirectoryResult~failure("LDAP_RESULT_87", filter)
  return self~search:super(base, scope, filter, wanted)
::method readForMessage private
  expose stream
  use strict arg messageId
  stream~settle
  return self~readForMessage:super(messageId)
::method unbind
  expose stream
  self~unbind:super
  stream~leave

::class AdStreamProvider public
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-28"
::method init
  expose stream
  use strict arg stream
::method sender
  expose stream
  use strict arg name
  return stream

::requires "AdNet.cls"
::requires "AdDomain.cls"
::requires "src/LdapWireClient.cls"
::requires "src/LdapBer.cls"
