/* rto_oorexx.rex MODE FILE -- the ooRexx end of the RTO2 cross-test, with alchemy_rto_core dev6 and ClusterPart.
   capture: write FILE: a replay envelope (J1.P1, sequence 3, committed 2, epoch 1), sealed under the test key.
   admit:   read FILE (written by cREXX) and apply it to a REPLAY ClusterPart at epoch 1; print the outcome.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026. */
parse arg mode file .
sealer=.AlchemyRTOHmacSealer~new("grid-emulator", "aa"~copies(32))
if mode=="capture" then do
  app=.ClusterPart~new("J1.P1", "MI1", "ACTIVE", 1, 40, .Probe~new)
  ignore=app~negotiateRole("ACTIVE", 1)
  st=.directory~new; st["idx"]=3; st["acc"]="75 1000 9000 12345 4911 525767003735"; st["cIdx"]=2; st["cAcc"]="50 690 6000 8000 3000 400000000000"
  env=.AlchemyRTO~captureReplay(app, st, 3, 2, sealer)
  call charout file, env~toWire; call charout file
  exit 0
end
app=.ClusterPart~new("J1.P1", "MI2", "REPLAY", 1, 40, .Probe~new)
ignore=app~negotiateRole("REPLAY", 1)
text=charin(file, 1, chars(file)); call charout file
signal on syntax name refused
env=.AlchemyRTOEnvelope~fromWire(text)
ok=app~applyReplayEnvelope(env, .false, sealer)
say "ooRexx applied:" ok "idx="app~idx "acc="app~acc
exit 0
refused:
say "ooRexx REFUSED:" condition("O")["ADDITIONAL"]~makeString~left(90)
exit 0
::class Probe
::method zero; return "0 0 0 0 0 0"
::method add; use arg a, b; return a
::method compute; return "0 0 0 0 0 0"
::requires "ClusterPart.cls"
