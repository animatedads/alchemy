/* CornermanEgress.cls -- dev30: second opinions that reach the provider (outside=LIVE).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Sealed expectations: tests/outside/expected.txt OU01-OU17 (REQ-00014147).
 *
 *  CmEgressSettings   the config keys of outside=LIVE, checked.
 *  CmEgressResolver   one name lookup at a time (OU14).
 *  CmEgressConnector  a TCP connect with a time limit, for the API client's connector seam.
 *  CmEgress           runs the calls, each on an activity of its own, and keeps the outcomes until the
 *                     activity that owns the service collects them.  It never touches a database.
 *  CmOutsideCheck     the "outsidecheck" command: a TLS connection to each provider, and no request.
 *
 * The HTTPS client is packages/oorexx_api_client_v0.4.1 (ChatGPT), used and not changed: HTTP/1.1 only, no redirects.
 * This file is loaded only for outside=LIVE and outsidecheck, so a node without it loads no HTTPS client.
 *
 * Config keys:
 *   outside=LIVE
 *   outsideca       a PEM file: the CAs the providers' certificates may come from       (required)
 *   outsidetimeout  seconds for the connect and for each read or write, 5 to 600; default 180
 *   outsidecalls    calls at once, 1 to 32; default 8
 *   outsidebridge   the API client's bridge folder; default the one beside the loaded client
 */

::class CmEgressSettings public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2026-12-23"
::attribute problem get
::attribute ca get
::attribute timeout get
::attribute calls get
::attribute bridge get

::method init
  expose problem ca timeout calls bridge
  use strict arg cfg
  sep = .File~separator
  problem = ""
  ca = self~text(cfg~OUTSIDECA)
  timeout = self~text(cfg~OUTSIDETIMEOUT)
  if timeout == "" then timeout = 180
  calls = self~text(cfg~OUTSIDECALLS)
  if calls == "" then calls = 8
  bridge = self~text(cfg~OUTSIDEBRIDGE)
  if bridge == "" then bridge = .File~new(filespec("location", .ApiHttpsTransport~package~name) || ".." || sep || "bridge")~absolutePath
  select
    when ca == "" then problem = "OUTSIDE_CONFIG the config names no outsideca"
    when \.File~new(ca)~exists then problem = "OUTSIDE_CA_MISSING the outsideca file is not there"
    when \self~between(timeout, 5, 600) then problem = "OUTSIDE_CONFIG outsidetimeout must be 5 to 600 seconds"
    when \self~between(calls, 1, 32) then problem = "OUTSIDE_CONFIG outsidecalls must be 1 to 32"
    when \.File~new(bridge || sep || "openssl_tls_client.bridge.json")~exists then problem = "OUTSIDE_CONFIG the outsidebridge folder holds no TLS client bridge"
    otherwise nop
  end

::method text private
  use strict arg v
  if v == .nil then return ""
  return v~string~strip

::method between private
  use strict arg n, low, high
  if \datatype(n, "W") then return .false
  return n >= low & n <= high

::method clientConfig
  /* the API client's own config object for one call */
  expose ca timeout bridge
  c = .ApiHttpTransportConfig~new
  c~bridgeDirectory = bridge
  c~caFile = ca
  c~verifyPeer = .true
  c~readTimeout = timeout
  c~writeTimeout = timeout
  c~maxBodyBytes = 8388608
  c~userAgent = "Cornerman/" || self~module_version
  c~followRedirects = .false
  c~httpVersionPolicy = "HTTP1_ONLY"
  return c

/* ---------------------------------------------------------------------- */
::class CmEgressResolver public
/* SockGetHostByName keeps its answer in one static place (see CmPeerAddress), so two lookups at once can crash
   the process or swap addresses.  A class method is guarded: one runs at a time. */
::constant module_version "0.1-dev30"
::constant module_lastChanged "2026-12-23"
::method lookup class
  use strict arg host, port
  return .InetAddress~new(host, port)

/* ---------------------------------------------------------------------- */
::class CmEgressConnector subclass ApiSocketConnector public
::constant module_version "0.1-dev30"
::constant module_lastChanged "2026-12-23"
::attribute lastError get
::attribute connected get            /* .true once a TCP connection was made */

::method init
  expose seconds lastError connected
  use strict arg seconds
  lastError = ""
  connected = .false

::method connect
  /* the socket, non-blocking as the client wants it, or .nil */
  expose seconds lastError connected
  use strict arg url, config, request = .nil, session = .nil
  socket = .nil
  signal on any name failed
  target = .CmEgressResolver~lookup(url~host, url~port)
  socket = .Socket~new
  rc = socket~ioctl("FIONBIO", 1)
  rc = socket~connect(target)
  if rc < 0 then do
    if wordpos(socket~errno, "EINPROGRESS EWOULDBLOCK EAGAIN") = 0 then do
      lastError = "errno=" || socket~errno
      socket~close
      return .nil
    end
    ready = socket~select(.array~new, .array~of(socket), .array~new, min(seconds, 30))      /* seconds */
    if ready == .nil then ready = 0
    if ready < 1 then do
      lastError = "no connection in time"
      socket~close
      return .nil
    end
    if socket~getOption("SO_ERROR") \= 0 then do
      lastError = "refused or unreachable"
      socket~close
      return .nil
    end
  end
  connected = .true
  return socket
failed:
  signal off any
  lastError = "lookup or connect error"
  if socket \== .nil then socket~close
  return .nil

/* ---------------------------------------------------------------------- */
::class CmEgress public
/* The service side (the owner's activity) calls free, send, knows and collect.  The calls run elsewhere. */
::constant module_version "0.1-dev30"
::constant module_lastChanged "2026-12-23"
/* the client's codes that mean the request never left this node */
::constant BEFORE "CONNECT_FAILED TLS_HANDSHAKE_FAILED HTTPS_REQUIRED"

::attribute problem get

::method init
  expose settings running done problem
  use strict arg cfg
  settings = .CmEgressSettings~new(cfg)
  problem = settings~problem
  running = .set~new
  done = .queue~new

::method free
  /* is there room for one more call? */
  expose settings running
  return running~items < settings~calls

::method busy
  expose running done
  return running~items + done~items

::method knows
  /* is this call running, or finished and not yet collected? */
  expose running done
  use strict arg name
  if running~hasIndex(name) then return .true
  do o over done
    if o~NAME == name then return .true
  end
  return .false

::method send
  /* ticket: NAME TENANT QUOTE SHA PROVIDER URL HEADERS BODY.  The caller has already marked the quote DISPATCHED. */
  expose running
  use strict arg ticket
  if running~hasIndex(ticket~NAME) then return .false
  running~put(ticket~NAME)
  self~start("perform", ticket)
  return .true

::method collect
  /* the next outcome, or .nil */
  expose done
  if done~items = 0 then return .nil
  return done~pull

::method finish private
  expose running done
  use strict arg ticket, kind, code, status, body, ms
  o = .directory~new
  o~NAME = ticket~NAME
  o~TENANT = ticket~TENANT
  o~QUOTE = ticket~QUOTE
  o~SHA = ticket~SHA
  o~PROVIDER = ticket~PROVIDER
  o~KIND = kind                      /* ANSWERED, NOT_SENT or UNCERTAIN */
  o~CODE = code
  o~STATUS = status
  o~BODY = body
  o~MS = ms
  done~queue(o)
  running~remove(ticket~NAME)
  return

::method perform unguarded             /* started by send on an activity of its own */
  expose settings
  use strict arg ticket
  numeric digits 20
  t0 = .DateTime~new~fullDate
  transport = .nil
  given = .false                     /* .true from the moment the request may leave */
  connector = .CmEgressConnector~new(settings~timeout)
  signal on any name broke
  transport = .ApiHttpsTransport~new(settings~clientConfig, connector)
  request = .ApiRequest~new(ticket~QUOTE, "POST", ticket~URL, ticket~HEADERS, ticket~BODY)
  given = .true
  r = transport~execute(request)
  signal off any
  ticket~HEADERS = .nil
  self~closeQuietly(transport)
  ms = (.DateTime~new~fullDate - t0) % 1000
  select
    when r~errorCode == "" then self~finish(ticket, "ANSWERED", "", r~status, r~body, ms)
    when wordpos(r~errorCode, self~BEFORE) > 0 then self~finish(ticket, "NOT_SENT", r~errorCode, 0, "", ms)
    when \connector~connected then self~finish(ticket, "NOT_SENT", r~errorCode, 0, "", ms)
    otherwise self~finish(ticket, "UNCERTAIN", r~errorCode, 0, "", ms)
  end
  return
broke:
  signal off any
  ticket~HEADERS = .nil
  self~closeQuietly(transport)
  ms = (.DateTime~new~fullDate - t0) % 1000
  if given & connector~connected then self~finish(ticket, "UNCERTAIN", "EGRESS_ERROR", 0, "", ms)
  else self~finish(ticket, "NOT_SENT", "EGRESS_ERROR", 0, "", ms)
  return

::method closeQuietly private unguarded
  use strict arg transport
  signal on any name shut
  if transport \== .nil then transport~close
shut:
  return

/* ---------------------------------------------------------------------- */
::class CmOutsideCheck public
/* One TLS connection to each provider, with the certificate check.  No request, no key. */
::constant module_version "0.1-dev30"
::constant module_lastChanged "2026-12-23"

::method run class
  /* an array of lines; each starts PASS or FAIL */
  use strict arg cfg
  settings = .CmEgressSettings~new(cfg)
  if settings~problem \== "" then return .array~of("FAIL config" settings~problem)
  folder = cfg~SERVICEPKG
  if folder~right(1) \== .File~separator then folder = folder || .File~separator
  providers = .ShProviders~new~load(folder || "providers.src")
  out = .array~new
  do id over providers~order
    out~append(self~one(settings, id, providers~provider(id)~URL))
  end
  if out~items = 0 then out~append("FAIL config OUTSIDE_NO_PROVIDERS")
  return out

::method one class private
  use strict arg settings, id, target
  context = .nil
  session = .nil
  socket = .nil
  line = "FAIL" id "CHECK_ERROR"
  signal on any name shut
  url = .ApiUrl~new(target)
  config = settings~clientConfig
  context = .ApiTlsClientContext~new(config~validate)
  socket = .CmEgressConnector~new(settings~timeout)~connect(url, config)
  if socket == .nil then do
    line = "FAIL" id "CONNECT_FAILED"
    signal shut
  end
  session = .ApiTlsClientSession~new(context, socket, url~host, config)
  if session~handshake then line = "PASS" id session~protocol
  else line = "FAIL" id "TLS_HANDSHAKE_FAILED"
shut:
  signal off any
  signal on any name gone
  if session \== .nil then session~close
  if socket \== .nil then socket~close
  if context \== .nil then context~close
gone:
  return line

::requires "SleeperHoldOpinion.cls"
::requires "ApiHttpTransport.cls"
::requires "ApiClient.cls"
::requires "socket.cls"
