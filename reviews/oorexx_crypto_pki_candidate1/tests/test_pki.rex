bridge=value("CRYPTO_PKI_BRIDGE",,"ENVIRONMENT")
dest=value("CRYPTO_PKI_FIXTURE_ROOT",,"ENVIRONMENT")
if bridge=="" | dest=="" then exit 2
p=.CryptoPki~new(bridge)
k=p~generateRsa
ca=p~certificate(k,1,'Synthetic qualification CA','CA','',.nil,.nil,30)
m=p~generateRsa
mail=p~certificate(m,2,'Test Mail','MAIL','test@example.test',ca,k)
t=p~generateRsa
server=p~certificate(t,3,'localhost','TLS','localhost',ca,k)
call writePem dest||'/ca.pem',p~certificatePem(ca)
call writePem dest||'/mail.pem',p~certificatePem(mail)
call writePem dest||'/tls.pem',p~certificatePem(server)
call writePem dest||'/mail.key',p~privateKeyPem(m)
call writePem dest||'/mail.pub',p~publicKeyPem(m)
call wrongIssuer p,t,ca,m
call badSan p,t,ca,k
call badBits p
call badValidity p,t,ca,k
call nonCa p,t,mail,m
say 'PASS native RSA generation, CA/mail/TLS PEM and invalid inputs'
do h over .array~of(server,t,mail,m,ca,k)
  h~close
end
p~close
p~close
call closedPki p
exit 0
writePem: procedure
  use strict arg path,data
  s=.stream~new(path); s~open('write replace'); s~charOut(data); s~close
  return
wrongIssuer: procedure
  use strict arg p,k,ca,wrong
  signal on syntax name rejectedIssuer
  c=p~certificate(k,4,'wrong issuer','TLS','localhost',ca,wrong)
  raise syntax 88.900 array('unexpected certificate')
rejectedIssuer:
  if condition('O')~message~pos('PKI_ISSUER_INVALID')=0 then raise propagate
  return
badSan: procedure
  use strict arg p,k,ca,issuer
  signal on syntax name rejectedSan
  c=p~certificate(k,4,'bad san','TLS','localhost,DNS:other.test',ca,issuer)
  raise syntax 88.900 array('unexpected certificate')
rejectedSan:
  if condition('O')~message~pos('PKI_SAN')=0 then raise propagate
  return
badBits: procedure
  use strict arg p
  signal on syntax name rejectedBits
  k=p~generateRsa(1024)
  raise syntax 88.900 array('unexpected key')
rejectedBits:
  if condition('O')~message~pos('PKI_RSA_BITS')=0 then raise propagate
  return
badValidity: procedure
  use strict arg p,k,ca,issuer
  signal on syntax name rejectedValidity
  c=p~certificate(k,4,'bad validity','TLS','localhost',ca,issuer,31)
  raise syntax 88.900 array('unexpected certificate')
rejectedValidity:
  if condition('O')~message~pos('PKI_ISSUER_EXPIRY')=0 then raise propagate
  return
nonCa: procedure
  use strict arg p,k,cert,issuer
  signal on syntax name rejectedNonCa
  c=p~certificate(k,4,'not CA','TLS','localhost',cert,issuer)
  raise syntax 88.900 array('unexpected certificate')
rejectedNonCa:
  if condition('O')~message~pos('PKI_ISSUER_INVALID')=0 then raise propagate
  return
closedPki: procedure
  use strict arg p
  signal on syntax name rejectedClosed
  k=p~generateRsa
  raise syntax 88.900 array('unexpected key')
rejectedClosed:
  if condition('O')~message~pos('PKI_CLOSED')=0 then raise propagate
  return
::requires 'CryptoPki.cls' 
