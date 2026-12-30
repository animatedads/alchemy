/* As400Imap.cls - the office mail for mail programs, over IMAP and TLS.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The protocol, the parts of a message and the search are oorexx_imap v0.1-dev23 (ChatGPT, Claude); TLS is oorexx_smtp_secure_stack.
 * Here are the mailboxes, made of the mail log of the office, and a driver that never waits: the wheel has other servers to turn.
 * The rule of the estate's mail holds: INBOX is signed, INBOX-UNSIGNED is not, and no command of a client puts a mail into either. */
::requires "As400Core.cls"
::requires "As400Server.cls"
::requires "As400Office.cls"
::requires "As400Tls.cls"
::requires "ImapServer.cls"
::requires "src/SecureSocketOpenSslServer.cls"

/* ---- a mail of the office as a message of the internet ---- */
::class As400ImapMessage public subclass ImapServerMessage
::method init
  expose office record user text
  use strict arg office, record, user, flags
  text = .nil; self~init:super(record[2] + 0, "", flags, as400ImapDate(record[6]))
::method bytes
  expose office record user text
  if text == .nil then text = office~asMessage(record, user); return text
::method release
  expose text
  text = .nil; self~release:super

/* ---- the mailboxes of one user, for one connection ---- */
::class As400ImapBoxes public subclass ImapMailboxProvider
::constant NAMES "INBOX INBOX-UNSIGNED Sent Drafts"
::method init
  expose office job user chosen marks pending cursors modes seenAt
  use strict arg office, job
  user = job~userName; chosen = .directory~new; marks = .directory~new; pending = .directory~new; cursors = .directory~new; modes = .directory~new; seenAt = -1
::method capabilities
  return .array~of("NAMESPACE", "IDLE", "UIDPLUS")
::method supportsImplicitSeen
  return .true
::method namespace
  return .ImapServerResult~success(.ImapServerNamespace~new("", "/"))
::method nameOf private                    /* as it is written here, or "" */
  use strict arg name
  do n over self~NAMES~makeArray(" "); if n~caselessEquals(name~strip) then return n; end; return ""
::method listMailboxes
  use strict arg reference = "", pattern = "*", subscribedOnly = .false
  out = .array~new; p = (reference || pattern)~upper
  do n over self~NAMES~makeArray(" "); if \as400Fits(n~upper, p) then iterate
    a = "\NoInferiors"; role = "SIGNED_INBOX"; if n == "INBOX-UNSIGNED" then role = "UNSIGNED_INBOX"; if n == "Sent" then do; a = a "\Sent"; role = "SENT"; end; if n == "Drafts" then do; a = a "\Drafts"; role = "DRAFTS"; end
    out~append(.ImapServerMailboxDescriptor~new(n, "/", a, role, .true, .true)); end
  return out
::method subscribeMailbox
  use strict arg name
  if self~nameOf(name) == "" then return .ImapServerResult~failure("NO_SUCH_MAILBOX"); return .ImapServerResult~success(.true)
::method records private                   /* of a mailbox, the oldest first: number -> record, and the numbers in order */
  expose office user
  use strict arg name
  d = .directory~new; o = .array~new
  do r over office~mailOf(user)
    select case name
      when "INBOX" then yes = r[3] == "SIGNED" & wordPos(r[4], "Sent Draft") = 0
      when "INBOX-UNSIGNED" then yes = r[3] == "UNSIGNED"
      when "Sent" then yes = r[4] == "Sent"
      otherwise yes = r[4] == "Draft"
    end
    if yes then do; d[r[2]] = r; o~append(r[2]); end
  end
  o~sort; return .array~of(d, o)
::method flagsOf private
  expose marks
  use strict arg r
  f = .array~new; if r[4] \== "Unread" then f~append("\Seen"); if r[4] == "Draft" then f~append("\Draft"); m = marks[r[2]]; if m \== .nil then do x over m; if \f~hasItem(x) then f~append(x); end; f~sort; return f
::method now private                       /* .Array of .Array(number, flags as text) */
  use strict arg name
  x = self~records(name); out = .array~new; do n over x[2]; out~append(.array~of(n, self~flagsOf(x[1][n])~toString("L", " "))); end; return out
::method describe private
  expose office
  use strict arg name, list, readOnly
  unseen = 0; first = 0; do i = 1 to list~items; if list[i][2]~wordPos("\Seen") = 0 then do; unseen += 1; if first = 0 then first = i; end; end
  all = "\Answered \Deleted \Draft \Flagged \Seen"; kept = "\Seen"; if readOnly then kept = ""
  return .ImapServerMailboxSnapshot~new(name, list~items, 0, unseen, first, office~validity, office~highest + 1, "", office~changes, readOnly, all, kept)
::method status
  use strict arg name
  n = self~nameOf(name); if n == "" then return .ImapServerResult~failure("NO_SUCH_MAILBOX"); return .ImapServerResult~success(self~describe(n, self~now(n), .false))
::method select
  expose chosen pending cursors modes seenAt office
  use strict arg name, readOnly = .false
  n = self~nameOf(name); if n == "" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  if pending~hasIndex(n) then chosen[n] = pending~remove(n); else do; chosen[n] = self~now(n); cursors[n] = 0; end
  modes[n] = readOnly == .true; return .ImapServerResult~success(self~describe(n, chosen[n], modes[n]))
::method close
  expose chosen pending cursors modes
  use strict arg name, expunge = .false, origin = ""
  n = self~nameOf(name); if \chosen~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  if expunge then do; r = self~expungeMessages(n, .nil, origin); if \r~ok then return r; end
  chosen~remove(n); pending~remove(n); cursors~remove(n); modes~remove(n); return .ImapServerResult~success(.true)
/* a set as 1:3,7,* -> .Array of .Array(sequence, number), or .nil when it is none */
::method pairs private
  expose chosen
  use strict arg name, spec, byUid
  list = chosen[name]; most = list~items; if byUid & most > 0 then most = list[most][1] + 0; ranges = .array~new; if spec == "" | spec~right(1) == "," | spec~left(1) == "," then return .nil
  do x over spec~makeArray(",")
    parse var x a ":" b; if x~pos(":") = 0 then b = a; if a == "*" then a = most; if b == "*" then b = most
    if a == "" | b == "" then return .nil; if a~verify("0123456789") + b~verify("0123456789") > 0 | a~length > 10 | b~length > 10 then return .nil; ranges~append(.array~of(min(a, b), max(a, b)))
  end
  out = .array~new; do i = 1 to list~items; v = i; if byUid then v = list[i][1] + 0; do r over ranges; if v >= r[1] & v <= r[2] then do; out~append(.array~of(i, list[i][1])); leave; end; end; end; return out
::method fetchMessages
  expose office user chosen
  use strict arg name, spec, byUid = .false
  n = self~nameOf(name); if \chosen~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED"); p = self~pairs(n, spec, byUid); if p == .nil then return .ImapServerResult~failure("INVALID_MESSAGE_SET")
  d = self~records(n)[1]; out = .array~new; do x over p; r = d[x[2]]; if r \== .nil then out~append(.array~of(x[1], .As400ImapMessage~new(office, r, user, self~flagsOf(r)))); end; return .ImapServerResult~success(out)
::method storeFlags
  expose office job chosen modes marks
  use strict arg name, spec, byUid, how, flags, origin = ""
  n = self~nameOf(name); if \chosen~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED"); if modes[n] then return .ImapServerResult~failure("MAILBOX_PROVIDER_READ_ONLY")
  want = .array~new; do f over flags; k = 0; do x over .array~of("\Answered", "\Deleted", "\Draft", "\Flagged", "\Seen"); if x~caselessEquals(f) then do; if \want~hasItem(x) then want~append(x); k = 1; end; end; if k = 0 then return .ImapServerResult~failure("INVALID_SYSTEM_FLAG"); end
  p = self~pairs(n, spec, byUid); if p == .nil then return .ImapServerResult~failure("INVALID_MESSAGE_SET"); d = self~records(n)[1]; out = .array~new
  do x over p
    r = d[x[2]]; if r == .nil then iterate; has = self~flagsOf(r)
    if how == "FLAGS" then has = want~copy; else do f over want; at = has~index(f); if how == "+FLAGS" then do; if at == .nil then has~append(f); end; else if at \== .nil then has~delete(at); end
    seen = has~hasItem("\Seen"); if seen & r[4] == "Unread" then do; r = r~copy; office~opened(job, r); end; else if \seen & r[4] == "Opened" then do; r = r~copy; office~unopened(r); end
    m = .array~new; do f over has; if f \== "\Seen" then m~append(f); end; marks[r[2]] = m; has = self~flagsOf(r); chosen[n][x[1]][2] = has~toString("L", " "); out~append(.array~of(x[1], .ImapServerMessage~new(r[2] + 0, "", has)))
  end
  return .ImapServerResult~success(out)
::method expungeMessages
  expose office user chosen modes marks
  use strict arg name, uids = .nil, origin = ""
  n = self~nameOf(name); if \chosen~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED"); if modes[n] then return .ImapServerResult~failure("MAILBOX_PROVIDER_READ_ONLY")
  spec = "1:*"; if uids \== .nil then spec = uids~wire; p = self~pairs(n, spec, .true); if p == .nil then return .ImapServerResult~failure("INVALID_UID_SET"); d = self~records(n)[1]; out = .array~new
  do x over p; m = marks[x[2]]; if m == .nil then iterate; if \m~hasItem("\Deleted") then iterate; if d[x[2]] \== .nil then office~drop(user, x[2]); marks~remove(x[2]); out~append(x); end
  do i = out~items to 1 by -1; chosen[n]~delete(out[i][1]); end; return .ImapServerResult~success(out)
::method searchMessages                    /* the server searches in what fetchMessages gives */
  use strict arg name, criteria, byUid = .false
  return .ImapServerResult~failure("SEARCH_CRITERIA_UNSUPPORTED")
/* what is new since the client was told last */
::method hasChanges
  expose office seenAt
  use strict arg name
  return seenAt \= office~changes
::method currentChangeCursor
  expose cursors
  use strict arg name = ""
  n = self~nameOf(name); if \cursors~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED"); return .ImapServerResult~success(cursors[n])
::method changesSince
  expose office chosen pending cursors seenAt
  use strict arg name, cursor, limit = 256
  n = self~nameOf(name); if \chosen~hasIndex(n) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED"); seenAt = office~changes; old = chosen[n]; new = self~now(n); e = .array~new; next = cursors[n]
  at = .directory~new; do i = 1 to new~items; at[new[i][1]] = i; end; was = .directory~new; do x over old; was[x[1]] = x[2]; end
  do i = old~items to 1 by -1; if \at~hasIndex(old[i][1]) then do; next += 1; e~append(.ImapMailboxChange~new(next, n, "EXPUNGE", office~changes, i, old[i][1] + 0, new~items)); end; end
  more = 0; do x over new; if \was~hasIndex(x[1]) then more += 1; end; if more > 0 then do; next += 1; e~append(.ImapMailboxChange~new(next, n, "EXISTS", office~changes, 0, 0, new~items)); end
  do i = 1 to new~items; f = was[new[i][1]]; if f == .nil then iterate; if f \== new[i][2] then do; next += 1; e~append(.ImapMailboxChange~new(next, n, "FLAGS", office~changes, i, new[i][1] + 0, new~items, new[i][2]~makeArray(" "))); end; end
  pending[n] = new; cursors[n] = next; return .ImapServerResult~success(.ImapMailboxChangeBatch~new(next, e))

/* everybody sees his own mail; nobody puts mail into a mailbox, and there are no folders of one's own */
::class As400ImapRights public subclass ImapMailboxAuthority
::method authorize
  use strict arg who, action, name = "", context = .nil
  if wordPos(action, "IMAP_APPEND IMAP_COPY IMAP_MOVE IMAP_CREATE IMAP_DELETE IMAP_RENAME_SOURCE IMAP_RENAME_DESTINATION") > 0 | action~abbrev("IMAP_COPY") | action~abbrev("IMAP_MOVE") then return .ImapServerResult~failure("DENIED"); return .ImapServerResult~success(.true)

/* the door of one connection */
::class As400ImapDoor public subclass ImapAuthenticationProvider
::method init
  expose server peer
  use strict arg server, peer
::method mechanisms
  return .array~of("LOGIN", "PLAIN")
::method authenticateLogin
  expose server peer
  use strict arg name, password, session
  u = server~login(peer, name, password); if u == .nil then return .ImapServerResult~failure("AUTHENTICATION_FAILED"); return .ImapServerResult~success(.ImapServerIdentity~new(u~name, "PASSWORD", "ALCHEMYOS4"))
::method mailboxProviderFor
  expose server peer
  use strict arg identity
  return .As400ImapBoxes~new(server~system~office, peer~job)
::method endSession
  return .true

/* ---- a talk: bytes in, bytes out, nothing waits ---- */
::class As400ImapTalk public inherit As400Module
::constant LONGEST 65536
::attribute session get
::attribute ending get                       /* it is to be ended, and why; "" */
::method init
  expose session buffer part mode need ending tag literals
  use strict arg session
  buffer = .MutableBuffer~new; part = ""; mode = "LINE"; need = 0; ending = ""; tag = ""; literals = 0; ignore = session~setIdleTransportCapable(.true)
::method greeting
  expose session
  return session~greeting || "0D0A"x
::method heard                             /* -> .Array of what is to be sent, piece by piece */
  expose session buffer part mode need ending tag literals
  use strict arg bytes
  buffer~append(bytes); out = .array~new
  do while ending == ""
    if mode == "LITERAL" then do
      if buffer~length < need then leave; t = buffer~substr(1, need); buffer~delete(1, need); mode = "LINE"
      if t~verify("000D0A"x, "M") > 0 then do; out~append("* BYE a string of that kind is not taken here"||"0D0A"x); ending = "a literal with line ends"; leave; end
      part = part'"'t~changeStr("\", "\\")~changeStr('"', '\"')'"'; iterate
    end
    e = buffer~pos("0A"x); if e = 0 then do; if buffer~length > self~LONGEST then do; out~append("* BYE a line without an end"||"0D0A"x); ending = "its line does not end"; end; leave; end
    line = buffer~substr(1, e - 1)~strip("T", "0D"x); buffer~delete(1, e)
    select case mode
      when "PLAIN" then do; mode = "LINE"; out~append(session~processAuthenticatePlain(tag, line)~wire); iterate; end
      when "IDLE" then do; mode = "LINE"; if line~strip~upper == "DONE" then r = session~finishIdle; else r = session~abortIdle("expected DONE"); out~append(r~wire); iterate; end
      otherwise nop
    end
    line = part || line; part = ""; verb = line~word(2)~upper
    p = line~lastPos("{"); if p > 0 & line~right(1) == "}" then do
      n = line~substr(p + 1, line~length - p - 1); now = n~right(1) == "+"; if now then n = n~left(n~length - 1)
      if n \== "" & n~verify("0123456789") = 0 then do
        if verb == "APPEND" then do; a = session~preflightAppend(.ImapServerParser~parseLine(line, self~LONGEST), min(2147483647, n~left(9)), 2147483647); out~append(a~wire); literals = 0; if now | a~status == "CONTINUE" then do; out~append("* BYE no mail is taken here"||"0D0A"x); ending = "it sent a mail that was not taken"; end; iterate; end
        literals += 1; if n~length > 5 | n > 8192 | literals > 16 then do; out~append("* BYE a string is too long"||"0D0A"x); ending = "its literal is too long"; leave; end
        need = n + 0; mode = "LITERAL"; part = line~left(p - 1); if \now then out~append("+ OK"||"0D0A"x); iterate
      end
    end
    literals = 0
    if verb == "IDLE" then do; r = session~processIdleStart(.ImapServerParser~parseLine(line, self~LONGEST)); if r~status == "CONTINUE" then mode = "IDLE"; out~append(r~wire); iterate; end
    if verb == "AUTHENTICATE" then do; c = .ImapServerParser~parseLine(line, self~LONGEST); if c~ok then if c~args~items = 1 then do; r = session~processAuthenticateStart(c); if r~status == "CONTINUE" then do; mode = "PLAIN"; tag = c~tag; end; out~append(r~wire); iterate; end; end
    r = session~processLineWithLiteral(line, .nil)
    if r~source \== .nil then do; s = r~source; b = .MutableBuffer~new; do forever; x = s~next; if x == .nil then leave; b~append(x); if b~length > 65536 then do; out~append(b~string); b = .MutableBuffer~new; end; end; r~source = .nil; if s~failed then b~append(r~lost); else b~append(r~wire); out~append(b~string); end
    else out~append(r~wire)
    if r~closeConnection then ending = "it signed off"
  end
  return out
::method news                              /* while it waits in IDLE: what is to be sent, or "" */
  expose session ending mode
  if mode \== "IDLE" then return ""; r = session~pollSelectedChanges; if \r~ok then do; ending = "its mailbox has gone"; return "* BYE the mailbox cannot be read"||"0D0A"x; end
  t = ""; do l over r~value; t = t || l || "0D0A"x; end; return t

::class As400ImapPeer public subclass As400Peer
::attribute tls
::attribute talk
::attribute tries
::method init
  use strict arg socket, place, from
  self~init:super(socket, place, from); self~tls = .nil; self~talk = .nil; self~tries = 0
::method greeting                          /* comes when TLS is there */
  return ""
::method left
  if self~talk \== .nil then ignore = self~talk~session~disconnect; if self~tls \== .nil then self~tls~close; self~tls = .nil
  if self~job \== .nil then do; j = self~job; self~job = .nil; j~end; j~system~jobs~removeItem(j); end

::class As400ImapServer public subclass As400Server
::constant NAME "IMAPD"
::constant SERVES "*IMAP"
::constant WIREPORT 993
::attribute certificate get                /* the file that a client is given as its CA */
::method init
  expose context files certificate
  use strict arg system, authenticator, port = 1993, files = .nil
  self~init:super(system, authenticator, port); context = .nil; certificate = ""
::method started
  self~ready
::method ready private                     /* the certificate, and TLS with it */
  expose context files certificate
  if context \== .nil then return
  if files == .nil then files = as400Certificate(self~system~root"/tls"); certificate = files[1]
  c = .SecureSocketServerConfig~new; c~certificateFile = files[1]; c~privateKeyFile = files[2]; c~bridgeDirectory = .File~new(.SecureSocketServerContext~package~name)~absoluteFile~parentFile~parent"/bridge"; c~readTimeout = 1; c~writeTimeout = 5; context = .SecureSocketServerContext~new(c)
::method patience                          /* half a minute until it is let in; then half an hour, as RFC 3501 wants it */
  use strict arg p
  if p~job == .nil then return 30; return 1860
::method newPeer
  expose context
  use strict arg socket, place, from
  self~ready; p = .As400ImapPeer~new(socket, place, from); p~device = "IMAP"; p~tls = context~newSession(socket); p~tls~readTimeout = 0; return p
::method talkFor                           /* what a test needs, too */
  use strict arg p
  return .As400ImapTalk~new(.ImapServerSession~new(.As400ImapDoor~new(self, p), .ImapMailboxProvider~new, .As400ImapRights~new, .true, 65536))
::method hear
  use strict arg p, from
  if p~talk == .nil then do                                                      /* the hello of TLS goes on as long as our greeting does not get through */
    t = self~talkFor(p); if p~tls~writeAll(t~greeting) then p~talk = t; else do; p~tries += 1; if p~tries > 40 | p~tls~lastError~pos("timeout") = 0 then self~drop(p, "it does not speak TLS"); return; end
  end
  do while p~tls \== .nil; if p~tls~poll(0) \= 1 then return; b = p~tls~read; if b == .nil | b == "" then do; self~drop(p, "it hung up"); return; end
    do x over p~talk~heard(b); if \p~tls~writeAll(x) then do; self~drop(p, "it does not read"); return; end; end
    if p~talk~ending \== "" then do; self~drop(p, p~talk~ending); return; end; if p~misses >= 5 then do; ignore = p~tls~writeAll("* BYE five sign ons were refused"||"0D0A"x); self~drop(p, "five sign ons were refused"); return; end
  end
::method tick
  do p over self~peers~copy; if p~talk == .nil then iterate; t = p~talk~news; if t \== "" then if \p~tls~writeAll(t) then do; self~drop(p, "it does not read"); iterate; end; if p~talk~ending \== "" then self~drop(p, p~talk~ending); end
::method login                             /* a user, by his name or by his internet address -> the profile, or .nil */
  use strict arg p, name, password
  if name~pos("@") > 0 then do; do r over self~system~network~rows("QAOKDIR"); if r[4] \== "" & r[4]~caselessEquals(name) & r[3] \== "" then do; name = r[3]; leave; end; end; end
  u = self~known(p, name, password); if u == .nil then return .nil
  p~job = self~system~newJob("QTIMAP" || (self~peers~index(p) // 10000)~right(4, "0"), u); return u

/* ---- small things ---- */
::routine as400Fits                        /* a pattern of IMAP: * and % are any text; there are no levels here */
  use strict arg name, pattern
  p = pattern~verify("*%", "M"); if p = 0 then return name == pattern; if name~left(p - 1) \== pattern~left(p - 1) then return .false; rest = pattern~substr(p + 1)~strip("L", "*")
  do i = p to name~length + 1; if as400Fits(name~substr(i), rest) then return .true; end; return .false
