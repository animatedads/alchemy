/* CornermanCrypto.cls -- dev17: crypto through Foreign Runtime in
 * production, not only in tests. The program that starts the work installs
 * Crypto v0.8.5's Foreign Runtime provider (SHA-256, SHA-512, HMAC-SHA-512,
 * SipHash, ChaCha20, Ed25519, X25519, RSA by OpenSSL 3); pure ooRexx is the
 * fallover, and when Cornerman runs on it, it says so.
 *
 *  Architecture: Tom Dyer (9 Dec 2026, the estate-first circular: crypto in
 *                every deployment and test through Foreign Runtime, with
 *                .CryptoForeignRuntimeInstaller~install in the program that
 *                starts the work).
 *  Code:         Claude (Opus 5.5), 2026-12-09
 *  Expectations: tests/estate/expected.txt ES01-ES03 (REQ-00009193)
 *  Kit:          oorexx_crypto_v0.8.5 CryptoForeignRuntimeInstaller,
 *                runtime_reference_v0.4 RuntimeImplementationBroker
 *
 *  .CmCrypto~install(bridge)  bridge: cornerman.conf's CRYPTOBRIDGE, else the
 *                             environment's CORNERMAN_CRYPTO_BRIDGE, else
 *                             Crypto's own default. Installs once; answers
 *                             the provider id, or "PURE".
 *  .CmCrypto~status            "foreign.openssl.crypto" or "PURE"
 *  .CmCrypto~reason            why PURE, else ""
 *  .CmCrypto~evidenceLine      a SHA-256 is computed and the broker asked
 *                             who answered it
 */

::requires "CryptoForeignRuntimeProvider.cls"

::class CmCrypto public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-09"
::constant PROVIDER "foreign.openssl.crypto"
::constant PROBE_OPERATION "crypto.sha256.digest/1"

::method status class
  expose state
  if \var("state") then return "PURE"
  return state

::method reason class
  expose why
  if \var("why") then return "not installed"
  return why

::method chooseBridge class
  use strict arg configured = ""
  if configured \== .nil then if configured \== "" then return configured
  fromEnv = value("CORNERMAN_CRYPTO_BRIDGE", , "ENVIRONMENT")
  if fromEnv \== "" then return fromEnv
  bridge = .CryptoForeignRuntimeInstaller~defaultDirectBridge
  /* Crypto v0.8.4 built its default as "<src>//../native/...", which ooRexx
     normalises lexically; v0.8.5 builds it from the package root */
  if bridge~pos("/../native/") > 0 then do
    src = bridge~left(bridge~pos("/../native/") - 1)~strip("T", "/")
    bridge = src~left(src~lastPos("/")) || "native/openssl_direct.bridge.json"
  end
  return bridge

::method install class
  expose state why
  use strict arg configured = ""
  if var("state") then if state == self~PROVIDER then return state
  bridge = self~chooseBridge(configured)
  state = "PURE"
  if \SysFileExists(bridge) then do
    why = "no Foreign Runtime bridge at" bridge
    return state
  end
  signal on syntax name failed
  installed = .CryptoForeignRuntimeInstaller~install(bridge)
  signal off syntax
  /* installed is not proof: ask the broker who answers a digest */
  ev = self~probe
  if ev == .nil then do
    why = "the broker gave no evidence for" self~PROBE_OPERATION
    return state
  end
  if ev~providerId \== self~PROVIDER then do
    why = self~PROBE_OPERATION "was answered by" ev~providerId ev~outcomeCode
    return state
  end
  state = self~PROVIDER
  why = ""
  return state
failed:
  signal off syntax
  why = "install failed:" condition("O")~message
  return state

::method probe class
  /* one digest, then the broker's record of who computed it */
  x = .SHA256~new("cornerman crypto probe")~digest
  broker = .RuntimeImplementationSwitch~broker
  if broker == .nil then return .nil
  ev = broker~lastEvidence
  if ev == .nil then return .nil
  if ev~operationId \== self~PROBE_OPERATION then return .nil
  return ev

::method evidenceLine class
  ev = self~probe
  if ev == .nil then return "crypto evidence none"
  return "crypto evidence" ev~operationId ev~providerId

::method versionLines class
  /* for "rexx cornerman.rex version" */
  out = .array~new
  if self~status == self~PROVIDER then out~append("crypto" self~status)
  else out~append("crypto PURE fallover:" self~reason)
  out~append(self~evidenceLine)
  return out
