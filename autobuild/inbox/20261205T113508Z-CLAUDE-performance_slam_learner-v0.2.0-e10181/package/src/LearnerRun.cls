/* LearnerRun.cls - run the Learner's stages for a channel.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * stages: ingest -> cuts -> extract -> phones -> learn, each skipping what
 * is already done; tidy applies policy.keepMedia; learn writes the
 * libraries and learn_summary.json, then runs notifyCommand if set;
 * check names every item the stages need ("check your line and your
 * parachute").
 */

::class LearnerRun public

::method init
  expose config extractorObject
  /* extractor may be injected (tests: stub detectors, no models) */
  use strict arg config, extractor = .nil
  if extractor \== .nil then extractorObject = extractor

::method channels
  expose config
  use strict arg channelId
  if channelId \== "" then do
    c = config~channel(channelId)
    if c == .nil then raise syntax 88.900 array("no channel" channelId "in config/channels.json")
    return .array~of(c)
  end
  return config~enabledChannels

::method stages
  expose config
  use strict arg command, channel
  /* ingest / all: one video at a time, fetched, verified, fully ingested
     and tidied before the next is fetched (Tom's rule, 4 Dec 2026) */
  if command == "ingest" | command == "all" then ignore = .ChannelIngest~new(config)~run(channel, self)
  if command == "plan" then ignore = .ChannelIngest~new(config)~plan(channel)
  /* the single stages stay available for re-running by hand */
  if "cuts extract phones"~wordPos(command) > 0 then do
    do video over config~videosOf(channel)
      if command == "cuts" then .CutDetector~new(config)~run(video)
      if command == "extract" then if \video~done("EXTRACT") then self~extractor~run(video)
      if command == "phones" then self~aligner~run(video)
      self~finish(video, channel)
    end
  end
  if command == "tidy" then do
    do video over config~videosOf(channel)
      self~tidy(video, channel)
    end
  end
  /* learn is per performer, across channels: learnAll, after every
     channel's videos are ingested (bin/learn.rex) */

::method extractor
  expose config extractorObject
  if var("extractorObject") = 0 then extractorObject = .LandmarkExtractor~new(config)
  return extractorObject

::method aligner
  expose config alignerObject
  if var("alignerObject") = 0 then alignerObject = .PhoneAligner~new(config)
  return alignerObject

/* Called by ChannelIngest for each fetched video, before the next fetch.
 * A failure is that video's: it is logged, its media kept, it is not
 * INGESTED (the next run resumes it), and the channel goes on. */
::method processVideo
  expose config
  use strict arg video, channel
  if video~done("INGESTED") then return .true
  .LearnerLog~progress("INGEST", video~id || ": cuts, landmarks, phones")
  signal on syntax name videoFailed
  ok = .CutDetector~new(config)~run(video)
  if ok then if \video~done("EXTRACT") then self~extractor~run(video)
  if ok then self~aligner~run(video)
  signal off syntax
  return self~finish(video, channel)
videoFailed:
  co = condition("O")
  msg = condition("D")
  if co \== .nil then msg = co["MESSAGE"]
  .LearnerLog~error("INGEST", video~id || ": failed rc=" || rc "line" sigl condition("C") || ":" msg "- media kept, resumed next run")
  return .false

/* INGESTED when cuts, landmarks and phones are all done; then tidy. */
::method finish
  use strict arg video, channel
  if video~done("INGESTED") then return .true
  if \video~done("CUTS") | \video~done("EXTRACT") | \video~done("PHONES") then do
    .LearnerLog~warn("INGEST", video~id || ": not fully ingested (CUTS" video~done("CUTS") "EXTRACT" video~done("EXTRACT") "PHONES" video~done("PHONES") || "); media kept")
    return .false
  end
  info = .directory~new
  call SysFileTree video~file("landmarks_*.npz"), "lm.", "FO"
  info["landmarkFiles"] = lm.0
  info["phones"] = .LearnerFiles~readJson(video~file("phones.json"))["phones"]~items
  video~markDone("INGESTED", info)
  .LearnerLog~progress("INGEST", video~id || ": fully ingested (" || lm.0 "landmark file(s)," info["phones"] "phones)")
  self~tidy(video, channel)
  return .true

/* policy.keepMedia false: once a video is INGESTED its picture and sound
 * are deleted at once; only derived data, provenance and the markers
 * stay, and the FETCH marker stops it ever being fetched again.  Local
 * files are links and only the link goes. */
::method tidy
  use strict arg video, channel
  if channel~policy["keepMedia"] = 1 then return
  if \video~done("INGESTED") then return
  media = video~media
  if media \== "" then do
    bytes = .LearnerFiles~size(media)
    call SysFileDelete media
    .LearnerLog~progress("TIDY", video~id || ": media removed," bytes % 1048576 "MiB freed (policy keepMedia false)")
  end
  .LearnerFiles~remove(video~file("audio16k.wav"))

/* Learn every performer of these channels, once each. */
::method learnAll
  use strict arg channels
  done = .array~new
  do c over channels
    do p over c~performers
      if done~index(p~id) \== .nil then iterate
      done~append(p~id)
      last = self~learnPerformer(p~id)
    end
  end
  return done

/* who: a performer id, or a channel (each of its performers, as in 0.1) */
::method learn
  use strict arg who
  if \who~isA(.LearnerChannel) then return self~learnPerformer(who)
  path = ""
  do p over who~performers
    path = self~learnPerformer(p~id)
  end
  return path

::method learnPerformer
  expose config
  use strict arg pid
  stage = "LEARN"
  sources = config~sourcesFor(pid)
  usesFace = .false
  usesBody = .false
  displayName = pid
  do src over sources
    if src[1]~usesFace then usesFace = .true
    if src[1]~usesBody then usesBody = .true
    displayName = src[2]~displayName
  end
  out = .LearnerFiles~join(config~libraryDir, pid)
  .LearnerFiles~mkdirs(out)
  summary = .directory~new
  summary["schema"] = "performance-slam.learner-summary/1"
  summary["profile"] = pid
  summary["displayName"] = displayName
  summary["learner"] = "performance_slam_learner 0.2.0"
  summary["architecture"] = "Tom Dyer"
  summary["coding"] = "Claude (Opus 5.5)"
  summary["at"] = date("S") time("N")
  vids = .array~new
  do src over sources
    do v over config~videosOf(src[1])
      p = v~provenance
      sv = .directory~new
      sv["channel"] = src[1]~id
      sv["video"] = v~id
      sv["title"] = p["title"]
      sv["url"] = p["url"]
      sv["licence"] = p["licence"]
      sv["sha256"] = p["sha256"]
      if src[2]~crop \== .nil then sv["crop"] = src[2]~crop
      vids~append(sv)
    end
  end
  summary["sources"] = vids
  if usesFace then do
    corpus = .FaceCorpus~new(config, pid)
    .LearnerLog~progress(stage, pid || ":" corpus~shots~items "shot(s)," format(corpus~minutes, , 1) "minutes")
    vis = .VisemeLearner~new(config)~learn(corpus~shots, pid, displayName)
    if vis \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "viseme_library.json"), vis)
      summary["visemeCoverage"] = vis["coverage"]
    end
    expr = .ExpressionLearner~new(config)~learn(corpus~shots, pid, displayName)
    if expr \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "expression_library.json"), expr)
      summary["expressionEvents"] = expr["events"]~items
      summary["gainReference"] = expr["gainReference"]
    end
    ev = .Evaluator~new(config)~articulation(corpus~shots, pid, displayName)
    if ev \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "articulation_evaluation.json"), ev)
      m = .directory~new
      do k over ev["methods"]~allIndexes
        m[k] = ev["methods"][k]["meanR"]
      end
      summary["heldOutMeanR"] = m
    end
  end
  if usesBody then do
    gest = .GestureSegmenter~new(config)~learn(pid)
    motion = gest["_motion"]
    gest~remove("_motion")
    .LearnerFiles~writeJson(.LearnerFiles~join(out, "gesture_candidates.json"), gest)
    np = .LearnerPy~np
    if motion~items > 0 then np~savez_compressed(.LearnerFiles~join(out, "gesture_motion.npz"), .py~kw(motion))
    summary["gestureCandidates"] = gest["candidates"]~items
    summary["handShapeCounts"] = gest["handShapeCounts"]
  end
  path = .LearnerFiles~join(out, "learn_summary.json")
  .LearnerFiles~writeJson(path, summary)
  .LearnerLog~progress(stage, pid || ": libraries in" out)
  notify = config~data["notifyCommand"]
  if notify \== "" then do
    n = .HostCommand~runLine(notify .HostCommand~quote(path))
    .LearnerLog~progress(stage, "notify rc=" || n~rc)
  end
  return path

/* Check the line and the parachute: every item the stages need. */
::method check
  expose config
  stage = "CHECK"
  bad = 0
  parse version v
  .LearnerLog~progress(stage, "ooRexx:" v)
  do tool over .array~of(config~data["ffmpeg"], config~data["ffmpeg"]~changeStr("ffmpeg", "ffprobe"), config~path(config~data["ytDlp"]))
    r = .HostCommand~runLine(.HostCommand~quote(tool) "-version 2>/dev/null || " .HostCommand~quote(tool) "--version")
    if r~ok & r~out~items > 0 then .LearnerLog~progress(stage, "ok  " tool ":" r~out[1]~left(60))
    else do
      .LearnerLog~error(stage, "missing" tool)
      bad += 1
    end
  end
  .LearnerLog~progress(stage, "python:" value("ORX_PYTHON", , "ENVIRONMENT"))
  do m over .array~of("numpy", "cv2", "mediapipe", "pocketsphinx", "wave", "operator")
    if \self~tryModule(m) then bad += 1
  end
  signal on syntax name failedCheck
  do k over .array~of("face", "pose", "hand")
    p = config~modelPath(k)
    if .LearnerFiles~exists(p) then .LearnerLog~progress(stage, "ok   model" k p)
    else do
      .LearnerLog~error(stage, "model" k "missing:" p "(run setup.sh)")
      bad += 1
    end
  end
  .LearnerLog~progress(stage, "hashing:" .LearnerHasher~method)
  enabled = config~enabledChannels
  .LearnerLog~progress(stage, enabled~items "enabled channel(s):" self~ids(enabled))
  if enabled~items = 0 then .LearnerLog~warn(stage, "no channel enabled yet - fill in url and enabled in config/channels.json")
  .LearnerLog~progress(stage, bad "problem(s)")
  if bad = 0 then return 0
  return 1
failedCheck:
  .LearnerLog~error(stage, "check failed rc=" || rc "line" sigl condition("C") condition("D"))
  return 1

::method tryModule
  use strict arg m
  signal on syntax name noModule
  x = .LearnerPy~module(m)
  ver = ""
  /* PyObject~getattr is the bridge's own method, so ask hasattr first */
  if .py~hasattr(x, "__version__") then ver = x~__version__
  .LearnerLog~progress("CHECK", "ok   python module" m ver)
  return .true
noModule:
  .LearnerLog~error("CHECK", "python module" m "not importable rc=" || rc "line" sigl condition("C") condition("D"))
  return .false

::method ids
  use strict arg channels
  t = ""
  do c over channels
    t = t c~id
  end
  return t~strip

::method module_version
  return "0.2.0"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.0"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerIngest.cls"
::requires "LearnerBody.cls"
::requires "LearnerEvaluate.cls"
