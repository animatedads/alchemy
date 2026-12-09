/* RtoFastCrypto.cls - test support for alchemy_rto_core v0.1-dev5.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 *
 * Standing rule 2 (Tom Dyer, 9 Dec 2026): every test uses the Foreign Runtime
 * provider for all crypto Crypto supports there.  The pure-ooRexx code is the
 * fallback only, and a test that passed on it is not a pass.
 *
 * RTO core itself is unchanged: it calls the public Crypto classes, and the
 * provider installed in the process answers them.  These tests prove that:
 * every Crypto operation that an RTO call makes must leave Runtime Reference
 * evidence COMPLETED by foreign.openssl.crypto.
 *
 * The broker's own lastEvidence keeps only the last operation, and one RTO
 * call makes several (a capture with a seal is SHA-512 then HMAC or Ed25519).
 * RtoEvidenceBroker is the Runtime Reference broker with recordEvidence
 * extended to keep every record as well.
 */

::class RtoEvidenceBroker subclass RuntimeImplementationBroker public

::method init
  expose seen
  seen = .Array~new
  forward class (super)

::method recordEvidence
  expose seen
  use strict arg evidence
  if evidence \== .nil then seen~append(evidence)
  forward class (super)

::method reset
  expose seen
  seen = .Array~new

::method seen
  expose seen
  return seen

/* Installs the provider with the default bridges of the Crypto package on
 * REXX_PATH.  No provider means no test: exit 3, never a quiet fallback. */
::routine rtoInstallFastCrypto public
  broker = .RtoEvidenceBroker~new
  signal on syntax name noProvider
  installed = .CryptoForeignRuntimeInstaller~install(, broker)
  signal off syntax
  say 'crypto: foreign.openssl.crypto installed'
  return broker
noProvider:
  say 'FAIL Foreign Runtime crypto provider not installed:' condition('O')~additional~makeString('line', ' ')
  exit 3

/* '' when every evidence record since the last reset is COMPLETED by
 * foreign.openssl.crypto and every wanted operation appears; else the reason. */
::routine rtoFastProblem public
  use strict arg broker, wanted
  seen = broker~seen
  if seen~items = 0 then return 'no crypto evidence (pure ooRexx path?)'
  ops = ''
  do e over seen
    if e~outcomeCode \== 'COMPLETED' then return e~operationId 'not completed:' e~outcomeCode e~detail
    if e~providerId \== 'foreign.openssl.crypto' then return e~operationId 'answered by' e~providerId
    ops = ops e~operationId
  end
  do w over wanted~makeArray(' ')
    if wordPos(w, ops) = 0 then return 'no evidence for' w '(seen:' ops~strip')'
  end
  return ''

::requires 'RuntimeImplementationReference.cls'
::requires 'crypto.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
