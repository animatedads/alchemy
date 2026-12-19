/* rto_oorexx_admit.rex FILE EPOCH KEYHEX -- rto_oorexx.rex admit, with the replica's epoch and the seal key given:
   a REPLAY ClusterPart (alchemy_rto_core dev6) at EPOCH, committed 0, applies the envelope in FILE; prints the outcome.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg file epoch key .
sealer=.AlchemyRTOHmacSealer~new("grid-emulator", key)
app=.ClusterPart~new("J1.P1", "MI2", "REPLAY", 1, 40, .Probe~new)
ignore=app~negotiateRole("REPLAY", epoch)
text=charin(file, 1, chars(file)); call charout file
signal on syntax name refused
env=.AlchemyRTOEnvelope~fromWire(text)
ok=app~applyReplayEnvelope(env, .false, sealer)
say "ooRexx applied:" ok "idx="app~idx "acc="app~acc
exit 0
refused:
say "ooRexx REFUSED:" condition("O")["ADDITIONAL"]~makeString
exit 0
::class Probe
::method zero; return "0 0 0 0 0 0"
::method add; use arg a, b; return a
::method compute; return "0 0 0 0 0 0"
::requires "ClusterPart.cls"
