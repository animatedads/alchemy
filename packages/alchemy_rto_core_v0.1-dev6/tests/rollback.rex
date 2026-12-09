/* alchemy_rto_core dev6: a promoted REPLAY rolls its sequence back with its state.  Claude (Opus 5.5), 9 Dec 2026.
   Found by the MU emulator: the spare had applied step 6 but not its commit when the live was killed; after the
   promotion its next mirrored commit was refused while its new spare took the COMMIT. */
pass=0; fail=0
broker=rtoInstallFastCrypto()
k=.CryptoHash~hashString("alchemy.rto2.seal/1:bb", "SHA512")~lower
sealer=.AlchemyRTOHmacSealer~new("rto2-pair", k)
live=.RTO2CountJob~new("RUN1","A","ACTIVE",.nil); ignore=live~negotiateRole("ACTIVE",1)
spare=.RTO2CountJob~new("RUN1","B","REPLAY",.nil); ignore=spare~negotiateRole("REPLAY",1)
w=.AlchemyRTOEnvelope~fromWire(.AlchemyRTO~captureReplay(live, live~stateFor(5), 1, 0, sealer)~toWire)
call check spare~applyReplayEnvelope(w, .false, sealer) & spare~acceptReplayCommitAt(1, 1), "step 1 applied and committed on the spare"
call check live~commitMirroredValue(5, 1), "the live commits step 1 after the ACK"
w=.AlchemyRTOEnvelope~fromWire(.AlchemyRTO~captureReplay(live, live~stateFor(9), 2, 1, sealer)~toWire)
call check spare~applyReplayEnvelope(w, .false, sealer) & spare~value=9, "step 2 applied, not committed (the live dies here)"
call check spare~promote(2), "the spare is promoted at epoch 2"
call check spare~value=5 & spare~committedSequence=1, "it rolls back to the committed step 1 (value 5)"
call check spare~commitMirroredState("STEP-2", 2), "its next mirrored commit, step 2, is accepted"
call check spare~committedSequence=2, "committed sequence is now 2"
p=rtoFastProblem(broker, "crypto.sha512.digest/1 crypto.hmac.sha512.digest/1")
call check p=="", "every digest and seal answered by foreign.openssl.crypto" p
say "RESULT pass="pass "fail="fail
exit (fail>0)
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
::requires "RTO2CountJob.cls"
::requires "AlchemyRTO.cls"
::requires "RtoFastCrypto.cls"
