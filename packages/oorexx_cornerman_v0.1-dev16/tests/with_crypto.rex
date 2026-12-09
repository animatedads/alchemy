/* with_crypto.rex -- run one Cornerman test with the Crypto v0.8.4 Foreign
 * Runtime provider installed (SHA-256, HMAC-SHA-512 and SipHash-2-4-128 by
 * OpenSSL 3), as the dev6 front doors are qualified with it.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07; the bridge
 * path rebuild follows alchemy_secured_dispatch_v0.1-dev2's launcher.
 * Usage: rexx tests/with_crypto.rex tests/<test>.rex [arguments]
 * Crypto's defaultDirectBridge is "<crypto>/src//../native/..."; ooRexx
 * normalises "//.." lexically, so the path is rebuilt from Crypto's src.  */
parse arg test rest
bridge = .CryptoForeignRuntimeInstaller~defaultDirectBridge
if bridge~pos('/../native/') > 0 then do   /* Crypto v0.8.4 only */
  src = bridge~left(bridge~pos('/../native/') - 1)~strip('T', '/')
  bridge = src~left(src~lastPos('/')) || 'native/openssl_direct.bridge.json'
end
if stream(bridge, 'c', 'query exists') = '' then do
  say 'FAIL Crypto direct bridge not found:' bridge
  exit 1
end
installed = .CryptoForeignRuntimeInstaller~install(bridge)
say 'crypto provider installed: foreign.openssl.crypto (Foreign Runtime v0.22.6)'
r = .Routine~newFile(test)
/* dev16 (NS03): no shell. Every Cornerman package the test loads, except
   the host tool CornermanKeys.cls, gets a Security Manager that refuses
   COMMAND, so a shell call anywhere in the service fails the battery. */
parse source . . me
pkgDir = filespec('location', me)
pkgDir = pkgDir~left(pkgDir~length - 1)
pkgDir = filespec('location', pkgDir)
guard = .CmNoShellGuard~new
n = guard~installUnder(r~package, pkgDir)
say 'GUARD installed on' n 'Cornerman packages'
x = r~callWith(.array~of(rest~strip))
say 'GUARD refused' guard~refused~items || guard~listText
exit 0
::requires 'CryptoForeignRuntimeProvider.cls'

::requires 'NoShellGuard.cls'
