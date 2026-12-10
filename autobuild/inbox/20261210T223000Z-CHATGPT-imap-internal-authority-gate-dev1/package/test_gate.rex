/* Test-only evidence endpoint; not a native XTP or quorum proof. */
e=.directory~new
e["SCHEMA"]="xtp.protection.evidence/1"; e["BOUND"]="session"; e["OPEN"]="1"; e["ROLE"]="acceptor"
e["SERVICE"]="imap.membership"; e["KEYPRINCIPAL"]="mail-mi"; e["KEYID"]="000000000000abc1"; e["PROTECTION"]="encrypt"
e["KEYSTATE"]="active"; e["KEYSOURCE"]="ldap"; e["SUITE"]="aes256gcm"
s=.EvidenceSocket~new(e)
g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","acceptor","ldap")
call check g~sessionAllowed(s),"exact native evidence shape"
do pair over .array~of("BOUND route","OPEN 0","ROLE opener","SERVICE smtp.submit","KEYPRINCIPAL other-mi","KEYID 000000000000abc2","PROTECTION authenticate","KEYSTATE replaced","KEYSTATE absent","KEYSTATE retiring","KEYSOURCE api","KEYSOURCE file","SUITE none")
  parse var pair field bad
  original=e[field]; e[field]=bad
  call check \g~sessionAllowed(s),"refused" pair
  e[field]=original
end
call check g~execute(s,"MUTATE","r1",1,"x")=="NO XTP_FORWARDING_UNQUALIFIED","encrypted endpoint is not path attestation"
g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","acceptor","ldap",.object~new)
call check g~execute(s,"READ","r1",1,"x")=="NO QUORUM_AUTHORITY_UNAVAILABLE","read fails closed without quorum"
call check g~execute(s,"MUTATE","r1",1,"x")=="NO QUORUM_AUTHORITY_UNAVAILABLE","write fails closed without quorum"
call check g~execute(s,"MUTATE","r1",0,"x")=="NO INVALID_EPOCH","epoch zero refused"
call check g~execute(s,"MUTATE","r 1",1,"x")=="NO INVALID_REQUEST_ID","malformed request refused"
call check g~execute(s,"PROMOTE","r1",1,"x")=="NO INVALID_OPERATION","no promotion API"
p=.FailingAuthority~new
g=.ImapInternalAuthorityGate~new("imap.membership","mail-mi","000000000000abc1","acceptor","ldap",.object~new,p)
call check g~execute(s,"MUTATE","r1",1,"x")=="NO AUTHORITY_OUTCOME_UNKNOWN" & p~calls==1,"ambiguous authority outcome not retried"
e["KEYSTATE"]="absent"
call check g~execute(s,"MUTATE","r1",1,"x")=="NO XTP_SESSION_DENIED" & p~calls==1,"revocation before delegation"
say "PASS 22 admission assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
::requires "ImapInternalAuthorityGate.cls"
::class EvidenceSocket
::attribute evidence get
::method init
  expose evidence
  use strict arg evidence
::class FailingAuthority
::attribute calls get
::method init
  expose calls
  calls=0
::method commitIfCurrent
  expose calls
  use strict arg route,socket,service,principal,keyid,role,source,op,id,epoch,bytes
  calls+=1
  raise syntax 88.900 array("PARTITION")
