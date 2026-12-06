# performance_slam_learner changelog

Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

## 0.2.7 — 6 Dec 2026 (one process per performer; no caption words leave)
Written by Claude (Opus 5.5).

**What the 17:40 run produced.** Podcast 1's phones ran and the podcast was fully ingested. Learning then gave:
- Ollie: 337 min, 158 listening minutes, held-out r 0.170.
- Luke: 325 min, 103,774 of 206,473 shared phones credited to him, 116 listening minutes at 43.7 blinks a minute, r 0.230.

The run then stopped at 17:51, during Luke's gestures (shot 18 of 85), with no error line. The overnight run stopped at the same stage. Replayed here on Luke's shots 18–21, the segmenter takes under half a second a shot, so the code is not stuck. The likeliest cause is memory held by the Python bridge growing over one long learning process.

- **`learn` and `all` now learn each performer in its own process** (`rexx bin/learn.rex learnone <performer>`). A failure is logged, and costs only that performer; the others continue.
- **Caption words stay home.** Expression events keep the caption heard at their apex ("words"), for the Learner's own work on reactions to what was heard. `export` now removes them: they are source material. Real libraries carry them (293 of ph's 2,482 events).
- Test: test_performers +1. An event carrying words is exported without them, and the library keeps them.

## 0.2.6 — 6 Dec 2026 (findings from the overnight run)
Written by Claude (Opus 5.5) from Tom's job log, 5 Dec 19:42 to 6 Dec 08:23.

**What worked.**
- Podcast 1 extracted in 85 pieces in 8.9 h, without being killed. Podcast 2 was fetched, extracted and fully ingested.
- Luke was learnt from podcast 2: 98 min, 30,002 of 59,258 phones credited to him by mouth movement, 44.8 listening minutes, held-out r 0.305 (the best so far).

**PHONES failed for podcast 1.** The cause was YouTube auto-captions:
- `&gt;&gt;` speaker-change marks reached the aligner as the word "gt" (4,405 times).
- 10 ms "flash" cues repeat the line just shown.
- Rolling cues start with the previous line.
- A cue wholly inside audio already aligned gave the chunk a negative length, and `wave.readframes(-n)` reads to the end of the file. Its all-phone fallback then iterated a None segment list, which stopped the video's PHONES.

Fixes:
- VttReader decodes HTML entities and drops `>>`.
- VttReader skips cues under 50 ms.
- Rolling captions: the longest ending of the previous cue that the next one starts with is removed. That means two words or more, or the whole cue.
- alignChunk skips a chunk under 100 ms, and never moves its end-of-last-chunk mark backwards.
- The all-phone paths tolerate an empty segment list.
- Replayed on the real podcast 1 captions: 7,002 cues, 43,775 words, none with `gt` or `>`.

**Dictionary.** 55 more words from podcast 1: wrestling names and terms, "cuz", decades such as '90s. Words missing on podcast 1 fall from 421 to 139 of 43,775. Every pronunciation was checked against the model's 39 phones; there are no duplicates.

**Gestures.** The log stops after Luke's evaluation at 08:23:09: no gesture line and no "finished all". GestureSegmenter now logs a line a minute, so the next run shows whether it hangs or dies there.

**Not recoverable:** podcast 2's captions were refused (HTTP 429), and its media was tidied after ingest. Its phones stay all-phone, because a video is never fetched twice.

Tests: test_captions +3 (YouTube entities, flash cue and rolling cue); test_extract_stub +1 (a cue inside the last chunk's audio is skipped).

## 0.2.5 — 5 Dec 2026 (dictionary)
Written by Claude (Opus 5.5).

Tom's recaption run aligned Ollie's video 5018 of 6708 phones (75%) and Claudia's 396 of 2072 (19%).
- Claudia's failures are "Failed to stop utterance processing": sung lines under music do not fit the speech model. They are not missing words.
- Ollie's lost cues are mostly words missing from the dictionary.

Changes:
- 56 words added to `config/dictionary_additions.txt`: every word the run reported missing, plus wrestling words checked as missing from CMUdict before tonight's podcasts.
  - Initialisms are spelt as spoken. WWE is "dubya dubya ee" (Tom), and so for WWF, WCW, NWO and AEW.
  - All pronunciations were checked against the en-us model's 39 phones.
- `recaption <channel> again` aligns a video once more, for example after dictionary additions.

## 0.2.4 — 5 Dec 2026 (the podcast run was killed)
Written by Claude (Opus 5.5). Tom's `all` run was killed by the kernel at about 16:30, three hours into the first podcast.

**Cause.** Extraction keeps a shot's frames in memory. The podcast's first shot is a static split screen with no cut for 86 minutes, about 129,000 frames for each of two performers. Luke's file was written (417 MB). The process was killed while Ollie's arrays were being stacked. The cause is my decision to treat a shot as the unit of work with no upper bound.

- **Long shots are cut into pieces** of at most `extract.maxShotSec` (default 300 s; an older learner.json without the key gets the default). This happens at CUTS, and at EXTRACT for a video cut before 0.2.4. When pieces are made, landmark files a killed run left under the old numbering are removed, and phones made against the old shots are cleared. Phones keep their centre rule at piece boundaries, as at any cut.
- **Resume.** A landmark file is written beside its final name and renamed into place only when whole. A rerun keeps every shot whose files all exist and extracts only the rest. A killed run now loses at most one piece. Half-written `.part.npz` files are removed when the video is ingested.
- **Captions.** `recaption` now also re-aligns a video whose captions are present but whose phones were made without them (`aligned` 0).
  - On Tom's ffmpeg, both the WebVTT and the SubRip encoders failed on his two local files' mov_text tracks with "Invalid argument". This sandbox's ffmpeg 6.1.1 reads the same files (48 and 270 cues). The captions were therefore extracted here and placed in the two video folders.
  - The warning now carries every line ffmpeg wrote, not just the last, so the next failure shows its cause.
- Tests: test_extract_stub +2 (a 10 s shot cut into four pieces of at most 3 s, numbered again and contiguous; resume keeps finished shots and redoes only the missing one).

## 0.2.3 — 5 Dec 2026 (export for the Engine)
Written by Claude (Opus 5.5). Tom: pack up the learnt material for ChatGPT via GitHub, split back to the code letters so no name or source material leaks; alternatively a password-protected zip.

- **`rexx bin/learn.rex export`** packs `libraries/p-<ref>/` folders and an `EXPORT_MANIFEST.json` (files with SHA-256, coverage, held-out r, counts, terms of use) into `work/export/performance_slam_libraries_<stamp>.zip`.
  - Only opaque references go; never a named folder or a forgotten performer.
  - A channel marked `"private": true` (a private recording) is learnt but never exported.
  - **Leak check before packing**: every performer id, display name, channel id and name, video id, the package path, `/home/` and `inbox/` are searched for. Ids of four characters or fewer must match as a JSON string, longer ones anywhere, case ignored. On any hit nothing is packed.
  - Each export is recorded in the key. `forget` then names the archives holding the person's reference and tells Tom to ask the recipient to delete it.
- **`export seal`**: the same archive, AES-256 encrypted for a public carrier, in parts of at most 45 MB, with a random password beside it (mode 600).
  - The cipher is `openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -md sha256`.
  - Not `zip -P`: ZipCrypto falls to a known-plaintext attack, and every library starts with known JSON.
  - The seal is proved to decrypt to the original before it is split. The password must travel by another route (the mailbox).
- **The identity key is read again on every call.** A long `all` run held the key from its start, and its save at the end would have overwritten references made meanwhile by another command.
- Tests: test_performers 25 → 33 (export refused when a channel name would leak; packs only the reference and manifest; holds back the private channel; carries no key, landmarks or captions; sealed archive opens with its password and not without it; exports recorded; forget names the export).

## 0.2.2 — 5 Dec 2026 (findings from Tom's run)
Written by Claude (Opus 5.5) after reading Tom's work/ folder at 15:20.

- **Subtitle tracks.** On Tom's ffmpeg, reading the mov_text track of both local videos failed with "Error opening output files: Invalid argument". Claudia's 2628 phones and Ollie's 6901 were therefore all-phone recognition (aligned 0).
  - The encoder is now named (`-c:s webvtt`), with SubRip as a fallback converted to WebVTT.
  - Cause not reproduced here: the same command works on this sandbox's ffmpeg. The fix is the likeliest cause plus a fallback.
- **`rexx bin/learn.rex recaption <local channel>`**: a local video ingested without captions gets them from its original file, and its phones are aligned again. The audio is made for the run and then deleted. Only local channels qualify: YouTube videos are never fetched twice.
- **Heartbeat.** The first podcast's first shot is 86 minutes long, and EXTRACT logged nothing for over two hours. It now logs every 60 s inside a shot: per cent done, frames, rate and an estimate of the minutes left (`extract.heartbeatSec`).
- Tests: test_extract_stub +3 (heartbeat inside a shot; mov_text track read as captions; SubRip conversion).

## 0.2.1 — 5 Dec 2026 (no names in what ships; forget on request)
Written by Claude (Opus 5.5). Tom's rule (5 Dec 2026): a performer may be identified internally, to trace provenance and delete on request, but the product never presents a character as the person.

- **Opaque references.** Libraries are filed under `libraries/p-<12 hex>/`, and videos are referred to as `v-<10 hex>`. The key from names to references is `work/identity.json` (new `src/LearnerIdentity.cls`). It stays on Tom's machine; `rexx bin/learn.rex status` shows it on screen. `learn_summary.json` sources are now references plus crop: no channel, title, URL, licence text or hash. Gesture candidates lose `sourceUrl` and `sourceSha256`, and `clip`/`video` use references. Expression events name the video by reference. A library folder named by a 0.2.0 run is removed when the performer is next learnt.
- **`rexx bin/learn.rex forget <performer>`** deletes everything learnt from one person, at their request:
  - In videos shared with others, who spoke when is frozen first (`credit_<other>_NNN.json`), so the others' libraries stay right. Then the person's landmark files are deleted.
  - Their own channels are deleted whole. The video ids are kept only as SHA-256 hashes, so those videos are never fetched again.
  - Their libraries are deleted, and so are log lines naming them or their deleted channels and videos.
  - The key keeps a do-not-process entry (name, date, counts, no reference): extract, learn and ingest skip them from then on.
  - A deletion record for Tom to send is printed and saved to `work/forget_<performer>_<date>.txt`.
- Tests: test_performers 11 → 25 checks:
  - libraries carry no performer, channel, video or path;
  - forget one of two: the other's speech credit is unchanged (28 → 28 phones), the forgotten one is not learnt again and is gone from the log;
  - forget both: both channel folders go, and a fresh ingest fetches nothing;
  - the key holds no deleted video or channel name.
- test_extract_stub +2 checks: the library sits under a reference, and its candidates carry no URL.

## 0.2.0 — 5 Dec 2026 (performers, shared shots, listening)
Written by Claude (Opus 5.5). Prompted by Tom's new sources: Claudia's "Working as Intended" video, Ollie's "Why WWE Isn't Wrestling Anymore", and two WrestleTalk podcasts (3 h 48 min, 1 h 29 min) with Luke left and Ollie right of a fixed split screen.

- **Performers, not channels, own the libraries.** A channel may list `performers` (`id`, `displayName`, optional `crop` [x0, y0, x1, y1] as fractions). Each performer gets its own detectors and its own landmark files (`landmarks_<id>_NNN.npz`); a channel without the field behaves as before. A performer's library gathers every channel it appears in (Ollie: the WWE video whole-frame and the podcasts' right half). `learn`/`all` learn each performer once, after every channel is ingested.
- **Who is speaking.** In a shot shared by performers, a speech phone is credited to the performer whose jaw moves most during it (mean |ΔjawOpen| over the phone's frames), and only if it moves at all; silence belongs to everyone.
- **Listening.** Phones credited to another performer mark this performer as listening. Expression events carry `listening`; `expression_library.json` gains `listening`: minutes, blinks per minute, head yaw/pitch/roll ranges and speeds, expression events per minute.
- Channel options: `url` may be a list (episodes); `youtube-video` kind; `maxDurationSec` per channel; `titleMatch` (only titles containing it); a local `path` may be one file.
- Captions from a video's own subtitle track when there are none beside it (both of Tom's files carry one).
- `plan` makes the channel's work folder (it failed when run alone).
- tests/test_performers.rex (11 checks): split-screen video with stub detectors reading crop brightness; phones credited to the moving side 35/0 and 0/25; listening intervals; one performer across two channels. Ingest test +2 (URL list, titleMatch).

## 0.1.4 — 5 Dec 2026 (montage shots, local captions, aligned-only mouth shapes)
Written by Claude (Opus 5.5).

- PHONES: a caption cue belonged to a shot only if it lay wholly inside it, so in a montage of 3 s shots almost every cue straddled a cut and was dropped (Tom's run, 3nJ_c0HHOz0, 13:00–14:30). A cue now belongs to the shot holding its midpoint; its audio may run across the cut, and only phones centred inside the shot are kept. Measured on 9Bh-bilFimY / 3nJ_c0HHOz0: caption-less shots 61 → 24, forced-aligned phones 73 % → 78 % and 82 % → 88 %.
- PHONES: a failed multi-cue chunk is no longer logged twice; each cue that still fails says so once.
- A wider PocketSphinx beam (1e-80) was measured and rejected: fewer phones aligned (a consented outdoor recording 480 → 209, 3nJ_c0HHOz0 10914 → 8979).
- Local channels: captions beside a video (`name.en.vtt` or `name.vtt`) are linked with it and named in provenance.
- VISEMES: once a performer has `visemes.minAlignedPhones` (3000) forced-aligned phones, the mouth-shape library is learnt from those alone; all-phone recognition is about half right. The library records `phoneSource`, `alignedPhones`, `allPhones`.
- First consented local recording ingested through a local channel (kept out of git: own footage, not for publication). Captions made with Whisper small.en (sherpa-onnx), cut at the quietest moment of each 6–15 s window; 41 % of its phones align (outdoor, street noise).

## 0.1.3 — 4 Dec 2026 (phones on real captions)
Written by Claude (Opus 5.5).

Found by Tom's run on 12 Adventures and Naps videos: landmarks extracted (face 76–93 %, pose 92–99 %, a hand 67–89 % of frames, about 1.5 × real time), but PHONES stopped on every video with "Argument 'word' has incorrect type (expected str, got int)".
- Cause: the bridge passes a numeric-looking Rexx string ("11", "31") as a Python int; caption words go to PocketSphinx unboxed. Decision at fault: not boxing strings at the Python boundary. Every word, pronunciation and transcript is now `py.box("str", …)`.
- Numbers in captions are spoken as words (11 → eleven, 1998 → nineteen ninety eight, 2003 → two thousand and three, 31st → thirty first, 50% → fifty percent), so they align instead of falling back.
- A chunk that will not align is retried cue by cue before falling back to all-phone, and an error inside a chunk now falls back for that chunk only (it stopped the video before). Possessives of known words ("accent's") are added from the base word. Ten recurring channel words added to `config/dictionary_additions.txt`.
- Measured on two of Tom's videos (9Bh-bilFimY, 3nJ_c0HHOz0, 22 min each, ~55 s per video): forced-aligned share of phones 42 % / 40 % with whole 30 s chunks → 73 % / 82 % now; the v0.22 poem still 312/312.
- `phones.maxAlignMs` (default 30000) is configurable.
- env.sh / setup.sh: `GLOG_minloglevel=2 TF_CPP_MIN_LOG_LEVEL=3` silence MediaPipe/LiteRT's native INFO/WARNING flood.
- tests/test_captions.rex (9 checks).

Videos whose landmarks were extracted under 0.1.2 keep them (stage.EXTRACT.done): the next run does only their phones, marks them INGESTED and deletes their media.

## 0.1.2 — 4 Dec 2026 (Tom's ingest rule)
Written by Claude (Opus 5.5).

Rule (Tom, 4 Dec 2026): fully ingest each video before moving on to download the next; never download a video twice — leave a done marker, so the media can be removed promptly as soon as it is ingested.

- `ingest` (and `all`) now runs one video at a time: PLAN (list the whole source, check every candidate's marker, duration and licence, write `work/<channel>/ingest_plan.json`) → FETCH (download, verify, SHA-256, provenance, `stage.FETCH.done`) → cuts, landmarks, phones → `stage.INGESTED.done` → media and audio deleted → next video.
- Before any new download, every fetched-but-not-ingested video is ingested first (RESUME).
- `stage.FETCH.done` is the authority: a video with it in **any** channel's folder is never fetched again, even after its media is deleted. Folders fetched by 0.1/0.1.1 are verified and ADOPTED (marked), never re-downloaded.
- Verification reads the whole file: video packets present must cover 98 % of duration × frame rate, with no demux errors. The header alone is not enough: a truncated MP4 keeps its duration (found by the new test). A failed or truncated download leaves no folder behind and is tried again on a later run; the cleaner refuses to touch a folder with a FETCH marker.
- Media is deleted only on `stage.INGESTED.done` (policy keepMedia false), never earlier.
- A video that fails in cuts/landmarks/phones is logged, kept, not marked, resumed next run; the channel goes on.
- New commands: `plan` (fetch nothing), `tidy`. `status` shows FETCH and INGESTED.
- tests/test_ingest_youtube.rex (13 checks) with tests/fake_ytdlp.sh: plan before fetch, ingest before next fetch, no second download (same channel, other channel), truncated download rejected, 429 captions non-fatal, earlier fetch adopted. tests/StubDetectors.cls shared by both extraction tests.
- Bug found by the test and fixed: the any-channel marker search used a wildcard in a middle path component, which SysFileTree does not support; the clean-up guard refused to delete vidA's folder, so nothing was lost.

## 0.1.1 — 4 Dec 2026 (first run on Tom's workstation)
Written by Claude (Opus 5.5).

Found by the first real run (Adventures and Naps playlist, 12 videos fetched):
- `LearnerVideo~media` took the first `source.*`; yt-dlp's `source.en.vtt` sorts before `source.mp4`, so the captions were taken as the media: "0 MiB" in the log, ffprobe duration "N/A", CUTS stopped. Now only `source.<mp4|mkv|webm|mov|m4v>`. Decision at fault: matching by wildcard instead of by video extension.
- Provenance hashed the captions file. `CUTS` now records the video's own SHA-256, `mediaFile` and `mediaBytes` once for any v0.1 provenance (the old value is kept as `sha256Before0_1_1`); new fetches record them at once.
- Captions were fetched in the same yt-dlp call as the video, so YouTube's HTTP 429 on captions failed three videos. Captions are now a separate, non-fatal call (`--sleep-subtitles 5`); all yt-dlp calls sleep between requests.
- A failed download left an empty folder that later stages treated as a video. Only folders with `provenance.json` are videos now; ingest retries the rest.
- CUTS stops on a missing duration with a warning for that video instead of a syntax error for the run.
- PHONES: a shot that has no caption gets all-phone recognition instead of no phones.
- tests/test_extract_stub.rex: regression cases for all of the above (18 checks).
