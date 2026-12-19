/* Pure ooRexx Ed25519 encodings must be canonical lowercase hex. */
numeric digits 120
seed = .SHA256~new("checkpoint")~digest
pair = .Ed25519~keypair(seed)
publicKey = pair["public"]
call checkHex publicKey, 64, "public key"
do message over .array~of("", "checkpoint", "JOBS.INBOX record 8")
  signature = .Ed25519~sign(message, seed)
  call checkHex signature, 128, "signature"
  if \ .Ed25519~verify(message, signature, publicKey) then exit 1
end
say "PASS pure Ed25519 canonical hex and verification"
exit 0
checkHex: procedure
  use strict arg value, expectedLength, label
  if value~length \= expectedLength | verify(value, "0123456789abcdef") \= 0 then do
    say "FAIL" label
    exit 1
  end
  return
::requires "crypto.cls"
