/* LearnerFace.cls - learn a performer's mouth shapes and expressions.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * Numerics in numpy through python.cls (vectorised per shot); no Python
 * source.  All face values are the 51 ARKit/Face Cap channels in the rig's
 * order (VisemeMap~rigNames), which MediaPipe's blendshapes name 1:1.
 *
 * FaceCorpus      every extracted shot of a channel with its phones
 * VisemeLearner   phone -> mouth shape: centre percentiles and a 5-point
 *                 trajectory per phone, pooled by viseme class, the
 *                 performer's neutral face, and the full observed range
 *                 of every mouth channel (so the engine can see where its
 *                 caps cut the range off)
 * ExpressionLearner  brow/eye/cheek/smile events (onset, apex, offset,
 *                 co-activation, words being said), head-motion ranges,
 *                 blink rate, and the performer's P10/P90 on the same
 *                 channels as the engine's gain profile
 */

::class VisemeMap public

::method rigNames class
  return .array~of("browInnerUp", "browDown_L", "browDown_R", "browOuterUp_L", "browOuterUp_R", "eyeLookUp_L", "eyeLookUp_R", "eyeLookDown_L", "eyeLookDown_R", "eyeLookIn_L", "eyeLookIn_R", "eyeLookOut_L", "eyeLookOut_R", "eyeBlink_L", "eyeBlink_R", "eyeSquint_L", "eyeSquint_R", "eyeWide_L", "eyeWide_R", "cheekPuff", "cheekSquint_L", "cheekSquint_R", "noseSneer_L", "noseSneer_R", "jawOpen", "jawForward", "jawLeft", "jawRight", "mouthFunnel", "mouthPucker", "mouthLeft", "mouthRight", "mouthRollUpper", "mouthRollLower", "mouthShrugUpper", "mouthShrugLower", "mouthClose", "mouthSmile_L", "mouthSmile_R", "mouthFrown_L", "mouthFrown_R", "mouthDimple_L", "mouthDimple_R", "mouthUpperUp_L", "mouthUpperUp_R", "mouthLowerDown_L", "mouthLowerDown_R", "mouthPress_L", "mouthPress_R", "mouthStretch_L", "mouthStretch_R")

::method mouthNames class
  return .array~of("jawOpen", "jawForward", "jawLeft", "jawRight", "mouthFunnel", "mouthPucker", "mouthLeft", "mouthRight", "mouthRollUpper", "mouthRollLower", "mouthShrugUpper", "mouthShrugLower", "mouthClose", "mouthSmile_L", "mouthSmile_R", "mouthFrown_L", "mouthFrown_R", "mouthDimple_L", "mouthDimple_R", "mouthUpperUp_L", "mouthUpperUp_R", "mouthLowerDown_L", "mouthLowerDown_R", "mouthPress_L", "mouthPress_R", "mouthStretch_L", "mouthStretch_R", "cheekPuff")

::method expressiveNames class
  return .array~of("browInnerUp", "browDown_L", "browDown_R", "browOuterUp_L", "browOuterUp_R", "eyeSquint_L", "eyeSquint_R", "eyeWide_L", "eyeWide_R", "cheekSquint_L", "cheekSquint_R", "noseSneer_L", "noseSneer_R", "mouthSmile_L", "mouthSmile_R", "mouthFrown_L", "mouthFrown_R", "mouthDimple_L", "mouthDimple_R", "mouthPress_L", "mouthPress_R")

/* MediaPipe labels its blendshapes ARKit-style (browDownLeft); the
 * Face Cap rig uses browDown_L.  Same channel, different spelling. */
::method mediapipeName class
  use strict arg rigName
  if rigName~right(2) == "_L" then return rigName~left(rigName~length - 2) || "Left"
  if rigName~right(2) == "_R" then return rigName~left(rigName~length - 2) || "Right"
  return rigName

/* position (1-based) of a rig channel in a list of names spelt either way */
::method find class
  use strict arg names, rigName
  i = names~index(rigName)
  if i == .nil then i = names~index(self~mediapipeName(rigName))
  return i

::method index class
  use strict arg name
  i = self~rigNames~index(name)
  if i == .nil then raise syntax 88.900 array("not a rig channel:" name)
  return i - 1

/* 15 mouth-shape classes (Oculus/Meta viseme set). hh takes the shape
 * of what follows, so it is its own class here and pooled separately. */
::method classOf class
  use strict arg phone
  select
    when "sil noise"~wordPos(phone) > 0 then return "sil"
    when "p b m"~wordPos(phone) > 0 then return "PP"
    when "f v"~wordPos(phone) > 0 then return "FF"
    when "th dh"~wordPos(phone) > 0 then return "TH"
    when "t d"~wordPos(phone) > 0 then return "DD"
    when "k g ng"~wordPos(phone) > 0 then return "kk"
    when "ch jh sh zh"~wordPos(phone) > 0 then return "CH"
    when "s z"~wordPos(phone) > 0 then return "SS"
    when "n l"~wordPos(phone) > 0 then return "nn"
    when "r er"~wordPos(phone) > 0 then return "RR"
    when "aa ah ae ay aw"~wordPos(phone) > 0 then return "aa"
    when "eh ey"~wordPos(phone) > 0 then return "E"
    when "ih iy y"~wordPos(phone) > 0 then return "ih"
    when "ao ow oy"~wordPos(phone) > 0 then return "oh"
    when "uh uw w"~wordPos(phone) > 0 then return "ou"
    when phone == "hh" then return "hh"
    otherwise return "other"
  end

::method allPhones class
  return "aa ae ah ao aw ay b ch d dh eh er ey f g hh ih iy jh k l m n ng ow oy p r s sh t th uh uw v w y z zh"~makeArray(" ")

::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"


/* One shot's face data, already in rig channel order. */
::class FaceShot public
::attribute videoId get
::attribute shotIndex get
::attribute t get
::attribute faceOk get
::attribute face get
::attribute headM get
::attribute phones get
::attribute cues get
::attribute frames get
/* [startMs, endMs] pairs while another performer in the shot speaks */
::attribute listening get

::method init
  expose videoId shotIndex t faceOk face headM phones cues frames listening
  use strict arg videoId, shotIndex, t, faceOk, face, headM, phones, cues, listening = (.array~new)
  frames = .py~len(t)

/* frames inside the listening intervals, as a numpy boolean mask */
::method listeningMask
  expose t listening
  np = .LearnerPy~np
  mask = np~zeros(.py~len(t), .py~kw("dtype", np~bool_))
  if listening~items = 0 then return mask
  tt = t~astype(np~float64)
  a = .array~new
  b = .array~new
  do iv over listening
    a~append(iv[1])
    b~append(iv[2])
  end
  i0 = .LearnerPy~listToArray(np~searchsorted(tt, np~array(.LearnerPy~pyList(a), .py~kw("dtype", np~float64)))~tolist)
  i1 = .LearnerPy~listToArray(np~searchsorted(tt, np~array(.LearnerPy~pyList(b), .py~kw("dtype", np~float64)))~tolist)
  do k = 1 to i0~items
    if i1[k] > i0[k] then mask[.py~slice(i0[k], i1[k])] = .true
  end
  return mask

::method module_version
  return "0.2.1"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"


::class FaceCorpus public
::attribute shots get
::attribute performer get

/* who: a performer id (its shots in every channel), or a channel (its
 * first performer, as in 0.1).  Shots carry the video's opaque reference
 * (v-...), never its id, so nothing learnt names its source (0.2.1).
 * freezeAgainst: a performer about to be forgotten; this performer's
 * credit in every shot shared with them is written to
 * credit_<this>_NNN.json before their landmarks are deleted. */
::method init
  expose shots performer
  use strict arg config, who, freezeAgainst = ""
  if who~isA(.LearnerChannel) then performer = who~performers[1]~id
  else performer = who
  shots = .array~new
  np = .LearnerPy~np
  ident = config~identity
  credited = 0
  heard = 0
  do src over config~sourcesFor(performer)
    channel = src[1]
    perf = src[2]
    sharedWithForgotten = .false
    if freezeAgainst \== "" then do p over channel~performers
      if p~id == freezeAgainst then sharedWithForgotten = .true
    end
    do video over config~videosOf(channel)
      if \video~done("EXTRACT") | \video~done("PHONES") then iterate
      phones = .LearnerFiles~readJson(video~file("phones.json"))["phones"]
      cues = .VttReader~cuesFor(video)
      vref = ident~videoRef(channel~id, video~id)
      do shot over video~shots
        path = perf~landmarkFile(video, shot["index"])
        if \.LearnerFiles~exists(path) then iterate
        fs = self~loadShot(np, vref, shot["index"], path, phones, cues)
        if channel~multiPerformer then do
          heard += fs~phones~items
          fs = self~credit(np, fs, channel, perf, video, shot["index"])
          credited += fs~phones~items
          if sharedWithForgotten then self~freeze(fs, perf, video, shot["index"])
        end
        shots~append(fs)
      end
    end
  end
  if heard > 0 then .LearnerLog~progress("LEARN", performer || ":" credited "of" heard "phones in shared shots credited to" performer "by mouth movement")

/* who spoke, as decided now, kept for when the other performer's
 * landmarks are gone: the start of every phone credited to this
 * performer, and the intervals it listened */
::method freeze
  use strict arg fs, perf, video, shotIndex
  d = .directory~new
  d["schema"] = "performance-slam.speech-credit/1"
  d["note"] = "frozen when a co-performer was forgotten; read by FaceCorpus~credit instead of comparing jaws"
  keep = .array~new
  do p over fs~phones
    if p["phone"] \== "sil" then keep~append(p["startMs"])
  end
  d["creditedStartMs"] = keep
  d["listening"] = fs~listening
  .LearnerFiles~writeJson(self~frozenFile(perf, video, shotIndex), d)

::method frozenFile
  use strict arg perf, video, shotIndex
  return video~file("credit_" || perf~id || "_" || shotIndex~right(3, "0") || ".json")

/* Build a shot from arrays already in memory (fixtures, tests). */
::method fromArrays class
  use strict arg videoId, shotIndex, t, faceOk, face, headM, phones, cues
  return .FaceShot~new(videoId, shotIndex, t, faceOk, face, headM, phones, cues)

::method loadShot
  use strict arg np, videoId, shotIndex, path, phones, cues
  z = np~load(path)
  names = .LearnerPy~listToArray(z["blendNames"]~tolist)
  idx = .array~new
  do n over .VisemeMap~rigNames
    i = .VisemeMap~find(names, n)
    if i == .nil then raise syntax 88.900 array("blendshape" n "missing in" path)
    idx~append(i - 1)
  end
  face = np~take(z["blend"], .LearnerPy~pyList(idx), .py~kw("axis", 1))
  mine = .array~new
  do p over phones
    if p["shot"] = shotIndex then mine~append(p)
  end
  return .FaceShot~new(videoId, shotIndex, z["t"], z["faceOk"], face, z["headM"], mine, cues)

/* Two people, one soundtrack: a speech phone belongs to whoever's jaw is
 * moving during it.  Mean |change in jawOpen| over the phone's frames,
 * per performer; the phone is credited to this performer only when their
 * jaw moves more than every other performer's, and at all.  Silence is
 * everyone's (it is the neutral face).  Returns the shot with only the
 * phones credited to this performer. */
::method credit
  use strict arg np, fs, channel, perf, video, shotIndex
  if fs~phones~items = 0 then return fs
  frozen = self~frozenFile(perf, video, shotIndex)
  if .LearnerFiles~exists(frozen) then return self~creditFrozen(fs, .LearnerFiles~readJson(frozen))
  tt = fs~t~astype(np~float64)
  a = .array~new
  b = .array~new
  do p over fs~phones
    a~append(p["startMs"])
    b~append(p["endMs"])
  end
  i0 = np~searchsorted(tt, np~array(.LearnerPy~pyList(a), .py~kw("dtype", np~float64)))
  i1 = np~searchsorted(tt, np~array(.LearnerPy~pyList(b), .py~kw("dtype", np~float64)))
  n = np~maximum(i1 - i0, 1)
  jaw = .VisemeMap~index("jawOpen")
  mine = self~jawActivity(np, fs~face[.py~slice(.nil, .nil), jaw], i0, i1, n)
  best = np~zeros_like(mine)
  do other over channel~performers
    if other~id == perf~id then iterate
    path = other~landmarkFile(video, shotIndex)
    if \.LearnerFiles~exists(path) then iterate
    oz = np~load(path)
    onames = .LearnerPy~listToArray(oz["blendNames"]~tolist)
    oi = .VisemeMap~find(onames, "jawOpen")
    if oi == .nil then iterate
    best = np~maximum(best, self~jawActivity(np, oz["blend"][.py~slice(.nil, .nil), oi - 1], i0, i1, n))
  end
  keep = .LearnerPy~listToArray(np~logical_and(np~greater(mine, best), np~greater(mine, 0.002))~astype(np~int8)~tolist)
  other = .LearnerPy~listToArray(np~logical_and(np~greater(best, mine), np~greater(best, 0.002))~astype(np~int8)~tolist)
  out = .array~new
  listening = .array~new
  do k = 1 to fs~phones~items
    p = fs~phones[k]
    if p["phone"] == "sil" then out~append(p)
    else if keep[k] = 1 then out~append(p)
    else if other[k] = 1 then do
      /* another performer speaks: this one is listening; join touching phones */
      if listening~items > 0 then if p["startMs"] - listening[listening~items][2] <= 250 then do
        listening[listening~items][2] = p["endMs"]
        iterate
      end
      listening~append(.array~of(p["startMs"], p["endMs"]))
    end
  end
  return .FaceShot~new(fs~videoId, fs~shotIndex, fs~t, fs~faceOk, fs~face, fs~headM, out, fs~cues, listening)

/* credit as frozen by forget: the co-performer's jaw is no longer kept */
::method creditFrozen
  use strict arg fs, d
  /* numbers compared as numbers: x + 0 is the canonical form */
  starts = .set~new
  do x over d["creditedStartMs"]
    starts~put(x + 0)
  end
  out = .array~new
  do p over fs~phones
    if p["phone"] == "sil" then out~append(p)
    else if starts~hasIndex(p["startMs"] + 0) then out~append(p)
  end
  listening = .array~new
  do iv over d["listening"]
    listening~append(.array~of(iv[1], iv[2]))
  end
  return .FaceShot~new(fs~videoId, fs~shotIndex, fs~t, fs~faceOk, fs~face, fs~headM, out, fs~cues, listening)

::method jawActivity
  use strict arg np, jaw, i0, i1, n
  j = np~nan_to_num(jaw~astype(np~float64))
  act = np~abs(np~diff(j, .py~kw("prepend", j[0])))
  cs = np~concatenate(.LearnerPy~pyList(.array~of(np~zeros(1), np~cumsum(act))))
  return (cs[i1] - cs[i0]) / n

::method addShot
  expose shots
  use strict arg shot
  shots~append(shot)

::method minutes
  expose shots
  ms = 0
  do s over shots
    if s~frames > 1 then ms += .LearnerPy~num(s~t[-1]) - .LearnerPy~num(s~t[0])
  end
  return ms / 60000

::method module_version
  return "0.2.1"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"


::class VisemeLearner public

::method init
  expose config np
  use strict arg config
  np = .LearnerPy~np

/* Sample every phone at 5 relative positions; returns a Directory with
 * labels (numpy str array, one per kept phone) and values (P x 5 x 51). */
::method samples
  expose config np
  use strict arg shots, onlyAligned = .false
  minPresence = config~setting("visemes", "minFacePresence")
  fr = np~array(.LearnerPy~pyList(.array~of(0, 0.25, 0.5, 0.75, 1)))
  labelChunks = .py~list(.py~range(0))
  valueChunks = .py~list(.py~range(0))
  do s over shots
    if s~phones~items = 0 | s~frames < 2 then iterate
    a = .array~new
    b = .array~new
    lab = .array~new
    do p over s~phones
      if onlyAligned then if p["method"] \== "aligned" then iterate
      a~append(p["startMs"])
      b~append(p["endMs"])
      lab~append(p["phone"])
    end
    starts = np~array(.LearnerPy~pyList(a), .py~kw("dtype", np~float64))
    ends = np~array(.LearnerPy~pyList(b), .py~kw("dtype", np~float64))
    times = np~add(starts~reshape(-1, 1), np~outer(ends - starts, fr))
    flat = times~ravel
    tt = s~t~astype(np~float64)
    presence = np~interp(flat, tt, s~faceOk~astype(np~float64))~reshape(-1, 5)~mean(.py~kw("axis", 1))
    cols = .py~list(.py~range(0))
    do c = 0 to 50
      cols~append(np~interp(flat, tt, s~face[.py~slice(.nil, .nil), c]~astype(np~float64)))
    end
    v = np~stack(cols, .py~kw("axis", 1))~reshape(-1, 5, 51)
    keep = np~logical_and(np~greater_equal(presence, minPresence), np~logical_not(np~isnan(v)~any(.py~kw("axis", .py~tuple((1, 2))))))
    labelChunks~append(np~array(.LearnerPy~pyList(lab))[keep])
    valueChunks~append(v[keep])
  end
  out = .directory~new
  if .py~len(labelChunks) = 0 then do
    out["labels"] = np~array(.py~list(.py~range(0)))
    out["values"] = np~zeros(.py~tuple((0, 5, 51)))
    return out
  end
  out["labels"] = np~concatenate(labelChunks)
  out["values"] = np~concatenate(valueChunks)
  return out

/* Learn the library from samples. */
::method learn
  expose config np
  use strict arg shots, profileId, displayName
  stage = "VISEMES"
  /* all-phone recognition is about half right (selftest T2); once a
     performer has enough phones forced-aligned to their words, learn
     from those alone */
  aligned = 0
  total = 0
  do s over shots
    do p over s~phones
      total += 1
      if p["method"] == "aligned" then aligned += 1
    end
  end
  minAligned = config~setting("visemes", "minAlignedPhones")
  if minAligned == .nil then minAligned = 3000
  onlyAligned = aligned >= minAligned
  if onlyAligned then .LearnerLog~progress(stage, profileId || ": learning from" aligned "forced-aligned phones only (of" total || ")")
  else .LearnerLog~progress(stage, profileId || ": only" aligned "forced-aligned phones (under" minAligned || "); learning from all" total)
  sm = self~samples(shots, onlyAligned)
  labels = sm["labels"]
  values = sm["values"]
  total = .py~len(labels)
  .LearnerLog~progress(stage, profileId || ":" total "phone samples with a face from" shots~items "shot(s)")
  if total = 0 then return .nil
  centre = values[.py~slice(.nil, .nil), 2]
  silMask = np~equal(labels, "sil")
  nSil = .LearnerPy~num(silMask~sum)
  if nSil >= 10 then neutral = np~median(centre[silMask], .py~kw("axis", 0))
  else neutral = np~percentile(centre, 10, .py~kw("axis", 0))
  minN = config~setting("visemes", "minSamplesPerPhone")
  lib = .directory~new
  lib["schema"] = "performance-slam.viseme-library/1"
  lib["profile"] = profileId
  lib["displayName"] = displayName
  lib["channelNames"] = .VisemeMap~rigNames
  lib["trajectoryPoints"] = .array~of(0, 0.25, 0.5, 0.75, 1)
  lib["neutral"] = .LearnerPy~toArray(neutral)
  lib["phoneSource"] = "all phones (all-phone recognition included)"
  if onlyAligned then lib["phoneSource"] = "forced-aligned phones only"
  lib["alignedPhones"] = aligned
  lib["allPhones"] = total
  lib["neutralFrom"] = "median of" nSil "silence samples"
  if nSil < 10 then lib["neutralFrom"] = "10th percentile of all phone centres (fewer than 10 silence samples)"
  phonesOut = .directory~new
  thin = .array~new
  missing = .array~new
  do ph over .VisemeMap~allPhones~~append("sil")
    m = np~equal(labels, ph)
    n = .LearnerPy~num(m~sum)
    if n = 0 then do
      if ph \== "sil" then missing~append(ph)
      iterate
    end
    if n < minN then thin~append(ph || "(" || n || ")")
    vv = values[m]
    cc = centre[m]
    e = .directory~new
    e["count"] = n
    e["viseme"] = .VisemeMap~classOf(ph)
    e["meanDuration"] = .nil
    e["centreP10"] = .LearnerPy~toArray(np~percentile(cc, 10, .py~kw("axis", 0)))
    e["centreP50"] = .LearnerPy~toArray(np~percentile(cc, 50, .py~kw("axis", 0)))
    e["centreP90"] = .LearnerPy~toArray(np~percentile(cc, 90, .py~kw("axis", 0)))
    e["trajectoryDelta"] = .LearnerPy~toArray(vv~mean(.py~kw("axis", 0)) - neutral)
    phonesOut[ph] = e
  end
  lib["phones"] = phonesOut
  /* pooled by mouth-shape class */
  classes = .directory~new
  do ph over phonesOut~allIndexes
    k = .VisemeMap~classOf(ph)
    if \classes~hasIndex(k) then classes[k] = .array~new
    classes[k]~append(ph)
  end
  visOut = .directory~new
  do k over classes~allIndexes
    m = np~isin(labels, .LearnerPy~pyList(classes[k]))
    e = .directory~new
    e["phones"] = classes[k]
    e["count"] = .LearnerPy~num(m~sum)
    e["centreP50"] = .LearnerPy~toArray(np~percentile(centre[m], 50, .py~kw("axis", 0)))
    e["trajectoryDelta"] = .LearnerPy~toArray(values[m]~mean(.py~kw("axis", 0)) - neutral)
    visOut[k] = e
  end
  lib["visemes"] = visOut
  /* observed range of each mouth channel over speech (non-silence) */
  speech = np~logical_not(np~isin(labels, .LearnerPy~pyList(.array~of("sil", "noise"))))
  sc = centre[speech]
  range = .directory~new
  do name over .VisemeMap~mouthNames
    c = .VisemeMap~index(name)
    col = sc[.py~slice(.nil, .nil), c]
    if .py~len(col) = 0 then iterate
    r = .directory~new
    q = .LearnerPy~toArray(np~percentile(col, .LearnerPy~pyList(.array~of(1, 5, 50, 95, 99))))
    r["p01"] = q[1]
    r["p05"] = q[2]
    r["p50"] = q[3]
    r["p95"] = q[4]
    r["p99"] = q[5]
    range[name] = r
  end
  lib["mouthRange"] = range
  cov = .directory~new
  cov["phonesSeen"] = phonesOut~items - phonesOut~hasIndex("sil")
  cov["phonesInSet"] = .VisemeMap~allPhones~items
  cov["missing"] = missing
  cov["thin"] = thin
  cov["minSamplesPerPhone"] = minN
  lib["coverage"] = cov
  .LearnerLog~progress(stage, profileId || ":" cov["phonesSeen"] "of" cov["phonesInSet"] "phones seen;" missing~items "missing," thin~items "below" minN "samples")
  if missing~items > 0 then .LearnerLog~detail(stage, "missing:" missing~makeString("L", " "))
  if thin~items > 0 then .LearnerLog~detail(stage, "thin:" thin~makeString("L", " "))
  return lib

/* Predict the 51 channels for a shot from a library: each phone's centre
 * (neutral + trajectory delta at 0.5), linearly interpolated between
 * phone centres.  granularity "phone" or "viseme".  Returns N x 51. */
::method predict
  expose np
  use strict arg lib, shot, granularity = "phone"
  neutral = np~array(.LearnerPy~pyList(lib["neutral"]))
  knotsT = .array~new
  knotRows = .py~list(.py~range(0))
  do p over shot~phones
    row = neutral
    e = .nil
    if granularity == "phone" then do
      if lib["phones"]~hasIndex(p["phone"]) then e = lib["phones"][p["phone"]]
    end
    else do
      k = .VisemeMap~classOf(p["phone"])
      if lib["visemes"]~hasIndex(k) then e = lib["visemes"][k]
    end
    if e \== .nil then row = neutral + np~array(.LearnerPy~pyList(e["trajectoryDelta"][3]))
    knotsT~append((p["startMs"] + p["endMs"]) / 2)
    knotRows~append(row)
  end
  tt = shot~t~astype(np~float64)
  if knotsT~items = 0 then return np~tile(neutral, .py~tuple((.py~len(tt), 1)))
  kt = np~array(.LearnerPy~pyList(knotsT), .py~kw("dtype", np~float64))
  kv = np~stack(knotRows)
  cols = .py~list(.py~range(0))
  do c = 0 to 50
    cols~append(np~interp(tt, kt, kv[.py~slice(.nil, .nil), c]))
  end
  return np~stack(cols, .py~kw("axis", 1))

::method module_version
  return "0.1.4"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1.4"
::method module_lastChanged class
  return "2026-12-04"


::class ExpressionLearner public

::method init
  expose config np
  use strict arg config
  np = .LearnerPy~np

::method learn
  expose config np
  use strict arg shots, profileId, displayName
  stage = "EXPRESSIONS"
  x = config~section("expressions")
  zThr = x["eventZ"]
  minMs = x["minEventMs"]
  names = .VisemeMap~expressiveNames
  idx = .array~new
  do n over names
    idx~append(.VisemeMap~index(n))
  end
  pidx = .LearnerPy~pyList(idx)
  /* all face frames together for the performer's baseline and spread */
  parts = .py~list(.py~range(0))
  heads = .py~list(.py~range(0))
  blinks = 0
  faceMs = 0
  do s over shots
    ok = np~equal(s~faceOk, 1)
    if .LearnerPy~num(ok~sum) < 2 then iterate
    parts~append(np~take(s~face[ok], pidx, .py~kw("axis", 1)))
    heads~append(self~headAngles(s~headM[ok]))
    faceMs += .LearnerPy~num(ok~sum) * self~frameMs(s)
    blinks += self~countBlinks(s)
  end
  if .py~len(parts) = 0 then do
    .LearnerLog~warn(stage, profileId || ": no face frames")
    return .nil
  end
  all = np~concatenate(parts)
  base = np~percentile(all, x["baselinePercentile"], .py~kw("axis", 0))
  p10 = np~percentile(all, 10, .py~kw("axis", 0))
  p50 = np~percentile(all, 50, .py~kw("axis", 0))
  p90 = np~percentile(all, 90, .py~kw("axis", 0))
  p99 = np~percentile(all, 99, .py~kw("axis", 0))
  spread = np~maximum((p90 - p10) / 2.56, 0.02)
  lib = .directory~new
  lib["schema"] = "performance-slam.expression-library/1"
  lib["profile"] = profileId
  lib["displayName"] = displayName
  lib["channelNames"] = names
  lib["faceMinutes"] = format(faceMs / 60000, , 2)
  lib["baseline"] = .LearnerPy~toArray(base)
  lib["p10"] = .LearnerPy~toArray(p10)
  lib["p50"] = .LearnerPy~toArray(p50)
  lib["p90"] = .LearnerPy~toArray(p90)
  lib["p99"] = .LearnerPy~toArray(p99)
  lib["blinksPerMinute"] = .nil
  if faceMs > 0 then lib["blinksPerMinute"] = format(blinks / (faceMs / 60000), , 1)
  lib["gainReference"] = self~gainReference(all, names)
  lib["head"] = self~headSummary(np~concatenate(heads), faceMs)
  /* events per shot */
  events = .array~new
  do s over shots
    self~shotEvents(s, pidx, names, base, spread, zThr, minMs, events, x["minApexDelta"])
  end
  lib["events"] = events
  summary = .directory~new
  do n over names
    summary[n] = .directory~new
    summary[n]["events"] = 0
  end
  durs = .directory~new
  amps = .directory~new
  do e over events
    n = e["channel"]
    summary[n]["events"] += 1
    if \durs~hasIndex(n) then do
      durs[n] = .array~new
      amps[n] = .array~new
    end
    durs[n]~append(e["durationMs"])
    amps[n]~append(e["apexDelta"])
  end
  do n over names
    if faceMs > 0 then summary[n]["perMinute"] = format(summary[n]["events"] / (faceMs / 60000), , 2)
    if durs~hasIndex(n) then do
      summary[n]["durationP50"] = .LearnerPy~num(np~percentile(.LearnerPy~pyList(durs[n]), 50))
      summary[n]["apexDeltaP50"] = format(.LearnerPy~num(np~percentile(.LearnerPy~pyList(amps[n]), 50)), , 4)
      summary[n]["apexDeltaP90"] = format(.LearnerPy~num(np~percentile(.LearnerPy~pyList(amps[n]), 90)), , 4)
    end
  end
  lib["eventSummary"] = summary
  lib["listening"] = self~listeningSummary(shots, pidx, names, events)
  .LearnerLog~progress(stage, profileId || ":" events~items "expression event(s) over" lib["faceMinutes"] "face-minutes;" lib["blinksPerMinute"] "blinks/min")
  return lib

/* How this performer listens: only from shots where another performer's
 * speech was credited (a split-screen conversation). */
::method listeningSummary
  expose np
  use strict arg shots, pidx, names, events
  out = .directory~new
  heads = .py~list(.py~range(0))
  ms = 0
  blinks = 0
  do s over shots
    if s~listening~items = 0 then iterate
    m = np~logical_and(s~listeningMask, np~equal(s~faceOk, 1))
    n = .LearnerPy~num(m~sum)
    if n < 3 then iterate
    ms += n * self~frameMs(s)
    heads~append(self~headAngles(s~headM[m]))
    b = s~face[.py~slice(.nil, .nil), .VisemeMap~index("eyeBlink_L")] + s~face[.py~slice(.nil, .nil), .VisemeMap~index("eyeBlink_R")]
    closed = np~logical_and(np~greater(np~nan_to_num(b / 2), 0.5), m)~astype(np~int8)
    blinks += .LearnerPy~num(np~greater(np~diff(closed), 0)~sum)
  end
  out["minutes"] = format(ms / 60000, , 2)
  if ms = 0 then do
    out["note"] = "no shot with another performer's credited speech"
    return out
  end
  out["blinksPerMinute"] = format(blinks / (ms / 60000), , 1)
  out["head"] = self~headSummary(np~concatenate(heads), ms)
  per = .directory~new
  do n over names
    per[n] = 0
  end
  do e over events
    if e["listening"] = 1 then per[e["channel"]] += 1
  end
  do n over names
    per[n] = format(per[n] / (ms / 60000), , 2)
  end
  out["eventsPerMinute"] = per
  .LearnerLog~progress("EXPRESSIONS", "listening:" out["minutes"] "minutes," out["blinksPerMinute"] "blinks/min")
  return out

::method frameMs
  use strict arg s
  if s~frames < 2 then return 40
  return (.LearnerPy~num(s~t[-1]) - .LearnerPy~num(s~t[0])) / (s~frames - 1)

/* The engine's gain profile calibrates on these averaged L/R channels
 * (motionWeights.referenceP10P90); give the performer's own P10/P90. */
::method gainReference
  expose np
  use strict arg all, names
  groups = .directory~new
  groups["browDown"] = .array~of("browDown_L", "browDown_R")
  groups["browInnerUp"] = .array~of("browInnerUp")
  groups["browOuterUp"] = .array~of("browOuterUp_L", "browOuterUp_R")
  groups["eyeSquint"] = .array~of("eyeSquint_L", "eyeSquint_R")
  groups["mouthSmile"] = .array~of("mouthSmile_L", "mouthSmile_R")
  out = .directory~new
  do g over groups~allIndexes
    cols = .array~new
    do n over groups[g]
      cols~append(names~index(n) - 1)
    end
    v = np~take(all, .LearnerPy~pyList(cols), .py~kw("axis", 1))~mean(.py~kw("axis", 1))
    out[g] = .LearnerPy~toArray(np~percentile(v, .LearnerPy~pyList(.array~of(10, 90))))
  end
  return out

/* yaw, pitch, roll in degrees from 4x4 transformation matrices */
::method headAngles
  expose np
  use strict arg m
  r = m[.py~slice(.nil, .nil), .py~slice(0, 3), .py~slice(0, 3)]
  yaw = np~degrees(np~arcsin(np~clip(np~negative(r[.py~slice(.nil, .nil), 2, 0]), -1, 1)))
  pitch = np~degrees(np~arctan2(r[.py~slice(.nil, .nil), 2, 1], r[.py~slice(.nil, .nil), 2, 2]))
  roll = np~degrees(np~arctan2(r[.py~slice(.nil, .nil), 1, 0], r[.py~slice(.nil, .nil), 0, 0]))
  return np~stack(.LearnerPy~pyList(.array~of(yaw, pitch, roll)), .py~kw("axis", 1))

::method headSummary
  expose np
  use strict arg ang, faceMs
  out = .directory~new
  ok = np~logical_not(np~isnan(ang)~any(.py~kw("axis", 1)))
  a = ang[ok]
  if .py~len(a) < 3 then return out
  axes = .array~of("yaw", "pitch", "roll")
  centred = a - np~median(a, .py~kw("axis", 0))
  q = np~percentile(centred, .LearnerPy~pyList(.array~of(5, 95)), .py~kw("axis", 0))
  speed = np~abs(np~diff(a, .py~kw("axis", 0)))
  sp = np~percentile(speed, .LearnerPy~pyList(.array~of(50, 90)), .py~kw("axis", 0))
  do i = 1 to 3
    d = .directory~new
    d["rangeP05P95Deg"] = .LearnerPy~toArray(q[.py~slice(.nil, .nil), i - 1], 2)
    d["stepP50P90DegPerFrame"] = .LearnerPy~toArray(sp[.py~slice(.nil, .nil), i - 1], 3)
    out[axes[i]] = d
  end
  return out

::method countBlinks
  expose np
  use strict arg s
  b = s~face[.py~slice(.nil, .nil), .VisemeMap~index("eyeBlink_L")] + s~face[.py~slice(.nil, .nil), .VisemeMap~index("eyeBlink_R")]
  closed = np~greater(np~nan_to_num(b / 2), 0.5)~astype(np~int8)
  return .LearnerPy~num(np~greater(np~diff(closed), 0)~sum)

/* Events: a channel above baseline + eventZ * spread for at least
 * minEventMs.  Recorded with onset/apex/offset, the co-activation of all
 * expressive channels at the apex, and the caption words at the apex. */
::method shotEvents
  expose np
  use strict arg s, pidx, names, base, spread, zThr, minMs, events, minApex = 0.05
  ok = np~equal(s~faceOk, 1)
  if .LearnerPy~num(ok~sum) < 3 then return
  v = np~take(s~face, pidx, .py~kw("axis", 1))
  z = (v - base) / spread
  z = np~where(ok~reshape(-1, 1), z, 0)
  frameMs = self~frameMs(s)
  minFrames = max(2, format(minMs / frameMs, , 0))
  above = np~greater(z, zThr)~astype(np~int8)
  pad = np~zeros(.py~tuple((1, .py~len(names))), .py~kw("dtype", np~int8))
  edges = np~diff(np~concatenate(.LearnerPy~pyList(.array~of(pad, above, pad)), .py~kw("axis", 0)), .py~kw("axis", 0))
  starts = np~argwhere(np~equal(edges, 1))
  stops = np~argwhere(np~equal(edges, -1))
  /* argwhere rows are (frame, channel), ordered by frame then channel;
     pair the k-th start of each channel with its k-th stop */
  open = .directory~new
  sl = .LearnerPy~listToArray(starts~tolist)
  el = .LearnerPy~listToArray(stops~tolist)
  stopsBy = .directory~new
  do row over el
    c = row[2]
    if \stopsBy~hasIndex(c) then stopsBy[c] = .queue~new
    stopsBy[c]~queue(row[1])
  end
  do row over sl
    c = row[2]
    f0 = row[1]
    f1 = stopsBy[c]~pull
    if f1 - f0 < minFrames then iterate
    seg = z[.py~slice(f0, f1), c]
    apex = f0 + .LearnerPy~num(np~argmax(seg))
    if .LearnerPy~num(v[apex, c] - base[c]) < minApex then iterate
    e = .directory~new
    e["channel"] = names[c + 1]
    e["video"] = s~videoId
    e["shot"] = s~shotIndex
    e["onsetMs"] = .LearnerPy~num(s~t[f0])
    e["apexMs"] = .LearnerPy~num(s~t[apex])
    e["offsetMs"] = .LearnerPy~num(s~t[f1 - 1])
    e["durationMs"] = e["offsetMs"] - e["onsetMs"]
    e["apexDelta"] = format(.LearnerPy~num(v[apex, c] - base[c]), , 4)
    e["coactivation"] = .LearnerPy~toArray(v[apex] - base, 3)
    e["words"] = self~wordsAt(s, e["apexMs"])
    e["speaking"] = self~speakingAt(s, e["apexMs"])
    e["listening"] = self~listeningAt(s, e["apexMs"])
    events~append(e)
  end

::method wordsAt
  use strict arg s, ms
  do c over s~cues
    if c["startMs"] <= ms & c["endMs"] >= ms then return c["text"]
  end
  return ""

::method listeningAt
  use strict arg s, ms
  do iv over s~listening
    if iv[1] <= ms & iv[2] > ms then return 1
  end
  return 0

::method speakingAt
  use strict arg s, ms
  do p over s~phones
    if p["startMs"] <= ms & p["endMs"] > ms then do
      if p["phone"] == "sil" | p["phone"] == "noise" then return 0
      return 1
    end
  end
  return 0

::method module_version
  return "0.2.1"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerExtract.cls"
