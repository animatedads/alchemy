/* Minimal RFC-5321 style SMTP listener over RxSock. STARTTLS is provider-neutral.
 * This dev3 edge intentionally supports a bounded command set and delegates all
 * security authority to SmtpService/providers.
 */
::class SmtpLineReader public
::method init
  expose transport buffer
  use strict arg transportArg
  transport=transportArg; buffer=""
::method replaceTransport
  expose transport buffer
  use strict arg transportArg
  transport=transportArg; buffer=""; return .true
::method readLine
  expose transport buffer
  use strict arg maxBytes=1048576
  do forever
    p=buffer~pos("0d0a"x)
    if p>0 then do
      if p-1>maxBytes then return .nil
      line=buffer~left(p-1)
      buffer=buffer~substr(p+2)
      return line
    end
    if buffer~length>=maxBytes then return .nil
    chunk=transport~recv(4096)
    if chunk==.nil | chunk="" then return .nil
    buffer||=chunk
  end

/* The text after DATA, up to the line with the one dot, in blocks and not line by line: in an MI without KVM the lines of an
 * 8 MB mail took minutes (measured 24 Dec 2026, dev9.2).  The lines keep their CR LF; the dots that SMTP added are still there.
 * .nil: the client went away in the middle.  A text of more than maxBytes is read to its end and "" comes with TOOLONG. */
::method readText
  expose transport buffer tooLong
  use strict arg maxBytes
  tooLong=.false; crlf="0d0a"x; end=crlf"."crlf
  if buffer~length<3 then do while buffer~length<3
    chunk=transport~recv(16384); if chunk==.nil | chunk=="" then return .nil
    buffer||=chunk
  end
  if buffer~left(3)=="."crlf then do; buffer=buffer~substr(4); return ""; end
  text=.MutableBuffer~new(buffer,262144); from=1
  do forever
    p=text~pos(end,from)
    if p>0 then leave
    from=max(1,text~length-3)
    if text~length>maxBytes+5 then do; tooLong=.true; text=.MutableBuffer~new(text~substr(from),262144); from=1; end
    chunk=transport~recv(16384); if chunk==.nil | chunk=="" then return .nil
    text~append(chunk)
  end
  buffer=text~substr(p+5)
  if p+1>maxBytes then tooLong=.true
  if tooLong then return ""
  return text~substr(1,p+1)
::method tooLong
  expose tooLong
  return tooLong

/* One client's transport with limits: a client that says nothing, or that never finishes, is dropped.
 * A plain socket waits here; a TLS transport has its own read limit, and only the session's end is watched. */
::class SmtpTimedSocket public
::method init
  expose socket idleSeconds deadline waits
  use strict arg socket,idleSeconds,sessionSeconds
  waits=socket~isA(.Socket)
  deadline=.DateTime~new~addSeconds(sessionSeconds)
::method recv
  expose socket idleSeconds deadline waits
  use strict arg n
  if .DateTime~new>deadline then return .nil
  if waits then do
    rc=socket~select(.array~of(socket),.array~new,.array~of(socket),idleSeconds)
    if rc==.nil then return .nil
    if rc<=0 then return .nil
  end
  return socket~recv(n)
::method send
  expose socket
  use strict arg data
  return socket~send(data)
::method close
  expose socket
  return socket~close

::class SmtpWireServer public
::constant MAX_CLIENTS 32
::constant IDLE_SECONDS 60
::constant SESSION_SECONDS 600
::constant MAX_RECIPIENTS 100
::constant MAX_BYTES 26214400
::constant MAX_REFUSALS 20
::method init
  expose service host port banner secureProvider listener running active
  active=0
  use strict arg serviceArg,hostArg="127.0.0.1",portArg=2525,bannerArg="oorexx-smtpd",secureProviderArg=.nil
  service=serviceArg; host=hostArg; port=portArg; banner=bannerArg; secureProvider=secureProviderArg; listener=.nil; running=.false
::method serve unguarded
  expose host port listener running
  use strict arg maxConnections=0,readyFile=""
  listener=.Socket~new; listener~setOption("SO_REUSEADDR",1)
  if listener~bind(.InetAddress~new(host,port))<0 then raise syntax 93.900 additional("SMTP bind failed errno="||listener~errno)
  if listener~listen(32)<0 then raise syntax 93.900 additional("SMTP listen failed errno="||listener~errno)
  running=.true
  if readyFile<>"" then do; call lineout readyFile,"READY "||host||":"||port; call stream readyFile,"C","CLOSE"; end
  served=0
  do while running
    client=listener~accept; if client==.nil then leave
    served+=1
    if self~enter then self~start("serveCounted",client)
    else do; ignore=self~sendLine(client,"421 4.3.2 Too many connections, try again later"); client~close; end
    if maxConnections>0 then if served>=maxConnections then leave
  end
  self~idle
  running=.false; if listener<>.nil then listener~close
  return served
/* Clients are served at the same time, at most MAX_CLIENTS: one slow client does not stop the mail of the others. */
::method enter private
  expose active
  if active>=self~MAX_CLIENTS then return .false
  active+=1; return .true
::method leaveClient private
  expose active
  active-=1
::method idle private
  expose active
  guard on when active=0
::method serveCounted unguarded
  use strict arg client
  signal on any name done
  self~serveClient(client)
done:
  self~leaveClient
::method stop unguarded
  expose listener running
  running=.false; if listener<>.nil then listener~close
::method sendLine private unguarded
  use strict arg transport,line
  data=line||"0d0a"x; off=1
  do while off<=data~length
    n=transport~send(data~substr(off)); if n==.nil | n<=0 then return .false; off+=n
  end
  return .true
::method decodeBase64 private unguarded
  use strict arg token
  signal on syntax name invalid
  value=token~decodebase64
  signal off syntax
  return value
invalid:
  say "SmtpWireServer decode syntax rc=" rc "sigl=" sigl "condition=" condition("C") "detail=" condition("D")
  signal off syntax
  return .nil
/* The mail after DATA: a string; an array with the refusal to send; or .nil when the client went away in the middle. */
::method readData private unguarded
  use strict arg reader
  text=reader~readText(self~MAX_BYTES)
  if text==.nil then return .nil
  if reader~tooLong then return .array~of("552 5.3.4 Message too large")
  /* A lone CR or LF: two programs can see two different mails in it.  Not in a mail whose place depends on its text. */
  crlf="0d0a"x; n=text~countStr(crlf)
  if text~countStr("0a"x)<>n | text~countStr("0d"x)<>n then return .array~of("550 5.6.0 Lone CR or LF in message")
  if text~left(2)==".." then text=text~substr(2)
  return text~changeStr(crlf"..",crlf".")
::method serveClient unguarded
  expose service banner secureProvider
  use strict arg socket
  transport=.SmtpTimedSocket~new(socket,self~IDLE_SECONDS,self~SESSION_SECONDS); reader=.SmtpLineReader~new(transport); tlsActive=.false; session=.SmtpSession~new(socket~string,"","",.false,.false)
  env=.SmtpEnvelope~new; haveMail=.false; refusals=0
  ignore=self~sendLine(transport,"220 "||banner||" ESMTP ooRexx")
  signal on syntax name clientFailure
  do forever
    if refusals>=self~MAX_REFUSALS then do; ignore=self~sendLine(transport,"421 4.7.0 Too many errors"); leave; end
    line=reader~readLine; if line==.nil then leave
    upper=line~upper
    parse var upper command " " remainder
    if command="EHLO" | command="HELO" then do
      ignore=self~sendLine(transport,"250-"||banner)
      ignore=self~sendLine(transport,"250-SIZE 26214400")
      if \tlsActive & secureProvider<>.nil then do
        if secureProvider~available then ignore=self~sendLine(transport,"250-STARTTLS")
      end
      ignore=self~sendLine(transport,"250 OK")
      iterate
    end
    if upper="STARTTLS" then do
      if tlsActive | secureProvider==.nil | \secureProvider~available then do; ignore=self~sendLine(transport,"454 TLS not available"); iterate; end
      ignore=self~sendLine(transport,"220 Ready to start TLS")
      r=secureProvider~upgradeServer(socket)
      if \r~ok then leave
      transport=.SmtpTimedSocket~new(.SecureSocketTransport~new(socket,r~value),self~IDLE_SECONDS,self~SESSION_SECONDS); ignore=reader~replaceTransport(transport); tlsActive=.true
      session=.SmtpSession~new(socket~string,"","",.false,.true)
      env=.SmtpEnvelope~new; haveMail=.false
      iterate
    end
    if upper~left(10)="AUTH PLAIN" then do
      if \tlsActive then do; ignore=self~sendLine(transport,"538 5.7.11 Encryption required for requested authentication mechanism"); iterate; end
      /* MX listener is not a submission endpoint. The protected server
         submission gateway owns authentication and method authorization. */
      ignore=self~sendLine(transport,"503 5.5.1 AUTH unavailable on MX listener")
      iterate
    end
    if upper~left(10)="MAIL FROM:" then do
      path=.SmtpMailAddress~path(line~substr(11))
      if path==.nil then do; refusals+=1; ignore=self~sendLine(transport,"501 5.1.7 Bad sender address"); iterate; end
      parse value path[2]~upper with "SIZE=" size .
      if size~datatype("W") then if size>self~MAX_BYTES then do; ignore=self~sendLine(transport,"552 5.3.4 Message too large"); iterate; end
      env=.SmtpEnvelope~new(path[1]); haveMail=.true; ignore=self~sendLine(transport,"250 2.1.0 Sender OK"); iterate
    end
    if upper~left(8)="RCPT TO:" then do
      if \haveMail then do; refusals+=1; ignore=self~sendLine(transport,"503 5.5.1 Need MAIL FROM"); iterate; end
      if env~recipients~items>=self~MAX_RECIPIENTS then do; ignore=self~sendLine(transport,"452 4.5.3 Too many recipients"); iterate; end
      path=.SmtpMailAddress~path(line~substr(9))
      if path<>.nil then if path[1]=="" then path=.nil
      if path==.nil then do; refusals+=1; ignore=self~sendLine(transport,"501 5.1.3 Bad recipient address"); iterate; end
      status="LOCAL"; if service~hasMethod("recipientStatus") then status=service~recipientStatus(path[1])
      if status=="RELAY" then do; refusals+=1; ignore=self~sendLine(transport,"550 5.7.1 MX_RELAY_DENIED"); iterate; end
      if status=="UNKNOWN" then do; refusals+=1; ignore=self~sendLine(transport,"550 5.1.1 No such mailbox"); iterate; end
      env~addRecipient(path[1]); ignore=self~sendLine(transport,"250 2.1.5 Recipient OK"); iterate
    end
    if upper="DATA" then do
      if env~recipients~items=0 then do; ignore=self~sendLine(transport,"503 5.5.1 Need RCPT TO"); iterate; end
      ignore=self~sendLine(transport,"354 End data with <CRLF>.<CRLF>")
      haveMail=.false
      data=self~readData(reader)
      /* Loss of a DATA stream is not a complete accepted transaction. */
      if data==.nil then leave
      if data~isA(.Array) then do; ignore=self~sendLine(transport,data[1]); env=.SmtpEnvelope~new; iterate; end
      msg=.SmtpMessage~new(env,data); acceptResult=service~acceptInbound(session,msg,.false)
      if acceptResult~ok then ignore=self~sendLine(transport,"250 2.0.0 Accepted")
      else if acceptResult~code~pos("QUARANTINE")>0 then ignore=self~sendLine(transport,"250 2.0.0 Accepted for policy quarantine")
      else do
        code=acceptResult~code
        if code~left(8)="STORAGE_" | code~pos("WRITE_FAILED")>0 | code~right(11)="UNAVAILABLE" | code="DELIVERY_NOT_CONFIGURED" then
          ignore=self~sendLine(transport,"451 4.3.0 "||code)
        else ignore=self~sendLine(transport,"550 5.7.1 "||code)
      end
      env=.SmtpEnvelope~new; iterate
    end
    if upper="RSET" then do; env=.SmtpEnvelope~new; haveMail=.false; ignore=self~sendLine(transport,"250 2.0.0 Reset"); iterate; end
    if upper="NOOP" then do; ignore=self~sendLine(transport,"250 2.0.0 OK"); iterate; end
    if upper="QUIT" then do; ignore=self~sendLine(transport,"221 2.0.0 Bye"); leave; end
    refusals+=1; ignore=self~sendLine(transport,"502 5.5.2 Command not implemented")
  end
  transport~close
  return
clientFailure:
  say "SMTP client failure rc=" rc "sigl=" sigl "condition=" condition("C") "detail=" condition("D")
  if transport<>.nil then transport~close
  return

::requires "socket.cls"
::requires "src/SmtpCore.cls"
::requires "src/SecureSocket.cls"
