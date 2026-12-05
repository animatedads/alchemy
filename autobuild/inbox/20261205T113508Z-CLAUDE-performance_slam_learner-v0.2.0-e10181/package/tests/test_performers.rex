/* test_performers.rex - two people in one video, one person in two channels.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  5 Dec 2026.
 *
 * A 6 s split-screen video: the left half flickers (its "mouth" moves)
 * for the first 3 s, the right half for the last 3 s.  Stub detectors
 * report jawOpen = brightness of the crop they are given.  Known answers:
 * each performer gets its own landmark files; phones are credited to the
 * side whose jaw moves (left before 3 s, right after); the performer
 * "right" also appears whole-frame in a second channel, and its corpus
 * and library gather both; learnAll learns each performer once.
 *
 * Run from the package root:  rexx tests/test_performers.rex
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
signal on syntax name failed
fails = 0
tmp = "/tmp/slam_learner_duotest"
address system "rm -rf" tmp
.LearnerFiles~mkdirs(tmp || "/pkg/config")
.LearnerFiles~mkdirs(tmp || "/inbox")
.LearnerLog~setup(tmp || "/learner.log", .true)
address system "cp" root"/config/learner.json" root"/config/dictionary_additions.txt" tmp"/pkg/config/"
geq = "lum='if(lt(X,320),100+40*mod(N,2)*lt(T,3),100+40*mod(N,2)*gte(T,3))':cb=128:cr=128"
address system "ffmpeg -hide_banner -loglevel error -y -f lavfi -i" '"nullsrc=s=640x360:r=25:d=6,format=yuv420p,geq=' || geq || '"' "-t 6 -i" root"/fixtures/v022/audio16k.wav -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest" tmp"/inbox/duo.mp4"
address system "cp" tmp"/inbox/duo.mp4" tmp"/inbox/solo.mp4"
ch = .directory~new
ch["schema"] = "performance-slam.learner-channels/1"
pol = .directory~new
pol["keepMedia"] = 1
ch["policy"] = pol
duo = .json~new~fromJSON('{"id":"duo","displayName":"split screen","kind":"local-dir","use":["face","body"],"language":"en","enabled":1,"performers":[{"id":"left","crop":[0,0,0.5,1]},{"id":"right","crop":[0.5,0,1,1]}]}')
duo["path"] = tmp || "/inbox/duo.mp4"
solo = .json~new~fromJSON('{"id":"solo","displayName":"right alone","kind":"local-dir","use":["face","body"],"language":"en","enabled":1,"performers":[{"id":"right"}]}')
solo["path"] = tmp || "/inbox/solo.mp4"
ch["channels"] = .array~of(duo, solo)
.LearnerFiles~writeJson(tmp || "/pkg/config/channels.json", ch)
config = .LearnerConfig~new(tmp || "/pkg")
run = .LearnerRun~new(config, .LandmarkExtractor~new(config, .StubDetectors~new("brightness")))
do c over config~enabledChannels
  ignore = .ChannelIngest~new(config)~run(c, run)
end
v = config~videosOf(config~channel("duo"))[1]
fails += check("single-file channel ingested and INGESTED", v~done("INGESTED"), v~id)
fails += check("left and right landmark files", .LearnerFiles~exists(v~file("landmarks_left_001.npz")) & .LearnerFiles~exists(v~file("landmarks_right_001.npz")), "")
fails += check("performer ids across channels", config~performerIds~makeString("L", " ") == "left right", config~performerIds~makeString("L", " "))
fails += check("right appears in two channels", config~sourcesFor("right")~items = 2, config~sourcesFor("right")~items)
left = .FaceCorpus~new(config, "left")
right = .FaceCorpus~new(config, "right")
fails += check("left corpus: one shot; right corpus: shots from both channels", left~shots~items = 1 & right~shots~items = 2, left~shots~items right~shots~items)
early = 0
late = 0
do p over left~shots[1]~phones
  if p["phone"] == "sil" then iterate
  if (p["startMs"] + p["endMs"]) / 2 < 3000 then early += 1
  else late += 1
end
fails += check("left credited with the speech while its jaw moves (first 3 s)", early > 0 & late = 0, early "early" late "late")
early = 0
late = 0
do p over right~shots[1]~phones
  if p["phone"] == "sil" then iterate
  if (p["startMs"] + p["endMs"]) / 2 < 3000 then early += 1
  else late += 1
end
fails += check("right credited with the speech while its jaw moves (last 3 s)", late > 0 & early = 0, early "early" late "late")
iv = left~shots[1]~listening
fails += check("left is listening while right speaks (after 3 s)", iv~items > 0 & iv[1][1] >= 2900, iv~items "interval(s), first from" iv[1][1] "ms")
done = run~learnAll(config~enabledChannels)
ex = .LearnerFiles~readJson(config~libraryDir"/left/expression_library.json")
fails += check("left's expression library has a listening section", ex["listening"]["minutes"] > 0, ex["listening"]["minutes"] "min")
fails += check("learnAll: each performer once", done~makeString("L", " ") == "left right", done~makeString("L", " "))
s = .LearnerFiles~readJson(config~libraryDir"/right/learn_summary.json")
fails += check("right's summary lists both channels' videos", s["sources"]~items = 2, s["sources"]~items)
say fails "failure(s)"
exit fails > 0

failed:
  co = condition("O")
  say "test_performers: SYNTAX rc=" || rc "line" sigl co["MESSAGE"]
  if co~hasIndex("TRACEBACK") then do line over co["TRACEBACK"]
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
::requires "LearnerRun.cls"
