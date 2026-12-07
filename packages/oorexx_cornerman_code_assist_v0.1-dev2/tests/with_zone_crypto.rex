/* Actual estate crypto implementation switch: no silent fallback.
 * Uses the canonical bridge from the trusted CA_CRYPTO_ROOT. */
root=value("CA_CRYPTO_ROOT",,"ENVIRONMENT")
if root=="" then exit 1
direct=root||"/native/openssl_direct.bridge.json"
compat=root||"/native/openssl_compat.bridge.json"
broker=.CaCryptoEvidence~new
installed=.CryptoForeignRuntimeInstaller~install(direct,broker,1000,"foreign.openssl.crypto",compat)
if .SHA256~new("abc")~digest\=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then exit 1
if broker~completed\==1 | broker~failed\==0 then exit 1
broker~reset
t=.Routine~newFile("tests/zones.rex")
x=t~call
say "NATIVE_CRYPTO completed="||broker~completed "failed="||broker~failed
if broker~completed==0 | broker~failed\==0 then exit 1
installed["target"]~close
say "PASS zone test used actual native provider without fallback"
exit 0
::requires "CryptoForeignRuntimeProvider.cls"
::class CaCryptoEvidence subclass RuntimeImplementationBroker
::attribute completed get
::attribute failed get
::method init
  self~init:super
  self~reset
::method reset
  expose completed failed
  completed=0; failed=0
::method recordEvidence
  expose completed failed
  use strict arg e
  if e~providerId=="foreign.openssl.crypto" & e~outcomeCode=="COMPLETED" then completed+=1
  else failed+=1
  return self~recordEvidence:super(e)
