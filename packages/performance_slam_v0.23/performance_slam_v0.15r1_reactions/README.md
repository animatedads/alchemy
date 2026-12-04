# Performance SLAM v0.15r1 — acted-reaction corpus extension

Architecture: Tom Dyer  
Coding: ChatGPT  
ooRexx/Python bridge: Josep Maria Blasco (python.cls)  
Written by: ChatGPT

This is a small additive corpus shard, not another copy of the complete v0.15 archive. No source video or renderer assets included. The source SHA-256 is 40b8265115ce44bb70f26124bea30bf0041317071c21f69c5832f27273d92c8d. User supplied MKV: HOW MEN EXPECT WOMEN TO REACT WHEN THEY REV THEIR ENGINES VS REA.mkv. Picture duration 26.766s, 608x1080 30fps; container 28.7s because subtitle tail. Actual picture capture at 25fps face / 12.5fps pose+hands.

## Real capture result

| Measure | Native 608x1080 | 360x640 |
|---|---:|---:|
| Face detections | 664/669 | 664/669 |
| Pose detections | 289/335 | 286/335 |
| Valid arm, one or more | 243/335 | 247/335 |
| Hand detections | 224/335 | 221/335 |

Capture passes processed through upstream python.cls with MediaPipe 0.10.32 (same pinned face/pose/hand models as v0.15). Reduced resolution retains most detections; no claim of finger accuracy without ground truth. Both passes at native aspect, not stretched. In the reduced pass, 635 non-transition face observations contribute to the character channel distribution. P90−P10 of inner brow 0.570, outward left gaze 0.957, left squint 0.543. These are central score spreads not facial angle measurements. Comparisons with v0.15 A&N pilot: inner brow 0.258, outward left gaze 0.401, squint 0.232. WT: inner brow 0.388, gaze 0.372, squint 0.390.

## Why acted reactions are different

The clip depicts two contrasting acted responses to a situation. On-screen setup text and visual review establish scripted expectation/reality segments, not internal emotions or a statement about people generally. Source labelled anonymously. There are 4 hard image-change candidates in the native scan, plus a white transition at **17.887–19.080s** missed by hard-cut detection (actual bright transition roughly 17.9–19.0s; mask includes padding). Mean luminance peaks at 229.71. Split on mask edges, reset detector and track state, exclude transition from gesture candidates and facial profile. Bright flash detection is a candidate heuristic, not a universal dissolve detector. A source can have audio engine revs/music/noise, so don't treat audio pitch as emotional ground truth; expression/gaze sequences independent of speech.

The two scripted episodes and 93 candidate events (71 facial-change + 22 upper-body motion) are indexed by time, track, and shot. Face event families: 22 brow, 14 gaze, 12 eye aperture, 15 blink-change, 8 smile/frown/cheek/nose expression. They are change-window candidates and can overlap (blink-change count is not reliable physical blink count). Gestures: 12 open, 4 closed/curled, 1 mixed, 1 point, 4 without a matched hand classification.

Reaction feature algorithm compares blendshape channel changes over 120–200ms, threshold 0.18 (0.35 for blink), groups nearby changes of same family, chooses strongest change and preserves 240ms preceding/400ms following context, clipped to shot/episode. Mouth articulation channels intentionally excluded from face-event extraction. Existing wrist-motion heuristic produces 22 candidate body sequences; hand points retained even if wrist association is missing. No causal audio-event detection implemented; the audio features are present for future sync/cue extraction. No final rig retarget or new trained speech/face model. No person identity model.

## Add it to the main v0.15 database

From this extracted directory, with estate rexxenv.sh already sourced and python.cls available, copy and edit config/merge.example.json if paths differ. Close programs writing to the main DB and keep a backup first.

```sh
rexx code/merge_reactions.rex config/merge.example.json
```

Importer adds source, shot, pass, sample, points, track, profile, gestures and reaction tables with remapped IDs; never replaces the v0.15 file. It refuses partial SHA overlap, profile conflict, mismatched blendshape order, incomplete passes; transaction with FK check. Reimport same source is a no-op. Schema setup is additive even if merge is later refused. Tested against a copy of the actual v0.15 database: 3 sources, 5,893 sample timestamps, 32 candidate gestures and 93 reaction events, integrity ok, zero FK errors, repeat import no-op.

The **standalone shard** can also be queried without merging. The reaction-specific summarize/label/events scripts are intended for this shard only; do not overwrite the original v0.15 summarize scripts or run reaction-specific derivation over the combined database. Updated register/capture scripts are supplied separately with fixes: video duration tag/fallback video packet bounds instead of container duration; aspect-preserving scan, safe crop and explicit portrait resolution guard; flash masking with shot boundaries. The original v0.15 channel job still has hardcoded landscape output, so for this portrait clip use the capture config directly.

To recapture this source in a new empty shard, copy config/capture.example.json and adjust model/source/database paths; choose 360x640 for portrait 608x1080 (360p-like width, not 360px height); choose label compare-portrait-native and width608/height1080 for paired validation. For unrelated sources the same register/capture scripts work with chosen aspect-preserving dimensions, but episode annotations must be individually reviewed; label_episodes.rex only accepts this exact SHA.

```sh
rexx code/register.rex config/capture.json
rexx code/capture.rex config/capture.json
rexx code/summarize.rex reaction.sqlite
rexx code/profile_stats.rex reaction.sqlite
rexx code/label_episodes.rex reaction.sqlite
rexx code/reaction_events.rex reaction.sqlite
rexx code/select_gesture.rex config/select.example.json
```

The original v0.15 renderer is unchanged. The reaction tracks can be selected independently of speech, to supply nonverbal listening, reacting, emphasis and gesticulation. Audio-triggered event selection, onset/recovery classification and exact rig replay remain future work.
