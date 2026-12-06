/* StubDetectors.cls - MediaPipe Tasks-shaped results without the models.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * Used by tests/test_extract_stub.rex and tests/test_ingest_youtube.rex,
 * injected into LandmarkExtractor so the whole extraction path runs.
 */

/* Results shaped like MediaPipe Tasks', built from SimpleNamespace. */
::class StubDetectors public subclass Directory

::method init
  /* mode "brightness": jawOpen = mean brightness of the (cropped) image */
  use strict arg mode = "sine"
  self~init:super
  self["face"] = .StubFace~new
  self["face"]~mode = mode
  self["pose"] = .StubPose~new
  self["hand"] = .StubHand~new

::class StubBase
::method ns
  use strict arg kw
  return .LearnerPy~module("types")~SimpleNamespace~new(.py~kw(kw))
::method point
  use strict arg x, y, z
  d = .directory~new
  d["x"] = x
  d["y"] = y
  d["z"] = z
  d["visibility"] = 0.99
  return self~ns(d)
::method close
  return .true

::class StubFace subclass StubBase
::attribute mode
::method detect_for_video
  expose mode
  use strict arg img, ts
  if var("mode") = 0 then mode = "sine"
  bright = 0
  if mode == "brightness" then bright = .LearnerPy~num(.LearnerPy~np~mean(img~numpy_view)) / 255
  lms = .py~list(.py~range(0))
  do i = 1 to 478
    lms~append(self~point(0.5 + i / 10000, 0.4, 0))
  end
  cats = .py~list(.py~range(0))
  names = "_neutral browDownLeft browDownRight browInnerUp browOuterUpLeft browOuterUpRight cheekPuff cheekSquintLeft cheekSquintRight eyeBlinkLeft eyeBlinkRight eyeLookDownLeft eyeLookDownRight eyeLookInLeft eyeLookInRight eyeLookOutLeft eyeLookOutRight eyeLookUpLeft eyeLookUpRight eyeSquintLeft eyeSquintRight eyeWideLeft eyeWideRight jawForward jawLeft jawOpen jawRight mouthClose mouthDimpleLeft mouthDimpleRight mouthFrownLeft mouthFrownRight mouthFunnel mouthLeft mouthLowerDownLeft mouthLowerDownRight mouthPressLeft mouthPressRight mouthPucker mouthRight mouthRollLower mouthRollUpper mouthShrugLower mouthShrugUpper mouthSmileLeft mouthSmileRight mouthStretchLeft mouthStretchRight mouthUpperUpLeft mouthUpperUpRight noseSneerLeft noseSneerRight"
  do w over names~makeArray(" ")
    score = 0.01
    if w == "jawOpen" then do
      if mode == "brightness" then score = bright
      else score = 0.4 + 0.3 * self~sin(ts * 0.006)
    end
    if w == "mouthSmileLeft" then score = 0.2
    d = .directory~new
    d["score"] = score
    d["category_name"] = w
    cats~append(self~ns(d))
  end
  r = .directory~new
  r["face_landmarks"] = .py~list(.array~of(lms))
  r["face_blendshapes"] = .py~list(.array~of(cats))
  r["facial_transformation_matrixes"] = .py~list(.array~of(.LearnerPy~np~eye(4)))
  return self~ns(r)
::method sin
  use strict arg x
  return .LearnerPy~module("math")~sin(x)

::class StubPose subclass StubBase
::method detect_for_video
  use strict arg img, ts
  /* left wrist moves in 600 ms bursts with 600 ms holds */
  phase = (ts // 1200) / 600
  lx = 0.3
  if phase < 1 then lx = 0.3 + 0.25 * .LearnerPy~module("math")~sin(3.14159 * phase)
  img = .py~list(.py~range(0))
  world = .py~list(.py~range(0))
  do i = 0 to 32
    x = 0
    y = 0
    select
      when i = 11 then x = 0.18
      when i = 12 then x = -0.18
      when i = 13 then do; x = 0.25; y = 0.2; end
      when i = 14 then do; x = -0.25; y = 0.2; end
      when i = 15 then do; x = lx; y = 0.1; end
      when i = 16 then do; x = -0.3; y = 0.35; end
      otherwise nop
    end
    img~append(self~point(0.5 + x / 2, 0.5 + y / 2, 0))
    world~append(self~point(x, y, 0))
  end
  r = .directory~new
  r["pose_landmarks"] = .py~list(.array~of(img))
  r["pose_world_landmarks"] = .py~list(.array~of(world))
  return self~ns(r)

::class StubHand subclass StubBase
::method detect_for_video
  use strict arg img, ts
  /* one open hand at the left wrist: tips 3x as far as the knuckles */
  lm = .py~list(.py~range(0))
  do i = 0 to 20
    if i = 0 then d = 0
    else if "5 9 13 17"~wordPos(i) > 0 then d = 0.03
    else d = 0.09
    lm~append(self~point(0.5 + 0.15 + d, 0.55 - d, 0))
  end
  h = .directory~new
  h["category_name"] = "Right"
  r = .directory~new
  r["hand_landmarks"] = .py~list(.array~of(lm))
  r["hand_world_landmarks"] = .py~list(.array~of(lm))
  r["handedness"] = .py~list(.array~of(.py~list(.array~of(self~ns(h)))))
  return self~ns(r)

::requires "LearnerKit.cls"
