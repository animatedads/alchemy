/* AdCrypto.cls - the estate's crypto through the Foreign Runtime (standing
   rule); the native ooRexx code only when that is not there, and said so.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::class AdCrypto public
::constant module_version "0.1-dev32"
::constant module_lastChanged "2026-12-28"
::attribute provider class get
::method install class
  expose provider
  if var("provider") then return provider
  signal on syntax name fallback
  .context~package~loadPackage("CryptoForeignRuntimeProvider.cls")
  .context~package~findClass("CryptoForeignRuntimeInstaller")~install
  provider = "FOREIGN-RUNTIME"
  return provider
fallback:
  say "virtual AD: crypto falls back to native ooRexx, which is slow; rc" rc "line" sigl condition("C") condition("D")
  provider = "NATIVE"
  return provider
