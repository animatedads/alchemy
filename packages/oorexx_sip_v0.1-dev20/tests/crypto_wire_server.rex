/* Independent Python peer exercises all RFC8760 algorithm variants. */
parse arg algorithm
backend=value("SIP_CRYPTO_BACKEND",,"ENVIRONMENT")
if backend == "foreign" | backend == "crypto" then p=.SipCryptoAccelerator~install(backend)
server=.SipServer~new("127.0.0.1",0,"crypto-wire",algorithm)
rc=server~credential("1001","fixture-only")
say "READY" server~port
registered=0
unregistered=0
retries=0
do i=1 to 12
  e=server~poll(4)
  if e[1] == "registered" then registered+=1
  if e[1] == "transaction-retransmission" then retries+=1
  if e[1] == "unregistered" then do
    unregistered+=1
    leave
  end
end
if registered \= 1 | retries \= 1 | unregistered \= 1 | server~activeRegistrations~items \= 0 then exit 2
backend=value("SIP_CRYPTO_BACKEND",,"ENVIRONMENT")
if backend == "foreign" | backend == "crypto" then do
  p=.local["SIP.CRYPTO.PROVIDER"]
  op="foreign." || algorithm
  if algorithm == "SHA-256" & backend == "crypto" then op="crypto.sha256.digest/1"
  if p~count(op) < 9 | p~count("foreign.equal") < 3 | p~count("foreign.random") < 5 then exit 3
end
server~close
say "PASS independent wire crypto" backend algorithm
exit 0
::requires "sip.cls"
::requires "sip_crypto.cls"
