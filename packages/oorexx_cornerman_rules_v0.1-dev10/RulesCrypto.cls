/* RulesCrypto.cls -- SHA-256 by OpenSSL through Foreign Runtime, for the programs
 *  that start work outside Cornerman: the tests and bin/rules.rex. They name this
 *  file in ::requires, and it installs Crypto's provider before their first line.
 *  Inside Cornerman the core does the same (CornermanCrypto.cls), so the plugin
 *  does not carry this file. Without a bridge, pure ooRexx is used, and
 *  .RulesCrypto~state says so and why.
 *  Tom Dyer's circular of 9 December 2026: crypto in every deployment and test
 *  goes through Foreign Runtime.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
x = .RulesCrypto~install

::requires "CryptoForeignRuntimeProvider.cls"

::class RulesCrypto public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::constant provider "foreign.openssl.crypto"
::method state class
  expose state
  if \var("state") then return "PURE: not installed"
  return state
::method install class
  expose state
  if var("state") then return state
  bridge = value("CORNERMAN_CRYPTO_BRIDGE", , "ENVIRONMENT"); if bridge == "" then bridge = .CryptoForeignRuntimeInstaller~defaultDirectBridge
  if \SysFileExists(bridge) then do; state = "PURE: no bridge at" bridge; return state; end
  signal on syntax name broke
  x = .CryptoForeignRuntimeInstaller~install(bridge); state = self~provider
  /* installed is no proof: one known digest */
  if .SHA256~new("abc")~digest~lower \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then state = "PURE: the provider gave a wrong digest"
  return state
broke:
  state = "PURE:" condition("O")~message; return state
