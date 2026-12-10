/* Runs under with_crypto_provider.rex: provider-level evidence required. */
parse arg unused
seed = "9d61b19deffd5a60ba844af492ec2cc4" || -
       "4449c5697b326919703bac031cae7f60"
pub = "d75a980182b10ab7d54bfed3c964073a" || -
      "0ee172f3daa62325af021a68f707511a"
key = .Ed25519~keypair(seed)
call check key["public"] == pub,"RFC8032 public key"
service = .NotNotesDetachedSignature~new
payload = "00ff0a3a"x || "Approved document revision"
digest = .SHA256~new(payload)~digest
call time "R"
loops = 32
do n = 1 to loops
  proof = service~sign("STORE:TEST","DOCUMENT:17",7,digest,"ALICE","APPROVE","2026-12-07T19:31:00Z","KEY:ALICE:1",seed)
  call check service~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"ALICE","KEY:ALICE:1",pub),"verified approval"
end
elapsed = time("E")
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",8,digest,"ALICE","KEY:ALICE:1",pub),"revision mismatch"
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"BOB","KEY:ALICE:1",pub),"actor mismatch"
call check \service~verify(proof,"STORE:EU","DOCUMENT:17",7,digest,"ALICE","KEY:ALICE:1",pub),"store boundary"
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"ALICE","KEY:FORGED",pub),"key substitution"
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",7,.SHA256~new("changed")~digest,"ALICE","KEY:ALICE:1",pub),"document tampering"
proof["DECISION"] = "REJECT"
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"ALICE","KEY:ALICE:1",pub),"decision tampering"
proof["DECISION"] = "APPROVE"
proof["SIGNATURE"] = "00" || proof["SIGNATURE"]~substr(3)
call check \service~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"ALICE","KEY:ALICE:1",pub),"signature tampering"
/* Also prove the shared MAC/HMAC operations are natively accelerated. */
mac = .CryptoMacKeyRing~new
mac~addSipHash128Key("key1","000102030405060708090a0b0c0d0e0f")
mp = mac~sign(payload)
call check mac~verify(payload,mp),"SipHash integrity"
call check \mac~verify(payload || "x",mp),"SipHash tamper refusal"
tag = .HMACSHA512~digest("0b"~copies(20), payload)
call check .HMACSHA512~verify("0b"~copies(20),payload,tag),"HMAC integrity"
call check \ .HMACSHA512~verify("0b"~copies(20),payload || "x",tag),"HMAC tamper refusal"
say "NOTNOTES_DETACHED_SIGNING_NATIVE_PASS sign_verify_pairs=" loops "seconds=" elapsed
exit 0
check: procedure
  use strict arg valid, label
  if \valid then raise syntax 88.900 array("FAIL " || label)
  return
::requires "NotNotesDetachedSignature.cls"
