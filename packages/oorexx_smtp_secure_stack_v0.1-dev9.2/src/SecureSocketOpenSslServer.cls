/* SecureSocketOpenSslServer.cls
 * OpenSSL/Foreign Runtime provider for the provider-neutral secure socket TLS seam.
 * RxSock remains the network owner; OpenSSL is driven through memory BIOs.
 * The native TLS mechanics are adapted from the qualified ooRexx HTTPS TLS
 * substrate in the supplied API estate, not from protocol identity policy.
 */

::class SecureSocketServerConfig public
::attribute certificateFile
::attribute privateKeyFile
::attribute clientCAFile
::attribute requireClientCertificate
::attribute bridgeDirectory
::attribute readChunkSize
::attribute readTimeout
::attribute writeTimeout
::attribute tls12CipherList
::attribute tls13CipherSuites
::method init
  expose certificateFile privateKeyFile clientCAFile requireClientCertificate bridgeDirectory readChunkSize readTimeout writeTimeout tls12CipherList tls13CipherSuites
  certificateFile=""; privateKeyFile=""; clientCAFile=""; requireClientCertificate=.false
  bridgeDirectory="bridge"; readChunkSize=16384; readTimeout=15; writeTimeout=15
  tls12CipherList=""; tls13CipherSuites=""
::method validate
  expose certificateFile privateKeyFile bridgeDirectory readChunkSize readTimeout writeTimeout
  if certificateFile="" | privateKeyFile="" then raise syntax 88.900 array("secure socket TLS certificateFile/privateKeyFile required")
  if bridgeDirectory="" then raise syntax 88.900 array("secure socket TLS bridgeDirectory required")
  if readChunkSize<1024 | readChunkSize>1048576 then raise syntax 88.900 array("secure socket TLS readChunkSize out of range")
  if readTimeout<=0 | writeTimeout<=0 then raise syntax 88.900 array("secure socket TLS timeouts must be positive")
  return .true

::class SecureSocketServerContext public
::attribute providerPath get
::attribute opensslVersion get
::attribute tlsPolicy get
::attribute closed get
::method init
  expose config tls bio err method ctx providerPath opensslVersion tlsPolicy closed gate
  use strict arg configArg
  config=configArg; config~validate
  gate=.SecureSocketNativeGate~new
  bridge=config~bridgeDirectory
  tls=.SecureSocketForeignLibrary~new(.foreign~load(bridge||"/openssl_tls.bridge.json"),gate)
  bio=.SecureSocketForeignLibrary~new(.foreign~load(bridge||"/openssl_bio.bridge.json"),gate)
  err=.SecureSocketForeignLibrary~new(.foreign~load(bridge||"/openssl_crypto_error.bridge.json"),gate)
  providerPath=tls~providerPath; opensslVersion=err~openssl_version(0); closed=.false
  if tls~threadingMode<>"thread-safe" | bio~threadingMode<>"thread-safe" | err~threadingMode<>"thread-safe" then raise syntax 88.900 array("OpenSSL Foreign Runtime bridges must be thread-safe")
  method=tls~tls_server_method
  if method==.nil then raise syntax 88.900 array("TLS_server_method returned null")
  ctx=tls~ctx_new(method)
  if ctx==.nil then raise syntax 88.900 array("SSL_CTX_new returned null",self~errorText)
  runtime=.foreign~runtimeInfo
  if runtime~maxArity=0 then do
    if tls~ctx_ctrl(ctx,123,771,.nil)<>1 then raise syntax 88.900 array("unable to set TLS 1.2 minimum",self~errorText)
    ignored=tls~ctx_set_options(ctx,1073741824)
    tlsPolicy="min-proto-control"
  end
  else do
    ignored=tls~ctx_set_options(ctx,1409286144)
    tlsPolicy="options-fallback"
  end
  if config~tls12CipherList<>"" then if tls~ctx_set_cipher_list(ctx,config~tls12CipherList)<>1 then raise syntax 88.900 array("unable to configure TLS 1.2 ciphers",self~errorText)
  if config~tls13CipherSuites<>"" then if tls~ctx_set_ciphersuites(ctx,config~tls13CipherSuites)<>1 then raise syntax 88.900 array("unable to configure TLS 1.3 ciphers",self~errorText)
  if tls~ctx_use_certificate_chain_file(ctx,config~certificateFile)<>1 then raise syntax 88.900 array("unable to load secure socket TLS certificate",config~certificateFile,self~errorText)
  if tls~ctx_use_private_key_file(ctx,config~privateKeyFile,1)<>1 then raise syntax 88.900 array("unable to load secure socket TLS private key",config~privateKeyFile,self~errorText)
  if tls~ctx_check_private_key(ctx)<>1 then raise syntax 88.900 array("secure socket TLS certificate/private key mismatch",self~errorText)
  if config~clientCAFile<>"" then do
    if tls~ctx_load_verify_file(ctx,config~clientCAFile)<>1 then raise syntax 88.900 array("unable to load secure socket TLS client CA",config~clientCAFile,self~errorText)
    mode=1; if config~requireClientCertificate then mode=3
    ignored=tls~ctx_set_verify(ctx,mode,.nil)
    /* no resumed sessions: each connection shows its certificate again (SSL_OP_NO_TICKET, SSL_SESS_CACHE_OFF) */
    ignored=tls~ctx_set_options(ctx,16384)
    if runtime~maxArity=0 then ignored=tls~ctx_ctrl(ctx,44,0,.nil)
  end
  else if config~requireClientCertificate then raise syntax 88.900 array("requireClientCertificate needs clientCAFile")
::method newSession
  expose config tls bio ctx closed
  use strict arg socket
  if closed then raise syntax 88.900 array("secure socket TLS context closed")
  return .SecureSocketOpenSslSession~new(self,socket,config~readChunkSize,config~readTimeout,config~writeTimeout)
::method tlsLibrary; expose tls; return tls
::method bioLibrary; expose bio; return bio
::method sslContext; expose ctx; return ctx
::method errorText
  expose err
  parts=.array~new
  do forever
    code=err~err_get_error; if code=0 then leave
    reason=err~err_reason_error_string(code); if reason==.nil then reason="OpenSSL error "||code
    parts~append(reason)
  end
  if parts~items=0 then return "no OpenSSL error detail"
  out=""; do i=1 to parts~items; if i>1 then out||="; "; out||=parts[i]; end
  return out
::method close
  expose tls bio err method ctx closed
  if closed then return
  closed=.true
  if ctx<>.nil then do; tls~closeObject(ctx); ctx=.nil; end
  if method<>.nil then do; tls~closeObject(method); method=.nil; end
  if tls<>.nil then do; tls~close; tls=.nil; end
  if bio<>.nil then do; bio~close; bio=.nil; end
  if err<>.nil then do; err~close; err=.nil; end
::method uninit; self~close

::class SecureSocketOpenSslSession public
::attribute protocol get
::attribute cipher get
::attribute lastError get
::method init
  expose context tls bio ssl socket rbio wbio buffer wireBuffer bufferSize protocol cipher lastError closed readTimeout writeTimeout
  use strict arg contextArg,socketArg,bufferSizeArg,readTimeoutArg=15,writeTimeoutArg=15
  context=contextArg; socket=socketArg; bufferSize=bufferSizeArg; readTimeout=readTimeoutArg; writeTimeout=writeTimeoutArg
  tls=context~tlsLibrary; bio=context~bioLibrary; protocol=""; cipher=""; lastError=""; closed=.false
  ssl=tls~ssl_new(context~sslContext)
  if ssl==.nil then raise syntax 88.900 array("SSL_new returned null",context~errorText)
  memMethod=bio~bio_s_mem
  rbio=bio~bio_new(memMethod); wbio=bio~bio_new(memMethod); bio~closeObject(memMethod)
  if rbio==.nil then raise syntax 88.900 array("secure socket TLS memory BIO allocation failed",context~errorText)
  if wbio==.nil then raise syntax 88.900 array("secure socket TLS memory BIO allocation failed",context~errorText)
  tls~ssl_set0_rbio(ssl,rbio); tls~ssl_set0_wbio(ssl,wbio); tls~ssl_set_accept_state(ssl)
  buffer=.foreign~buffer(bufferSize); wireBuffer=.foreign~buffer(bufferSize)
::method waitReady private
  expose socket lastError
  use strict arg errorCode,timeoutSeconds
  reads=.array~new; writes=.array~new; excepts=.array~of(socket)
  if errorCode=2 then reads~append(socket); else if errorCode=3 then writes~append(socket); else return .false
  rc=socket~select(reads,writes,excepts,timeoutSeconds)
  if rc==.nil then do; lastError="socket select failed errno="||socket~errno; return .false; end
  if rc=0 then do; lastError="socket readiness timeout"; return .false; end
  return .true
::method receiveEncrypted private
  expose socket bio rbio bufferSize lastError
  use strict arg timeoutSeconds
  if \self~waitReady(2,timeoutSeconds) then return "error"
  chunk=socket~recv(65536)                               /* the memory BIO takes any size; fewer calls for a large mail */
  if chunk==.nil then return "retry"
  if chunk="" then return "closed"
  rc=bio~bio_write(rbio,chunk,chunk~length)
  if rc<>chunk~length then do; lastError="memory BIO input short write"; return "error"; end
  return "data"
::method sendRaw private
  expose socket lastError
  use strict arg data,timeoutSeconds
  offset=1
  do while offset<=data~length
    rc=socket~send(data~substr(offset))
    if rc>0 then do; offset+=rc; iterate; end
    if rc=0 then do; lastError="socket send returned zero"; return .false; end
    /* A socket whose peer has gone (EPIPE, ECONNRESET) is always "writable": only a busy socket is worth waiting for. */
    if wordpos(socket~errno~string~upper,"EWOULDBLOCK EAGAIN EINTR")=0 then do; lastError="socket send failed errno="||socket~errno; return .false; end
    if \self~waitReady(3,timeoutSeconds) then return .false
  end
  return .true
::method drainOutput private
  expose bio wbio wireBuffer bufferSize writeTimeout
  do forever
    rc=bio~bio_read(wbio,wireBuffer,bufferSize)
    if rc<=0 then return .true
    if \self~sendRaw(wireBuffer~bytes~substr(1,rc),writeTimeout) then return .false
  end
::method handshake
  expose context tls ssl protocol cipher lastError readTimeout
  call time "R"
  do attempt=1 to 100
    step=tls~sslStep("ssl_do_handshake",.array~of(ssl),ssl); rc=step[1]; ec=step[2]
    if \self~drainOutput then return .false
    if rc=1 then do
      protocol=tls~ssl_get_version(ssl); c=tls~ssl_get_current_cipher(ssl)
      if c<>.nil then do; cipher=tls~ssl_cipher_get_name(c); tls~closeObject(c); end
      return .true
    end
    if ec=2 | ec=3 then do
      remaining=readTimeout-time("E"); if remaining<=0 then do; lastError="TLS handshake timeout"; return .false; end
      if ec=2 then do
        feed=self~receiveEncrypted(remaining)
        if feed="data" | feed="retry" then iterate
        if feed="closed" then lastError="TLS peer closed during handshake"
        return .false
      end
      iterate
    end
    lastError="SSL_do_handshake rc="||rc||" error="||ec||" "||context~errorText
    return .false
  end
  lastError="TLS handshake retry limit exhausted"; return .false
/* dev9: the e-mail addresses in the certificate that the client proved to hold; none when it showed none.  OpenSSL has
 * checked it against clientCAFile, with the purpose "TLS client" (clientAuth), or the handshake failed. */
::method peerEmails
  expose tls ssl
  addresses=.array~new
  cert=tls~ssl_get1_peer_certificate(ssl)
  if cert==.nil then return addresses
  if tls~ssl_get_verify_result(ssl)=0 then do
    list=tls~x509_emails(cert)
    if list<>.nil then do
      do i=0 to tls~x509_email_count(list)-1; addresses~append(tls~x509_email(list,i)~string); end
      tls~closeObject(list)
    end
  end
  tls~closeObject(cert)
  return addresses
/* seconds one read may wait; a protocol may allow more once it knows its client */
::attribute readTimeout
/* dev8.3, for a server that waits for its client and has something to say meanwhile (IMAP IDLE).
 * 1: read will not wait (there is text, or the client has gone); 0: nothing came in that time. */
::method poll
  expose context tls ssl bio rbio buffer bufferSize lastError socket stash ended
  use strict arg seconds
  if \var("stash") then stash=""
  if \var("ended") then ended=.false
  do 1000
    if stash\=="" | ended then return 1
    step=tls~sslStep("ssl_read",.array~of(ssl,buffer,bufferSize),ssl); rc=step[1]; ec=step[2]
    if \self~drainOutput then do; ended=.true; iterate; end
    if rc>0 then do; stash=buffer~bytes~substr(1,rc); iterate; end
    if ec<>2 then do; ended=.true; iterate; end
    n=socket~select(.array~of(socket),.array~new,.array~of(socket),seconds)
    if n==.nil then do; ended=.true; iterate; end
    if n=0 then return 0
    if n<0 then do; ended=.true; iterate; end
    chunk=socket~recv(bufferSize)
    if chunk==.nil | chunk=="" then do; ended=.true; iterate; end
    if bio~bio_write(rbio,chunk,chunk~length)<>chunk~length then ended=.true
  end
  return 1
::method read
  expose context tls ssl buffer bufferSize lastError readTimeout stash ended
  use strict arg maximum=0
  if var("stash") then if stash\=="" then do; text=stash; stash=""; return text; end
  if var("ended") then if ended then return ""
  n=bufferSize; if maximum>0 then if maximum<n then n=maximum
  do attempt=1 to 100
    step=tls~sslStep("ssl_read",.array~of(ssl,buffer,n),ssl); rc=step[1]; ec=step[2]
    if rc>0 then return buffer~bytes~substr(1,rc)        /* what TLS wants to say waits until there is nothing to read */
    if \self~drainOutput then return .nil
    if rc=0 then if ec=0 | ec=6 then return ""
    if ec=2 then do
      feed=self~receiveEncrypted(readTimeout)
      if feed="data" | feed="retry" then iterate
      if feed="closed" then return ""
      return .nil
    end
    if ec=3 then iterate
    lastError="SSL_read error="||ec||" "||context~errorText; return .nil
  end
  lastError="SSL_read retry limit exhausted"; return .nil
::method writeAll
  expose context tls ssl lastError writeTimeout readTimeout
  use strict arg data
  offset=1
  do while offset<=data~length
    n=data~length-offset+1; if n>16384 then n=16384; chunk=data~substr(offset,n); sent=.false
    do attempt=1 to 100
      step=tls~sslStep("ssl_write",.array~of(ssl,chunk,n),ssl); rc=step[1]; ec=step[2]
      if \self~drainOutput then return .false
      if rc>0 then do; offset+=rc; sent=.true; leave; end
      if ec=2 then do
        feed=self~receiveEncrypted(readTimeout); if feed="data" | feed="retry" then iterate
        return .false
      end
      if ec=3 then iterate
      lastError="SSL_write error="||ec||" "||context~errorText; return .false
    end
    if \sent then return .false
  end
  return self~drainOutput
::method close
  expose tls bio ssl rbio wbio buffer wireBuffer closed protocol
  if closed then return
  closed=.true
  if ssl<>.nil then do
    if protocol<>"" then do; ignored=tls~ssl_shutdown(ssl); ignored=self~drainOutput; end
    if rbio<>.nil then do; bio~closeObject(rbio); rbio=.nil; end
    if wbio<>.nil then do; bio~closeObject(wbio); wbio=.nil; end
    tls~closeObject(ssl); ssl=.nil
  end
  if buffer<>.nil then do; if \buffer~closed then buffer~close; buffer=.nil; end
  if wireBuffer<>.nil then do; if \wireBuffer~closed then wireBuffer~close; wireBuffer=.nil; end
::method uninit; self~close

::class OpenSslSecureSocketServerProvider subclass SecureSocketProvider public
::attribute context get
::method init
  expose context
  use strict arg config
  context=.SecureSocketServerContext~new(config)
::method available; return .true
::method upgradeServer unguarded
  expose context
  use strict arg socket
  signal on syntax name failed
  session=context~newSession(socket)
  if \session~handshake then do; detail=session~lastError; session~close; return .SecureSocketResult~failure("TLS_HANDSHAKE_FAILED",detail); end
  return .SecureSocketResult~success(session)
failed:
  say "SecureSocketOpenSslServer syntax rc=" rc "sigl=" sigl "condition=" condition("C") "detail=" condition("D")
  return .SecureSocketResult~failure("TLS_PROVIDER_FAILED",condition("D"))
::method capabilities
  expose context
  d=.directory~new; d["available"]=.true; d["api"]=.SecureSocketBuild~API_VERSION; d["provider"]="OpenSSL/Foreign Runtime"; d["providerPath"]=context~providerPath; d["opensslVersion"]=context~opensslVersion; d["tlsPolicy"]=context~tlsPolicy; return d
::method close
  expose context
  if context<>.nil then do; context~close; context=.nil; end

::requires "src/SecureSocketOpenSslCommon.cls"
::requires "src/SecureSocket.cls"
