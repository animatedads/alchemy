/* RTO2Pair.cls - the RTO2 LIVE/SPARE pair as a runtime that does not know
 * its transport.  alchemy_rto_pair v0.1-dev1.
 *
 * Architecture: Tom Dyer (9 Dec 2026: jobs run on RTO2 with failover; the
 * LIVE mirrors every committed step to a SPARE that holds state and runs
 * nothing; on loss of the LIVE the SPARE is promoted at a higher epoch from
 * its last commit, and the job does not notice).
 * Coding: Claude (Opus 5.5), Estate Jobs chat, 10 Dec 2026.  The protocol
 * is the one the grid emulator's MiEmulator speaks (rexxos_grid_emulator,
 * Claude (Opus 5.5), grid chat): the same message types and fields, so the
 * two can be compared line by line.  The core is alchemy_rto_core v0.1-dev6
 * (dev3 by ChatGPT; dev4 to dev6 by Claude), unchanged.
 *
 * THE PART.  Any subclass of AlchemyClusteredApp that also answers:
 *   finished                    .true when there is nothing left to do
 *   proposeNext                 the next step as a state image; changes nothing
 *   commitMirrored(state, seq)  take the image as committed step seq (ACTIVE)
 *   commitLocal(state)          the same with no SPARE to mirror to
 * The grid emulator's ClusterPart is one.
 *
 * THE SENDER.  Any object that answers
 *   pairSend(toRole, type, partId, fields)   -> .true if taken for delivery
 * toRole is "SPARE" or "LIVE": whoever holds that role of the part now.
 * Delivery may lose, repeat or delay a message; it must not alter one
 * unnoticed (the envelope's digest and seal catch that).
 *
 * MESSAGES (fields is a Directory):
 *   DELTA, BASELINE      env (the envelope's wire text), seq, epoch
 *   ACK, BASELINE_ACK    seq, epoch
 *   COMMIT               seq, epoch
 *
 * WHO DECIDES THE LIVE IS LOST is not here: heartbeats in the grid
 * emulator, Job-to-Node leases in Estate Jobs, the dead-MU quorum later.
 * That authority calls promote(newEpoch) on the SPARE's runtime, with an
 * epoch higher than any the old LIVE held.
 */

::class RTO2PairBuild public
::constant VERSION "0.1-dev1"
::constant API "alchemy.rto.pair/0.1"
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-10"

/* ------------------------------------------------------------------ */
/* The LIVE half                                                        */
/* ------------------------------------------------------------------ */
::class RTO2PairLive public
::attribute part get
::attribute partId get
::attribute paired get          /* a SPARE has acknowledged a BASELINE and holds this part's state */
::attribute waiting get         /* "" | the sequence awaiting its ACK | "B" (a BASELINE awaiting its ACK) */
::attribute protection get      /* REQUIRED: never step without a SPARE.  PREFERRED: step alone and say so */
::attribute stoodDown get
::attribute committed get       /* steps committed after a SPARE's ACK */
::attribute alone get           /* steps committed with no SPARE (PREFERRED only) */
::attribute resent get

::method init
  expose part partId sender sealer protection resendSeconds paired waiting stoodDown committed alone resent pending sent sentType sentAt
  use strict arg part, partId, sender, sealer = .nil, protection = "REQUIRED", resendSeconds = 3
  if part~resolvedRole \== "ACTIVE" then raise syntax 93.900 array("RTO2PairLive needs an ACTIVE part;" partId "is" part~resolvedRole)
  protection = protection~upper
  if protection \== "REQUIRED" & protection \== "PREFERRED" then raise syntax 93.900 array("protection is REQUIRED or PREFERRED, not" protection)
  paired = .false
  waiting = ""
  stoodDown = .false
  committed = 0
  alone = 0
  resent = 0
  pending = .nil
  sent = .nil
  sentType = ""
  sentAt = 0

::method epoch
  expose part
  return part~activationEpoch

/* A SPARE has been hosted (the first one, or a new one after a loss): it
   is sent this part's committed state.  Nothing steps until it answers. */
::method pairWith
  expose part partId sender sealer paired waiting pending sent sentType sentAt
  use strict arg now
  paired = .false
  pending = .nil
  env = .AlchemyRTO~captureReplay(part, part~rtoExportState, part~committedSequence, part~committedSequence, sealer)
  d = .Directory~new
  d["env"] = env~toWire
  d["seq"] = part~committedSequence
  d["epoch"] = part~activationEpoch
  waiting = "B"
  sent = d
  sentType = "BASELINE"
  sentAt = now
  return sender~pairSend("SPARE", "BASELINE", partId, d)

/* The SPARE is gone.  A step that was awaiting its ACK is forgotten: it
   was never committed, and is proposed again. */
::method loseSpare
  expose paired waiting pending sent
  paired = .false
  waiting = ""
  pending = .nil
  sent = .nil

/* One step.  Answers:
   FINISHED    nothing left
   STOOD_DOWN  this LIVE was deposed
   WAITING     an image is with the SPARE, unanswered
   SUSPENDED   no SPARE, and protection is REQUIRED: nothing was done
   ALONE       committed with no SPARE (PREFERRED)
   SENT        the step's image went to the SPARE; it commits on the ACK */
::method step
  expose part partId sender sealer protection paired waiting stoodDown alone pending sent sentType sentAt
  use strict arg now
  if stoodDown then return "STOOD_DOWN"
  if part~finished then return "FINISHED"
  if waiting \== "" then return "WAITING"
  if \paired then do
    if protection == "REQUIRED" then return "SUSPENDED"
    state = part~proposeNext
    ignore = part~commitLocal(state)
    alone += 1
    return "ALONE"
  end
  state = part~proposeNext
  seq = part~committedSequence + 1
  env = .AlchemyRTO~captureReplay(part, state, seq, part~committedSequence, sealer)
  d = .Directory~new
  d["env"] = env~toWire
  d["seq"] = seq
  d["epoch"] = part~activationEpoch
  pending = state
  waiting = seq
  sent = d
  sentType = "DELTA"
  sentAt = now
  ignore = sender~pairSend("SPARE", "DELTA", partId, d)      /* a failed send is resent by tick */
  return "SENT"

/* The SPARE holds the image: commit it here, then tell the SPARE.
   COMMITTED, IGNORED (not the awaited answer) or REFUSED. */
::method onAck
  expose part partId sender waiting stoodDown pending committed sent
  use strict arg seq, epoch = ""
  if stoodDown then return "IGNORED"
  if waiting == "" | waiting == "B" then return "IGNORED"
  if \datatype(seq, "W") then return "IGNORED"
  if seq \= waiting then return "IGNORED"
  if epoch \== "" then if epoch \= part~activationEpoch then return "IGNORED"
  state = pending
  waiting = ""
  pending = .nil
  sent = .nil
  if \part~commitMirrored(state, seq) then return "REFUSED"
  committed += 1
  c = .Directory~new
  c["seq"] = seq
  c["epoch"] = part~activationEpoch
  ignore = sender~pairSend("SPARE", "COMMIT", partId, c)
  return "COMMITTED"

/* PAIRED or IGNORED */
::method onBaselineAck
  expose part paired waiting stoodDown sent
  use strict arg seq, epoch = ""
  if stoodDown then return "IGNORED"
  if waiting \== "B" then return "IGNORED"
  if epoch \== "" then if epoch \= part~activationEpoch then return "IGNORED"
  if seq \= part~committedSequence then return "IGNORED"
  waiting = ""
  sent = .nil
  paired = .true
  return "PAIRED"

/* an image that has had no answer for resendSeconds goes again */
::method tick
  expose partId sender waiting stoodDown sent sentType sentAt resendSeconds resent
  use strict arg now
  if stoodDown | waiting == "" | sent == .nil then return ""
  if now - sentAt < resendSeconds then return ""
  sentAt = now
  resent += 1
  ignore = sender~pairSend("SPARE", sentType, partId, sent)
  return "RESENT"

/* The part is LIVE elsewhere at a higher epoch: stop.  Nothing this LIVE
   proposed and did not commit is kept. */
::method onFenced
  expose part stoodDown waiting pending sent
  use strict arg epoch
  if \datatype(epoch, "W") then return "IGNORED"
  if epoch <= part~activationEpoch then return "IGNORED"
  stoodDown = .true
  waiting = ""
  pending = .nil
  sent = .nil
  return "STOOD_DOWN"

::method standDown
  expose stoodDown waiting pending sent
  stoodDown = .true
  waiting = ""
  pending = .nil
  sent = .nil

/* ------------------------------------------------------------------ */
/* The SPARE half: holds state, runs nothing                            */
/* ------------------------------------------------------------------ */
::class RTO2PairSpare public
::attribute part get
::attribute partId get
::attribute applied get         /* images applied */
::attribute refused get         /* images and commits refused */
::attribute lastRefusal get

::method init
  expose part partId sender verifier applied refused lastRefusal lastSeq lastEpoch
  use strict arg part, partId, sender, verifier = .nil
  if part~resolvedRole \== "REPLAY" then raise syntax 93.900 array("RTO2PairSpare needs a REPLAY part;" partId "is" part~resolvedRole)
  applied = 0
  refused = 0
  lastRefusal = ""
  lastSeq = ""
  lastEpoch = ""

/* A DELTA or a BASELINE from the LIVE.  Every check of alchemy_rto_core
   runs before the state is touched: logical identity, sequences, not
   stale, not from an older epoch (RTO_FENCED), digest, and the seal when
   this SPARE was given a verifier.  Answers APPLIED, REPEAT (the answer
   was lost; it is sent again), or "REFUSED" and the RTO_ reason; a
   refused image leaves this SPARE as it was and gets no answer. */
::method onImage
  expose part partId sender verifier applied refused lastRefusal lastSeq lastEpoch
  use strict arg type, wire
  baseline = (type == "BASELINE")
  ackType = "ACK"
  if baseline then ackType = "BASELINE_ACK"
  signal on syntax name notAdmitted
  env = .AlchemyRTOEnvelope~fromWire(wire)
  if "" || env~sequence == "" || lastSeq & "" || env~epoch == "" || lastEpoch then do
    ignore = .AlchemyRTO~admitReplay(env, part, verifier)
    signal off syntax
    self~answer(ackType, env~sequence, env~epoch)
    return "REPEAT"
  end
  /* a BASELINE at the sequence a new SPARE already stands at (a part that
     has committed nothing yet): admitted, and there is nothing to apply */
  if baseline then if env~sequence = part~committedSequence & part~replaySequence = part~committedSequence then do
    ignore = .AlchemyRTO~admitReplay(env, part, verifier)
    signal off syntax
    lastSeq = env~sequence
    lastEpoch = env~epoch
    self~answer(ackType, env~sequence, env~epoch)
    return "APPLIED"
  end
  ok = part~applyReplayEnvelope(env, baseline, verifier)
  signal off syntax
  if \ok then do
    refused += 1
    lastRefusal = "RTO_SEQUENCE: image" env~sequence "is not after this replica's" part~replaySequence
    return "REFUSED" lastRefusal
  end
  applied += 1
  lastSeq = env~sequence
  lastEpoch = env~epoch
  self~answer(ackType, env~sequence, env~epoch)
  return "APPLIED"
notAdmitted:
  refused += 1
  co = condition("O")
  lastRefusal = ""
  if co["ADDITIONAL"] \== .nil then lastRefusal = co["ADDITIONAL"]~makeString("L", " ")
  if lastRefusal == "" then lastRefusal = co["MESSAGE"]
  return "REFUSED" lastRefusal

::method answer private
  expose partId sender
  use strict arg type, seq, epoch
  a = .Directory~new
  a["seq"] = seq
  a["epoch"] = epoch
  ignore = sender~pairSend("LIVE", type, partId, a)

/* The LIVE committed the image this SPARE holds.  COMMITTED or REFUSED
   (out of order, or from an older epoch: fenced). */
::method onCommit
  expose part refused lastRefusal
  use strict arg seq, epoch
  if part~acceptReplayCommitAt(seq, epoch) then return "COMMITTED"
  /* a repeat of a commit already taken, from this epoch or a later one */
  if datatype(seq, "W") then if datatype(epoch, "W") then if epoch >= part~activationEpoch then if seq = part~committedSequence then return "COMMITTED"
  refused += 1
  lastRefusal = "commit" seq "at epoch" epoch "is out of order or fenced (this replica: committed" part~committedSequence || ", epoch" part~activationEpoch || ")"
  return "REFUSED"

/* The LIVE is lost, by the word of whoever has that authority.  This
   SPARE's part becomes ACTIVE at newEpoch from its last commit: anything
   it held past that commit is rolled back (alchemy_rto_core does that),
   and the answer is the LIVE runtime that carries on.  .nil if newEpoch
   is not higher than this part's own: nothing was changed. */
::method promote
  expose part partId
  use strict arg newEpoch, sender, sealer = .nil, protection = "REQUIRED", resendSeconds = 3
  if \part~promote(newEpoch) then return .nil
  return .RTO2PairLive~new(part, partId, sender, sealer, protection, resendSeconds)

::requires "AlchemyClusteredApp.cls"
::requires "AlchemyRTO.cls"
