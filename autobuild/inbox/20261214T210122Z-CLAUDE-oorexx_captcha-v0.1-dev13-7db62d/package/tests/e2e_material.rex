/* e2e_material.rex -- synthetic stroke material for the end-to-end run.
 * As a program: rexx e2e_material.rex INBOX_DIR   (writes e2e.pgm + e2e.boxes)
 * As a package: .E2eMaterial~answerFor(gifBytes) returns the trace for a crop.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5). */
parse arg inbox
if inbox \= "" then do
  lt = .E2eMaterial~raster("LT")
  it = .E2eMaterial~raster("IT")
  sheet = .CaptchaRaster~new(110, 104, lt~pixels || "eb"x~copies(110 * 8) || it~pixels)
  call charout inbox || "/e2e.pgm", sheet~toPgm
  call charout inbox || "/e2e.pgm"
  call charout inbox || "/e2e.boxes", "0,0,110,48;0,56,110,48"
  call charout inbox || "/e2e.boxes"
  say "E2E_MATERIAL" inbox
end
return

::requires "CaptchaStrokes.cls"

::class E2eMaterial public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"

::method specs class
  use strict arg word
  if word = "LT" then return .array~of("4 20,8 20,40 40,40", "4 55,8 85,8", "4 70,8 70,40")
  return .array~of("4 20,8 20,40", "4 55,8 85,8", "4 70,8 70,40")

::method strokes class
  use strict arg word
  out = .array~new
  do spec over self~specs(word)
    parse var spec w points
    pts = .array~new
    do pair over points~makeArray(" ")
      parse var pair x "," y
      pts~append(.array~of(x, y))
    end
    d = .directory~new
    d["width"] = w
    d["points"] = pts
    out~append(d)
  end
  return out

::method raster class
  use strict arg word
  pen = .CaptchaRaster~penMask(110, 48, self~strokes(word))
  return .CaptchaRaster~new(110, 48, pen~pixels~translate("1e"x || "eb"x, "01"x || "00"x))

::method answerFor class
  use strict arg gif
  nl = "0a"x
  if gif == .CaptchaRaster~new(110, 48, self~raster("LT")~pixels)~toGif then do
    t = "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl || "STROKE 4 20,8 20,40 40,40" || nl
  end
  else t = "TEXT IT" || nl || "GLYPH I 16 4 24 44" || nl || "STROKE 4 20,8 20,40" || nl
  return t || "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl || "STROKE 4 70,8 70,40" || nl
