/* Known answers and actual native entry points. No local-secret fixture logging. */
parse arg mode
if mode == "" then mode = "native"
if mode \== "native" then provider = .SipCryptoAccelerator~install(mode)
call check sip_crypto_hash("MD5","abc") == "900150983cd24fb0d6963f7d28e17f72","MD5"
call check sip_crypto_hash("SHA-256","abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","SHA256"
call check sip_crypto_hash("SHA-512-256","abc") == "53048e2681941ef99b2e29b76b4c7dabe4c2d0c634fc6d46e0e2f13107e7af23","SHA512/256"
call check sip_crypto_hash("SHA-256","00ff61"x) == "da8509555ad27dac0593c6952d947eff96058cb6e81376f852f54ef9caf7e652","binary SHA256"
call check sip_crypto_equal("00ff"x,"00ff"x) == 1,"constant-time equal"
call check sip_crypto_equal("00ff"x,"00fe"x) == 0,"constant-time unequal"
call check sip_crypto_equal("00"x,"0000"x) == 0,"unequal length"
seen=.set~new
do i=1 to 256
  token=sip_random_token()
  call checkSilent token~length == 36 & verify(token,"0123456789abcdef") == 0 & \seen~hasIndex(token),"secure token format or duplicate"
  seen~put(token)
end
say "PASS 256 secure tokens"
if mode \== "native" then do
  seed="9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
  pub="d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
  sig="e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555" || "fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
  call check provider~sign("",seed) == sig,"RFC8032 signature"
  call check provider~verifySignature("",sig,pub) == 1,"RFC8032 verify"
  call check provider~verifySignature("x",sig,pub) == 0,"modified message denied"
  binarySig=provider~sign("00ff61"x,seed)
  call check provider~verifySignature("00ff61"x,binarySig,pub) == 1,"binary signature"
  call check provider~verifySignature("00fe61"x,binarySig,pub) == 0,"modified binary denied"
  call check provider~count("crypto.ed25519.sign/1") == 2,"actual shared signing count"
  call check provider~count("crypto.ed25519.verify/1") == 4,"actual shared verification count"
  shaOp="foreign.SHA-256"
  if mode == "crypto" then shaOp="crypto.sha256.digest/1"
  call check provider~count(shaOp) == 3,"actual SHA dispatch"
  call check provider~count("foreign.MD5") == 2 & provider~count("foreign.SHA-512-256") == 2,"actual legacy digest dispatch"
  call check provider~count("foreign.random") == 257 & provider~count("foreign.equal") == 4,"actual random and comparison dispatch"
end
data="00ff61"x~copies(64)
n=2000
do algorithm over .array~of("MD5","SHA-256","SHA-512-256")
  call time "R"
  do i=1 to n
    digest=sip_crypto_hash(algorithm,data)
  end
  call bench mode,algorithm,n,5
end
call time "R"
do i=1 to n
  token=sip_random_token()
end
call bench mode,"random",n,5
call time "R"
do i=1 to n
  if sip_crypto_equal(data,data) \= 1 then exit 1
end
call bench mode,"compare",n,5
if mode \== "native" then do
  n=200
  call time "R"
  do i=1 to n
    sig=provider~sign(data,seed)
  end
  call bench mode,"Ed25519 sign",n,10
  call time "R"
  do i=1 to n
    if provider~verifySignature(data,sig,pub) \= 1 then exit 1
  end
  call bench mode,"Ed25519 verify",n,10
  provider~close
end
say "PASS SIP crypto backend" mode
exit 0
bench: procedure
  use strict arg mode,label,n,budget
  ms=1000*time("E")/n
  say "BENCH" mode label ms "ms/op" n "operations"
  if ms > budget then raise syntax 88.900 array("SIP crypto performance budget exceeded")
  return
check: procedure
  use strict arg ok,label
  call checkSilent ok,label
  say "PASS" label
  return
checkSilent: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  return
::requires "sip_crypto.cls"
::requires "oorexx_sip" LIBRARY
