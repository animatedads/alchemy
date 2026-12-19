/* Architecture Tom Dyer. Host qualification entry: install native Crypto before
 * each actual MI test. No command environment or detached runtime. */
parse arg fixture args
if fixture = '' then exit 2
installed = .CryptoForeignRuntimeInstaller~install
digest = .CryptoHash~hashString('abc','SHA256')
e = installed['broker']~lastEvidence
if digest~lower \== 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad' then exit 3
if e~outcomeCode \== 'COMPLETED' | e~providerId \== 'foreign.openssl.crypto' then exit 3
say 'NATIVE CRYPTO PROVIDER OK'
call (fixture) args
exit result
::requires 'CryptoForeignRuntimeProvider.cls'
