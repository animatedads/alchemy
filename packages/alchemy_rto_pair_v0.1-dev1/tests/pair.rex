/* pair.rex - alchemy_rto_pair v0.1-dev1: the LIVE/SPARE runtime against a
 * wire the test drives by hand.  Every seal and check must be answered by
 * foreign.openssl.crypto (Tom Dyer's standing rule of 9 Dec 2026).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 *   rexx pair.rex            prints PASS or FAIL per check, then RESULT
 */
broker = rtoInstallFastCrypto()
pass = 0; fail = 0
N = 12                     /* the job: the sum of k*k for k = 1..12 */
want = 650
ka = .Ed25519~keypair("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
kb = .Ed25519~keypair("4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb")
sealA = .AlchemyRTOEd25519Sealer~new("node-A", ka["private"])
sealB = .AlchemyRTOEd25519Sealer~new("node-B", kb["private"])
trustA = .AlchemyRTOEd25519Verifier~new~trustKey("node-A", ka["public"])
trustB = .AlchemyRTOEd25519Verifier~new~trustKey("node-B", kb["public"])

/* 1. undisturbed */
journal = .array~new; wire = .TestWire~new
a = part("ACTIVE", "node-A", 1, journal); b = part("REPLAY", "node-B", 1, journal)
live = .RTO2PairLive~new(a, "P1", wire, sealA); spare = .RTO2PairSpare~new(b, "P1", wire, trustA)
wire~hold("LIVE", live); wire~hold("SPARE", spare)
call check live~step(0) == "SUSPENDED" & a~committedSequence = 0, "REQUIRED: with no SPARE a step does nothing (SUSPENDED)"
broker~reset
ignore = live~pairWith(0); ignore = wire~drain
call check live~paired, "a BASELINE at step 0 pairs a new SPARE"
problem = rtoFastProblem(broker, "crypto.sha512.digest/1 crypto.ed25519.sign/1 crypto.ed25519.verify/1")
call check problem == "", "the BASELINE's digest, seal and check were answered by the Foreign Runtime" problem
broker~reset
ended = run(live, wire, 0)
call check ended == "FINISHED" & a~cSum = want, "undisturbed: the LIVE finishes with" a~cSum "(want" want || ")"
call check b~cSum = want & b~committedSequence = N, "the SPARE holds the same committed state:" b~cSum "at step" b~committedSequence
call check journal~items = N & live~committed = N & live~alone = 0, "every step committed once, after the SPARE's ACK (" || journal~items || ")"
problem = rtoFastProblem(broker, "crypto.sha512.digest/1 crypto.ed25519.sign/1 crypto.ed25519.verify/1")
call check problem == "", "every step's digest, seal and check were answered by the Foreign Runtime" problem

/* 2. PREFERRED runs alone and says so */
j2 = .array~new; w2 = .TestWire~new
a2 = part("ACTIVE", "node-A", 1, j2)
l2 = .RTO2PairLive~new(a2, "P1", w2, sealA, "PREFERRED")
call check l2~step(0) == "ALONE" & l2~alone = 1 & a2~committedSequence = 1, "PREFERRED: with no SPARE a step is committed ALONE and counted"

/* 3. a lost DELTA and a lost ACK: resent, committed once */
journal = .array~new; wire = .TestWire~new
a = part("ACTIVE", "node-A", 1, journal); b = part("REPLAY", "node-B", 1, journal)
live = .RTO2PairLive~new(a, "P1", wire, sealA); spare = .RTO2PairSpare~new(b, "P1", wire, trustA)
wire~hold("LIVE", live); wire~hold("SPARE", spare)
ignore = live~pairWith(0); ignore = wire~drain
wire~drop("DELTA")
call check live~step(10) == "SENT" & wire~drain = 0 & live~step(10) == "WAITING", "a lost DELTA: the LIVE waits"
call check live~tick(11) == "" & live~tick(13) == "RESENT", "... and resends it after 3 s, not before"
ignore = wire~drain
call check a~committedSequence = 1 & b~committedSequence = 1, "... and the step commits on both"
wire~drop("ACK")
ignore = live~step(20); ignore = wire~drain
call check a~committedSequence = 1 & b~replaySequence = 2, "a lost ACK: the SPARE holds the image, the LIVE has not committed"
ignore = live~tick(23); said = wire~deliverOne
call check said == "REPEAT", "the resent image is a REPEAT to the SPARE (" || said || ")"
ignore = wire~drain
call check a~committedSequence = 2 & b~committedSequence = 2 & journal~items = 2 & spare~applied = 2, "... answered again, committed once"
call check live~onAck(2, 1) == "IGNORED" & live~onAck(7, 1) == "IGNORED", "a late or stray ACK is ignored"
ignore = live~step(30)
call check live~onAck(3, 9) == "IGNORED" & a~committedSequence = 2, "an ACK from another epoch is ignored"
ignore = wire~drain

/* 4. the LIVE is lost with an image at the SPARE that was never committed */
journal = .array~new; wire = .TestWire~new
a = part("ACTIVE", "node-A", 1, journal); b = part("REPLAY", "node-B", 1, journal)
live = .RTO2PairLive~new(a, "P1", wire, sealA); spare = .RTO2PairSpare~new(b, "P1", wire, trustA)
wire~hold("LIVE", live); wire~hold("SPARE", spare)
ignore = live~pairWith(0); ignore = wire~drain
do 5; ignore = live~step(0); ignore = wire~drain; end
ignore = live~step(0); said = wire~deliverOne         /* step 6 reaches the SPARE */
wire~clear; wire~vacate("LIVE")                       /* ... and the LIVE is gone before the ACK */
call check said == "APPLIED" & b~replaySequence = 6 & b~committedSequence = 5, "LIVE lost mid-step: the SPARE holds image 6, committed 5"
call check spare~promote(1, wire, sealB) == .nil & b~resolvedRole == "REPLAY", "promotion at the old epoch is refused; nothing changes"
live2 = spare~promote(2, wire, sealB)
call check live2 \== .nil & b~resolvedRole == "ACTIVE" & b~activationEpoch = 2, "the SPARE is promoted at epoch 2"
call check b~committedSequence = 5 & b~replaySequence = 5 & b~cSum = 55, "... from its last commit: image 6 is rolled back (sum" b~cSum || ")"
wire~hold("LIVE", live2); wire~vacate("SPARE")
call check live2~step(0) == "SUSPENDED", "the new LIVE does not run unprotected (REQUIRED)"
c = part("REPLAY", "node-C", 2, journal)
spare2 = .RTO2PairSpare~new(c, "P1", wire, trustB)
wire~hold("SPARE", spare2)
ignore = live2~pairWith(0); ignore = wire~drain
call check live2~paired & c~committedSequence = 5 & c~cSum = 55, "a new SPARE is brought up from a BASELINE at step 5"
before = journal~items
ended = run(live2, wire, 0)
call check ended == "FINISHED" & b~cSum = want & c~cSum = want, "the job finishes with" b~cSum "(want" want || "), and the new SPARE agrees"
call check journal~items - before = 7 & live2~committed = 7, "the promoted LIVE itself committed 7 steps (6 to 12)"
call check onceEach(journal, N), "every step 1 to" N "was committed exactly once"

/* 5. the deposed LIVE comes back */
wire~clear
ignore = live~step(0)                     /* it still holds image 6 awaiting its ACK: it resends */
ignore = live~tick(99); said = wire~deliverOne
call check said~word(1) == "REFUSED" & said~pos("RTO_FENCED") > 0, "the deposed LIVE's image is refused by the new SPARE: RTO_FENCED"
call check c~committedSequence = N & c~cSum = want, "... which is left untouched"
call check spare2~onCommit(6, 1) == "REFUSED", "its COMMIT at the old epoch is refused"
call check live~onFenced(1) == "IGNORED" & live~onFenced(2) == "STOOD_DOWN" & live~step(0) == "STOOD_DOWN", "told of epoch 2, it stands down"
call check a~committedSequence = 5, "... having committed nothing after step 5"

/* 6. the LIVE is lost after its own commit, before the SPARE hears of it */
journal = .array~new; wire = .TestWire~new
a = part("ACTIVE", "node-A", 1, journal); b = part("REPLAY", "node-B", 1, journal)
live = .RTO2PairLive~new(a, "P1", wire, sealA); spare = .RTO2PairSpare~new(b, "P1", wire, trustA)
wire~hold("LIVE", live); wire~hold("SPARE", spare)
ignore = live~pairWith(0); ignore = wire~drain
do 2; ignore = live~step(0); ignore = wire~drain; end
wire~drop("COMMIT")
ignore = live~step(0); ignore = wire~drain
call check a~committedSequence = 3 & b~committedSequence = 2 & b~replaySequence = 3, "LIVE committed step 3; its COMMIT never reached the SPARE"
wire~vacate("LIVE")
live2 = spare~promote(2, wire, sealB, "PREFERRED")
wire~hold("LIVE", live2); wire~vacate("SPARE")
ended = run(live2, wire, 0)
call check ended == "FINISHED" & b~cSum = want, "the promoted SPARE redoes step 3 and finishes with" b~cSum "(want" want || ")"
call check live2~alone = 10, "... alone, and counted as such (" || live2~alone "steps)"

/* 7. an image that is not the LIVE's, or not whole, never reaches the state */
journal = .array~new; wire = .TestWire~new
a = part("ACTIVE", "node-A", 1, journal); b = part("REPLAY", "node-B", 1, journal)
live = .RTO2PairLive~new(a, "P1", wire, sealA); spare = .RTO2PairSpare~new(b, "P1", wire, trustA)
wire~hold("LIVE", live); wire~hold("SPARE", spare)
ignore = live~pairWith(0); ignore = wire~drain
ignore = live~step(0); ignore = wire~drain
wire~alterNext("DELTA")
ignore = live~step(0); said = wire~deliverOne
call check said~word(1) == "REFUSED" & b~replaySequence = 1 & b~cSum = 1, "an image changed on the way is refused:" said~subword(2, 1)
ignore = live~tick(50); ignore = wire~drain
call check a~committedSequence = 2 & b~committedSequence = 2, "... and the resent, whole image commits"
x = part("ACTIVE", "node-X", 1, .array~new)
do 3; ignore = x~commitLocal(x~proposeNext); end      /* ahead of the SPARE, so only its seal is wrong */
forged = .RTO2PairLive~new(x, "P1", wire, sealB)       /* another node's key, not the LIVE's */
wire~vacate("LIVE")
ignore = forged~pairWith(0); said = wire~deliverOne
call check said~word(1) == "REFUSED" & said~pos("RTO_SEAL") > 0 & b~committedSequence = 2, "an image sealed with a key this SPARE does not trust: RTO_SEAL"
unsealed = .RTO2PairLive~new(x, "P1", wire)
ignore = unsealed~pairWith(0); said = wire~deliverOne
call check said~word(1) == "REFUSED" & said~pos("RTO_SEAL") > 0, "an image with no seal: RTO_SEAL"
other = .SquaresPart~new("P2", "node-X", "ACTIVE", 1, N, journal); ignore = other~negotiateRole("ACTIVE", 1)
wrong = .RTO2PairLive~new(other, "P1", wire, sealA)
ignore = wrong~pairWith(0); said = wire~deliverOne
call check said~word(1) == "REFUSED" & said~pos("RTO_WRONG_TARGET") > 0, "an image of another part: RTO_WRONG_TARGET"
call check b~committedSequence = 2 & b~cSum = 5 & spare~refused >= 4, "the SPARE's state is as it was (" || spare~refused "refusals)"

say "RESULT pass=" || pass "fail=" || fail
exit fail > 0

part: procedure expose N
  use arg role, node, epoch, journal
  p = .SquaresPart~new("P1", node, role, 1, N, journal)
  ignore = p~negotiateRole(role, epoch)
  return p

/* step and deliver until the LIVE stops making progress */
run: procedure
  use arg live, wire, now
  said = ""
  do 500
    said = live~step(now)
    if said \== "SENT" & said \== "ALONE" then leave
    ignore = wire~drain
  end
  return said

/* every sequence 1..n appears exactly once in the journal (epoch:seq:sum) */
onceEach: procedure
  use arg journal, n
  seen = .table~new
  do e over journal
    parse var e . ":" seq ":" .
    if seen~hasIndex(seq) then return .false
    seen[seq] = 1
  end
  return seen~items = n

check: procedure expose pass fail
  use arg ok, label
  if ok then do; say "PASS" label; pass += 1; end
  else do; say "FAIL" label; fail += 1; end
  return

::requires "RTO2Pair.cls"
::requires "PairFixture.cls"
::requires "RtoFastCrypto.cls"
