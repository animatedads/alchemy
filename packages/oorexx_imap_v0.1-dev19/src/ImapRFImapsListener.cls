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
/* No RAW or WAITREADY methods here: ciphertext readiness is not
 * decrypted protocol readiness.  IDLE is intentionally not advertised. */

::class ImapRFImapsListener public
::method init
  expose socketProvider logicalName tlsContext auth service providerFactory observer maxCommands maxLine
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
  expose tlsContext auth service providerFactory observer maxCommands maxLine
  use strict arg listener
  connection=.nil; tls=.nil; streamTransport=.nil; session=.nil
  outcome=.ImapServerResult~failure("IMAPS_CONNECTION_FAILED")
  signal on any name cleanup
  .ImapNativeCryptoSwitch~requireActive
  if tlsContext~closed then return .ImapServerResult~failure("IMAPS_TLS_CONTEXT_CLOSED")
  connection=listener~accept
  if connection == .nil then return .ImapServerResult~failure("IMAPS_ACCEPT_FAILED")
  outcome=.ImapServerResult~failure("IMAPS_TLS_HANDSHAKE_FAILED")
  tls=tlsContext~newSession(connection~raw)
  if \tls~handshake then signal cleanup
  if tls~protocol \== "TLSv1.2" & tls~protocol \== "TLSv1.3" then signal cleanup
  streamTransport=.ImapSocketStreamTransport~new(.ImapTlsStreamEndpoint~new(connection,tls))
  outcome=.ImapServerResult~failure("IMAPS_SESSION_FAILED")
  rfConnection=.ImapRFConnection~new(auth,service,providerFactory)
  session=rfConnection~newSession(.true,maxLine)
  outcome=.ImapServerEndpoint~new(session,maxCommands,maxLine,observer)~serve(streamTransport)
cleanup:
  signal off any
  if session <> .nil then self~safeDisconnect(session)
  if streamTransport <> .nil then self~safeClose(streamTransport)
  else do
    if tls <> .nil then self~safeClose(tls)
    if connection <> .nil then self~safeClose(connection)
  end
  return outcome
::method safeDisconnect private
  use strict arg session
  signal on any name done
  ignore=session~disconnect
done:
  return
::method safeClose private
  use strict arg object
  signal on any name done
  object~close
done:
  return
::requires "ImapRFAuthority.cls"
::requires "ImapSocketProviderBinding.cls"
::requires "SecureSocketOpenSslServer.cls"
