/* RulesCrypto.cls -- SHA-256 by OpenSSL through Foreign Runtime, for the programs
 *  that start work outside Cornerman: the tests and bin/rules.rex. They name this
 *  file in ::requires, and it installs Crypto's provider before their first line.
 *  Inside Cornerman the core does the same (CornermanCrypto.cls), so the plugin
 *  does not carry this file. Without OpenSSL the program stops at once and says
 *  what is missing: there is no slow way round.
 *  Tom Dyer's circular of 9 December 2026: crypto in every deployment and test
 *  goes through Foreign Runtime.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
x = .RulesCrypto~install

::requires "CryptoForeignRuntimeProvider.cls"
::requires "RulesDigest.cls"

::class RulesCrypto public
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-23"
::constant provider "foreign.openssl.crypto"
::method state class
  expose state
  return state
::method install class
  expose state
  if var("state") then return state
  bridge = value("CORNERMAN_CRYPTO_BRIDGE", , "ENVIRONMENT"); if bridge == "" then bridge = .CryptoForeignRuntimeInstaller~defaultDirectBridge
  if \SysFileExists(bridge) then call stopped "no bridge at" bridge || ". Build it in oorexx_crypto, or name it in CORNERMAN_CRYPTO_BRIDGE"
  signal on syntax name broke
  x = .CryptoForeignRuntimeInstaller~install(bridge)
  /* installed is no proof: one known digest */
  ok = .RulesDigest~of("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
  signal off syntax
  if \ok then call stopped "the provider gave a wrong digest"
  state = self~provider; return state
broke:
  call stopped condition("O")~message
stopped:
  use arg why
  raise syntax 88.900 array("SHA-256 by OpenSSL is not available:" why)
