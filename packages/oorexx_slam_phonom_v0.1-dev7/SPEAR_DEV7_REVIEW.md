# Phonom / SPEAR integration review, 2026-12-10

Architecture Tom Dyer; analysis and fixture ChatGPT. Review only; no accepted package modified.

Dev7 accepted 8/8. Body Slam evidence: run 20261209T204008Z-2621c107e197-9b16d0bf, 65,265 files / 18,061 scanned; PhonomPredictor 55 definite and 84 possible callers; PhonomAccentProfile 16/45; PhonomTopicPredictor and PhonomTopicCandidate 24/44 each. SPEAR dev13–15 and Topic Follower dev2–7 appear among possible affected projects. This is the recorded pre-dev7 estate snapshot, not a fresh scan.

Reviewed released SPEAR dev15 lib/phonom.cls, lib/hypothesis.cls, lib/topic_follower.cls and qualification scripts. SPEAR already owns fixed-boundary beam and continuous next-phone projection: no replacement search added. Its declared source pins still point at Phonom dev4. Its costs/local_delta are not calibrated likelihoods; do not pass them directly to dev7 weighted API. The older 39-phone acoustic inventory coarsens six British contrasts; no claim of learned GB allophones.

Defect in existing SPEAR follower test contract: tests/follower_integration_test.rex expects a nonzero topic bonus after only one verified lexical cue. Under dev7 British lock policy, britishOptions obtains topicFactor=1 until three confirmed cues and adequate posterior/margin. Sense selection can still happen before lexical lock. US code calls topicHypotheses separately and uses dev3 immediate wordScore, so should be reviewed for matching lock semantics. cap=0 disables the final bonus but does not guarantee topic-neutral candidate membership because britishOptions still calls topic-ranked top-K. Do not call it a full no-topic baseline when limit truncates.

Added focused cross-package fixture tests/test_spear_lock.rex; it uses the actual SPEAR classes, tests neutral one/two cues, positive lock after military/commander/army, native concept identity, original acoustic span, no prediction feedback and expiry. Run from a temporary SPEAR dev15 checkout with absolute package paths:

    cd "$SPEAR_ROOT"
    export REXX_PATH="$PHONOM_ROOT/src:$TOPIC_ROOT:$SPEAR_ROOT"
    rexx "$PHONOM_ROOT/tests/test_spear_lock.rex" "$PHONOM_ROOT" "$TOPIC_ROOT"

Pin Phonom dev7 and Topic Follower dev3 for the initial test; later qualify Topic Follower dev7 separately. Do not update SPEAR dev15 accepted manifests. Native SPEAR SHA256 currently invokes shell sha256sum in SpearAudio; migration to crypto v0.8.6 Foreign Runtime belongs to SPEAR lane. No new cryptography in this fixture.

Status: review branch, not Autobuild-ready. New fixture has not executed against complete native package closure in this session; no PASS claim. Accepted dev7 is unchanged. No private audio, speaker IDs or weights.
