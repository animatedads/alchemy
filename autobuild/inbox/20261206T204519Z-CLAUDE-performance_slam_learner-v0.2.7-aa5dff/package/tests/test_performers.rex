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
 * Performers alpha (left half) and bravo (right half); channels kilo
 * (the split screen) and lima (bravo alone).
 *
 * 0.2.1: libraries are filed under opaque references and name no
 * performer, channel, video, title or path; forget alpha deletes alpha's
 * landmarks and libraries, freezes who spoke for bravo (bravo's credit
 * is unchanged afterwards), keeps alpha off every later run and drops
 * alpha from the log; forget bravo then deletes both channel folders,
 * and a fresh ingest fetches nothing.
 *
 * 0.2.3: export packs only opaque references, holds back the private
 * channel's performer, refuses when a channel name would leak, and is
 * recorded so that forget names the archive holding a copy.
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
duo = .json~new~fromJSON('{"id":"kilo","displayName":"split screen","kind":"local-dir","use":["face","body"],"language":"en","enabled":1,"performers":[{"id":"alpha","crop":[0,0,0.5,1]},{"id":"bravo","crop":[0.5,0,1,1]}]}')
duo["path"] = tmp || "/inbox/duo.mp4"
solo = .json~new~fromJSON('{"id":"lima","displayName":"right alone","kind":"local-dir","use":["face","body"],"language":"en","enabled":1,"performers":[{"id":"bravo"}],"private":true}')
solo["path"] = tmp || "/inbox/solo.mp4"
ch["channels"] = .array~of(duo, solo)
.LearnerFiles~writeJson(tmp || "/pkg/config/channels.json", ch)
config = .LearnerConfig~new(tmp || "/pkg")
run = .LearnerRun~new(config, .LandmarkExtractor~new(config, .StubDetectors~new("brightness")))
do c over config~enabledChannels
  ignore = .ChannelIngest~new(config)~run(c, run)
end
v = config~videosOf(config~channel("kilo"))[1]
fails += check("single-file channel ingested and INGESTED", v~done("INGESTED"), v~id)
fails += check("left and right landmark files", .LearnerFiles~exists(v~file("landmarks_alpha_001.npz")) & .LearnerFiles~exists(v~file("landmarks_bravo_001.npz")), "")
fails += check("performer ids across channels", config~performerIds~makeString("L", " ") == "alpha bravo", config~performerIds~makeString("L", " "))
fails += check("right appears in two channels", config~sourcesFor("bravo")~items = 2, config~sourcesFor("bravo")~items)
left = .FaceCorpus~new(config, "alpha")
right = .FaceCorpus~new(config, "bravo")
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
ex = .LearnerFiles~readJson(config~libraryDir"/"config~identity~performerRef("alpha")"/expression_library.json")
fails += check("left's expression library has a listening section", ex["listening"]["minutes"] > 0, ex["listening"]["minutes"] "min")
fails += check("learnAll: each performer once", done~makeString("L", " ") == "alpha bravo", done~makeString("L", " "))
s = .LearnerFiles~readJson(config~libraryDir"/"config~identity~performerRef("bravo")"/learn_summary.json")
fails += check("right's summary lists both channels' videos", s["sources"]~items = 2, s["sources"]~items)
/* 0.2.1: opaque references */
ident = config~identity
aref = ident~performerRef("alpha")
bref = ident~performerRef("bravo")
lib = config~libraryDir
fails += check("libraries filed under opaque references, no named folders", aref~left(2) == "p-" & .LearnerFiles~isDir(lib"/"aref) & .LearnerFiles~isDir(lib"/"bref) & \.LearnerFiles~isDir(lib"/alpha") & \.LearnerFiles~isDir(lib"/bravo"), aref bref)
g = .HostCommand~runLine("grep -rlE 'alpha|bravo|kilo|lima|" || '"duo"|"solo"|' || "duo.mp4|solo.mp4|/tmp/|sourceUrl|youtube' " || .HostCommand~quote(lib))
fails += check("nothing in libraries/ names a performer, channel, video or path", g~out~items = 0, g~out~makeString("L", " "))
/* 0.2.3: export - opaque references only, private held back, leak check */
plant = lib"/"aref"/planted.txt"
o = .stream~new(plant)
o~open("write replace")
o~lineout("recorded for split screen")
o~close
fails += check("export refused when a channel name would leak", exportRefused(run) & \.LearnerFiles~isDir(config~workDir"/export/x"), "")
call SysFileDelete plant
/* a heard caption on one event, as real libraries carry; export must drop it */
ep = lib"/"aref"/expression_library.json"
ed = .LearnerFiles~readJson(ep)
fe = .directory~new
fe["channel"] = "mouthSmile_L"
fe["apexMs"] = 1000
fe["listening"] = 1
fe["words"] = "a line somebody said"
ed["events"]~append(fe)
.LearnerFiles~writeJson(ep, ed)
arc = run~export
z = .HostCommand~runLine("unzip -Z1" .HostCommand~quote(arc))
names = z~out~makeString("L", " ")
fails += check("export packs alpha's reference and a manifest", names~pos(aref"/viseme_library.json") > 0 & names~pos("EXPORT_MANIFEST.json") > 0, z~out~items "entries")
fails += check("export holds back bravo (a private channel)", names~pos(bref) = 0, "")
uz = .HostCommand~runLine("unzip -p" .HostCommand~quote(arc) .HostCommand~quote("*/libraries/" || aref || "/expression_library.json") "| grep -c '" || '"words"' || "'")
fails += check("export carries no caption words in expression events (the library keeps them)", uz~out[1] = 0 & .LearnerFiles~readJson(ep)["events"]~lastItem~hasIndex("words"), uz~out[1])
fails += check("export carries no work/, key, landmarks or captions", names~pos("identity") = 0 & names~pos("landmarks") = 0 & names~pos(".vtt") = 0 & names~pos("work/") = 0, "")
/* sealed for a public carrier: opens with the password, and only then */
sp = run~export(.true)
pre = sp~changeStr(".part*", "")
pwf = pre~changeStr(".zip.aes", ".zip.password")
dz = .HostCommand~runLine("cat" .HostCommand~quote(pre) || ".part* | openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 -pass file:" || .HostCommand~quote(pwf) "> /tmp/slam_sealed_check.zip && unzip -Z1 /tmp/slam_sealed_check.zip")
fails += check("sealed export opens with its password", dz~ok & dz~out~makeString("L", " ")~pos("EXPORT_MANIFEST.json") > 0, dz~out~items "entries")
wrong = .HostCommand~runLine("cat" .HostCommand~quote(pre) || ".part* | openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 -pass pass:wrong > /dev/null")
fails += check("and not without it", \wrong~ok, "")
fails += check("both exports recorded in the key", ident~exportsOf(aref)~items = 2, ident~exportsOf(aref)~makeString("L", " "))
beforeB = .FaceCorpus~new(config, "bravo")~shots[1]~phones~items
/* forget alpha */
v = config~videosOf(config~channel("kilo"))[1]
rpt = run~forget("alpha")
fails += check("forget alpha: alpha's landmarks gone, bravo's kept", \.LearnerFiles~exists(v~file("landmarks_alpha_001.npz")) & .LearnerFiles~exists(v~file("landmarks_bravo_001.npz")), "")
fails += check("forget alpha: who spoke frozen for bravo", .LearnerFiles~exists(v~file("credit_bravo_001.json")), "")
fails += check("forget alpha: alpha's libraries gone, bravo's kept", \.LearnerFiles~isDir(lib"/"aref) & .LearnerFiles~isDir(lib"/"bref), "")
afterB = .FaceCorpus~new(config, "bravo")~shots[1]~phones~items
fails += check("bravo's credit unchanged without alpha's face", afterB = beforeB & afterB > 0, beforeB "->" afterB)
done = run~learnAll(config~enabledChannels)
fails += check("forgotten alpha is not learnt again", done~makeString("L", " ") == "bravo" & \.LearnerFiles~isDir(lib"/"aref), done~makeString("L", " "))
fails += check("alpha may not get a new reference", refused(ident), "")
lg = .HostCommand~runLine("grep -ci alpha" .HostCommand~quote(tmp"/learner.log"))
fails += check("the log no longer names alpha", lg~out[1] = 0, lg~out[1] "line(s)")
fails += check("deletion record written", .LearnerFiles~exists(rpt), filespec("name", rpt))
fails += check("forget notes the export that holds alpha", ident~forgottenList["alpha"]~hasIndex("exportedAs"), "")
/* forget bravo: now alone in both channels */
rpt = run~forget("bravo")
fails += check("forget bravo: both channel folders deleted", \.LearnerFiles~isDir(config~workDir"/kilo") & \.LearnerFiles~isDir(config~workDir"/lima"), "")
added = 0
do c over config~enabledChannels
  added += .ChannelIngest~new(config)~run(c, run)
end
fails += check("a fresh ingest fetches nothing of forgotten performers", added = 0 & \.LearnerFiles~isDir(config~workDir"/lima"), added "added")
fails += check("their video ids kept only as hashes, never fetched again", .ChannelIngest~new(config)~fetchedAnywhere("solo") == "(forgotten)", "")
k = .HostCommand~runLine("grep -cE 'solo|duo|kilo|lima'" .HostCommand~quote(config~workDir"/identity.json"))
fails += check("the key holds no deleted video or channel name", k~out[1] = 0, k~out[1] "line(s)")
say fails "failure(s)"
exit fails > 0

failed:
  co = condition("O")
  say "test_performers: SYNTAX rc=" || rc "line" sigl co["MESSAGE"]
  if co~hasIndex("TRACEBACK") then do line over co["TRACEBACK"]
    say "  " line
  end
  exit 1

exportRefused: procedure
  use arg run
  signal on syntax name exportWasRefused
  x = run~export
  return .false
exportWasRefused:
  return .true

refused: procedure
  use arg ident
  signal on syntax name wasRefused
  x = ident~performerRef("alpha")
  return .false
wasRefused:
  return .true

check: procedure
  use arg name, ok, detail
  if ok then say "PASS" name "-" detail
  else say "FAIL" name "-" detail
  if ok then return 0
  return 1

::requires "StubDetectors.cls"
::requires "LearnerRun.cls"
