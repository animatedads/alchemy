/* negative.rex - proves the dev5 gate: with the Foreign Runtime switched off,
 * the same capture runs on the pure-ooRexx fallback and the gate must say so.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 *   rexx negative.rex */
broker = rtoInstallFastCrypto()
j = .RTO2CountJob~new('C1', 'MI-A', 'ACTIVE', .nil)
j~negotiateRole('ACTIVE', 1)
j~commitLocalValue(41)
broker~reset
r = .AlchemyRTO~capture(j, 1, 1)
fastProblem = rtoFastProblem(broker, 'crypto.sha512.digest/1')
if fastProblem \== '' then do; say 'FAIL control: provider path not seen -' fastProblem; exit 1; end
say 'PASS control: capture answered by the Foreign Runtime'
.CryptoLibraryBuild~referenceSwitch = .nil      -- the provider is gone
broker~reset
r = .AlchemyRTO~capture(j, 1, 1)
fastProblem = rtoFastProblem(broker, 'crypto.sha512.digest/1')
if fastProblem == '' then do; say 'FAIL gate passed a pure-ooRexx capture'; exit 1; end
say 'PASS gate refuses the pure-ooRexx path:' fastProblem
exit 0

::requires 'RTO2CountJob.cls'
::requires 'AlchemyRTO.cls'
::requires 'RtoFastCrypto.cls'
