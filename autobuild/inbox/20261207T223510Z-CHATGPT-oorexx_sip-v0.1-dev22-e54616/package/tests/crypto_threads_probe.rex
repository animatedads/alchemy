/* Shared provider, real concurrent ooRexx activities, binary-safe operations. */
parse arg mode
p=.SipCryptoAccelerator~install(mode)
seed="9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
pub="d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
messages=.array~new
do i=1 to 6
  worker=.CryptoWorker~new(p,seed,pub)
  messages~append(worker~start("run"))
end
do message over messages
  if message~result \= 1 then exit 1
end
op="foreign.SHA-256"
if mode == "crypto" then op="crypto.sha256.digest/1"
if p~count(op) \= 241 | p~count("foreign.random") \= 241 | p~count("crypto.ed25519.sign/1") \= 240 | p~count("crypto.ed25519.verify/1") \= 240 then exit 2
p~close
say "PASS 6 shared crypto activities: 240 hashes, nonces, signs and verifies" mode
exit 0
::class CryptoWorker
::method init
  expose provider seed pub
  use strict arg provider,seed,pub
::method run
  expose provider seed pub
  do i=1 to 40
    if sip_crypto_hash("SHA-256","abc") \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then return 0
    data=sip_random_token()
    if data~length \= 36 then return 0
    sig=provider~sign(data,seed)
    if provider~verifySignature(data,sig,pub) \= 1 then return 0
  end
  return 1
::requires "sip_crypto.cls"
::requires "oorexx_sip" LIBRARY
