/* test_extract_stub.rex - the extraction path end to end, without models.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * A synthetic 6 s video with a hard cut at 3 s goes through the real
 * local-dir ingest, real ffmpeg cut detection, real OpenCV decoding and
 * mp.Image creation, and LandmarkExtractor with stub detectors that return
 * results shaped exactly like MediaPipe Tasks' (MediaPipe's own camelCase
 * blendshape labels, 478 face / 33 pose / 21 hand landmarks).  Then the
 * npz files are read back through FaceCorpus and GestureSegmenter.
 * Known answers: 1 cut, 2 shots; jawOpen follows the stub's sine; the
 * left wrist's bursts give gesture candidates whose hand shape is "open".
 *
 * Run from the package root:  rexx tests/test_extract_stub.rex
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
signal on syntax name failed
fails = 0
tmp = "/tmp/slam_learner_stubtest"
call SysFileTree tmp, "x.", "DO"
if x.0 > 0 then address system "rm -rf" tmp
.LearnerFiles~mkdirs(tmp || "/inbox")
.LearnerFiles~mkdirs(tmp || "/pkg/config")
.LearnerLog~setup(tmp || "/learner.log", .true)
/* a package root with its own config: local-dir channel on the inbox */
address system "cp" root"/config/learner.json" root"/config/dictionary_additions.txt" tmp"/pkg/config/"
ch = .directory~new
ch["schema"] = "performance-slam.learner-channels/1"
pol = .directory~new
pol["keepMedia"] = 1
ch["policy"] = pol
c = .directory~new
c["id"] = "stub"
c["displayName"] = "stub performer"
c["kind"] = "local-dir"
c["path"] = tmp || "/inbox"
c["use"] = .array~of("face", "body")
c["language"] = "en"
c["consentNote"] = "synthetic test pattern"
c["enabled"] = 1
ch["channels"] = .array~of(c)
.LearnerFiles~writeJson(tmp || "/pkg/config/channels.json", ch)
/* the synthetic video: two different test patterns, so one hard cut */
mk = "ffmpeg -hide_banner -loglevel error -y -f lavfi -i testsrc=size=640x360:rate=25:duration=3 -f lavfi -i smptebars=size=640x360:rate=25:duration=3 -f lavfi -i sine=frequency=220:duration=6:sample_rate=16000 -filter_complex [0:v][1:v]concat=n=2:v=1[v] -map [v] -map 2:a -c:v libx264 -pix_fmt yuv420p -c:a aac" tmp"/inbox/talk.mp4"
address system mk
/* captions beside a local video go with it (0.1.4) */
address system "cp" root"/fixtures/v022/source.en.vtt" tmp"/inbox/talk.en.vtt"
config = .LearnerConfig~new(tmp || "/pkg")
channel = config~channel("stub")
added = .ChannelIngest~new(config)~run(channel)
fails += check("ingest adds the local video", added = 1, added)
video = config~videosOf(channel)[1]
fails += check("sidecar captions linked with the local video", .LearnerFiles~exists(video~file("source.en.vtt")) & video~provenance["captions"] == "talk.en.vtt", video~provenance["captions"])
/* v0.1 regression (Tom's run, 4 Dec): captions beside the video sorted
   first and were taken as the media; provenance hashed the captions */
address system "cp" root"/fixtures/v022/source.en.vtt" video~file("source.en.vtt")
p = video~provenance
p~remove("mediaFile")
p["sha256"] = "captions-hash-as-written-by-v0.1"
.LearnerFiles~writeJson(video~file("provenance.json"), p)
fails += check("media is the video, not the captions", video~media~right(4) == ".mp4", filespec("name", video~media))
.CutDetector~new(config)~run(video)
p = video~provenance
want = .LearnerHasher~fileSha256(tmp || "/inbox/talk.mp4")
fails += check("v0.1 provenance repaired with the video's SHA-256", p["sha256"] == want & p["mediaFile"] == "source.mp4", p["mediaFile"] p["sha256"]~left(16) "was" p["sha256Before0_1_1"])
address system "mkdir -p" config~workDir"/stub/emptyfailed"
fails += check("a failed download's empty folder is not a video", config~videosOf(channel)~items = 1, config~videosOf(channel)~items)
shots = video~shots
fails += check("cut detection finds the cut", shots~items = 2, shots~items "shots")
/* 0.2.2: heartbeat on every frame, to see it in the log */
config~section("extract")["heartbeatSec"] = 0
x = .LandmarkExtractor~new(config, .StubDetectors~new)
x~run(video)
.PhoneAligner~new(config)~run(video)
/* 0.2.6: a cue wholly inside audio already aligned (rolling captions)
   must not read the wave to its end or stop PHONES */
sh1 = video~shots[1]
ca = .directory~new; ca["startMs"] = sh1["startMs"]; ca["endMs"] = sh1["startMs"] + 1500; ca["text"] = "working as intended"
cb = .directory~new; cb["startMs"] = sh1["startMs"] + 1200; cb["endMs"] = sh1["startMs"] + 1210; cb["text"] = "intended"
signal on syntax name overlapFailed
ov = .PhoneAligner~new(config)~align(video~file("audio16k.wav"), .array~of(sh1), .array~of(ca, cb))
inside = .true
do p over ov
  if p["endMs"] > sh1["endMs"] + 50 then inside = .false
end
fails += check("a cue inside the last chunk's audio is skipped, not read to the end", inside, ov~items "phone(s)")
signal overlapDone
overlapFailed:
  fails += check("a cue inside the last chunk's audio is skipped, not read to the end", .false, condition("O")["MESSAGE"])
overlapDone:
signal on syntax name failed
corpus = .FaceCorpus~new(config, channel)
fails += check("corpus loads both shots", corpus~shots~items = 2, corpus~shots~items)
np = .LearnerPy~np
s1 = corpus~shots[1]
jaw = s1~face[.py~slice(.nil, .nil), .VisemeMap~index("jawOpen")]
want = np~add(0.4, np~multiply(0.3, np~sin(np~multiply(s1~t~astype(np~float64), 0.006))))
r = .LearnerPy~num(np~corrcoef(jaw, want)[0, 1])
fails += check("jawOpen read back in rig order", r > 0.99, "r=" || format(r, , 4) "frames=" || s1~frames)
smile = .LearnerPy~num(s1~face[0, .VisemeMap~index("mouthSmile_L")])
fails += check("MediaPipe mouthSmileLeft lands on rig mouthSmile_L", abs(smile - 0.2) < 0.01, smile)
g = .GestureSegmenter~new(config)~learn(channel)
n = g["candidates"]~items
fails += check("gestures segmented", n >= 2, n "candidates" .GestureSegmenter~new(config)~shapeText(g["handShapeCounts"]))
if n > 0 then fails += check("hand shape open", g["candidates"][1]["handShape"] == "open", g["candidates"][1]["handShape"])
summaryPath = .LearnerRun~new(config)~learn(channel)
summary = .LearnerFiles~readJson(summaryPath)
fails += check("learn writes the summary", summary["gestureCandidates"] = n, summaryPath)
/* 0.2.1: filed under the performer's opaque reference, not its name */
lib = .LearnerFiles~join(config~libraryDir, config~identity~performerRef("stub"))
fails += check("library under an opaque reference", filespec("name", lib)~left(2) == "p-" & \.LearnerFiles~isDir(.LearnerFiles~join(config~libraryDir, "stub")), filespec("name", lib))
do f over .array~of("viseme_library.json", "expression_library.json", "articulation_evaluation.json", "gesture_candidates.json", "gesture_motion.npz")
  fails += check("library file" f, .LearnerFiles~exists(.LearnerFiles~join(lib, f)), "")
end
gc = .LearnerFiles~readJson(.LearnerFiles~join(lib, "gesture_candidates.json"))["candidates"][1]
fails += check("candidate names its video by reference, no URL", gc["video"]~left(2) == "v-" & \gc~hasIndex("sourceUrl"), gc["video"])
fails += check("candidate times are numbers", datatype(gc["sourceStartMs"], "N") & datatype(gc["sourceEndMs"], "N"), gc["clip"] gc["sourceStartMs"] || "-" || gc["sourceEndMs"])
/* 0.2.4: a killed run's finished shots are kept; only the missing one is redone */
lmFiles = .array~new
do sh over video~shots
  lmFiles~append(video~file("landmarks_" || sh["index"]~right(3, "0") || ".npz"))
end
call SysFileDelete lmFiles[lmFiles~items]
ignore = video~clear("EXTRACT")
x2 = .LandmarkExtractor~new(config, .StubDetectors~new)
ignore = x2~run(video)
rs = .HostCommand~runLine("grep -c" .HostCommand~quote(lmFiles~items - 1 "shot(s) already extracted by an earlier run, kept") .HostCommand~quote(tmp"/learner.log"))
fails += check("resume: finished shots kept, the missing one redone", rs~out[1] = 1 & .LearnerFiles~exists(lmFiles[lmFiles~items]) & video~done("EXTRACT"), lmFiles~items "shot(s)," rs~out[1] "resume line(s)")
/* 0.2.4: a long shot is cut into pieces small enough to hold in memory */
sv = .LearnerVideo~new(channel, tmp"/splitvideo")
.LearnerFiles~mkdirs(tmp"/splitvideo")
d = .directory~new
d["schema"] = "performance-slam.shots/1"
a = .array~new
s1 = .directory~new; s1["index"] = 1; s1["startMs"] = 0; s1["endMs"] = 2000; a~append(s1)
s2 = .directory~new; s2["index"] = 2; s2["startMs"] = 2000; s2["endMs"] = 12001; a~append(s2)
d["shots"] = a
.LearnerFiles~writeJson(tmp"/splitvideo/shots.json", d)
added = sv~splitLongShots(3000)
sh = sv~shots
contiguous = .true
do i = 2 to sh~items
  if sh[i]["startMs"] \= sh[i - 1]["endMs"] | sh[i]["index"] \= i then contiguous = .false
  if sh[i]["endMs"] - sh[i]["startMs"] > 3000 then contiguous = .false
end
fails += check("a 10 s shot cut into 4 pieces of at most 3 s, numbered again", added = 3 & sh~items = 5 & contiguous & sh[5]["endMs"] = 12001 & sv~splitLongShots(3000) = 0, added sh~items)
/* 0.2.2: the extractor reports progress inside a shot */
hb = .HostCommand~runLine("grep -c 'about .* min left in this shot'" .HostCommand~quote(tmp"/learner.log"))
fails += check("progress heartbeat inside a shot", hb~out[1] > 0, hb~out[1] "line(s)")
/* 0.2.2: a mov_text subtitle track (Tom's two local videos) becomes captions */
srtIn = tmp"/cap.srt"
o = .stream~new(srtIn)
o~open("write replace")
o~lineout("1")
o~lineout("00:00:00,500 --> 00:00:02,250")
o~lineout("Working as intended.")
o~lineout("")
o~lineout("2")
o~lineout("00:00:02,500 --> 00:00:04,000")
o~lineout("Eleven years today.")
o~close
address system "ffmpeg -hide_banner -loglevel error -y -i" tmp"/inbox/talk.mp4 -i" srtIn "-map 0 -map 1 -c:v copy -c:a copy -c:s mov_text" tmp"/subbed.mp4"
.LearnerFiles~mkdirs(tmp"/subdir")
ok = .ChannelIngest~new(config)~embeddedCaptions(tmp"/subbed.mp4", tmp"/subdir")
cues = .VttReader~read(tmp"/subdir/source.en.vtt")
fails += check("mov_text subtitle track read as captions", ok & cues~items = 2, cues~items "cue(s)")
/* and the SubRip fallback converts timings */
.ChannelIngest~new(config)~srtToVtt(srtIn, tmp"/conv.vtt")
cv = .VttReader~read(tmp"/conv.vtt")
fails += check("SubRip fallback: timings and text kept", cv~items = 2 & cv[1]["startMs"] = 500 & cv[2]["endMs"] = 4000, cv~items cv[1]["startMs"] cv[2]["endMs"])
say fails "failure(s)"
exit fails > 0

failed:
  say "test_extract_stub: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co["ERRORTEXT"] co["MESSAGE"]
  co = condition("O")
  if co \== .nil then if co~hasIndex("TRACEBACK") then do line over co["TRACEBACK"]
    say "  " line
  end
  exit 1

check: procedure
  use arg name, ok, detail
  if ok then say "PASS" name "-" detail
  else say "FAIL" name "-" detail
  if ok then return 0
  return 1


::requires "StubDetectors.cls"
::requires "LearnerIngest.cls"
::requires "LearnerRun.cls"
