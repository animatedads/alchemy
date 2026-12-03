/* Architecture: Tom Dyer. Code: ChatGPT.
   Use the estate Crypto facade, and distinguish actual OpenSSL execution
   from its correct but slower ooRexx fallback. No external hash process. */
::class HFGpuReceiptHash public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-03"
::method install class
  use strict arg bridge=""
  signal on syntax name unavailable
  if bridge=="" then do
    source=SysSearchPath("REXX_PATH","crypto.cls")
    if source=="" then return .false
    bridge=.GpuKitFiles~directoryOf(source)||"/../native/openssl_direct.bridge.json"
  end
  if \SysFileExists(bridge) then return .false
  package=.context~package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer=package~findClass("CryptoForeignRuntimeInstaller")
  installed=installer~install(bridge)
  probe=self~digest("abc")
  return probe["PATH"]=="FOREIGN_OPENSSL_SHA256" & probe["DIGEST"]=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
unavailable:
  return .false
::method digest class
  use strict arg bytes
  d=.directory~new
  d["DIGEST"]=.SHA256~new(bytes)~digest~lower
  d["PATH"]=self~lastPath
  return d
::method lastPath class
  /* Only query immediately after a SHA-256 call in the same process. */
  path="OO_REXX_SHA256"
  /* Do not equate installing a reference provider with execution by it. */
  switch=.CryptoLibraryBuild~referenceSwitch
  if switch==.nil then return path
  broker=switch~broker
  if broker==.nil then return path
  evidence=broker~lastEvidence
  if evidence==.nil then return path
  if evidence~operationId=="crypto.sha256.digest/1" & evidence~outcomeCode=="COMPLETED" then do
    path="OTHER_CRYPTO_REFERENCE"
    if evidence~providerId=="foreign.openssl.crypto" then path="FOREIGN_OPENSSL_SHA256"
  end
  return path
::requires "GpuProviderKit.cls"
