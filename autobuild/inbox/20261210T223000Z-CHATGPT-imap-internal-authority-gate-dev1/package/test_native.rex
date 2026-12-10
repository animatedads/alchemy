/* Actual native XTP socket evidence on both ends. Scratch file keys only.
 * Test-only direct route; no forwarder, no authority success path. */
parse arg mode peer keyFile
keys=.XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(keyFile)))
ignore=keys~refresh
md=.directory~new; md["XTP_MODE"]="session"; md["XTP_SERVICE"]="imap.membership"
md["XTP_PROTECTION"]="encrypt"; md["XTP_KEY_PRINCIPAL"]="mail-mi"
addresses=.RegisteredSocketAddressProvider~new
addresses~register("mail.membership",.SocketAddresses~xtp(peer,.false,"mail.membership",md))
provider=.SocketProvider~new(addresses)
provider~registerBinding("XTP",.RexxXtpSocketBinding~new(.XtpSocketBackend~new))
if mode=="server" then do
  listener=provider~listener("mail.membership")
  say "READY"
  if \listener~waitReady(15000) then exit 2
  sock=listener~tryAccept
  g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","acceptor","file")
  call check g~sessionAllowed(sock),"real acceptor"
  other=.ImapInternalAuthorityGate~new("imap.membership","other-mi","000000000000abc1","acceptor","file")
  call check \other~sessionAllowed(sock),"wrong principal"
  call check g~execute(sock,"READ","r1",1,"fixture")=="NO XTP_FORWARDING_UNQUALIFIED","real protected session alone is insufficient"
  g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","acceptor","file",.object~new)
  call check g~execute(sock,"MUTATE","r1",1,"fixture")=="NO QUORUM_AUTHORITY_UNAVAILABLE","no quorum, no mutation"
  answer="NO QUORUM_AUTHORITY_UNAVAILABLE"
  n=sock~send(answer)
  call check n==answer~length,"native protected reply"
  ignore=sock~shutdown
  do 20
    if \sock~pump(250) then leave
    if sock~recv(65536)=="" then leave
  end
  ignore=sock~close
  ignore=listener~close
end
else if mode=="client" then do
  sock=provider~streamSender("mail.membership")~endpoint
  g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","opener","file")
  call check g~sessionAllowed(sock),"real opener"
  answer=""
  do 20 while answer~length<31
    if \sock~pump(500) then leave
    chunk=sock~recv(65536)
    if chunk==.nil | chunk=="" then leave
    answer||=chunk
    if answer=="NO QUORUM_AUTHORITY_UNAVAILABLE" then leave
  end
  call check answer=="NO QUORUM_AUTHORITY_UNAVAILABLE","native protected denial received"
  call xtpNativeKeyRevoke "000000000000abc1"
  call check \g~sessionAllowed(sock),"real revoked key denied immediately"
  ignore=sock~close
end
else exit 2
say "PASS native XTP" mode
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
::requires "ImapInternalAuthorityGate.cls"
::requires "XtpSocketProvider.cls"
::requires "XtpServiceKeys.cls"
::requires "SocketProvider.cls"
