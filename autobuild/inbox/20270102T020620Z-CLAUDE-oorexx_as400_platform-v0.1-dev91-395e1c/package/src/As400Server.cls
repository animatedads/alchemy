/* As400Server.cls - a server: it listens at the active interfaces and has peers.  TN5250D and FTPD are this.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * One thread.  turn(servers, seconds) waits until a socket of any of them has something, and gives it to its server.  A program
 * that computes keeps the others waiting; a peer that does not read, or sends slowly, does not. */
::requires "As400Core.cls"
::requires "As400Network.cls"
::requires "As400Des.cls"
::requires "socket.cls"

::class As400Peer public inherit As400Module
::attribute socket get
::attribute place get                      /* the address it came to */
::attribute from get
::attribute device                         /* its name, "" before there is one */
::attribute since                          /* when it last did something */
::attribute misses                         /* sign ons that were refused */
::attribute job                            /* its job, or .nil */
::method init
  expose socket place from
  use strict arg socket, place, from
  self~since = time("F"); self~device = ""; self~misses = 0; self~job = .nil
::method sockets                           /* others that it waits for */
  return .array~new
::method idle                              /* seconds */
  numeric digits 20; return (time("F") - self~since) % 1000000          /* with 9 digits this was 0 or 1000 */
::method write
  expose socket
  use strict arg bytes, to = (self~socket)
  do while bytes~length > 0
    ready = to~select(.array~new, .array~of(to), .array~new, 5); if ready == .nil | ready = 0 then return .false
    n = to~send(bytes~left(min(4096, bytes~length))); if n < 1 then return .false; bytes = bytes~substr(n + 1)
  end
  return .true
::method left                              /* it is gone */
  return

::class As400Server public inherit As400Module
::constant MOST 20                         /* peers at a time */
::attribute system get
::attribute authenticator get
::attribute port get
::attribute peers get
::constant WIREPORT 0                      /* at a line of the laboratory */
::attribute places get                     /* address -> listening socket */
::method init
  expose system authenticator port peers places
  use strict arg system, authenticator, port
  if authenticator == .nil then call as400Escape "ALC0014", "A server needs somebody who checks passwords."
  peers = .array~new; places = .directory~new
::method open                              /* "" or why not */
  expose port places
  use strict arg address, wire = .nil
  if places~hasIndex(address) then return ""
  if wire \== .nil then do; places[address] = wire~stackOf(address)~door(self~WIREPORT); return ""; end
  s = .Socket~new; ignore = s~setOption("SO_REUSEADDR", 1)
  if s~bind(.InetAddress~new(address, port)) \== 0 then do; why = s~errno; s~close; return "port" port "cannot be had ("why")"; end
  if s~listen(5) \== 0 then do; why = s~errno; s~close; return "it cannot listen ("why")"; end
  places[address] = s; return ""
::method portAt                            /* the port where it listens at an address */
  expose port places
  use strict arg address
  p = places[address]; if p == .nil then return port; if p~hasMethod("HASNEWS") then return p~port; return port
::method close                             /* the address goes, and who came to it */
  expose places peers
  use strict arg address
  s = places~remove(address); if s \== .nil then ignore = s~close
  do p over peers~copy; if p~place == address then self~drop(p, "interface" address "is ended"); end
::method closeAll
  expose places
  do a over places~allIndexes; self~close(a); end
::method drop
  expose peers system
  use strict arg p, why
  if \peers~hasItem(p) then return
  peers~removeItem(p); ignore = p~socket~close; p~left; ignore = system~network~say(self~NAME": the connection" strip(p~device "from" p~from) "is gone:" why".")
::method tick                              /* after each turn */
  return
/* ---- the wheel ---- */
::method turn class                        /* wait for something to do, at most so long, and do it.  -> how much was done */
  use strict arg servers, seconds = 1
  reads = .array~new; whose = .array~new
  do v over servers
    do a over v~places~allIndexes; reads~append(v~places[a]); whose~append(.array~of(v, a)); end
    do p over v~peers; reads~append(p~socket); whose~append(.array~of(v, p)); do x over p~sockets; reads~append(x); whose~append(.array~of(v, p)); end; end
  end
  if servers~items > 0 then servers[1]~system~network~beat
  all = reads~copy; news = .array~new; reads = .array~new; do r over all; if \r~hasMethod("HASNEWS") then reads~append(r); else if r~hasNews then news~append(r); end      /* the laboratory's: nobody can wait for them */
  if news~items > 0 then seconds = 0
  if reads~items = 0 then do; if news~items = 0 then do; call SysSleep min(seconds, 0.2); return 0; end; end
  else if reads[1]~select(reads, .array~new, .array~new, seconds) == .nil then reads~empty
  reads~appendAll(news)
  done = 0
  do i = 1 to all~items
    if \reads~hasItem(all[i]) then iterate
    v = whose[i][1]; p = whose[i][2]; done += 1
    if p~isA(.String) then do; if v~places[p] == all[i] then v~welcome(all[i], p); end; else if v~peers~hasItem(p) then do; p~since = time("F"); v~serve(p, all[i]); end
  end
  do v over servers; do p over v~peers~copy; if p~idle > v~patience(p) then v~drop(p, "it did nothing for" p~idle "seconds"); end; end
  return done
::method welcome
  expose peers
  use strict arg listener, address
  s = listener~accept; if \s~hasMethod("GETPEERNAME") then return
  who = s~getPeerName; if who == .nil then from = "?"; else from = who~address
  if peers~items >= self~MOST then do; ignore = s~close; return; end
  p = self~newPeer(s, address, from); peers~append(p); if \p~write(p~greeting) then self~drop(p, "it does not read")
::method serve                             /* whatever it sends, it costs that peer only */
  use strict arg p, socket
  signal on syntax name broken
  self~hear(p, socket); return
broken:
  t = as400Caught(condition("O"))~string; self~drop(p, t~left(200)~strip~strip("T", "."))
/* user and password -> the profile, or .nil.  What is refused is told to the operator, not to the peer */
::method known
  expose system authenticator
  use strict arg p, user, password
  u = .nil; if user~length <= 10 then u = system~qsys~find(user, "*USRPRF")
  signal on syntax name nobody; why = ""; if u \== .nil then why = u~noEntry
  if u \== .nil & why == "" then if authenticator~check(user~upper, password) then do; p~misses = 0; return u; end      /* the password of one who cannot come in is told to nobody */
  signal off syntax
  p~misses += 1; ignore = system~network~say(self~NAME": user" user~upper~left(10)~strip~translate(copies("?", 32), xrange("00"x, "1F"x)) "from" p~from "was not let in.", word(why "CPF1107", 1), self~NAME":" as400Stranger(system, user) "from" p~from "was not let in.")
  return .nil
nobody:                                    /* not a miss: nobody could be asked */
  m = as400Caught(condition("O")); ignore = system~network~say(self~NAME":" m~text, m~id); return .nil

/* IMAP needs two packages of the estate more.  Without them this system has no such server, and all else works */
::routine as400ImapServer public
  use arg system, authenticator, port = 1993, files = .nil
  if SysSearchPath("REXX_PATH", "ImapServer.cls") == "" | SysSearchPath("REXX_PATH", "src/SecureSocketOpenSslServer.cls") == "" then return .nil
  return .context~package~loadPackage("As400Imap.cls")~findClass("As400ImapServer")~new(system, authenticator, port, files)

/* the three host servers, for IBM's driver.  Without the package with SHA-1 there are none, and all else works */
::routine as400HostServers public          /* -> .Array */
  use strict arg system, authenticator
  if SysSearchPath("REXX_PATH", "CryptoAuth.cls") == "" then return .array~new; p = .context~package~loadPackage("As400HostDatabase.cls"); h = p~findClass("As400HostServer")~package
  return .array~of(h~findClass("As400PortMapper")~new(system, authenticator), h~findClass("As400SignonServer")~new(system, authenticator), p~findClass("As400DatabaseServer")~new(system, authenticator))

/* one password for one run of a server, for whoever its starter gives it to */
::class As400RunPassword public inherit As400Module
::method string
  return "the password of this run"
::attribute text get
::method init
  expose text
  text = as400Unguessable(10, "ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
::method check
  expose text
  use strict arg user, password
  return password~upper == text
::method secretOf                          /* for a server that is given a proof of the password and not the password */
  expose text
  use strict arg user
  return text
/* The name that somebody typed stands in the history log only when it is one of ours: people type a password where the name belongs */
::routine as400Stranger public
  use strict arg system, user
  if user~length <= 10 then if system~qsys~find(user, "*USRPRF") \== .nil then return "user" user~upper~strip; return "a user who is not known here"
