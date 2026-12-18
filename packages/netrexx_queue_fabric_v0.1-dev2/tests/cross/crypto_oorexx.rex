/* crypto_oorexx.rex -- the estate crypto calls through oorexx_crypto v0.8.6, for comparison with QfCryptoTest cross.
   Inputs: every byte 00..ff as the message; the seed is SHA-256 of "rexxos-crexx-mi".
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */

m = ""; do i = 0 to 255; m = m || d2c(i); end
seed = .SHA256~new("rexxos-crexx-mi")~digest
say "sha256" .SHA256~new(m)~digest
say "sha512" .SHA512~new(m)~digest
pub = .Ed25519~keypair(seed)["public"]
say "public" pub
sig = .Ed25519~sign(m, seed)
say "sign" sig
say "verify" (.Ed25519~verify(m, sig, pub) = 1)
say "verify-other" (.Ed25519~verify(m || "x", sig, pub) = 1)
say "equal" (.CryptoUtils~secureEquals(sig, sig) = 1) (.CryptoUtils~secureEquals(sig, pub) = 1)
::requires "crypto.cls"
