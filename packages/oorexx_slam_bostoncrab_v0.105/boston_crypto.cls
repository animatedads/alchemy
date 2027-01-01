/* boston_crypto.cls - crypto on Foreign Runtime for Boston Crab's programs  */
/* (v0.49: moved out of reading.cls so tools/presubmit_gate.rex can use it  */
/* without loading the reader).                                             */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/* Tom Dyer's rule (9 Dec 2026): crypto in every deployment and test runs   */
/* on Foreign Runtime through oorexx_crypto's provider; crypto's pure       */
/* ooRexx is the fallover only.                                             */

/* For a program that builds readings (v0.48): run crypto's SHA-256 on
   OpenSSL through Foreign Runtime (oorexx_crypto_v0.8.6's provider). The
   provider is loaded here, not by ::requires, so that a host without
   Foreign Runtime's library still reads: crypto's native ooRexx SHA-256
   gives the same digests, only slower. A switch the program has installed
   already is left alone. Returns the provider id, or "native ooRexx" and
   why. */
::routine bostonFastCrypto public
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return 'installed already'
  signal on syntax name native
  pkg = .context~package~loadPackage('CryptoForeignRuntimeProvider.cls')
  installed = pkg~findClass('CryptoForeignRuntimeInstaller')~install
  return 'foreign.openssl.crypto'
native:
  return 'native ooRexx:' condition('O')~message

/* who did the last digest: the provider id, or "native ooRexx" */
::routine bostonCryptoProvider public
  sw = .CryptoLibraryBuild~referenceSwitch
  if sw == .nil then return 'native ooRexx'
  e = sw~broker~lastEvidence
  if e == .nil then return 'native ooRexx'
  if e~outcomeCode \== 'COMPLETED' then return 'native ooRexx'
  return e~providerId

::requires 'crypto.cls'
