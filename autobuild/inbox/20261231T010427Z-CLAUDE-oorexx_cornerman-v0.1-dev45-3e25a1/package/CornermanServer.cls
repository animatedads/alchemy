/* CornermanServer.cls -- dev37: quiet connections hold no worker.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Finding: the Teach chat (REQ-00014711).  Sealed expectations: tests/waitroom/expected.txt WR01-WR10.
 *
 *  The estate's HTTPS server (oorexx_https_server_v0.4.5, ChatGPT) gives each accepted connection to one of a few
 *  workers, and the worker stays with it until it closes, also while nothing comes.  A few silent clients then keep
 *  everybody out, without signing in.  Here a worker takes a connection only while it has something to read:
 *
 *    CmWaitingRoom   holds the quiet connections.  One activity watches all their sockets with one select.
 *    CmConnection    one connection: handshake, request, answer, as steps that never wait for the peer to send.
 *    CmHttpsServer   the server with this room and its own workers in place of the queue.
 *
 *  The server's file is not changed.  Its parser, its answers, its TLS and its request pipeline do the work.  Seven small
 *  methods are added to its classes when the listener starts (CmServerParts), because they need those classes' own
 *  variables; check says beforehand whether they fit (WR08).  When the server itself parks its connections, this file can go.
 */

::requires "CornermanFault.cls"
::requires "https_server.cls"

/* ------------------------------------------------------------------ */
::class CmServerParts public
::constant module_version "0.1-dev37"
::constant module_lastChanged "2026-12-24"

::method check class
  /* "" when the loaded server has what this file relies on, else what is missing */
  do need over .array~of(.array~of(.HttpsConnection, "READREQUEST SENDRESPONSE RUN"), .array~of(.TlsSession, "DRAINOUTPUT RECEIVEENCRYPTED WAITREADY WRITEALL READ HANDSHAKE CLOSE"), -
      .array~of(.HttpsServer, "SERVE STARTCONNECTIONWORKERS ENQUEUEACCEPTEDCONNECTION ACQUIRECONNECTIONLEASE RELEASECONNECTION DISPATCHSAFE LOGERROR STOP CONNECTIONWORKERCOUNT"))
    have = .set~new
    s = need[1]~methods(need[1])
    do while s~available
      have~put(s~index)
      s~next
    end
    do m over need[2]~makeArray(" ")
      if \have~hasIndex(m) then return "the HTTPS server's" need[1]~id "has no method" m
    end
  end
  return ""

::method install class
  expose done
  if var("DONE") then return
  do m over .array~of("CMADOPT", "CMFILL", "CMHAS", "CMREQUEST", "CMSEND")
    .HttpsConnection~define(m, self~method(m)~source)
  end
  do m over .array~of("CMSHAKE", "CMTAKE")
    .TlsSession~define(m, self~method(m)~source)
  end
  done = .true

/* ---- the text of the seven methods; they run in the server's classes, never here ---- */

::method CMADOPT
  /* HttpsConnection: the session that the steps have opened */
  expose session
  use strict arg session

::method CMHAS
  /* HttpsConnection: is there a part of a request? */
  expose inputBuffer
  return inputBuffer \== ''

::method CMREQUEST
  /* HttpsConnection: its parser; the whole request is there, so it does not wait */
  return self~readRequest

::method CMSEND
  /* HttpsConnection: its answer */
  use strict arg response, keepAlive, requestMethod
  return self~sendResponse(response, keepAlive, requestMethod)

::method CMFILL
  /* HttpsConnection: take what has come, without waiting.  Answers READY (a whole request, or something the parser will
     refuse), MORE (not yet), BODY (not yet; the head is there), or CLOSED */
  expose inputBuffer session config
  numeric digits 20
  marker = '0D0A0D0A'x
  do forever
    p = inputBuffer~pos(marker)
    if p > 0 then do
      head = '0D0A'x || inputBuffer~left(p + 1)
      low = head~lower
      parse var low . ('0D0A'x || 'expect:') expect '0D0A'x
      parse var low . ('0D0A'x || 'content-length:') need '0D0A'x
      need = need~strip
      if need == '' then return 'READY'
      if need~verify('0123456789') > 0 | need~length > 10 then return 'READY'
      if need > config~maxBodyBytes then return 'READY'
      have = inputBuffer~length - p - 3
      if have >= need then return 'READY'
      if expect~strip == '100-continue' then do
        /* say it here, once, and take the line out: the parser would wait for the body with a worker in hand */
        if \session~writeAll('HTTP/1.1 100 Continue' || marker) then return 'CLOSED'
        q = low~pos('0D0A'x || 'expect:')
        e = low~pos('0D0A'x, q + 2)
        if e = 0 then return 'READY'
        inputBuffer = (head~left(q - 1) || head~substr(e))~substr(3) || inputBuffer~substr(p + 2)
        iterate
      end
    end
    else if inputBuffer~length >= config~maxHeaderBytes then return 'READY'
    chunk = session~CMTAKE
    if chunk == .nil then return 'CLOSED'
    if chunk == '' then do
      if p > 0 then return 'BODY'
      return 'MORE'
    end
    inputBuffer = inputBuffer || chunk
  end

::method CMSHAKE
  /* TlsSession: go on with the handshake, without waiting.  DONE, MORE or CLOSED */
  expose tlsContext tls ssl protocol cipher resumed
  do 20
    step = tls~sslStep('ssl_do_handshake', .array~of(ssl), ssl)
    if \self~drainOutput then return 'CLOSED'
    if step[1] = 1 then do
      resumed = (tls~ssl_session_reused(ssl) <> 0)
      protocol = tls~ssl_get_version(ssl)
      c = tls~ssl_get_current_cipher(ssl)
      if c <> .nil then do
        cipher = tls~ssl_cipher_get_name(c)
        tls~closeObject(c)
      end
      return 'DONE'
    end
    if step[2] = 3 then iterate
    if step[2] \= 2 then return 'CLOSED'
    feed = self~receiveEncrypted(0)
    if feed == 'data' then iterate
    if feed == 'closed' then return 'CLOSED'
    return 'MORE'
  end
  return 'MORE'

::method CMTAKE
  /* TlsSession: what can be read now, '' when nothing, .nil when the peer has gone */
  expose tls ssl buffer bufferSize
  do 20
    step = tls~sslStep('ssl_read', .array~of(ssl, buffer, bufferSize), ssl)
    if \self~drainOutput then return .nil
    if step[1] > 0 then return buffer~bytes~substr(1, step[1])
    if step[2] = 3 then iterate
    if step[2] \= 2 then return .nil
    feed = self~receiveEncrypted(0)
    if feed == 'data' then iterate
    if feed == 'closed' then return .nil
    return ''
  end
  return ''

/* ------------------------------------------------------------------ */
::class CmConnection public
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::attribute socket get unguarded
::attribute since get unguarded        /* microseconds: when it last became quiet */
::attribute phase get unguarded        /* FIRST (no whole request yet), PART (half a head), BODY, IDLE (kept alive) */

::method init
  expose server socket context config connection session phase since count bodySince
  use strict arg server, socket, context, config
  connection = .nil
  session = .nil
  phase = "FIRST"
  count = 0
  since = .DateTime~new~fullDate

::method step unguarded
  /* a worker's turn: go on as far as what has come allows.  .true: it is quiet again and goes back to the room */
  expose server socket context config connection session phase since count
  signal on any name broke
  if session == .nil then do
    if socket~ioctl("FIONBIO", 1) == .nil then signal over
    session = context~newSession(socket, config)
    connection = .HttpsConnection~new(server, socket, context, config)
    connection~CMADOPT(session)
  end
  if session~protocol == "" then do
    r = session~CMSHAKE
    if r == "CLOSED" then signal over
    if r == "MORE" then return .true      /* since stays: the whole beginning has one limit */
  end
  do forever
    r = connection~CMFILL
    if r == "CLOSED" then signal over
    if r == "BODY" then do      /* it was woken because something came: the pause starts again */
      phase = "BODY"
      since = .DateTime~new~fullDate
      return .true
    end
    if r == "MORE" then do
      if phase == "IDLE" then if connection~CMHAS then do
        phase = "PART"
        since = .DateTime~new~fullDate
      end
      return .true
    end
    kind = connection~CMREQUEST
    if kind[1] \== "request" then do
      if kind[1] == "error" then x = connection~CMSEND(kind[2], .false, "GET")
      signal over
    end
    request = kind[2]
    count = count + 1
    response = server~dispatchSafe(request)
    if \response~isA(.HttpResponse) then response = .HttpUtil~response(500)
    keep = request~keepAlive & count < config~maxRequestsPerConnection & \server~leaving
    do h over response~headers~allIndexes
      if h~lower == "connection" then if .HttpUtil~lowerContainsToken(response~headers[h], "close") then keep = .false
    end
    if \connection~CMSEND(response, keep, request~method) then signal over
    if \keep then signal over
    phase = "IDLE"
    since = .DateTime~new~fullDate
  end
broke:
  signal off any
  c = condition("O")
  if c~condition \== "HALT" then server~logError("connection:" .CmFault~of(c)~string)
over:
  signal off any
  self~end
  return .false

::method late unguarded
  /* the time is over: half a request gets 408 */
  expose connection session phase
  signal on any name quiet
  if session \== .nil then if session~protocol \== "" then if phase \== "IDLE" then if connection~CMHAS then x = connection~CMSEND(.HttpUtil~response(408), .false, "GET")
quiet:
  signal off any
  self~end
  return

::method end unguarded
  expose server socket context session ended
  if var("ENDED") then return
  ended = .true
  signal on any name shut
  if session \== .nil then session~close
shut:
  signal off any
  signal on any name gone
  socket~close
gone:
  signal off any
  context~release
  server~releaseConnection
  return

/* ------------------------------------------------------------------ */
::class CmWaitingRoom public
::constant module_version "0.1-dev37"
::constant module_lastChanged "2026-12-24"
::constant BODY_SECONDS 15

::method init
  expose quiet ready closed bell first idle
  use strict arg first, idle
  quiet = .array~new
  ready = .queue~new
  closed = .false
  bell = .EventSemaphore~new

::method park
  /* a connection with nothing to read */
  expose quiet closed
  use strict arg c
  if closed then return .false
  quiet~append(c)
  return .true

::method items
  expose quiet
  return quiet~items

::method waiting
  expose ready
  return ready~items

::method snapshot
  expose quiet
  return quiet~section(1)

::method wake
  /* these can go on: to the workers */
  expose quiet ready bell
  use strict arg some
  gone = .identityTable~new
  do c over some
    gone[c] = .true
  end
  left = .array~new
  do c over quiet
    if gone~hasIndex(c) then ready~queue(c)
    else left~append(c)
  end
  quiet = left
  bell~post

::method take
  /* a worker's side: the next one that can go on, .nil, or .false when it is over */
  expose ready closed bell
  if ready~items > 0 then return ready~pull
  if closed then return .false
  bell~reset
  return .nil

::method rest unguarded
  expose bell
  x = bell~wait(.5)

::method late
  /* take out those whose time is over */
  expose quiet first idle
  numeric digits 20
  now = .DateTime~new~fullDate
  out = .array~new
  left = .array~new
  do c over quiet
    limit = first
    if c~phase == "IDLE" then limit = idle
    if c~phase == "BODY" then limit = self~BODY_SECONDS
    if (now - c~since) / 1000000 > limit then out~append(c)
    else left~append(c)
  end
  quiet = left
  return out

::method oldest
  /* WR04: take out the one that has been quiet for longest, or .nil */
  expose quiet
  numeric digits 20      /* the times have 18 digits */
  if quiet~items = 0 then return .nil
  best = 1
  do i = 2 to quiet~items
    if quiet[i]~since < quiet[best]~since then best = i
  end
  c = quiet[best]
  quiet~delete(best)
  return c

::method close
  /* no more; answers the quiet ones, for the caller to end */
  expose quiet ready closed bell
  closed = .true
  out = quiet
  quiet = .array~new
  bell~post
  return out

/* ------------------------------------------------------------------ */
::class CmHttpsServer public subclass HttpsServer
::constant module_version "0.1-dev37"
::constant module_lastChanged "2026-12-24"
::attribute room get unguarded
::attribute leaving get unguarded

::method init
  expose room leaving
  use strict arg config, first, idle
  room = .CmWaitingRoom~new(first, idle)
  leaving = .false
  self~init:super(config)

::method startConnectionWorkers private unguarded
  do i = 1 to self~connectionWorkerCount
    self~start("work")
  end
  self~start("watch")

::method enqueueAcceptedConnection private
  /* a new connection: a worker looks at it when it says something */
  expose room
  use strict arg client, context, connectionConfig
  return room~park(.CmConnection~new(self, client, context, connectionConfig))

::method acquireConnectionLease
  /* at the limit the connection that has been quiet for longest makes room (WR04) */
  expose room
  a = self~acquireConnectionLease:super
  if a \== .nil then return a
  c = room~oldest
  if c == .nil then return .nil
  c~end
  return self~acquireConnectionLease:super

::method work unguarded
  expose room
  do forever
    c = room~take
    if c == .false then return
    if c == .nil then do
      room~rest
      iterate
    end
    if c~step then if \room~park(c) then c~end
  end

::method watch unguarded
  /* one activity asks the system which of the quiet sockets have something */
  expose room leaving
  numeric digits 20
  signal on any name again
again:
  signal on any name again
  swept = 0
  do while \leaving
    quiet = room~snapshot
    if quiet~items = 0 then do
      call SysSleep .02
      iterate
    end
    reads = .array~new
    do c over quiet
      reads~append(c~socket)
    end
    n = quiet[1]~socket~select(reads, .array~new, .array~new, .02)      /* reads then holds only the ready ones */
    if n \== .nil then if n > 0 then do
      hit = .directory~new      /* select gives the sockets' numbers */
      do s over reads
        hit[s~string] = .true
      end
      some = .array~new
      do c over quiet
        if hit~hasIndex(c~socket~string) then some~append(c)
      end
      room~wake(some)
    end
    t = .DateTime~new~fullDate
    if t - swept > 500000 then do
      swept = t
      do c over room~late
        c~late
      end
    end
  end
  return

::method stop
  expose room leaving
  leaving = .true
  self~stop:super
  do c over room~close
    c~end
  end
