/* test_ingest_youtube.rex - Tom's ingest rule, against a fake yt-dlp.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * Rule (4 Dec 2026): fully ingest each video before moving on to download
 * the next; never download a video twice - leave a done marker, so the
 * media can be removed as soon as it is ingested.
 * Checks: the plan is complete before the first download; vidA is
 * INGESTED and its media deleted before vidB is fetched; a truncated
 * download is rejected and leaves nothing; a second run downloads
 * nothing already fetched; another channel listing the same videos
 * fetches none of them; a folder fetched by an earlier version is
 * adopted, not downloaded.
 *
 * Run from the package root:  rexx tests/test_ingest_youtube.rex
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
signal on syntax name failed
fails = 0
tmp = "/tmp/slam_learner_yttest"
address system "rm -rf" tmp
.LearnerFiles~mkdirs(tmp || "/pkg/config")
log = tmp || "/learner.log"
.LearnerLog~setup(log, .true)
address system "cp" root"/config/learner.json" root"/config/dictionary_additions.txt" tmp"/pkg/config/"
/* the sample video the fake serves: 6 s, one cut, a tone */
sample = tmp || "/sample.mp4"
address system "ffmpeg -hide_banner -loglevel error -y -f lavfi -i testsrc=size=640x360:rate=25:duration=3 -f lavfi -i smptebars=size=640x360:rate=25:duration=3 -f lavfi -i sine=frequency=220:duration=6:sample_rate=16000 -filter_complex [0:v][1:v]concat=n=2:v=1[v] -map [v] -map 2:a -c:v libx264 -pix_fmt yuv420p -c:a aac" sample
call value "FAKE_SAMPLE", sample, "ENVIRONMENT"
call value "FAKE_LOG", tmp || "/downloads.log", "ENVIRONMENT"
call value "FAKE_VTT", root || "/fixtures/v022/source.en.vtt", "ENVIRONMENT"
cfg = .LearnerFiles~readJson(tmp || "/pkg/config/learner.json")
cfg["ytDlp"] = root || "/tests/fake_ytdlp.sh"
address system "chmod +x" root"/tests/fake_ytdlp.sh"
.LearnerFiles~writeJson(tmp || "/pkg/config/learner.json", cfg)
ch = .directory~new
ch["schema"] = "performance-slam.learner-channels/1"
pol = .directory~new
pol["keepMedia"] = 0
pol["requireLicence"] = "any"
pol["maxVideosPerChannel"] = 4
pol["minDurationSec"] = 2
pol["maxDurationSec"] = 1800
pol["maxHeight"] = 720
pol["subtitleLanguages"] = "en"
ch["policy"] = pol
ch["channels"] = .array~of(channelDef("yt", "https://www.youtube.com/playlist?list=FAKE"), channelDef("dup", "https://www.youtube.com/playlist?list=FAKE2"))
.LearnerFiles~writeJson(tmp || "/pkg/config/channels.json", ch)
config = .LearnerConfig~new(tmp || "/pkg")
yt = config~channel("yt")
run = .LearnerRun~new(config, .LandmarkExtractor~new(config, .StubDetectors~new))

/* run 1 */
ignore = .ChannelIngest~new(config)~run(yt, run)
dl = downloads(tmp)
fails += check("downloaded vidA, vidB, vidBroken once each; vidLong never", dl == "vidA vidB vidBroken", dl)
a = .LearnerVideo~new(yt, config~workDir"/yt/vidA")
b = .LearnerVideo~new(yt, config~workDir"/yt/vidB")
fails += check("vidA FETCH and INGESTED markers", a~done("FETCH") & a~done("INGESTED"), "")
fails += check("vidA media and audio removed once ingested", a~media == "" & \.LearnerFiles~exists(a~file("audio16k.wav")), "")
fails += check("vidA landmarks and phones kept", .LearnerFiles~exists(a~file("landmarks_001.npz")) & .LearnerFiles~exists(a~file("phones.json")), "")
fails += check("vidB ingested without captions (429)", b~done("INGESTED"), "")
fails += check("truncated vidBroken left nothing behind", \.LearnerFiles~isDir(config~workDir"/yt/vidBroken"), "")
order = logOrder(log, "vidA: fully ingested", "[FETCH] vidB:")
fails += check("vidA fully ingested before vidB is fetched", order, "")
order = logOrder(log, "to fetch,", "[FETCH] vidA:")
fails += check("plan complete before the first download", order, "")
plan = .LearnerFiles~readJson(config~workDir"/yt/ingest_plan.json")
fails += check("plan lists 3 to fetch and skips vidLong", plan["toFetch"]~items = 3 & plan["skipped"]~items = 1, plan["toFetch"]~items plan["skipped"]~items)

/* run 2: nothing fetched twice; the rejected one may be tried again */
ignore = .ChannelIngest~new(config)~run(yt, run)
dl = downloads(tmp)
fails += check("second run: vidA and vidB not downloaded again", dl == "vidA vidB vidBroken vidBroken", dl)

/* another channel listing the same videos */
dup = config~channel("dup")
ignore = .ChannelIngest~new(config)~run(dup, run)
dl = downloads(tmp)
fails += check("other channel fetches none of the same videos again", dl~words = 5 & dl~word(5) == "vidBroken", dl)

/* a folder fetched by 0.1.1 (provenance + video, no FETCH marker) */
legacy = config~workDir"/dup/vidOld"
.LearnerFiles~mkdirs(legacy)
address system "cp" sample legacy"/source.mp4"
p = .directory~new
p["schema"] = "performance-slam.provenance/1"
p["videoId"] = "vidOld"
p["sha256"] = "captions-hash-as-written-by-v0.1"
p["durationSec"] = 6
.LearnerFiles~writeJson(legacy"/provenance.json", p)
ignore = .ChannelIngest~new(config)~run(dup, run)
old = .LearnerVideo~new(dup, legacy)
dl = downloads(tmp)
fails += check("earlier fetch adopted and ingested, not downloaded", old~done("FETCH") & old~done("INGESTED") & dl~wordPos("vidOld") = 0, dl)
fails += check("adopted video's provenance has its real SHA-256", old~provenance["sha256"] \== "captions-hash-as-written-by-v0.1", old~provenance["sha256"]~left(16))
/* 0.2.0: a list of video URLs, and a title filter */
ch["channels"] = .array~of(channelDef("yt", "https://www.youtube.com/playlist?list=FAKE"), channelDef("dup", "https://www.youtube.com/playlist?list=FAKE2"), channelDef("eps", "x"), channelDef("filt", "https://www.youtube.com/playlist?list=FAKE3"))
ch["channels"][3]["url"] = .array~of("https://www.youtube.com/watch?v=ep1", "https://www.youtube.com/watch?v=ep2")
ch["channels"][3]["kind"] = "youtube-video"
ch["channels"][4]["titleMatch"] = "vidLong"
.LearnerFiles~writeJson(tmp || "/pkg/config/channels.json", ch)
config = .LearnerConfig~new(tmp || "/pkg")
plan = .ChannelIngest~new(config)~plan(config~channel("eps"))
fails += check("a list of video URLs plans each", plan["toFetch"]~items = 2, plan["toFetch"]~items)
plan = .ChannelIngest~new(config)~plan(config~channel("filt"))
fails += check("titleMatch skips other titles", plan["toFetch"]~items = 0 & plan["skipped"]~items = 4, plan["toFetch"]~items plan["skipped"]~items)
say fails "failure(s)"
exit fails > 0

failed:
  say "test_ingest_youtube: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co["ERRORTEXT"] co["MESSAGE"]
  if co \== .nil then if co~hasIndex("TRACEBACK") then do line over co["TRACEBACK"]
    say "  " line
  end
  exit 1

channelDef: procedure
  use arg id, url
  c = .directory~new
  c["id"] = id
  c["displayName"] = "fake" id
  c["kind"] = "youtube-playlist"
  c["url"] = url
  c["use"] = .array~of("face", "body")
  c["language"] = "en"
  c["enabled"] = 1
  return c

downloads: procedure
  use arg tmp
  s = .stream~new(tmp || "/downloads.log")
  t = ""
  do while s~lines > 0
    t = t s~linein
  end
  s~close
  return t~strip

/* .true when the first line containing a comes before the first with b */
logOrder: procedure
  use arg log, a, b
  s = .stream~new(log)
  ia = 0
  ib = 0
  n = 0
  do while s~lines > 0
    n += 1
    line = s~linein
    if ia = 0 then if line~pos(a) > 0 then ia = n
    if ib = 0 then if line~pos(b) > 0 then ib = n
  end
  s~close
  if ia = 0 | ib = 0 then return .false
  return ia < ib

check: procedure
  use arg name, ok, detail
  if ok then say "PASS" name "-" detail
  else say "FAIL" name "-" detail
  if ok then return 0
  return 1

::requires "StubDetectors.cls"
::requires "LearnerRun.cls"
