/* Implicit TLS IMAP trusted host entry point.  The established SMTP estate
 * SecureSocket server owns native OpenSSL/Foreign Runtime cryptography.
 * No client-supplied TLS flag, raw socket access or plaintext fallback. */
::class ImapTlsStreamEndpoint public
::method init
  expose connection tls closed
  use strict arg connection,tls
  closed=.false
::method recv
  expose tls closed
  use strict arg n
  if closed then return .nil
  return tls~read(n)
::method sendAll
  expose tls closed
  use strict arg data
  if closed then return .nil
  if \tls~writeAll(data) then return .nil
  return data~length
::method close
  expose connection tls closed
  if closed then return .true
  closed=.true
  signal on any name rawClose
  tls~close
rawClose:
  return connection~close
/* Decrypted text is ready, or the client has gone (dev20; needs SMTP stack dev8.3).  A readable socket alone is not that. */
::method waitReady
  expose tls closed
  use strict arg seconds
  if closed then return -1
  return tls~poll(seconds)
::method patience
  expose tls
  use strict arg seconds
  tls~readTimeout=seconds

::class ImapRFImapsListener public
::method init
  expose socketProvider logicalName tlsContext auth service providerFactory observer maxCommands maxLine gate
  gate=.ImapsPlaces~new
  use strict arg socketProvider,logicalName,tlsContext,auth,service,providerFactory,observer=.nil,maxCommands=100000,maxLine=1048576
  .ImapNativeCryptoSwitch~requireActive
  if socketProvider~class \== .SocketProvider then raise syntax 88.900 array("IMAPS_SOCKET_PROVIDER_REQUIRED")
  if tlsContext~class \== .SecureSocketServerContext then raise syntax 88.900 array("IMAPS_NATIVE_TLS_CONTEXT_REQUIRED")
  if tlsContext~closed then raise syntax 88.900 array("IMAPS_TLS_CONTEXT_CLOSED")
  /* Validate the exact RF authority and authenticated provider contract
   * before any socket becomes available.  The probe creates no session. */
  probe=.ImapRFConnection~new(auth,service,providerFactory)
  maxCommands=.ImapNumber~whole(maxCommands,"IMAPS_MAX_COMMANDS",1)
  maxLine=.ImapNumber~whole(maxLine,"IMAPS_MAX_LINE",1)
::method listener
  expose socketProvider logicalName
  use strict arg backlog=32
  return socketProvider~listener(logicalName,backlog)
::method serveOne
  use strict arg listener
  .ImapNativeCryptoSwitch~requireActive
  connection=listener~accept
  if connection == .nil then return .ImapServerResult~failure("IMAPS_ACCEPT_FAILED")
  return self~serveConnection(connection)
/* dev20: clients at the same time, at most MAX.  One that is slow or silent keeps nobody waiting.  Runs until stop. */
::method serveAll unguarded
  expose gate stopped
  use strict arg listener,maximum=64
  stopped=.false
  do while \stopped
    connection=listener~accept
    if connection==.nil then do; if stopped then leave; call SysSleep .2; iterate; end
    if gate~enter(maximum) then self~start("serveCounted",connection); else self~safeClose(connection)
  end
  return .true
::method stop unguarded
  expose stopped
  use strict arg listener
  stopped=.true; self~safeClose(listener)
::method serveCounted unguarded
  expose gate
  use strict arg connection
  signal on any name done
  outcome=self~serveConnection(connection)
done:
  gate~leave
::method serveConnection unguarded
  expose tlsContext auth service providerFactory observer maxCommands maxLine
  use strict arg connection
  tls=.nil; streamTransport=.nil; session=.nil
  outcome=.ImapServerResult~failure("IMAPS_CONNECTION_FAILED")
  signal on any name cleanup
  .ImapNativeCryptoSwitch~requireActive
  if tlsContext~closed then return .ImapServerResult~failure("IMAPS_TLS_CONTEXT_CLOSED")
  outcome=.ImapServerResult~failure("IMAPS_TLS_HANDSHAKE_FAILED")
  tls=tlsContext~newSession(connection~raw)
  if \tls~handshake then signal cleanup
  if tls~protocol \== "TLSv1.2" & tls~protocol \== "TLSv1.3" then signal cleanup
  tlsEndpoint=.ImapTlsStreamEndpoint~new(connection,tls)
  streamTransport=.ImapSocketStreamTransport~new(tlsEndpoint)
  outcome=.ImapServerResult~failure("IMAPS_SESSION_FAILED")
  rfConnection=.ImapRFConnection~new(auth,service,providerFactory)
  session=rfConnection~newSession(.true,maxLine)
  /* a minute to say who they are; after that a mail client may be silent for half an hour (RFC 3501, 5.4) */
  tlsEndpoint~patience(60); session~onLogin=.array~of(tlsEndpoint,"PATIENCE",1800)
  outcome=.ImapServerEndpoint~new(session,maxCommands,maxLine,observer,5,360)~serve(streamTransport)
cleanup:
  signal off any
  if session <> .nil then self~safeDisconnect(session)
  if streamTransport <> .nil then self~safeClose(streamTransport)
  else do
    if tls <> .nil then self~safeClose(tls)
    if connection <> .nil then self~safeClose(connection)
  end
  return outcome
::method safeDisconnect private unguarded
  use strict arg session
  signal on any name done
  ignore=session~disconnect
done:
  return
::method safeClose private unguarded
  use strict arg object
  signal on any name done
  object~close
done:
  return
::class ImapsPlaces
::method init
  expose n
  n=0
::method enter
  expose n
  use strict arg maximum
  if n>=maximum then return .false
  n+=1; return .true
::method leave
  expose n
  n-=1
::requires "ImapRFAuthority.cls"
::requires "ImapSocketProviderBinding.cls"
::requires "SecureSocketOpenSslServer.cls"
