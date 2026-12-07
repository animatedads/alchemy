/* Read-only host qualification. Never transmits mail or modifies DNS.
 * Input is the externally observed SMTP source address, not a guessed node IP.
 * The operator must supply the real egress address, EHLO name, domain, selector.
 */
use arg publicIP,helo,domain,selector
if publicIP="" | helo="" | domain="" | selector="" then do
  say "Usage: rexx bin/smtp_egress_preflight.rex ip ehlo-fqdn domain selector"
  exit 2
end
failures=0
ptr=lookup(publicIP,"PTR")
found=.false
do rec over ptr
  say "PTR" rec~host
  if rec~host~caselessEquals(helo) then found=.true
end
call check found,"source PTR agrees with EHLO"
family="A"; if publicIP~pos(":")>0 then family="AAAA"
addresses=lookup(helo,family); found=.false
do rec over addresses
  say family rec~address
  if rec~address~caselessEquals(publicIP) then found=.true
end
call check found,"EHLO forward DNS agrees with source IP"
mx=lookup(domain,"MX")
do rec over mx; say "MX" rec~preference rec~host; end
spf=0
do rec over lookup(domain,"TXT")
  if rec~text~lower~left(6)="v=spf1" then do; spf+=1; say "SPF" rec~text; end
end
call check spf=1,"one SPF policy published (address authorization still requires SPF evaluation)"
dm=0
do rec over lookup("_dmarc."||domain,"TXT")
  if rec~text~upper~left(8)="V=DMARC1" then do; dm+=1; say "DMARC" rec~text; end
end
call check dm=1,"one DMARC policy published"
dk=0
do rec over lookup(selector||"._domainkey."||domain,"TXT")
  if rec~text~upper~pos("V=DKIM1")=1 & rec~text~pos("p=")>0 then do
    dk+=1; say "DKIM public record present"
  end
end
call check dk=1,"one selector record published (verify exact public key separately)"
do destination over .array~of("gmail.com","outlook.com","yahoo.com")
  recs=lookup(destination,"MX")
  call check recs~items>0,destination||" MX resolution"
  do rec over recs; say destination rec~preference rec~host; end
end
say "DNS preflight failure count:" failures
if failures>0 then exit 1
say "DNS structure PASS; not external SMTP acceptance or SPF/DMARC pass evidence"
exit 0
lookup: procedure expose failures
  use arg name,type
  signal on syntax name failed
  return .Network~lookup(name,type,15)
failed:
  failures+=1
  say "DNS LOOKUP FAILED" name type
  return .array~new
check: procedure expose failures
  use arg ok,description
  if ok then say "PASS" description
  else do; say "FAIL" description; failures+=1; end
  return
::requires "oosockets.cls"
