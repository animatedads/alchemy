# Performance SLAM v0.23 — author declarations and gesture preparation

Architecture: Tom Dyer
Coding: ChatGPT
Existing ooRexx/Python bridge: Josep Maria Blasco
Review and author-cue proposal: Claude (Opus 5.5)

## Author / Performer boundary

The author supplies rhetorical intent, not a claim about private feelings.
Each completed phrase is a JSON Lines event with a monotonically increasing
sequence number and exact spoken text, including required whitespace.
The separate delivery object has intent, affect (a named preset), shape,
energy in 0..1, and one-based phrase-local accentWord. End is a separate
event. See examples/poem_author_events.jsonl. An independent ooRexx adapter
compiles these to the existing semantic cue format. Only the text field is
passed to the speech provider. Affect-to-rig mapping and character gains
belong to the performer; the fixed presets in this pilot are derived from
v0.22's authored experiment, not trained generic affect detection.

Run before synthesis with "-" for alignedPath, then after synthesis with
the timestamped word file. The adapter verifies sequence, lexical order,
nonoverlapping monotonic timestamps, accent range, energy, shape, preset,
text admission and end-of-stream. The two-stage pilot is deliberately
batch; JSONL is a transport contract for any producer, not a tested live API
integration. The original events here are a saved fixture reproducing the
v0.22 editorial cue choices, not a new Claude API call. Both stages extract
the transcript byte for byte. All 14 cue objects compare exactly to v0.22.
English ASCII tokenization is a limitation. Production should version the
tokenizer and normalize the provider's word times (or align externally),
support stream cancellation and phrase-level commits, and validate cues
before TTS acceptance; the TTS may not provide word timings itself.

## Preparation

v0.22 compressed Phoebe's principal stroke into 520 ms at offset 2080 ms
in the 18.80–22.24 s cue. The initial target was held during that lead-in.
Now high-energy cues (energy >= .70) with pre-stroke gaps >= 1000 ms may
retrieve another observed reference gesture. Candidate duration, hand
coverage, wrist speed, mean height, and arm quaternion endpoint distance
are scored. Only candidates within 0.5–1.5x the preparation time and with
at least .4 hand coverage are considered. If none qualifies, the original
hold is retained. Only the sophistry cue changes on this fixture: pw-g63
fills 2.08 s with the last 480 ms blending toward pw-g57; the latter still
starts at 20.88 s. The accent anchor and all 51 facial channels at all 735
timestamps are unchanged. Phase metadata identifies the preparation clip;
referenceClip continues to denote the principal stroke. This iteration
fills one preparation gap, not a full beat/recovery grammar or guarantee
of accent timing after physical qualification.

The complete new Phoebe track was run through v0.18 collision and
v0.21 rate guards with unchanged 180/300/400/540 deg/s limits, and the
existing 12-frame, 480 ms smoothing half-window. This is offline
qualification, not a demonstrated live latency bound. The X Bot proxy
collision approximations and rate limits remain as documented in v0.21.
The renderer independently repeats the checks. Face comparison uses a
fixed close camera (165.5 cm height, fov 11.8 degrees, 250 cm distance);
face gain is unchanged. It shows the face, not arm coverage.

Adventures and Naps has exactly the v0.22 track. Four source gesture
windows are inadequate for some rhetorical contrasts; this patch does
not invent new source clips, require new downloads or pretend to train
without more reference material.

## Replay / rebuild on openSUSE

Extract alongside original v0.14, v0.17, v0.18, v0.21 and v0.22
directories. Activate estate ooRexx with json.cls and have npm installed.
Run sh prepare_player.sh, then cd player; rexx serve.rex.
Use ?profile=ph for revised track, ?profile=ph&trial=before for v0.22,
and ?profile=ph&shot=close (also profile=an). Wrapper has not been
exercised on the user's PC. Source and preview renderer have been
exercised here under software WebGL.

Rebuild: sh test_author.sh (requires jq); sh rebuild.sh after building
the prior native kernels. Reuses previous motion, audio, skin and rig;
only the new Phoebe track and delta code/configuration are shipped.

## Live measurement (next test, not yet demonstrated)

Time-stamp the author phrase commit, TTS first audio, word-mark availability,
Performer target ready, qualified motion ready, audio device start,
and frame presentation against one monotonic clock. Buffer enough audio
and movement to permit planning and verify end-to-end audio presentation
and frame latency using the flash/pip method. A 480 ms centered offline
half-window neither proves a 480 ms live look-ahead bound nor supplies
a known end-to-end latency measurement.
