/* LearnerSelfTest.cls - check the Learner against known answers.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * The fixture is the v0.22 semantic-performer audio: its words, the
 * all-phone track that drove v0.22's mouth, and the 51 channels v0.22
 * generated from those phones (audio_performance.json, 50 fps).
 *
 *  T1  forced alignment of the poem's captions gives aligned phones
 *  T2  agreement of v0.22's all-phone track with forced alignment
 *      (reported; it measures how often the old lip-sync had the wrong phone)
 *  T3  the viseme learner, trained on 80% of the generated track, predicts
 *      the held-out 20% from phones alone better than the neutral face
 *  T4  the expression learner runs on the same track
 *  T5  provenance hashing works (estate crypto, or coreutils if not set up)
 *  T6  (needs the MediaPipe models) round trip: extract the rendered face
 *      of the v0.22 close-up and correlate it with the track that drove it
 */

::class LearnerSelfTest public

::method init
  expose config root results np
  use strict arg config, root
  results = .array~new
  np = .LearnerPy~np

::method check
  expose results
  use strict arg name, ok, detail
  r = .directory~new
  r["test"] = name
  r["result"] = "FAIL"
  if ok then r["result"] = "PASS"
  r["detail"] = detail
  results~append(r)
  .LearnerLog~progress("SELFTEST", r["result"] name "-" detail)
  return ok

::method run
  expose config root results
  fx = .LearnerFiles~join(root, "fixtures/v022")
  work = .LearnerFiles~join(config~workDir, "_selftest/poem")
  .LearnerFiles~mkdirs(work)
  /* T1 */
  call SysFileCopy .LearnerFiles~join(fx, "audio16k.wav"), .LearnerFiles~join(work, "audio16k.wav")
  call SysFileCopy .LearnerFiles~join(fx, "source.en.vtt"), .LearnerFiles~join(work, "source.en.vtt")
  shots = .directory~new
  shots["schema"] = "performance-slam.shots/1"
  s1 = .directory~new
  s1["index"] = 1
  s1["startMs"] = 0
  s1["endMs"] = 29400
  shots["shots"] = .array~of(s1)
  .LearnerFiles~writeJson(.LearnerFiles~join(work, "shots.json"), shots)
  video = .LearnerVideo~new(.LearnerChannel~new(self~fixtureChannel, .directory~new), work)
  video~markDone("CUTS")
  video~clear("PHONES")
  .PhoneAligner~new(config)~run(video)
  aligned = .LearnerFiles~readJson(video~file("phones.json"))["phones"]
  nAligned = 0
  do p over aligned
    if p["method"] == "aligned" then nAligned += 1
  end
  self~check("T1 forced alignment", nAligned >= 280, nAligned "of" aligned~items "phones aligned to the caption text")
  /* T2 */
  old = self~readPhonesTsv(.LearnerFiles~join(fx, "phones.tsv"))
  agree = self~agreement(old, aligned, 29400)
  self~check("T2 v0.22 all-phone vs forced alignment", .true, "phone agreement" agree["phone"] || ", mouth-shape class agreement" agree["viseme"] "over" agree["frames"] "speech frames")
  /* T3 */
  shot = self~fixtureShot(.LearnerFiles~join(fx, "audio_performance.json"), old)
  ev = .Evaluator~new(config)~articulation(.array~of(shot), "fixture", "v0.22 generated track")
  ok = .false
  detail = "no evaluation"
  if ev \== .nil then do
    m = ev["methods"]
    ok = m["phone"]["meanR"] > m["neutral"]["meanR"] & m["phone"]["meanRmse"] < m["neutral"]["meanRmse"]
    detail = "held-out mean r: phone" m["phone"]["meanR"] "viseme" m["viseme"]["meanR"] "neutral" m["neutral"]["meanR"] "; RMSE phone" m["phone"]["meanRmse"] "neutral" m["neutral"]["meanRmse"]
  end
  self~check("T3 viseme learner predicts held-out mouth", ok, detail)
  /* T4 */
  lib = .ExpressionLearner~new(config)~learn(.array~of(shot), "fixture", "v0.22 generated track")
  ok = lib \== .nil
  detail = "no library"
  if ok then detail = lib["events"]~items "events," lib["blinksPerMinute"] "blinks/min, mouthSmile P10/P90" lib["gainReference"]["mouthSmile"]~makeString("L", "/")
  self~check("T4 expression learner", ok, detail)
  /* T5 */
  h = .LearnerHasher~fileSha256(.LearnerFiles~join(fx, "transcript.txt"))
  self~check("T5 provenance hash", h~length = 64 & h~verify("0123456789abcdef") = 0, .LearnerHasher~method || ":" h~left(16) || "...")
  /* T6 */
  self~roundTrip
  report = .directory~new
  report["schema"] = "performance-slam.learner-selftest/1"
  report["results"] = results
  report["articulation"] = ev
  pass = 0
  do r over results
    if r["result"] == "PASS" then pass += 1
  end
  report["passed"] = pass
  report["total"] = results~items
  .LearnerFiles~writeJson(.LearnerFiles~join(config~workDir, "_selftest/selftest_report.json"), report)
  .LearnerLog~progress("SELFTEST", pass "of" results~items "passed")
  return pass = results~items

::method fixtureChannel
  d = .directory~new
  d["id"] = "selftest"
  d["displayName"] = "v0.22 fixture"
  d["kind"] = "local-dir"
  d["path"] = "fixtures/v022"
  d["use"] = .array~of("face")
  d["language"] = "en"
  d["enabled"] = 0
  return d

::method readPhonesTsv
  use strict arg path
  out = .array~new
  s = .stream~new(path)
  s~open("read")
  do while s~lines > 0
    parse value s~linein with a "09"x b "09"x p
    if p == "" then iterate
    e = .directory~new
    e["shot"] = 1
    e["startMs"] = a
    e["endMs"] = b
    e["phone"] = p~strip
    e["method"] = "allphone"
    out~append(e)
  end
  s~close
  return out

/* frame-level (10 ms) agreement over frames where either track speaks */
::method agreement
  expose np
  use strict arg aPhones, bPhones, durationMs
  n = durationMs % 10
  la = self~frameLabels(aPhones, n)
  lb = self~frameLabels(bPhones, n)
  speech = 0
  same = 0
  sameClass = 0
  do i = 1 to n
    if la[i] == "sil" & lb[i] == "sil" then iterate
    speech += 1
    if la[i] == lb[i] then same += 1
    if .VisemeMap~classOf(la[i]) == .VisemeMap~classOf(lb[i]) then sameClass += 1
  end
  out = .directory~new
  out["frames"] = speech
  out["phone"] = format(100 * same / max(1, speech), , 1) || "%"
  out["viseme"] = format(100 * sameClass / max(1, speech), , 1) || "%"
  return out

::method frameLabels
  use strict arg phones, n
  labels = .array~new(n)
  labels~fill("sil")
  do p over phones
    do i = p["startMs"] % 10 + 1 to min(n, p["endMs"] % 10)
      labels[i] = p["phone"]
    end
  end
  return labels

/* The generated 50 fps track as one FaceShot (read with Python's json:
 * the file is 1.7 MB). */
::method fixtureShot
  expose np
  use strict arg path, phones
  js = .LearnerPy~module("json")
  op = .LearnerPy~module("operator")
  builtins = .LearnerPy~module("builtins")
  f = builtins~open(path)
  d = js~load(f)
  f~close
  names = .LearnerPy~listToArray(d["names"])
  if names~makeString("L", ",") \== .VisemeMap~rigNames~makeString("L", ",") then raise syntax 88.900 array("fixture channel order differs from the rig")
  frames = d["frames"]
  t = np~array(.py~list(.py~map(op~itemgetter("t"), frames)), .py~kw("dtype", np~int64))
  face = np~array(.py~list(.py~map(op~itemgetter("w"), frames)), .py~kw("dtype", np~float32))
  n = .py~len(t)
  faceOk = np~ones(n, .py~kw("dtype", np~int8))
  headM = np~tile(np~eye(4, .py~kw("dtype", np~float32)), .py~tuple((n, 1, 1)))
  return .FaceShot~new("poem", 1, t, faceOk, face, headM, phones, .array~new)

/* T6: the round trip.  The left panel of the v0.22 close-up render is
 * Adventures and Naps, driven by a known 51-channel track.  Extract it
 * with the real MediaPipe models and correlate the recovered channels
 * with the channels that drove the render. */
::method roundTrip
  expose config root np
  fx = .LearnerFiles~join(root, "fixtures/v022")
  missing = ""
  do k over .array~of("face", "pose", "hand")
    if \.LearnerFiles~exists(config~modelPath(k)) then missing = missing k
  end
  if missing \== "" then do
    .LearnerLog~progress("SELFTEST", "T6 skipped: MediaPipe model(s) not installed:" || missing "(run setup.sh)")
    return
  end
  work = .LearnerFiles~join(config~workDir, "_selftest/render")
  .LearnerFiles~mkdirs(work)
  src = .LearnerFiles~join(work, "source.mp4")
  crop = .HostCommand~runLine(config~data["ffmpeg"] "-hide_banner -loglevel error -y -i" .HostCommand~quote(.LearnerFiles~join(fx, "closeup_render_v022.mp4")) "-vf crop=800:486:0:0" .HostCommand~quote(src))
  if \crop~ok then do
    self~check("T6 face round trip", .false, "ffmpeg crop failed:" crop~lastErr)
    return
  end
  video = .LearnerVideo~new(.LearnerChannel~new(self~fixtureChannel, .directory~new), work)
  video~clear("CUTS")
  video~clear("EXTRACT")
  .CutDetector~new(config)~run(video)
  .LandmarkExtractor~new(config)~run(video)
  z = np~load(video~file("landmarks_001.npz"))
  names = .LearnerPy~listToArray(z["blendNames"]~tolist)
  tr = np~load(.LearnerFiles~join(fx, "an_track.npz"))
  presence = .LearnerPy~num(z["faceOk"]~mean)
  tt = z["t"]~astype(np~float64)
  detail = "face in" format(100 * presence, , 0) || "% of frames; r recovered vs driving:"
  rs = .array~new
  do ch over .array~of("jawOpen", "mouthFunnel", "mouthPucker", "mouthClose", "mouthSmile_L", "browInnerUp", "eyeBlink_L")
    i = .VisemeMap~find(names, ch)
    if i == .nil then iterate
    got = z["blend"][.py~slice(.nil, .nil), i - 1]
    want = np~interp(tt, tr["t"]~astype(np~float64), tr["expressiveW"][.py~slice(.nil, .nil), .VisemeMap~index(ch)])
    ok = np~logical_not(np~isnan(got))
    r = .nil
    if .LearnerPy~num(ok~sum) > 10 then if .LearnerPy~num(want[ok]~std) > 1e-6 then r = format(.LearnerPy~num(np~corrcoef(got[ok], want[ok])[0, 1]), , 2)
    detail = detail ch || "=" || r
    if ch == "jawOpen" then rs~append(r)
  end
  jaw = .nil
  if rs~items > 0 then jaw = rs[1]
  ok = .false
  if presence > 0.9 then if jaw \== .nil then if jaw > 0.5 then ok = .true
  self~check("T6 face round trip (real models, rendered face)", ok, detail)

::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"

::requires "LearnerEvaluate.cls"
::requires "LearnerIngest.cls"
