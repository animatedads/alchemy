/* LearnerBody.cls - segment a performer's gestures from pose and hands.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * GestureSegmenter reads the metric (hip-centred) pose of every shot,
 * finds movement phrases between holds by wrist speed, and gives each a
 * trait record using the source-side names the v0.22 composer scores on
 * (sourceWristSpeed, sourceMeanHeight, sourceAsymmetry, handShape,
 * handCoverage, durationMs ...), plus the motion itself, retarget-ready:
 * per frame, shoulders/elbows/wrists (pose world, metres) and both hands
 * (21 world landmarks each).  Retargeting to the rig stays with the
 * Engine; the rig* traits are the Engine's to fill.
 *
 * Definitions (all from MediaPipe pose world landmarks, y is down):
 *   shoulder width  |left shoulder - right shoulder|
 *   wrist speed     metres/second, 3-frame moving average
 *   height          (shoulder line y - wrist y) / shoulder width, mean
 *                   over the phrase of both wrists (positive = higher)
 *   asymmetry       |speedL - speedR| / (speedL + speedR), mean
 *   highFraction    frames with a wrist above shoulder line - 0.25 width
 *   nearFace        frames with a wrist within 1 shoulder width of nose
 *   handShape       per frame per visible hand: fingers extended when
 *                   tip is 1.6x further from the wrist than the knuckle;
 *                   open >= 3 extended, point = index alone (or index +1),
 *                   closed-or-curled <= 1 extended; the phrase's shape is
 *                   the majority, "mixed" when no shape has 60%
 */

::class GestureSegmenter public

::method init
  expose config np
  use strict arg config
  np = .LearnerPy~np

::method learn
  expose config np
  /* who: a performer id (all its channels), or a channel (as in 0.1) */
  use strict arg who
  if who~isA(.LearnerChannel) then pid = who~performers[1]~id
  else pid = who
  stage = "GESTURES"
  g = config~section("gestures")
  candidates = .array~new
  motion = .directory~new
  /* 0.2.1: the library names the performer and its videos only by their
     opaque references; source URLs and hashes stay in work/ */
  ident = config~identity
  pref = ident~performerRef(pid)
  beat = time("T") + 60
  do src over config~sourcesFor(pid)
    channel = src[1]
    perf = src[2]
    do video over config~videosOf(channel)
      if \video~done("EXTRACT") then iterate
      vref = ident~videoRef(channel~id, video~id)
      /* 0.2.6: a line a minute, so a long performer is never silent */
      do shot over video~shots
        if time("T") >= beat then do
          .LearnerLog~progress(stage, pid || ":" video~id "shot" shot["index"] "of" video~shots~items || "," candidates~items "candidate(s) so far")
          beat = time("T") + 60
        end
        path = perf~landmarkFile(video, shot["index"])
        if \.LearnerFiles~exists(path) then iterate
        self~shotGestures(vref, shot, np~load(path), g, candidates, motion, pref)
      end
    end
  end
  lib = .directory~new
  lib["schema"] = "performance-slam.gesture-candidates/1"
  lib["traitSchema"] = "performance-slam.gesture-traits/1 (source fields only)"
  lib["profile"] = pref
  lib["displayName"] = pref
  lib["candidates"] = candidates
  lib["motionFile"] = "gesture_motion.npz"
  lib["motionLayout"] = "per candidate g<N>_t (ms from phrase start), g<N>_arms (frames x 6 x 3: L shoulder, L elbow, L wrist, R shoulder, R elbow, R wrist; metres), g<N>_handL / g<N>_handR (frames x 21 x 3 metres, NaN when unseen)"
  shapes = .directory~new
  do c over candidates
    k = c["handShape"]
    if \shapes~hasIndex(k) then shapes[k] = 0
    shapes[k] += 1
  end
  lib["handShapeCounts"] = shapes
  .LearnerLog~progress(stage, pid || ":" candidates~items "gesture candidate(s)" self~shapeText(shapes))
  return lib~~put(motion, "_motion")

::method shapeText
  use strict arg shapes
  t = ""
  do k over shapes~allIndexes
    t = t k || "=" || shapes[k]
  end
  return "(" || t~strip || ")"

::method shotGestures
  expose config np
  use strict arg vref, shot, z, g, candidates, motion, pref
  t = z["t"]~astype(np~float64)
  n = .py~len(t)
  if n < 5 then return
  pw = z["poseWorld"]
  all = np~arange(n)
  ls = pw[all, 11]
  rs = pw[all, 12]
  le = pw[all, 13]
  re = pw[all, 14]
  lw = pw[all, 15]
  rw = pw[all, 16]
  nose = pw[all, 0]
  width = np~linalg~norm(ls - rs, .py~kw("axis", 1))
  dt = np~maximum(np~diff(t) / 1000, 1e-3)
  vl = np~concatenate(.LearnerPy~pyList(.array~of(np~zeros(1), np~linalg~norm(np~diff(lw, .py~kw("axis", 0)), .py~kw("axis", 1)) / dt)))
  vr = np~concatenate(.LearnerPy~pyList(.array~of(np~zeros(1), np~linalg~norm(np~diff(rw, .py~kw("axis", 0)), .py~kw("axis", 1)) / dt)))
  k3 = np~ones(3) / 3
  vl = np~convolve(np~nan_to_num(vl), k3, "same")
  vr = np~convolve(np~nan_to_num(vr), k3, "same")
  speed = np~maximum(vl, vr)
  active = np~greater(speed, g["holdSpeed"])~astype(np~int8)
  /* close gaps shorter than 3 frames, then find runs */
  pad = np~zeros(1, .py~kw("dtype", np~int8))
  edges = np~diff(np~concatenate(.LearnerPy~pyList(.array~of(pad, active, pad))))
  starts = .LearnerPy~listToArray(np~flatnonzero(np~equal(edges, 1))~tolist)
  stops = .LearnerPy~listToArray(np~flatnonzero(np~equal(edges, -1))~tolist)
  runs = .array~new
  do i = 1 to starts~items
    if runs~items > 0 then if starts[i] - runs[runs~items][2] < 3 then do
      runs[runs~items][2] = stops[i]
      iterate
    end
    runs~append(.array~of(starts[i], stops[i]))
  end
  shoulderY = (ls[.py~slice(.nil, .nil), 1] + rs[.py~slice(.nil, .nil), 1]) / 2
  do r over runs
    /* one frame of preparation either side */
    f0 = max(0, r[1] - 1)
    f1 = min(n, r[2] + 1)
    durMs = .LearnerPy~num(t[f1 - 1]) - .LearnerPy~num(t[f0])
    if durMs < g["minGestureMs"] | durMs > g["maxGestureMs"] then iterate
    sl = .py~slice(f0, f1)
    w = width[sl]
    if .LearnerPy~num(np~isnan(w)~all) = 1 then iterate
    handsSeen = np~logical_or(np~logical_not(np~isnan(z["handL"][sl][.py~slice(.nil, .nil), 0, 0])), np~logical_not(np~isnan(z["handR"][sl][.py~slice(.nil, .nil), 0, 0])))
    coverage = .LearnerPy~num(handsSeen~mean)
    if coverage < g["minHandCoverage"] then iterate
    hL = (shoulderY[sl] - lw[sl][.py~slice(.nil, .nil), 1]) / w
    hR = (shoulderY[sl] - rw[sl][.py~slice(.nil, .nil), 1]) / w
    height = .LearnerPy~num(np~nanmean(np~concatenate(.LearnerPy~pyList(.array~of(hL, hR)))))
    asym = .LearnerPy~num(np~nanmean(np~abs(vl[sl] - vr[sl]) / np~maximum(vl[sl] + vr[sl], 1e-6)))
    high = .LearnerPy~num(np~logical_or(np~greater(hL, -0.25), np~greater(hR, -0.25))~mean)
    dl = np~linalg~norm(lw[sl] - nose[sl], .py~kw("axis", 1)) / w
    dr = np~linalg~norm(rw[sl] - nose[sl], .py~kw("axis", 1)) / w
    near = .LearnerPy~num(np~logical_or(np~less(dl, 1), np~less(dr, 1))~mean)
    c = .directory~new
    id = pref || "-" || vref || "-s" || shot["index"] || "-g" || (candidates~items + 1)
    c["clip"] = id
    c["gestureId"] = candidates~items + 1
    c["video"] = vref
    c["shotId"] = shot["index"]
    c["sourceStartMs"] = format(.LearnerPy~num(t[f0]), , 0)
    c["sourceEndMs"] = format(.LearnerPy~num(t[f1 - 1]), , 0)
    c["durationMs"] = format(durMs, , 0)
    c["handShape"] = self~handShape(z, sl)
    c["handCoverage"] = format(coverage, , 3)
    c["sourceWristSpeed"] = format(.LearnerPy~num(np~nanmean(speed[sl])), , 3)
    c["sourceMeanHeight"] = format(height, , 3)
    c["sourceAsymmetry"] = format(asym, , 3)
    c["sourceHighFraction"] = format(high, , 3)
    c["sourceNearFaceFraction"] = format(near, , 3)
    c["poseRows"] = f1 - f0
    candidates~append(c)
    gid = "g" || c["gestureId"]
    motion[gid || "_t"] = t[sl] - t[f0]
    motion[gid || "_arms"] = np~stack(.LearnerPy~pyList(.array~of(ls[sl], le[sl], lw[sl], rs[sl], re[sl], rw[sl])), .py~kw("axis", 1))
    motion[gid || "_handL"] = z["handLW"][sl]
    motion[gid || "_handR"] = z["handRW"][sl]
  end

::method handShape
  expose np
  use strict arg z, sl
  counts = .directory~new
  total = 0
  do side over .array~of("handLW", "handRW")
    h = z[side][sl]~astype(np~float32)
    seen = np~logical_not(np~isnan(h[.py~slice(.nil, .nil), 0, 0]))
    if .LearnerPy~num(seen~sum) = 0 then iterate
    h = h[seen]
    wrist = h[.py~slice(.nil, .nil), 0]
    ext = .array~new
    /* index, middle, ring, pinky: knuckle (MCP) and tip landmark ids */
    do pair over .array~of(.array~of(5, 8), .array~of(9, 12), .array~of(13, 16), .array~of(17, 20))
      kn = np~linalg~norm(h[.py~slice(.nil, .nil), pair[1]] - wrist, .py~kw("axis", 1))
      tip = np~linalg~norm(h[.py~slice(.nil, .nil), pair[2]] - wrist, .py~kw("axis", 1))
      ext~append(np~greater(tip, kn * 1.6))
    end
    nExt = np~sum(np~stack(.LearnerPy~pyList(ext)), .py~kw("axis", 0))
    indexOnly = np~logical_and(ext[1], np~less_equal(nExt, 2))
    shape = np~where(np~greater_equal(nExt, 3), 0, np~where(indexOnly, 1, np~where(np~less_equal(nExt, 1), 2, 3)))
    k = .array~of("open", "point", "closed-or-curled", "other")
    do i = 0 to 3
      cnt = .LearnerPy~num(np~equal(shape, i)~sum)
      if cnt = 0 then iterate
      if \counts~hasIndex(k[i + 1]) then counts[k[i + 1]] = 0
      counts[k[i + 1]] += cnt
      total += cnt
    end
  end
  if total = 0 then return "unseen"
  best = ""
  bestN = 0
  do k over counts~allIndexes
    if counts[k] > bestN then do
      best = k
      bestN = counts[k]
    end
  end
  if bestN / total < 0.6 | best == "other" then return "mixed"
  return best

::method module_version
  return "0.2.6"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.6"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerFace.cls"
