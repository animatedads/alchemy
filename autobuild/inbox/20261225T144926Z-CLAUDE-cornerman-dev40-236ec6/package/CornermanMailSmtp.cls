/* CornermanMailSmtp.cls -- dev28: sign-in mail by SMTP submission (mail=SUBMIT).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), Cornerman chat, 2026-12-22.
 * Sealed expectations: tests/mailsubmit/expected.txt SB01-SB14 (REQ-00014047).
 *
 *  CmSubmitSettings   the config keys of mail=SUBMIT, checked.
 *  CmSubmitSocket     a socket that reads to the end of the stream before it closes.
 *  CmSubmitConnector  a TCP connect with a time limit, and time limits on the clear part of the dialogue.
 *  CmSubmitCarrier    a carrier for CmRemoteMailer (dev18).  It takes one request, reads the draft file,
 *                     and sends it through the SMTP Secure Stack's own client over STARTTLS.
 *  CmMailCheck        the "mailcheck" command: the dialogue up to the second EHLO, then QUIT.  No mail.
 *
 * The SMTP Secure Stack (ChatGPT) is used and not changed:
 *   RxSockStartTlsSmtpRelayTransport, SmtpNextHop, SmtpEnvelope, SmtpMessage, SmtpClientIo,
 *   OpenSslSecureSocketClientProvider, SecureSocketClientConfig, SecureSocketTransport.
 * This file is loaded only when mail=SUBMIT (or for mailcheck), so a node without it loads no SMTP class.
 *
 * Config keys:
 *   submithost     the mail server's name; the certificate must carry it          (required)
 *   submitca       a PEM file; the only CA the server certificate may come from   (required)
 *   submitport     default 587
 *   submitaddress  the address to connect to; default submithost
 *   submithelo     the name given in EHLO; default the node name
 *   submittimeout  seconds for the connect and for each read or write; default 15
 *   smtpbridge     the stack's bridge folder; default the environment variable RF_SMTP_BRIDGE_DIR
 */

::class CmSubmitSettings public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"
::attribute problem get
::attribute host get
::attribute port get
::attribute ca get
::attribute connectTo get
::attribute helo get
::attribute timeout get
::attribute bridge get

::method init
  expose problem host port ca connectTo helo timeout bridge
  use strict arg cfg
  problem = ""
  host = self~text(cfg~SUBMITHOST)
  ca = self~text(cfg~SUBMITCA)
  port = self~text(cfg~SUBMITPORT)
  if port == "" then port = 587
  connectTo = self~text(cfg~SUBMITADDRESS)
  if connectTo == "" then connectTo = host
  helo = self~text(cfg~SUBMITHELO)
  if helo == "" then helo = self~text(cfg~NODE)
  if helo == "" then helo = "cornerman"
  timeout = self~text(cfg~SUBMITTIMEOUT)
  if timeout == "" then timeout = 15
  bridge = self~text(cfg~SMTPBRIDGE)
  if bridge == "" then bridge = value("RF_SMTP_BRIDGE_DIR", , "ENVIRONMENT")
  select
    when host == "" then problem = "MAIL_SUBMIT_CONFIG no submithost"
    when verify(host, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-") > 0 then problem = "MAIL_SUBMIT_CONFIG submithost is not a host name"
    when ca == "" then problem = "MAIL_SUBMIT_CONFIG no submitca"
    when \datatype(port, "W") then problem = "MAIL_SUBMIT_CONFIG submitport must be 1 to 65535"
    when port < 1 | port > 65535 then problem = "MAIL_SUBMIT_CONFIG submitport must be 1 to 65535"
    when \datatype(timeout, "W") then problem = "MAIL_SUBMIT_CONFIG submittimeout must be 1 to 120"
    when timeout < 1 | timeout > 120 then problem = "MAIL_SUBMIT_CONFIG submittimeout must be 1 to 120"
    when verify(helo, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-") > 0 then problem = "MAIL_SUBMIT_CONFIG submithelo is not a host name"
    when \.File~new(ca)~exists then problem = "MAIL_SUBMIT_CA_MISSING the submitca file is not there"
    when bridge == "" then problem = "MAIL_SUBMIT_CONFIG no smtpbridge"
    when \.File~new(bridge || .File~separator || "openssl_tls_client.bridge.json")~exists then problem = "MAIL_SUBMIT_CONFIG the smtpbridge folder holds no TLS client bridge"
    otherwise nop
  end

::method text private
  use strict arg v
  if v == .nil then return ""
  return v~string~strip

/* ---------------------------------------------------------------------- */
::class CmSubmitSocket subclass Socket public
/* A socket that waits for the server's last bytes before it closes (at most 2 seconds).
   Why: the stack's client sends QUIT and closes at once.  When the close arrives before the server has
   written its goodbye, the stack's server (dev7.8) writes to a closed socket and never stops trying
   (measured 22 Dec 2026: send gives EPIPE, select says writable, for ever).  Reading to the end of the
   stream first lets the server finish. */
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"

::method close
  signal on any name shut
  do 20
    ready = self~select(.array~of(self), .array~new, .array~new, 0.1)      /* seconds */
    if ready < 1 then iterate
    got = self~recv(4096)
    if \got~isA(.String) then leave
    if got == "" then leave
  end
shut:
  signal off any
  return self~close:super

/* ---------------------------------------------------------------------- */
::class CmSubmitConnector subclass SmtpSocketConnector public
/* connect(hop) with a time limit.  The socket then has receive and send time limits, so a server that
   accepts and stays silent cannot hold the service. */
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"

::method init
  expose seconds
  use strict arg seconds = 15

::method connect
  expose seconds
  use strict arg hop
  socket = .nil
  signal on any name failed
  socket = .CmSubmitSocket~new
  rc = socket~ioctl("FIONBIO", 1)
  rc = socket~connect(.InetAddress~new(hop~connectAddress, hop~port))
  if rc < 0 then do
    if wordpos(socket~errno, "EINPROGRESS EWOULDBLOCK EAGAIN") = 0 then do
      why = socket~errno
      socket~close
      return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED", "errno=" || why)
    end
    ready = socket~select(.array~new, .array~of(socket), .array~new, seconds)      /* seconds */
    if ready < 1 then do
      socket~close
      return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED", "no connection in" seconds "s")
    end
    if socket~getOption("SO_ERROR") \= 0 then do
      socket~close
      return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED", "refused or unreachable")
    end
  end
  rc = socket~ioctl("FIONBIO", 0)
  rc = socket~setOption("SO_RCVTIMEO", seconds * 1000)
  rc = socket~setOption("SO_SNDTIMEO", seconds * 1000)
  return .SmtpResult~success(socket, "RXSOCK_CONNECTED")
failed:
  signal off any
  if socket \== .nil then socket~close
  return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED", "connect error")

/* ---------------------------------------------------------------------- */
::class CmSubmitCarrier public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"
::constant NAME "SUBMIT"
::constant STALE_SECONDS 900          /* the life of a sign-in link (ShSignin TOKEN_SECONDS) */
::attribute log                       /* the mailer's logger */
::attribute clock                     /* tests: an object answering now (seconds); .nil = the real clock */
::attribute lastDetail get            /* the stack's code of the last attempt that was not taken */

::method mailer class
  /* the mailer for mail=SUBMIT: CmRemoteMailer with this carrier, or an UNAVAILABLE one that says why */
  use strict arg cfg
  settings = .CmSubmitSettings~new(cfg)
  if settings~problem \== "" then return .CmRemoteMailer~unavailable(settings~problem, cfg)
  draftDir = cfg~MAILDRAFTS
  if draftDir == .nil then draftDir = cfg~ROOT || .File~separator || "mail" || .File~separator || "drafts"
  carrier = self~new(settings, draftDir)
  m = .CmMailRemote~start(cfg, carrier)
  carrier~log = m~log
  return m

::method init
  expose settings draftDir replies log clock lastDetail
  use strict arg settings, draftDir
  replies = .queue~new
  log = .nil
  clock = .nil
  lastDetail = ""

::method note private
  expose log
  use strict arg text
  if log \== .nil then log~log(.Log~INFO, text)
  return

::method now private
  expose clock
  numeric digits 20
  if clock \== .nil then return clock~now
  return .DateTime~new~ticks

::method poll
  expose replies
  if replies~items = 0 then return .nil
  return replies~pull

::method answer private
  expose replies
  use strict arg req, kind, code
  m = .directory~new
  m["type"] = kind
  m["requestId"] = req["requestId"]
  m["digest"] = req["digest"]
  m["code"] = code
  if kind == "SMTP.ACCEPTED" then m["spoolId"] = "SUBMIT-" || req["requestId"]
  replies~queue(m)
  self~note("mail:" req["draftId"] "request" req["requestId"] "submission" kind~substr(6) code)
  return .true

::method send
  /* .true when the request has a final answer waiting in poll; .false when it must be tried again */
  expose settings draftDir lastDetail
  use strict arg serviceName, req
  numeric digits 20
  crlf = "0d0a"x
  lastDetail = ""
  if serviceName \== "SMTP.SUBMIT" then return .false
  id = req["draftId"]
  file = draftDir || .File~separator || id || "." || req["revision"] || ".draft"
  f = .File~new(file)
  if \f~exists then return self~answer(req, "SMTP.REFUSED", "MAIL_DRAFT_MISSING")
  s = .stream~new(file)
  if s~open("read") \== "READY:" then return self~answer(req, "SMTP.REFUSED", "MAIL_DRAFT_MISSING")
  bytes = s~charin(1, s~chars)
  s~close
  hasher = .SHA256~new
  hasher~update(bytes)
  sum = hasher~digest
  if sum~length = 32 then sum = sum~c2x
  if sum~lower \== req["digest"] then return self~answer(req, "SMTP.REFUSED", "MAIL_DRAFT_MISMATCH")
  if self~now - f~lastModified~ticks > self~STALE_SECONDS then return self~answer(req, "SMTP.REFUSED", "MAIL_STALE")
  p = bytes~pos(crlf || crlf)
  if p = 0 then return self~answer(req, "SMTP.REFUSED", "MAIL_DRAFT_FORM")
  parse value bytes~left(p - 1) with "MAIL FROM:<" from ">" (crlf) "RCPT TO:<" to ">" rest
  if from == "" | to == "" | rest \== "" then return self~answer(req, "SMTP.REFUSED", "MAIL_DRAFT_FORM")
  parse value self~deliver(from, to, bytes~substr(p + 4)) with outcome code
  select
    when outcome == "ACCEPTED" then return self~answer(req, "SMTP.ACCEPTED", code)
    when outcome == "REFUSED" then return self~answer(req, "SMTP.REFUSED", code)
    when outcome == "UNCERTAIN" then return self~answer(req, "SMTP.UNCERTAIN", code)
    otherwise nop
  end
  lastDetail = code
  self~note("mail:" id "request" req["requestId"] "submission not done:" code || "; it stays QUEUED")
  return .false

::method deliver private
  /* one SMTP dialogue through the stack's client.  Answers "ACCEPTED code", "REFUSED code",
     "UNCERTAIN code" or "RETRY code". */
  expose settings
  use strict arg from, to, message
  provider = .nil
  signal on any name broke
  config = .SecureSocketClientConfig~new
  config~bridgeDirectory = settings~bridge
  config~caFile = settings~ca
  config~verifyPeer = .true
  config~readTimeout = settings~timeout
  config~writeTimeout = settings~timeout
  provider = .OpenSslSecureSocketClientProvider~new(config)
  transport = .RxSockStartTlsSmtpRelayTransport~new(provider, .CmSubmitConnector~new(settings~timeout))
  hop = .SmtpNextHop~new(settings~host, settings~port, settings~helo, .true, settings~connectTo)
  rcpt = "<" || to || ">"
  env = .SmtpEnvelope~new("<" || from || ">")
  env~addRecipient(rcpt)
  r = transport~deliver(hop, .SmtpMessage~new(env, message), env~recipients)
  signal off any
  self~closeQuietly(provider)
  if \r~ok then return "RETRY" r~code
  d = r~value~recipientResults[rcpt]
  if d == .nil then return "RETRY NEXT_HOP_NO_RESULT"
  code = d["code"]
  if code == "" then code = d["state"]
  select
    when d["state"] == "DELIVERED" then return "ACCEPTED" code
    when d["state"] == "FAILED" then return "REFUSED" code
    when d["state"] == "UNCERTAIN" then return "UNCERTAIN" code
    otherwise return "RETRY" code
  end
broke:
  signal off any
  self~closeQuietly(provider)
  return "RETRY MAIL_SUBMIT_ERROR"

::method closeQuietly private
  use strict arg provider
  signal on any name done
  if provider \== .nil then provider~close
done:
  return

/* ---------------------------------------------------------------------- */
::class CmMailCheck public
/* The mailcheck command: is the mail server there, does it offer STARTTLS, and does its certificate
   come from submitca with the name submithost?  It sends no mail: the dialogue stops after the second EHLO. */
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"

::method run class
  /* answers one line: "PASS protocol cipher" or "FAIL CODE" */
  use strict arg cfg
  settings = .CmSubmitSettings~new(cfg)
  if settings~problem \== "" then return "FAIL" settings~problem~word(1)
  provider = .nil
  socket = .nil
  line = "FAIL MAIL_CHECK_ERROR"
  signal on any name broke
  hop = .SmtpNextHop~new(settings~host, settings~port, settings~helo, .true, settings~connectTo)
  connected = .CmSubmitConnector~new(settings~timeout)~connect(hop)
  if \connected~ok then return "FAIL" connected~code
  socket = connected~value
  io = .SmtpClientIo~new(socket)
  line = "FAIL NEXT_HOP_GREETING_FAILED"
  if self~codeOf(io~readReply) \== "220" then signal broke
  line = "FAIL NEXT_HOP_EHLO_FAILED"
  ok = io~sendLine("EHLO" settings~helo)
  ehlo = io~readReply
  if self~codeOf(ehlo) \== "250" then signal broke
  line = "FAIL NEXT_HOP_STARTTLS_REQUIRED"
  offered = .false
  do i = 2 to ehlo~lines~items
    if ehlo~lines[i]~substr(5)~strip~upper~word(1) == "STARTTLS" then offered = .true
  end
  if \offered then signal broke
  line = "FAIL NEXT_HOP_STARTTLS_REJECTED"
  ok = io~sendLine("STARTTLS")
  if self~codeOf(io~readReply) \== "220" then signal broke
  line = "FAIL NEXT_HOP_TLS_FAILED"
  config = .SecureSocketClientConfig~new
  config~bridgeDirectory = settings~bridge
  config~caFile = settings~ca
  config~verifyPeer = .true
  config~readTimeout = settings~timeout
  config~writeTimeout = settings~timeout
  provider = .OpenSslSecureSocketClientProvider~new(config)
  up = provider~upgradeClient(socket, settings~host)
  if \up~ok then signal broke
  session = up~value
  secure = .SecureSocketTransport~new(socket, session)
  ok = io~replaceTransport(secure)
  line = "FAIL NEXT_HOP_TLS_EHLO_FAILED"
  ok = io~sendLine("EHLO" settings~helo)
  if self~codeOf(io~readReply) \== "250" then signal broke
  line = "PASS" session~protocol session~cipher
  ok = io~sendLine("QUIT")
  bye = io~readReply
  secure~close
  socket = .nil
  provider~close
  return line
broke:
  signal off any
  signal on any name gone
  if socket \== .nil then socket~close
  if provider \== .nil then provider~close
gone:
  return line

::method codeOf class private
  use strict arg reply
  if reply == .nil then return ""
  return reply~code

::requires "CornermanMailSubmit.cls"
::requires "CornermanMailCore.cls"
::requires "crypto.cls"
::requires "socket.cls"
::requires "SmtpCore.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "SmtpSocketProviderBinding.cls"
::requires "SecureSocketOpenSslClient.cls"
::requires "LoggingCore.cls"
