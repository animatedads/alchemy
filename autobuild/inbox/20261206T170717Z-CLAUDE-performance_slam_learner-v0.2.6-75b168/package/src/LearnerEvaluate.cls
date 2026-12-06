/* LearnerEvaluate.cls - does what was learnt predict what was not seen?
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * Evaluator~articulation  learns a library from the training shots and
 *     predicts the mouth channels of held-out shots from their phones
 *     alone.  Three methods side by side, same frames:
 *       neutral   the performer's neutral face (the floor)
 *       viseme    15 mouth-shape classes, centres interpolated
 *       phone     39 phones, centres interpolated
 *     Pearson r and RMSE per mouth channel, and the mean over the main
 *     articulators.  A method that cannot beat "neutral" has learnt
 *     nothing; one that beats "viseme" earns its extra classes.
 * Evaluator~split  deterministic train/held-out split: whole videos when
 *     there are enough, otherwise the tail of each shot's time.
 */

::class Evaluator public

::method init
  expose config np
  use strict arg config
  np = .LearnerPy~np

::method articulators class
  return .array~of("jawOpen", "mouthClose", "mouthFunnel", "mouthPucker", "mouthRollLower", "mouthRollUpper", "mouthStretch_L", "mouthStretch_R", "mouthLowerDown_L", "mouthLowerDown_R", "mouthUpperUp_L", "mouthUpperUp_R", "mouthSmile_L", "mouthSmile_R", "mouthPress_L", "mouthPress_R")

/* Split a corpus' shots: every fifth video held out when there are five
 * or more videos, else the last heldOutFraction of every shot. */
::method split
  expose config np
  use strict arg shots
  frac = config~setting("visemes", "heldOutFraction")
  videos = .array~new
  do s over shots
    if videos~index(s~videoId) == .nil then videos~append(s~videoId)
  end
  out = .directory~new
  out["train"] = .array~new
  out["test"] = .array~new
  if videos~items >= 5 then do
    out["method"] = "every fifth video held out"
    do s over shots
      if videos~index(s~videoId) // 5 = 0 then out["test"]~append(s)
      else out["train"]~append(s)
    end
    return out
  end
  out["method"] = "last" format(frac * 100, , 0) || "% of each shot held out"
  do s over shots
    if s~frames < 20 then iterate
    cut = format(s~frames * (1 - frac), , 0)
    cutMs = .LearnerPy~num(s~t[cut])
    out["train"]~append(self~slice(s, 0, cut, -1, cutMs))
    out["test"]~append(self~slice(s, cut, s~frames, cutMs, 1e12))
  end
  return out

::method slice
  use strict arg s, f0, f1, ms0, ms1
  sl = .py~slice(f0, f1)
  phones = .array~new
  do p over s~phones
    if p["startMs"] >= ms0 & p["endMs"] <= ms1 then phones~append(p)
  end
  return .FaceShot~new(s~videoId, s~shotIndex, s~t[sl], s~faceOk[sl], s~face[sl], s~headM[sl], phones, s~cues)

::method articulation
  expose config np
  use strict arg shots, profileId, displayName
  stage = "EVALUATE"
  sp = self~split(shots)
  .LearnerLog~progress(stage, profileId || ":" sp["method"] || ";" sp["train"]~items "training and" sp["test"]~items "held-out piece(s)")
  learner = .VisemeLearner~new(config)
  lib = learner~learn(sp["train"], profileId || "-train", displayName)
  if lib == .nil then return .nil
  obsParts = .py~list(.py~range(0))
  predParts = .directory~new
  methods = .array~of("neutral", "viseme", "phone")
  do m over methods
    predParts[m] = .py~list(.py~range(0))
  end
  neutral = np~array(.LearnerPy~pyList(lib["neutral"]))
  do s over sp["test"]
    ok = np~equal(s~faceOk, 1)
    if .LearnerPy~num(ok~sum) < 2 then iterate
    obsParts~append(s~face[ok])
    predParts["neutral"]~append(np~tile(neutral, .py~tuple((.LearnerPy~num(ok~sum), 1))))
    predParts["viseme"]~append(learner~predict(lib, s, "viseme")[ok])
    predParts["phone"]~append(learner~predict(lib, s, "phone")[ok])
  end
  if .py~len(obsParts) = 0 then do
    .LearnerLog~warn(stage, profileId || ": no held-out face frames")
    return .nil
  end
  obs = np~concatenate(obsParts)
  rep = .directory~new
  rep["schema"] = "performance-slam.articulation-evaluation/1"
  rep["profile"] = profileId
  rep["split"] = sp["method"]
  rep["heldOutFrames"] = .py~len(obs)
  rep["articulators"] = .Evaluator~articulators
  perMethod = .directory~new
  do m over methods
    pred = np~concatenate(predParts[m])
    chans = .directory~new
    rs = .array~new
    rmses = .array~new
    do name over .VisemeMap~mouthNames
      c = .VisemeMap~index(name)
      o = obs[.py~slice(.nil, .nil), c]
      q = pred[.py~slice(.nil, .nil), c]
      d = .directory~new
      d["rmse"] = format(.LearnerPy~num(np~sqrt(np~mean((o - q) ** 2))), , 4)
      d["r"] = .nil
      if .LearnerPy~num(o~std) > 1e-6 & .LearnerPy~num(q~std) > 1e-6 then d["r"] = format(.LearnerPy~num(np~corrcoef(o, q)[0, 1]), , 3)
      chans[name] = d
      if .Evaluator~articulators~index(name) \== .nil then do
        if d["r"] \== .nil then rs~append(d["r"])
        else rs~append(0)
        rmses~append(d["rmse"])
      end
    end
    e = .directory~new
    e["channels"] = chans
    e["meanR"] = format(self~mean(rs), , 3)
    e["meanRmse"] = format(self~mean(rmses), , 4)
    perMethod[m] = e
    .LearnerLog~progress(stage, profileId || ":" m~left(8) "mean r over articulators" e["meanR"] " mean RMSE" e["meanRmse"] " jawOpen r" chans["jawOpen"]["r"])
  end
  rep["methods"] = perMethod
  return rep

::method show
  use strict arg v
  if v == .nil then return "n/a"
  return v

::method mean
  use strict arg values
  if values~items = 0 then return 0
  t = 0
  do v over values
    t += v
  end
  return t / values~items

::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-04"

::requires "LearnerFace.cls"
