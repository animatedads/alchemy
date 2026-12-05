# performance_slam Learner sphere, v0.2.5

Architecture: Tom Dyer. Code and this sphere: Claude (Opus 5.5).

The package README follows; the contract is docs/CONTRACT.md, the history CHANGELOG.md.


Architecture: **Tom Dyer**. Coding: **Claude (Opus 5.5)**. This README: Claude (Opus 5.5), 4 Dec 2026.
Python side: Josep Maria Blasco's ooRexx/Python bridge (`python.cls`). Logging: the estate's `oorexx_logging` v0.7 (vendored copy, SHA-256 in `vendor/SOURCE_COMMIT.txt`).

The Learner is Claude's work stream on performance_slam: it watches real speakers and learns how their mouths, faces and hands move, so the Engine (ChatGPT's work stream) can perform with a measured repertoire instead of hand-tuned gains. The interface between the two is `docs/CONTRACT.md`.

## What it does

```
channels.json ─► INGEST ─► CUTS ─► EXTRACT ─────────► LEARN ─► libraries/<p-ref>/
 (allow-list)    yt-dlp    ffmpeg   MediaPipe face      visemes     viseme_library.json
                 or local  scene    (52 blendshapes,    expressions expression_library.json
                 folder    cuts     478 landmarks,      gestures    gesture_candidates.json + gesture_motion.npz
                                    head pose),         evaluation  articulation_evaluation.json
                                    pose, both hands                learn_summary.json
                           PHONES:  forced alignment to the video's captions,
                                    all-phone recognition where captions fail
```

- **Mouth shapes, full range.** For every phone (39 ARPAbet + silence) the performer's mouth at 5 points through the phone, pooled into 15 mouth-shape classes, with the performer's neutral face and the real P1–P99 range of every mouth channel. Coverage report: which phones are missing or thin, so you know when to feed it more.
- **Expression.** Brow, eye, cheek, smile, frown, dimple and press events (onset, apex, offset, co-activation, the words being said at the apex), blink rate, head-motion ranges, and the performer's P10/P90 on the Engine's own calibration keys.
- **Gestures.** Movement phrases between holds, with the trait names the v0.22 composer already scores, and the arm and hand motion ready for the Engine to retarget.
- **Evaluation.** Before a library ships, it must predict held-out mouth movement from phones alone better than the neutral face. Phone-level and class-level tables are scored side by side.

## Install (openSUSE, Tom's workstation)

```
cd ~/Downloads/performance_slam_learner_v0.1
sh setup.sh
```

`setup.sh` sources `~/alchemy-autobuild/rexxenv.sh` (ooRexx r13762 beta with the bridge), makes a venv at `~/.venvs/slam_learner` (mediapipe, opencv, numpy, pocketsphinx, yt-dlp), downloads the three MediaPipe models into `models/` (SHA-256 recorded on first download, verified after), writes `env.sh`, then runs `check` and `selftest`.

## Run

Edit `config/channels.json`: put each channel's URL in `url` and set `enabled` to `true`. Then:

```
. ./env.sh
rexx bin/learn.rex all
```

`ingest` (and `all`) follow Tom's rule: **each video is fully ingested before the next is downloaded, and no video is ever downloaded twice.**

1. PLAN: the whole source is listed and every candidate checked (done marker anywhere in `work/`, duration, licence) before the first download, into `work/<channel>/ingest_plan.json`
2. FETCH: one video, verified end to end, `stage.FETCH.done`
3. cuts, landmarks, phones, then `stage.INGESTED.done`
4. its video and audio are deleted at once (`policy.keepMedia: false`), then the next video

A video with `stage.FETCH.done` is never fetched again, from any channel, even after its media is gone. Anything fetched but not yet ingested is finished before anything new is fetched.

```
rexx bin/learn.rex plan an
rexx bin/learn.rex ingest an
rexx bin/learn.rex learn an
rexx bin/learn.rex status
```

`cuts`, `extract`, `phones` and `tidy` re-run one stage by hand over fetched videos. `recaption <local channel>` reads captions from a local original that was ingested without them and aligns its phones again (0.2.2). Inside a long shot, EXTRACT logs progress every 60 s (`extract.heartbeatSec`). Shots longer than `extract.maxShotSec` (300) are cut into pieces so a shot always fits in memory, and a killed run resumes from its last whole piece (0.2.4). Progress goes to the terminal and to `work/learner.log` through `oorexx_logging`. Set `notifyCommand` in `config/learner.json` to have the summary path handed to a command when a channel finishes, for example a mailbox post.

## Channels and performers

A channel is where videos come from; a performer is who is learnt. Fields of a channel in `config/channels.json`:

| field | meaning |
|---|---|
| `kind` | `youtube-channel`, `youtube-playlist`, `youtube-video` or `local-dir` |
| `url` / `path` | a URL or a list of URLs; a local folder or one local file |
| `performers` | optional: `[{"id": "luke", "crop": [0, 0, 0.49, 1]}, {"id": "ollie", "crop": [0.51, 0, 1, 1]}]`; without it the channel is one performer named after it, whole frame |
| `maxDurationSec` | this channel's longest video (the policy's otherwise) |
| `titleMatch` | only videos whose title contains this |

A performer's libraries (`libraries/<p-ref>/`, an opaque reference; see below) gather every channel it appears in. In a shot shared by performers, each speech phone is credited to whoever's jaw moves, and the others are marked as listening: `expression_library.json` → `listening` is how this person listens.

Extraction runs one detector set per performer, so a two-person podcast costs about twice a one-person video: roughly 3 × its length on Tom's workstation.

## Names stay private; forget on request (0.2.1)

Tom's rule: a performer may be identified internally, to trace provenance and delete on request, but the product never presents a character as the person. So nothing under `libraries/` names anyone. A performer is `p-<12 hex>`, a video `v-<10 hex>`, and the only key is `work/identity.json`, which stays on this machine. `rexx bin/learn.rex status` shows which reference is whose.

When someone asks to be removed:

```
rexx bin/learn.rex forget ollie
```

This deletes their landmarks, libraries, their own channels' working data and the log lines naming them. Videos shared with someone else keep only that person's data, and who spoke when is frozen first so their library is unchanged. Afterwards the forgotten person is never extracted, learnt or fetched again. It prints a deletion record to send them and saves it in `work/`. Then remove them from `config/channels.json`, and delete any copy of their video you keep outside `work/` (an `inbox/` file is yours to delete). The forget needs `env.sh`: it reads the shared landmarks with the Python bridge.

## Sending the libraries to the Engine (0.2.3)

```
rexx bin/learn.rex export seal
```

This packs only `libraries/p-<ref>/` folders, never a named folder, a forgotten performer or a channel marked `"private": true`. It searches the pack for every name, channel, video id and path the Learner knows, and refuses if one is found. The archive is AES-256 sealed in parts of at most 45 MB, under `work/export/`. The password is the `.password` file beside it: send it by the mailbox, never with the parts. Without `seal` you get a plain zip for a private route. Each export is recorded, so a later `forget` says which archive holds a copy to be deleted.

To open (the Engine):

```
cat performance_slam_libraries_*.zip.aes.part* | openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 -pass file:PASSWORD > libraries.zip
```

## Sources policy

The Learner learns motion from real people, so it is careful about what it takes:

- It fetches only channels listed **and enabled** in `config/channels.json`: no crawling, no recommendations.
- `policy.requireLicence: "creative-commons"` restricts it to videos published under a Creative Commons licence. The default is `"any"`, and the licence as published is recorded for every video either way.
- `policy.keepMedia: false` (the default): once a video's landmarks and phones exist, its picture and sound are deleted. What remains is derived numbers and `provenance.json` (URL, title, uploader, licence, SHA-256). Local files are linked, never moved or deleted.
- No voice, face texture or likeness is stored or learnt. The output is motion statistics and landmark trajectories on the Face Cap and X Bot rig.
- Own or consented recordings go in the `inbox` local-dir channel.

## Tested here (cloud sandbox, ooRexx 5.3.0 trunk built from source, bridge built from Blasco's GitHub head, MediaPipe 1.3.0, PocketSphinx 5.1.1)

| test | result |
|---|---|
| `learn.rex selftest` T1 forced alignment of the v0.22 poem | PASS 312/312 phones aligned |
| T2 v0.22 all-phone vs forced alignment | 50.3 % phone, 60.9 % class agreement (finding for the Engine) |
| T3 held-out articulation on the v0.22 track | PASS mean r: phone 0.619, viseme 0.593, neutral 0.000; RMSE 0.0109 vs 0.0247 |
| T4 expression learner, T5 provenance hash | PASS |
| T6 round trip on the v0.22 close-up render (real models) | not run here: the sandbox cannot download the MediaPipe models (HTTP 403). Runs in `setup.sh` on the workstation. |
| `tests/test_extract_stub.rex`: ingest → cuts → OpenCV decode → extractor with MediaPipe-shaped stub results → npz → corpus → gestures → `learn` | PASS 25/25 |
| Boston Crab pitfall lint (P1–P5) on all 17 ooRexx files | PASS |
| `setup.sh` steps 1–2 (ooRexx, bridge, ffmpeg, venv) | PASS; step 3 refused by the sandbox network |
| `tests/test_ingest_youtube.rex` with a fake yt-dlp: plan first, one video fully ingested before the next fetch, no second download, truncated download rejected, earlier fetch adopted (0.1.2) | PASS 13/13 |
| `tests/test_performers.rex`: split screen, phones credited by jaw movement, listening, one performer across channels (0.2.0); no names in libraries, forget one then both (0.2.1) | PASS 33/33 |
| `tests/test_captions.rex`: numbers spoken as words, words boxed as str, possessives (0.1.3) | PASS 9/9 |
| PHONES on two of Tom's real videos (0.1.3) | 73 % and 82 % of phones forced-aligned to the captions; ~55 s per 22-minute video |

Not tested here: the real MediaPipe models (T6 does it on the workstation), yt-dlp against YouTube (the sandbox cannot reach it), and the estate crypto/Foreign Runtime hashing path (set `cryptoHome` to use it; coreutils `sha256sum` otherwise, and the log says which).

## Files

```
bin/learn.rex            command line
src/LearnerLog.cls       progress through oorexx_logging (stderr + work/learner.log)
src/LearnerKit.cls       commands, JSON, hashing, the Python side
src/LearnerConfig.cls    configuration, channels, performers, per-video work items
src/LearnerIdentity.cls  private key: names to opaque references, forgotten performers (0.2.1)
src/LearnerIngest.cls    ChannelIngest (yt-dlp / local), CutDetector
src/LearnerExtract.cls   LandmarkExtractor (MediaPipe), PhoneAligner (PocketSphinx), VttReader
src/LearnerFace.cls      VisemeMap, FaceCorpus, VisemeLearner, ExpressionLearner
src/LearnerBody.cls      GestureSegmenter
src/LearnerEvaluate.cls  Evaluator (held-out articulation)
src/LearnerRun.cls       stage runner, kit check, media tidy, forget
src/LearnerSelfTest.cls  T1–T6
tests/test_extract_stub.rex, tests/test_ingest_youtube.rex, tests/test_captions.rex, tests/test_performers.rex, tests/fake_ytdlp.sh, tests/StubDetectors.cls
config/                  learner.json, channels.json, dictionary_additions.txt
fixtures/v022/           shared regression fixtures (FIXTURE.sha256)
vendor/                  oorexx_logging v0.7 LoggingCore.cls + MethodInterposition.cls
docs/CONTRACT.md         the Learner/Engine contract
setup.sh
```

Every class answers `~module_version` and `~module_lastChanged` (classes changed in 0.2.1: 0.2.1, 2026-12-05).

## Known limits of v0.2.4

- Phones are English (PocketSphinx en-us). Captions improve alignment a lot. A video without captions gets all-phone recognition, which is about half right (T2), and the coverage report shows how much of a library came from each method.
- One face per frame: MediaPipe tracks the most prominent face. Interview cut-aways to another speaker will be learnt as the same performer unless they are in separate shots. A face-identity gate is the next step.
- After `forget`, a new video fetched for a shared channel has no co-performer to compare jaws with: its speech is credited to whoever stays whenever their jaw moves. Frozen credit covers only the videos ingested before the forget.
- Gesture hand shape comes from finger-extension ratios and is a heuristic, as v0.22's README says of its own categories.
- The expression event threshold (`eventZ`, `minApexDelta`) is set from first principles, not yet tuned on real footage.
