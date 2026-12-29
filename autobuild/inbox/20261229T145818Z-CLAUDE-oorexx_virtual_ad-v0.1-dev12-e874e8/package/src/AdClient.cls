/* AdClient.cls - a domain member's side: find a controller, log on, talk to
   the directory. It needs an AdNet, that is, any machine on the switch.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::options digits 20

::class AdLogon public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-29"
::attribute code get                         /* OK, CACHED, or why not */
::attribute text get                         /* what the logon screen shows */
::attribute user get
::attribute ticket get
::attribute controller get
::attribute ok get
::attribute guest                            /* somebody of another domain */
::method init
  expose code user ticket controller ok text
  use strict arg code, user, ticket = "", controller = ""
  ok = code = "OK" | code = "CACHED"; guest = .false
  select
    when code = "OK" then text = "Signed in as" user "by" controller
    when code = "CACHED" then text = "Signed in as" user "with stored credentials. No domain controller answered."
    when code = "NO-DC" then text = "We can't sign you in with this credential because your domain isn't available."
    when code = "SKEW" then text = "There is a time and/or date difference between the client and server."
    when code = "DENIED" then text = "The sign-in method you're trying to use isn't allowed. For more info, contact your network administrator."
    when code = "TRUST" then text = "The trust relationship between this workstation and the primary domain failed."
    when code = "NO-PEER" then text = "There are currently no logon servers available to service the logon request."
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
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-29"
::attribute net get
::attribute dnsName get
::attribute computer get
::attribute site
::attribute skew
::attribute session get                      /* the AdLogon in force */
::attribute machineKey
::attribute controller                       /* the controller in use, "name ip" */
::attribute visiting                         /* another domain, while a cmdlet works there */
::attribute agent                            /* Group Policy of this machine, or .nil */
::method init
  expose net clock computer dnsName site skew session machineKey controller stored agent recent homes visiting
  agent = .nil; recent = .array~new; homes = .directory~new; visiting = ""
  use strict arg net, clock, computer, site = "Default-First-Site-Name"
  dnsName = ""; skew = 0; session = .nil; machineKey = ""; controller = ""; stored = .directory~new
::method time
  expose clock skew
  return clock~now + skew
/* "name ip" of each controller that DNS knows, the own site first */
::method discover
  expose net dnsName site
  out = .array~new
  do owner over .array~of("_ldap._tcp." || site || "._sites.dc._msdcs.", "_ldap._tcp.dc._msdcs.")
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
  expose net controller
  use strict arg port, server = ""
  if server <> "" then do
    parse var server name "."
    do line over self~discover
      if line~word(1)~caselessEquals(name) then do
        s = net~open(line~word(2), port)
        if s~isA(.String) then return .nil
        return s
      end
    end
    return .nil
  end
  if controller <> "" then do
    s = net~open(controller~word(2), port)
    if \s~isA(.String) then return s
  end
  tried = controller
  do line over self~discover
    if line = tried then iterate
    s = net~open(line~word(2), port)
    if \s~isA(.String) then do; controller = line; return s; end
  end
  return .nil
::method prove private
  expose dnsName computer
  use strict arg name, key
  s = self~reach(88)
  if s == .nil then return "NO NO-DC"
  now = self~time
  a = s~ask("AS" c2x(name) now .DirectoryCanonical~hash(key || ":" || now) computer); s~close
  if a == .nil then return "NO NO-DC"
  return a[1]~subWord(2)
/* "OK ticket" for the machine itself, or "NO why" */
::method machineTicket
  expose machineKey computer
  return self~prove(computer || "$", machineKey)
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
  return at \== .nil & recent~items - at < n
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
  expose dnsName session machineKey controller stored computer agent recent
  use strict arg user, password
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
    if yes = "OK" | (rest = "NO-DC" & self~remembered(account, key)) then if agent~forbids(account, told) <> "" then return .AdLogon~new("DENIED", user)
  end
  if yes = "OK" then do
    session = .AdLogon~new("OK", user, rest, controller~word(1))
    stored[account] = key
    at = recent~index(account); if at \== .nil then recent~delete(at)
    recent~append(account)
  end
  else do
    if rest = "NO-DC", self~remembered(account, key) then rest = "CACHED"
    r = .AdLogon~new(rest, user)
    if \r~ok then return r
    session = r
  end
  session~guest = foreign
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
  user = session~user; account = self~accountOf(user); was = session~guest
  yes = "NO"; if stored~hasIndex(account) then parse value self~prove(user, stored[account]) with yes ticket
  if yes = "OK" then session = .AdLogon~new("OK", user, ticket, self~controller~word(1))
  else session = .AdLogon~new(session~code, user, "", session~controller)
  session~guest = was
  return .true
::method logoff
  expose session
  session = .nil
/* the machine joins: an account for it, and a secret that both know */
::method join
  expose net dnsName computer machineKey session
  use strict arg domain, user, password
  dnsName = domain~lower; machineKey = ""
  r = self~logon(user, password)
  if r~code <> "OK" then return r
  link = self~directory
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
  low = server~lower~strip("T", "."); if low~pos(".") = 0 | low = dnsName | low~right(dnsName~length + 1) = "."dnsName then return ""
  if self~net~lookup("_ldap._tcp.dc._msdcs."low, "SRV")~isA(.Array) then return low
  parse var low . "." rest; if rest~pos(".") = 0 then return ""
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
  if session~ticket = "" then return "NO-TICKET"
  ticket = session~ticket; there = ""; if server <> "" then there = self~elsewhere(server)
  if there = "" then s = self~reach(port, server)
  else do
    /* the other domain gives a ticket of its own, if it trusts ours */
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

/* the estate's LDAP client; only the moment of sending and waiting differs */
::class AdLdapClient subclass LdapWireClient public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-28"
::method init
  expose stream
  use strict arg stream, port
  self~init:super("virtual", port, .AdStreamProvider~new(stream), "ad")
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
::constant module_version "0.1-dev12"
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
