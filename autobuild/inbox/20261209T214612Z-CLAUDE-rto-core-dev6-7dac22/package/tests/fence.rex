/* alchemy_rto_core dev5/dev6: replay envelopes between replicas of one logical job.  Claude (Opus 5.5), 9 Dec 2026. */
pass=0; fail=0
broker=rtoInstallFastCrypto()
k=.CryptoHash~hashString("alchemy.rto2.seal/1:aa", "SHA512")~lower
sealer=.AlchemyRTOHmacSealer~new("rto2-pair", k)
other=.AlchemyRTOHmacSealer~new("rto2-pair", .CryptoHash~hashString("other", "SHA512")~lower)
old=.RTO2CountJob~new("RUN1","A","ACTIVE",.nil); ignore=old~negotiateRole("ACTIVE",1)        /* deposed ACTIVE, epoch 1 */
live=.RTO2CountJob~new("RUN1","B","ACTIVE",.nil); ignore=live~negotiateRole("ACTIVE",2)      /* current ACTIVE, epoch 2 */
spare=.RTO2CountJob~new("RUN1","A2","REPLAY",.nil); ignore=spare~negotiateRole("REPLAY",2)   /* rejoined spare, epoch 2 */
call expect "an epoch-1 image to an epoch-2 replica", "RTO_FENCED", .AlchemyRTO~captureReplay(old, old~stateFor(7), 1, 0, sealer)
call expect "an image for another logical job", "RTO_WRONG_TARGET", .AlchemyRTO~captureReplay(.RTO2CountJob~new("RUN2","B","ACTIVE",.nil)~~negotiateRole("ACTIVE",2), live~stateFor(7), 1, 0, sealer)
e=.AlchemyRTO~captureReplay(live, live~stateFor(7), 1, 0, sealer); e~objects["RUN1"]["value"]=999
call expect "state changed after capture", "RTO_DIGEST", e
call expect "sealed with another key", "RTO_SEAL", .AlchemyRTO~captureReplay(live, live~stateFor(7), 1, 0, other)
call check spare~value=0, "the replica is untouched after every refusal"
e=.AlchemyRTO~captureReplay(live, live~stateFor(7), 1, 0, sealer)
w=.AlchemyRTOEnvelope~fromWire(e~toWire)
call check spare~applyReplayEnvelope(w, .false, sealer) & spare~value=7, "a current-epoch image over the wire is applied (value 7)"
call check \spare~acceptReplayCommitAt(1, 1), "a commit notice from epoch 1 is refused"
call check spare~acceptReplayCommitAt(1, 2) & spare~committedValue=7, "the commit notice from epoch 2 commits"
call expect "an image older than what the replica committed", "RTO_STALE", .AlchemyRTO~captureReplay(live, live~stateFor(5), 1, 0, sealer)
p=rtoFastProblem(broker, "crypto.sha512.digest/1 crypto.hmac.sha512.digest/1")
call check p=="", "every digest and seal answered by foreign.openssl.crypto" p
say "RESULT pass="pass "fail="fail
exit (fail>0)
expect:
  use arg what, code, env, mode
  signal on syntax name refused
  ignore=spare~applyReplayEnvelope(.AlchemyRTOEnvelope~fromWire(env~toWire), .false, sealer)
  if mode=="skip" then do; call check 1, what "(sequence not after the replica's: not applied)"; return; end
  call check 0, what "-> accepted, expected" code
  return
refused:
  t=condition("O")["ADDITIONAL"]~makeString
  call check pos(code, t)>0, what "->" t~left(110)
  return
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
::requires "RTO2CountJob.cls"
::requires "AlchemyRTO.cls"
::requires "RtoFastCrypto.cls"
