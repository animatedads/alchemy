/* t_crypto_wasm_browser.rex: the WASM crypto provider end to end, for the
 * ooRexx/WASM browser runtime (also runs under Node).
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 *
 * Browser: crypto_wasm.wasm and crypto_wasm_loader.js are served at
 * /crypto_wasm/ on the page's site; the .cls files are in the program's
 * directory. Node: CRYPTO_WASM and CRYPTO_WASM_LOADER name the two files.
 * Every value is checked against pure ooRexx computed first in this run,
 * and every call must be answered by the WASM provider (no fallback).
 */
wasm = value("CRYPTO_WASM",,"ENVIRONMENT"); loader = value("CRYPTO_WASM_LOADER",,"ENVIRONMENT")
if wasm == "" then wasm = "/crypto_wasm/crypto_wasm.wasm"
if loader == "" then loader = "/crypto_wasm/crypto_wasm_loader.js"

seed = "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
key = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
nonce = "000000000000004a00000000"
sipKey = "000102030405060708090a0b0c0d0e0f"
binary = "00610062ff00010203"x || xrange("00"x, "ff"x)
plain = "Ladies and Gentlemen of the class of '99"

/* pure ooRexx answers first */
.CryptoLibraryBuild~referenceSwitch = .nil
want = .Directory~new
want["sha256"] = .SHA256~new(binary)~digest
want["sha512"] = .SHA512~new(binary)~digest
want["hmac"] = .HMACSHA512~digest(key, binary)
want["sip"] = .SipHash128~new("t", sipKey)~mac(binary)
want["chacha"] = .ChaCha20~encrypt(binary, key, nonce)
want["edpub"] = .Ed25519~keypair(seed)["public"]
want["edsig"] = .Ed25519~sign(binary, seed)
want["x25519"] = .X25519~publicKey(123456789012345678901234567890)

t0 = time("R")
installed = .CryptoWasmRuntimeInstaller~install(wasm, loader)
say "LOADED" installed["library"] "byteMode="installed["byteMode"] "seconds="format(time("E"),, 3)
broker = installed["broker"]
call check "SHA-256 exact bytes", want["sha256"], .SHA256~new(binary)~digest, "crypto.sha256.digest/1"
call check "SHA-512 exact bytes", want["sha512"], .SHA512~new(binary)~digest, "crypto.sha512.digest/1"
call check "HMAC-SHA-512", want["hmac"], .HMACSHA512~digest(key, binary), "crypto.hmac.sha512.digest/1"
call check "SipHash-2-4-128", want["sip"], .SipHash128~new("t", sipKey)~mac(binary), "crypto.siphash128.mac/1"
call check "ChaCha20", want["chacha"], .ChaCha20~encrypt(binary, key, nonce), "crypto.chacha20.crypt/1"
call check "Ed25519 public", want["edpub"], .Ed25519~keypair(seed)["public"], "crypto.ed25519.keypair/1"
call check "Ed25519 sign", want["edsig"], .Ed25519~sign(binary, seed), "crypto.ed25519.sign/1"
call check "Ed25519 verify", .true, .Ed25519~verify(binary, want["edsig"], want["edpub"]), "crypto.ed25519.verify/1"
call check "Ed25519 verify tampered", .false, .Ed25519~verify(binary || "x", want["edsig"], want["edpub"]), "crypto.ed25519.verify/1"
call check "X25519 public", want["x25519"], .X25519~publicKey(123456789012345678901234567890), "crypto.x25519.public_key/1"
kp = .RSA~keypair(61, 53, 17)
call check "RSA keypair n", 3233, kp["n"], "crypto.rsa.keypair/1"
t1 = time("E")
big = .RSA~generateKeypair
call check "RSA-2048 generate", .true, length(big["n"]) > 600, "crypto.rsa.generate_keypair/1"
say "RSA-2048 generate seconds="format(time("E") - t1,, 3)
s = .RSA~sign(123456789, big["d"], big["n"])
call check "RSA-2048 verify", 123456789, .RSA~verify(s, big["e"], big["n"]), "crypto.rsa.verify/1"
h = .SHA256~new(copies(binary, 300))
h~update("tail")
call check "SHA-256 stream provider", "wasm.openssl.crypto", h~streamProviderId, "crypto.sha256.stream.open/1"
h~close
say "PASS crypto_wasm browser end to end"
exit 0

check: procedure expose broker
  use strict arg label, expected, actual, op
  e = broker~lastEvidence
  if expected \== actual then do
    say "FAIL" label "expected="expected "actual="actual
    exit 1
  end
  if e~providerId \== "wasm.openssl.crypto" | e~outcomeCode \== "COMPLETED" | e~operationId \== op then do
    say "FAIL" label "not answered by the WASM provider:" e~providerId e~outcomeCode e~operationId
    exit 1
  end
  say "PASS" label
  return

::requires "CryptoWasmRuntimeProvider.cls"
