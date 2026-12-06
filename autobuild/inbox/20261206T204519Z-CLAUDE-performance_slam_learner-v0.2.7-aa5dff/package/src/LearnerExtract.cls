/* LearnerExtract.cls - landmarks and phones from each shot.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * Python side: Josep Maria Blasco's python.cls; MediaPipe Tasks, OpenCV,
 * numpy and PocketSphinx are driven from Rexx.  There is no Python source:
 * landmark lists become numpy arrays with operator.attrgetter + map
 * (about 0.2 ms a frame), not with per-landmark Rexx loops.
 *
 * LandmarkExtractor  per shot, at extract.fps:
 *     t          frame time, ms from the start of the video
 *     faceOk     1 when a face was found
 *     blend      52 MediaPipe blendshape scores (blendNames gives order)
 *     faceLm     478 x 3 normalised face landmarks (float16)
 *     headM      4 x 4 facial transformation matrix (head pose)
 *     pose       33 x 4 normalised pose landmarks x y z visibility
 *     poseWorld  33 x 3 metric pose landmarks, hip-centred
 *     handL/R    21 x 3 normalised hand landmarks, assigned to the
 *                performer's left/right by the nearest pose wrist
 *                (MediaPipe's handedness label assumes a mirrored image)
 *     handLW/RW  21 x 3 metric hand landmarks
 *   written to landmarks_NNN.npz (one performer, whole frame) or
 *   landmarks_<performer>_NNN.npz (a channel's performers, each with its
 *   own crop and its own detectors).  Missing data is NaN, never invented.
 * PhoneAligner       PocketSphinx all-phone recognition, no transcript
 *                    needed; phones.json with ARPAbet phones in ms.
 */

::class LandmarkExtractor public

::method init
  expose config np mp vision tasks cv2 op math names injected
  /* detectors may be injected (tests); otherwise MediaPipe's are built */
  use strict arg config, injected = .nil
  np = .LearnerPy~np
  mp = .LearnerPy~module("mediapipe")
  vision = .LearnerPy~module("mediapipe.tasks.python.vision")
  tasks = .LearnerPy~module("mediapipe.tasks.python")
  cv2 = .LearnerPy~module("cv2")
  op = .LearnerPy~module("operator")
  math = .LearnerPy~module("math")
  names = .nil

::method detectors
  expose config vision tasks
  x = config~section("extract")
  mode = vision~RunningMode~VIDEO
  faceOpt = vision~FaceLandmarkerOptions~new(.py~kw("base_options", tasks~BaseOptions~new(.py~kw("model_asset_path", config~modelPath("face"))), "running_mode", mode, "num_faces", 1, "output_face_blendshapes", .true, "output_facial_transformation_matrixes", .true, "min_face_detection_confidence", x["faceMinConfidence"]))
  poseOpt = vision~PoseLandmarkerOptions~new(.py~kw("base_options", tasks~BaseOptions~new(.py~kw("model_asset_path", config~modelPath("pose"))), "running_mode", mode, "num_poses", 1, "min_pose_detection_confidence", x["poseMinConfidence"]))
  handOpt = vision~HandLandmarkerOptions~new(.py~kw("base_options", tasks~BaseOptions~new(.py~kw("model_asset_path", config~modelPath("hand"))), "running_mode", mode, "num_hands", x["numHands"], "min_hand_detection_confidence", x["handMinConfidence"]))
  d = .directory~new
  d["face"] = vision~FaceLandmarker~create_from_options(faceOpt)
  d["pose"] = vision~PoseLandmarker~create_from_options(poseOpt)
  d["hand"] = vision~HandLandmarker~create_from_options(handOpt)
  return d

::method run
  expose config np cv2 injected
  use strict arg video
  stage = "EXTRACT"
  if video~done("EXTRACT") then return .true
  if \video~done("CUTS") then raise syntax 88.900 array("EXTRACT needs CUTS first for" video~id)
  /* 0.2.4: a video cut before 0.2.4 may hold a shot too long to keep in
     memory; cut it into pieces, and drop landmark files a killed run left
     under the old numbering */
  pieces = video~splitLongShots(1000 * config~settingOr("extract", "maxShotSec", 300))
  if pieces > 0 then do
    if video~done("PHONES") then ignore = video~clear("PHONES")
    call SysFileTree video~file("landmarks*.npz"), "old.", "FO"
    do i = 1 to old.0
      call SysFileDelete old.i
    end
    .LearnerLog~progress(stage, video~id || ": long shots cut into pieces of at most" config~settingOr("extract", "maxShotSec", 300) "s (+" || pieces || "); " || old.0 "partial landmark file(s) from an earlier run removed")
  end
  media = video~media
  if media == "" then raise syntax 88.900 array("no media for" video~id)
  shots = video~shots
  /* a forgotten performer is never extracted again (0.2.1) */
  performers = .array~new
  do perf over video~channel~performers
    if \config~identity~forgotten(perf~id) then performers~append(perf)
  end
  if performers~items = 0 then raise syntax 88.900 array("every performer of" video~id "is forgotten; nothing to extract")
  .LearnerLog~progress(stage, video~id || ":" shots~items "shot(s)," performers~items "performer(s); loading MediaPipe face/pose/hand models")
  /* one detector set per performer: VIDEO mode tracks across frames, so
     two people in two crops must not share a tracker */
  states = .array~new
  do perf over performers
    st = .directory~new
    st["perf"] = perf
    if injected == .nil then st["det"] = self~detectors
    else st["det"] = injected
    do k over .array~of("frames", "face", "pose", "hands")
      st[k] = 0
    end
    states~append(st)
    if perf~crop \== .nil then .LearnerLog~detail(stage, "performer" perf~id "crop" perf~crop~makeString("L", " "))
  end
  cap = cv2~VideoCapture~new(media)
  if \cap~isOpened then raise syntax 88.900 array("OpenCV cannot open" media)
  srcFps = cap~get(cv2~CAP_PROP_FPS)
  .LearnerLog~detail(stage, "source fps" format(srcFps, , 3) "sampling at" config~setting("extract", "fps"))
  started = time("E")
  /* 0.2.4: a shot whose landmark files all exist was finished by an
     earlier, killed run (files are renamed into place only when whole) */
  resumed = 0
  do shot over shots
    whole = .true
    do st over states
      if \.LearnerFiles~exists(st["perf"]~landmarkFile(video, shot["index"])) then whole = .false
    end
    if whole then do
      resumed += 1
      iterate
    end
    self~runShot(video, states, cap, shot)
  end
  if resumed > 0 then .LearnerLog~progress(stage, video~id || ":" resumed "shot(s) already extracted by an earlier run, kept")
  cap~release
  if injected == .nil then do st over states
    do k over .array~of("face", "pose", "hand")
      st["det"][k]~close
    end
  end
  elapsed = time("E") - started
  info = .directory~new
  info["seconds"] = format(elapsed, , 1)
  do st over states
    pid = st["perf"]~id
    info[pid || ".frames"] = st["frames"]
    info[pid || ".faceFrames"] = st["face"]
    info[pid || ".poseFrames"] = st["pose"]
    info[pid || ".handFrames"] = st["hands"]
    .LearnerLog~progress(stage, video~id pid || ":" st["frames"] "frames, face" self~pct(st["face"], st["frames"]) || ", pose" self~pct(st["pose"], st["frames"]) || ", a hand" self~pct(st["hands"], st["frames"]))
  end
  .LearnerLog~progress(stage, video~id || ": extracted in" format(elapsed, , 1) "s")
  video~markDone("EXTRACT", info)
  return .true

::method pct
  use strict arg n, total
  if total = 0 then return "0%"
  return format(100 * n / total, , 0) || "%"

::method runShot
  expose config np mp cv2 op names
  use strict arg video, states, cap, shot
  stage = "EXTRACT"
  x = config~section("extract")
  stepMs = 1000 / x["fps"]
  maxSide = x["maxSide"]
  do st over states
    lists = .directory~new
    do k over .array~of("t", "faceOk", "blend", "faceLm", "headM", "pose", "poseWorld", "handL", "handR", "handLW", "handRW")
      lists[k] = .py~list(.py~range(0))
    end
    st["lists"] = lists
  end
  cap~set(cv2~CAP_PROP_POS_MSEC, shot["startMs"])
  nextMs = shot["startMs"]
  frames = 0
  lastTs = -1
  /* 0.2.2: a heartbeat a minute.  A long shot (86 minutes of podcast)
     otherwise kept the log silent for hours (Tom: never a black box). */
  beatEvery = 60
  if x~hasIndex("heartbeatSec") then beatEvery = x["heartbeatSec"]
  started = time("T")
  nextBeat = started + beatEvery
  spanMs = max(1, shot["endMs"] - shot["startMs"])
  do forever
    if time("T") >= nextBeat then do
      el = time("T") - started
      doneMs = nextMs - shot["startMs"]
      pct = format(100 * doneMs / spanMs, , 1)
      rate = format(frames / max(1, el), , 1)
      secsLeft = (spanMs - doneMs) / stepMs * el / max(1, frames)
      .LearnerLog~progress(stage, video~id "shot" shot["index"] || ":" pct || "% (" || format(doneMs / 60000, , 1) "of" format(spanMs / 60000, , 1) "min)," frames "frames at" rate "fps x" states~items "performer(s), about" format(secsLeft / 60, , 0) "min left in this shot")
      nextBeat = time("T") + beatEvery
    end
    r = cap~read
    if \r[0] then leave
    posMs = cap~get(cv2~CAP_PROP_POS_MSEC)
    if posMs >= shot["endMs"] then leave
    if posMs < nextMs then iterate
    nextMs = nextMs + stepMs
    ts = format(posMs, , 0)
    if ts <= lastTs then ts = lastTs + 1
    lastTs = ts
    frame = r[1]
    h = frame~shape[0]
    w = frame~shape[1]
    if max(w, h) > maxSide then do
      sc = maxSide / max(w, h)
      frame = cv2~resize(frame, .py~tuple((format(w * sc, , 0), format(h * sc, , 0))))
    end
    rgb = cv2~cvtColor(frame, cv2~COLOR_BGR2RGB)
    h = rgb~shape[0]
    w = rgb~shape[1]
    do st over states
      crop = st["perf"]~crop
      part = rgb
      if crop \== .nil then part = np~ascontiguousarray(rgb[.py~slice(format(h * crop[2], , 0), format(h * crop[4], , 0)), .py~slice(format(w * crop[1], , 0), format(w * crop[3], , 0))])
      img = mp~Image~new(.py~kw("image_format", mp~ImageFormat~SRGB, "data", part))
      self~detectFrame(st, img, ts)
    end
    frames += 1
  end
  if frames = 0 then do
    .LearnerLog~warn(stage, video~id "shot" shot["index"] "gave no frames")
    return 0
  end
  f16 = np~float16
  blendNames = names
  if blendNames == .nil then blendNames = .py~list(.py~range(0))
  do st over states
    st["frames"] += frames
    lists = st["lists"]
    out = st["perf"]~landmarkFile(video, shot["index"])
    /* 0.2.4: written beside, renamed into place when whole */
    part = out~left(out~length - 4) || ".part.npz"
    np~savez_compressed(part, .py~kw("t", np~array(lists["t"], .py~kw("dtype", np~int64)), "faceOk", np~array(lists["faceOk"], .py~kw("dtype", np~int8)), "blend", np~stack(lists["blend"]), "blendNames", np~array(blendNames), "faceLm", np~stack(lists["faceLm"])~astype(f16), "headM", np~stack(lists["headM"]), "pose", np~stack(lists["pose"])~astype(f16), "poseWorld", np~stack(lists["poseWorld"]), "handL", np~stack(lists["handL"])~astype(f16), "handR", np~stack(lists["handR"])~astype(f16), "handLW", np~stack(lists["handLW"]), "handRW", np~stack(lists["handRW"])))
    mv = .HostCommand~runLine("mv -f" .HostCommand~quote(part) .HostCommand~quote(out))
    if \mv~ok then raise syntax 88.900 array("could not place" out mv~lastErr)
    st~remove("lists")
  end
  .LearnerLog~detail(stage, "shot" shot["index"] shot["startMs"] || "-" || shot["endMs"] "ms:" frames "frames x" states~items "performer(s)")
  return frames

/* one frame, one performer: face, pose, hands into that performer's lists */
::method detectFrame
  expose np op names
  use strict arg st, img, ts
  det = st["det"]
  lists = st["lists"]
  nan = np~nan
  f32 = np~float32
  xyz = op~attrgetter("x", "y", "z")
  xyzv = op~attrgetter("x", "y", "z", "visibility")
  lists["t"]~append(ts)
  fr = det["face"]~detect_for_video(img, ts)
  if .py~len(fr~face_landmarks) > 0 then do
    lists["faceOk"]~append(1)
    lists["faceLm"]~append(np~array(.py~list(.py~map(xyz, fr~face_landmarks[0])), .py~kw("dtype", f32)))
    cats = fr~face_blendshapes[0]
    if names == .nil then names = .py~list(.py~map(op~attrgetter("category_name"), cats))
    lists["blend"]~append(np~array(.py~list(.py~map(op~attrgetter("score"), cats)), .py~kw("dtype", f32)))
    if .py~len(fr~facial_transformation_matrixes) > 0 then lists["headM"]~append(np~asarray(fr~facial_transformation_matrixes[0], .py~kw("dtype", f32)))
    else lists["headM"]~append(np~full(.py~tuple((4, 4)), nan, .py~kw("dtype", f32)))
    st["face"] += 1
  end
  else do
    lists["faceOk"]~append(0)
    lists["faceLm"]~append(np~full(.py~tuple((478, 3)), nan, .py~kw("dtype", f32)))
    lists["blend"]~append(np~full(52, nan, .py~kw("dtype", f32)))
    lists["headM"]~append(np~full(.py~tuple((4, 4)), nan, .py~kw("dtype", f32)))
  end
  pr = det["pose"]~detect_for_video(img, ts)
  poseArr = np~full(.py~tuple((33, 4)), nan, .py~kw("dtype", f32))
  if .py~len(pr~pose_landmarks) > 0 then do
    poseArr = np~array(.py~list(.py~map(xyzv, pr~pose_landmarks[0])), .py~kw("dtype", f32))
    lists["poseWorld"]~append(np~array(.py~list(.py~map(xyz, pr~pose_world_landmarks[0])), .py~kw("dtype", f32)))
    st["pose"] += 1
  end
  else lists["poseWorld"]~append(np~full(.py~tuple((33, 3)), nan, .py~kw("dtype", f32)))
  lists["pose"]~append(poseArr)
  /* hands, assigned by nearest pose wrist (15 = left wrist, 16 = right) */
  hr = det["hand"]~detect_for_video(img, ts)
  emptyHand = np~full(.py~tuple((21, 3)), nan, .py~kw("dtype", f32))
  slotL = emptyHand
  slotR = emptyHand
  slotLW = emptyHand
  slotRW = emptyHand
  nh = .py~len(hr~hand_landmarks)
  if nh > 0 then st["hands"] += 1
  do i = 0 to nh - 1
    arr = np~array(.py~list(.py~map(xyz, hr~hand_landmarks[i])), .py~kw("dtype", f32))
    warr = np~array(.py~list(.py~map(xyz, hr~hand_world_landmarks[i])), .py~kw("dtype", f32))
    side = self~handSide(arr, poseArr, hr~handedness[i][0]~category_name)
    if side == "L" then do
      slotL = arr
      slotLW = warr
    end
    else do
      slotR = arr
      slotRW = warr
    end
  end
  lists["handL"]~append(slotL)
  lists["handR"]~append(slotR)
  lists["handLW"]~append(slotLW)
  lists["handRW"]~append(slotRW)

/* Which of the performer's hands: nearest pose wrist when the pose is
 * known, otherwise MediaPipe's label reversed (it assumes a mirror). */
::method handSide
  use strict arg hand, pose, label
  hx = .LearnerPy~num(hand[0, 0])
  hy = .LearnerPy~num(hand[0, 1])
  lx = .LearnerPy~num(pose[15, 0])
  ly = .LearnerPy~num(pose[15, 1])
  rx = .LearnerPy~num(pose[16, 0])
  ry = .LearnerPy~num(pose[16, 1])
  if datatype(lx, "N") then if datatype(rx, "N") then do
    dl = (hx - lx) ** 2 + (hy - ly) ** 2
    dr = (hx - rx) ** 2 + (hy - ry) ** 2
    if dl <= dr then return "L"
    return "R"
  end
  if label == "Left" then return "R"
  return "L"

::method module_version
  return "0.2.4"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.6"
::method module_lastChanged class
  return "2026-12-05"


::class PhoneAligner public

::method init
  expose config ps wave
  use strict arg config
  ps = .LearnerPy~module("pocketsphinx")
  wave = .LearnerPy~module("wave")

::method decoder
  expose ps
  modelDir = ps~get_model_path
  return ps~Decoder~new(.py~kw("allphone", .LearnerFiles~join(modelDir, "en-us/en-us-phone.lm.bin"), "beam", 1e-20, "pbeam", 1e-20, "lw", 2.0, "loglevel", "FATAL"))

::method run
  expose config
  use strict arg video
  stage = "PHONES"
  if video~done("PHONES") then return .true
  if \video~done("CUTS") then raise syntax 88.900 array("PHONES needs CUTS first for" video~id)
  wav = video~file("audio16k.wav")
  cues = .VttReader~cuesFor(video)
  if cues~items > 0 & config~setting("phones", "mode") \== "allphone-only" then do
    .LearnerLog~progress(stage, video~id || ":" cues~items "caption cue(s); transcript-constrained alignment, all-phone where it fails")
    phones = self~align(wav, video~shots, cues)
    method = "PocketSphinx forced alignment to the video's captions; all-phone recognition for chunks that would not align (see each segment's method)"
  end
  else do
    .LearnerLog~progress(stage, video~id || ": no captions; all-phone recognition")
    phones = self~recognise(wav, video~shots)
    method = "PocketSphinx all-phone recognition, en-us acoustic model, no transcript"
  end
  out = .directory~new
  out["schema"] = "performance-slam.phones/1"
  out["method"] = method
  out["phones"] = phones
  .LearnerFiles~writeJson(video~file("phones.json"), out)
  info = .directory~new
  info["phones"] = phones~items
  info["aligned"] = 0
  do p over phones
    if p["method"] == "aligned" then info["aligned"] += 1
  end
  .LearnerLog~progress(stage, video~id || ":" phones~items "phone segments," info["aligned"] "from forced alignment")
  video~markDone("PHONES", info)
  return .true

/* Forced alignment of caption text, chunk by chunk (a chunk is one or
 * more consecutive cues, at most 30 s, inside one shot).  A chunk with a
 * word the dictionary lacks, or that will not align, falls back to
 * all-phone recognition, and its phones say so. */
::method align
  expose config wave
  use strict arg wav, shots, cues
  stage = "PHONES"
  phones = .array~new
  w = wave~open(wav, "rb")
  ad = self~alignDecoder
  rd = self~decoder
  failed = 0
  done = 0
  /* chunks of up to maxAlignMs are tried whole, then cue by cue if they
     fail (see alignChunk).  Measured on 2 Adventures and Naps videos,
     4 Dec: whole 30 s chunks only aligned 42% of phones, 6 s 58%, 3 s 63%;
     but the v0.22 poem aligns 312/312 whole and 232/313 cue by cue. */
  maxAlignMs = config~setting("phones", "maxAlignMs")
  if maxAlignMs == .nil then maxAlignMs = 30000
  .local~learner.alignPrevEnd = 0
  do shot over shots
    chunk = .array~new
    do c over cues
      /* a cue belongs to the shot that holds its midpoint: in a montage of
         3 s shots almost every cue straddles a cut (Tom's run, 5 Dec) */
      mid = (c["startMs"] + c["endMs"]) / 2
      if mid < shot["startMs"] | mid >= shot["endMs"] then iterate
      if chunk~items > 0 then if c["endMs"] - chunk[1]["startMs"] > maxAlignMs then do
        if \self~alignChunk(w, ad, rd, shot, chunk, phones) then failed += 1
        done += 1
        chunk = .array~new
      end
      chunk~append(c)
    end
    if chunk~items > 0 then do
      if \self~alignChunk(w, ad, rd, shot, chunk, phones) then failed += 1
      done += 1
    end
    if \self~shotHasPhones(phones, shot) then do
      /* no caption falls in this shot: recognise it without a transcript */
      .LearnerLog~detail(stage, "shot" shot["index"] "has no captions; all-phone recognition")
      do p over self~recognise(wav, .array~of(shot))
        phones~append(p)
      end
    end
  end
  w~close
  if failed > 0 then .LearnerLog~detail(stage, failed "of" done "chunk(s) fell back to all-phone")
  return phones

::method alignChunk
  expose config
  use strict arg w, ad, rd, shot, chunk, phones, mayFallBack = .true
  /* captions are cut tight or loose; pad into the gaps, never into the
     previous chunk or outside the shot */
  pad = 200
  prevEnd = .local~learner.alignPrevEnd
  /* the audio may run across a cut (a cue's words do); addPhone keeps
     only phones centred inside this shot.  Never overlap the last chunk. */
  t0 = max(0, .local~learner.alignPrevEnd, chunk[1]["startMs"] - pad)
  t1 = chunk[chunk~items]["endMs"] + pad
  /* 0.2.6: a cue wholly inside audio already aligned has nothing left:
     a negative length made wave.readframes read to the end of the file */
  if t1 - t0 < 100 then return .true
  .local~learner.alignPrevEnd = max(prevEnd, t1)
  text = ""
  do c over chunk
    text = text c["text"]
  end
  text = .VttReader~normalise(text)
  w~setpos(t0 * 16)
  data = py.box("bytes", w~readframes((t1 - t0) * 16))
  ok = .false
  /* any failure inside this chunk falls back to all-phone for the chunk */
  signal on syntax name alignFailed
  if text \== "" then if self~inDictionary(ad, text) then do
    /* PocketSphinx 5: pass 1 aligns words, pass 2 (set_alignment) phones */
    ad~set_align_text(py.box("str", text))
    ad~start_utt
    ad~process_raw(data, .false, .true)
    ad~end_utt
    al = .nil
    if ad~hyp \== .nil then do
      ad~set_alignment
      ad~start_utt
      ad~process_raw(data, .false, .true)
      ad~end_utt
      al = ad~get_alignment
    end
    signal off syntax
    if al \== .nil then do
      do e over al~phones
        self~addPhone(phones, shot, t0 + e~start * 10, t0 + (e~start + e~duration) * 10, e~name, "aligned")
      end
      ok = .true
    end
  end
  alignDone:
  /* a long chunk that will not align is retried cue by cue: an unknown
     word or a hard passage then costs one cue, not the whole chunk */
  if \ok then if chunk~items > 1 then do
    .local~learner.alignPrevEnd = prevEnd
    good = 0
    do c over chunk
      if self~alignChunk(w, ad, rd, shot, .array~of(c), phones, .true) then good += 1
    end
    return good = chunk~items
  end
  if \ok then if \mayFallBack then return .false
  if \ok then do
    rd~start_utt
    rd~process_raw(data, .false, .true)
    rd~end_utt
    segs = rd~seg
    if segs \== .nil then do seg over segs
      self~addPhone(phones, shot, t0 + seg~start_frame * 10, t0 + (seg~end_frame + 1) * 10, seg~word, "allphone")
    end
  end
  return ok
alignFailed:
  co = condition("O")
  msg = condition("D")
  if co \== .nil then msg = co["MESSAGE"]
  /* logged once: a multi-cue chunk is retried cue by cue, and each cue
     that still fails says so itself */
  if chunk~items = 1 then .LearnerLog~detail("PHONES", "cue at" t0 "ms would not align (" || msg || "); all-phone for this cue")
  ok = .false
  signal alignDone

::method shotHasPhones
  use strict arg phones, shot
  do p over phones
    if p["shot"] = shot["index"] then return .true
  end
  return .false

::method inDictionary
  use strict arg d, text
  do word over text~makeArray(" ")
    /* box as str: the bridge passes a numeric-looking Rexx string ("11")
       as a Python int, and PocketSphinx rejects it (Tom's run, 4 Dec) */
    if d~lookup_word(py.box("str", word)) == .nil then if word~right(2) == "'s" then do
      /* possessive of a known word: its pronunciation plus Z */
      base = d~lookup_word(py.box("str", word~left(word~length - 2)))
      if base \== .nil then d~add_word(py.box("str", word), py.box("str", base "Z"), .true)
    end
    if d~lookup_word(py.box("str", word)) == .nil then do
      .LearnerLog~detail("PHONES", "not in dictionary:" word)
      return .false
    end
  end
  return .true

::method addPhone
  expose config
  use strict arg phones, shot, a, b, name, method
  p = self~normalise(name)
  if b - a < config~setting("phones", "minPhoneMs") & p \== "sil" then return
  centre = (a + b) / 2
  if centre < shot["startMs"] | centre >= shot["endMs"] then return
  e = .directory~new
  e["shot"] = shot["index"]
  e["startMs"] = a
  e["endMs"] = b
  e["phone"] = p
  e["method"] = method
  phones~append(e)

::method alignDecoder
  expose config ps
  d = ps~Decoder~new(.py~kw("loglevel", "FATAL"))
  extra = config~path(config~setting("phones", "dictionaryAdditions"))
  if extra \== "" then if .LearnerFiles~exists(extra) then do
    s = .stream~new(extra)
    do while s~lines > 0
      line = s~linein~strip
      if line == "" | line~left(1) == "#" then iterate
      parse var line word pron
      d~add_word(py.box("str", word~lower), py.box("str", pron~strip), .true)
    end
    s~close
  end
  return d

/* Recognise phones in each shot's audio, in chunks of at most 30 s. */
::method recognise
  expose config wave
  use strict arg wav, shots
  minMs = config~setting("phones", "minPhoneMs")
  phones = .array~new
  w = wave~open(wav, "rb")
  rate = w~getframerate
  if rate \= 16000 then raise syntax 88.900 array("phone audio must be 16 kHz mono:" wav)
  d = self~decoder
  do shot over shots
    t0 = shot["startMs"]
    do while t0 < shot["endMs"]
      t1 = min(shot["endMs"], t0 + 30000)
      w~setpos(t0 * 16)
      data = w~readframes((t1 - t0) * 16)
      d~start_utt
      d~process_raw(py.box("bytes", data), .false, .true)
      d~end_utt
      segs = d~seg
      if segs == .nil then segs = .array~new
      do seg over segs
        p = self~normalise(seg~word)
        a = t0 + seg~start_frame * 10
        b = t0 + (seg~end_frame + 1) * 10
        if b - a < minMs & p \== "sil" then iterate
        e = .directory~new
        e["shot"] = shot["index"]
        e["startMs"] = a
        e["endMs"] = b
        e["phone"] = p
        e["method"] = "allphone"
        phones~append(e)
      end
      t0 = t1
    end
  end
  w~close
  return phones

::method normalise
  use strict arg p
  p = p~lower
  if p == "sil" | p == "<s>" | p == "</s>" then return "sil"
  if p~left(1) == "+" | p~left(1) == "[" then return "noise"
  return p

::method module_version
  return "0.1.4"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1.4"
::method module_lastChanged class
  return "2026-12-04"

/* WebVTT captions (as yt-dlp writes them) -> cues of plain words.
 * YouTube automatic captions repeat each line as it scrolls and carry
 * <c> word-timing tags; tags go, repeated lines are dropped. */
::class VttReader public

::method cuesFor class
  use strict arg video
  call SysFileTree video~file("source*.vtt"), "v.", "FO"
  if v.0 = 0 then return .array~new
  return self~read(v.1)

::method read class
  use strict arg path
  cues = .array~new
  s = .stream~new(path)
  s~open("read")
  last = ""
  do while s~lines > 0
    line = s~linein
    if line~pos("-->") = 0 then iterate
    parse var line a "-->" b .
    startMs = self~ms(a~strip)
    endMs = self~ms(b~strip)
    text = ""
    do while s~lines > 0
      t = s~linein
      if t~strip == "" then leave
      text = text self~stripTags(t)
    end
    text = self~unescape(text)~space
    /* 0.2.6: YouTube's 10 ms "flash" cues repeat the line just shown */
    if endMs - startMs < 50 then iterate
    if text == "" | text == last then iterate
    /* scrolling captions: keep only what is new since the last cue.
       0.2.6: the longest ending of the last cue that this one starts
       with, in whole words ("Uh But you're not sure." then "But you're
       not sure. No." gives "No.") */
    full = text
    if last \== "" then do j = 1 to last~words
      tail = last~subword(j)
      /* one shared word may be chance ("no." then "no, ..."): only the
         whole last cue, or two words or more, count as a repeat */
      if tail~words < 2 & j > 1 then leave
      if text == tail then do
        text = ""
        leave
      end
      if text~left(tail~length + 1) == tail || " " then do
        text = text~substr(tail~length + 2)~strip
        leave
      end
    end
    last = full~space
    if text == "" then iterate
    c = .directory~new
    c["startMs"] = startMs
    c["endMs"] = endMs
    c["text"] = text
    cues~append(c)
  end
  s~close
  return cues

/* 0.2.6: HTML entities, and YouTube's ">>" speaker-change marks, which
   reached the aligner as the word "gt" 4405 times in one podcast */
::method unescape class
  use strict arg t
  t = t~changeStr("&gt;", ">")~changeStr("&lt;", "<")~changeStr("&quot;", '"')~changeStr("&#39;", "'")~changeStr("&nbsp;", " ")~changeStr("&amp;", "&")
  t = t~changeStr(">>", " ")
  return t

::method ms class
  use strict arg stamp
  parse var stamp h ":" m ":" sec
  if sec == "" then do
    sec = m
    m = h
    h = 0
  end
  return format(((h * 60 + m) * 60 + sec) * 1000, , 0)

::method stripTags class
  use strict arg t
  out = ""
  do while t \== ""
    p = t~pos("<")
    if p = 0 then do
      out = out || t
      t = ""
    end
    else do
      out = out || t~left(p - 1)
      q = t~pos(">", p)
      if q = 0 then t = ""
      else t = t~substr(q + 1)
    end
  end
  return out

/* lower case, letters and apostrophes, single spaces; numbers become
 * words as they are spoken (11 -> eleven, 1998 -> nineteen ninety
 * eight, 31st -> thirty first), so the dictionary can align them */
::method normalise class
  use strict arg text
  text = text~lower~changeStr("&amp;", " and ")~changeStr("&", " and ")~changeStr("%", " percent ")
  keep = "abcdefghijklmnopqrstuvwxyz0123456789'"
  out = ""
  do i = 1 to text~length
    c = text~substr(i, 1)
    if keep~pos(c) = 0 then c = " "
    out = out || c
  end
  words = ""
  do tok over out~space~makeArray(" ")
    words = words self~spoken(tok)
  end
  return words~space

::method spoken class
  use strict arg tok
  if tok == "" then return ""
  if tok~verify("0123456789") = 0 then do
    if tok~length > 6 then return self~digits(tok)
    n = tok + 0
    if tok~length = 4 then do
      if n >= 1100 & n <= 1999 then return self~year(n)
      if n >= 2010 & n <= 2099 then return self~year(n)
    end
    return self~cardinal(n)
  end
  /* ordinals: 1st 2nd 3rd 31st 100th */
  if tok~length > 2 then do
    num = tok~left(tok~length - 2)
    suffix = tok~right(2)
    if num~verify("0123456789") = 0 then if "st nd rd th"~wordPos(suffix) > 0 then return self~ordinal(self~cardinal(num + 0))
  end
  if tok~verify("0123456789") > 1 then if tok~left(1)~verify("0123456789") = 0 then do
    /* digits run into letters (4k, 3d): speak the digits, keep the rest */
    p = tok~verify("0123456789")
    return self~spoken(tok~left(p - 1)) tok~substr(p)
  end
  return tok

::method digits class
  use strict arg tok
  out = ""
  do i = 1 to tok~length
    out = out self~cardinal(tok~substr(i, 1))
  end
  return out~strip

::method year class
  use strict arg n
  hi = n % 100
  lo = n // 100
  if lo = 0 then return self~cardinal(hi) "hundred"
  if lo < 10 then return self~cardinal(hi) "oh" self~cardinal(lo)
  return self~cardinal(hi) self~cardinal(lo)

::method cardinal class
  use strict arg n
  ones = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen"
  tens = "- - twenty thirty forty fifty sixty seventy eighty ninety"
  if n < 20 then return ones~word(n + 1)
  if n < 100 then do
    if n // 10 = 0 then return tens~word(n % 10 + 1)
    return tens~word(n % 10 + 1) ones~word(n // 10 + 1)
  end
  if n < 1000 then do
    if n // 100 = 0 then return ones~word(n % 100 + 1) "hundred"
    return ones~word(n % 100 + 1) "hundred and" self~cardinal(n // 100)
  end
  if n < 1000000 then do
    if n // 1000 = 0 then return self~cardinal(n % 1000) "thousand"
    if n // 1000 < 100 then return self~cardinal(n % 1000) "thousand and" self~cardinal(n // 1000)
    return self~cardinal(n % 1000) "thousand" self~cardinal(n // 1000)
  end
  return n

::method ordinal class
  use strict arg words
  last = words~word(words~words)
  head = ""
  if words~words > 1 then head = words~subWord(1, words~words - 1)
  select
    when last == "one" then last = "first"
    when last == "two" then last = "second"
    when last == "three" then last = "third"
    when last == "five" then last = "fifth"
    when last == "eight" then last = "eighth"
    when last == "nine" then last = "ninth"
    when last == "twelve" then last = "twelfth"
    when last~right(1) == "y" then last = last~left(last~length - 1) || "ieth"
    otherwise last = last || "th"
  end
  return (head last)~strip

::method module_version class
  return "0.1.3"
::method module_lastChanged class
  return "2026-12-04"
::method module_version
  return "0.1.3"
::method module_lastChanged
  return "2026-12-04"

::requires "LearnerConfig.cls"
::requires "LearnerLog.cls"
