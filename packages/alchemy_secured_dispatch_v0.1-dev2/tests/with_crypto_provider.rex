/* with_crypto_provider.rex -- run one test with the Crypto v0.8.4 Foreign
 * Runtime provider installed (SHA-256, HMAC-SHA-512 and SipHash-2-4-128 by
 * OpenSSL 3, native ooRexx as fallback).
 * Architecture: Tom Dyer. Packaging for v0.1-dev2: Claude (Opus 5.5), 2026-12-07.
 * Usage: rexx tests/with_crypto_provider.rex tests/<test>.rex
 * The bridge is found from Crypto's own source location, because the
 * Autobuild runner passes argv literally. A missing bridge fails the run:
 * these packages are qualified with the provider, not without it.        */
parse arg test
test = test~strip
/* Crypto's defaultDirectBridge is "<crypto>/src//../native/...". ooRexx
   normalises "//.." lexically to "src/native", which does not exist, so the
   path is rebuilt from Crypto's src location instead.                    */
named = .CryptoForeignRuntimeInstaller~defaultDirectBridge
src = named~left(named~pos('/../native/') - 1)~strip('T', '/')
bridge = src~left(src~lastPos('/')) || 'native/openssl_direct.bridge.json'
if stream(bridge, 'c', 'query exists') = '' then do
  say 'FAIL Crypto v0.8.4 direct bridge not found:' bridge
  exit 1
end
installed = .CryptoForeignRuntimeInstaller~install(bridge)
say 'crypto provider installed: foreign.openssl.crypto (Crypto v0.8.4, Foreign Runtime v0.22.6)'
r = .Routine~newFile(test)
x = r~call
exit 0
::requires 'CryptoForeignRuntimeProvider.cls'
