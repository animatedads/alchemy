/* CaptchaGif.cls -- the flash sequence as pixels, never as a list.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * dev1-dev3 sent the flash order to the browser as JSON button ids; Claude
 * (Sonnet 5.5) read it from the network log and passed without watching.
 * dev4 sends an animated GIF instead: the glyphs sit in their own shuffled
 * order (not the page's button order), and the lit glyph must be recognised
 * by shape and colour to find the matching page button. A script now needs
 * GIF decoding plus shape recognition, not a JSON field. A vision model can
 * still do it; that is what the LLM lane is for.
 *
 * Encoder: GIF89a, 8-colour global palette, LZW min code size 3 written as
 * literal codes with a clear code every 6 codes (code width stays 4 bits),
 * which is valid for every decoder. Frames after the first redraw only the
 * changed cell. Plays once (no NETSCAPE loop block).
 */

::options digits 20

::class CaptchaGif public
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-14"
::constant CELL 56
::constant GAP 8

/* palette: 0 paper, 1 border grey, 2 ink, 3-7 glyph colours */
::method palette class
  return "fffdf8" || "d8d2c4" || "1d2433" || "d9534f" || "2a9d8f" || "e9c46a" || "457b9d" || "8e5ea2"

::method glyphNames class
  return .array~of("circle", "square", "triangle", "diamond", "star")

/* One cell as a string of palette-index bytes, CELL x CELL, row-major.
 * Cached per glyph/state: built once per process. */
::method glyphCell class
  expose cells
  use strict arg glyph, colourIndex, lit
  if symbol("CELLS") \= "VAR" then cells = .directory~new
  key = glyph || "/" || colourIndex || "/" || lit
  if cells~hasIndex(key) then return cells[key]
  n = self~CELL
  ink = "02"x
  paper = "00"x
  border = "01"x
  glyphByte = colourIndex~d2c(1)
  out = .mutableBuffer~new
  half = n / 2
  do y = 0 to n - 1
    do x = 0 to n - 1
      onBorder = (x < 2) | (y < 2) | (x > n - 3) | (y > n - 3)
      if lit then do
        bg = ink
        if (x < 4) | (y < 4) | (x > n - 5) | (y > n - 5) then bg = glyphByte
      end
      else do
        bg = paper
        if onBorder then bg = border
      end
      dx = x - half + 0.5
      dy = y - half + 0.5
      inside = .CaptchaGif~insideGlyph(glyph, dx, dy, n * 0.32)
      if inside then out~append(glyphByte)
      else out~append(bg)
    end
  end
  cells[key] = out~string
  return cells[key]

::method insideGlyph class
  use strict arg glyph, dx, dy, r
  select
    when glyph = "circle" then return dx * dx + dy * dy <= r * r
    when glyph = "square" then return abs(dx) <= r * 0.85 & abs(dy) <= r * 0.85
    when glyph = "diamond" then return abs(dx) + abs(dy) <= r * 1.15
    when glyph = "triangle" then do
      /* apex up: y from -r to +r, half-width grows linearly */
      if dy < -r | dy > r * 0.9 then return .false
      return abs(dx) <= (dy + r) * 0.55
    end
    otherwise do
      /* star approximated as a diamond over a small square */
      if abs(dx) + abs(dy) <= r * 1.2 then if (abs(dx) <= r * 0.35) | (abs(dy) <= r * 0.35) then return .true
      return abs(dx) <= r * 0.5 & abs(dy) <= r * 0.5
    end
  end

/* Build the animation.
 *   glyphs:  Array of glyph names in IMAGE order (left to right)
 *   colours: Array of palette indexes (3-7), same order
 *   presses: Array of image slot numbers (1-based) to light, in order
 * Returns the GIF as a byte string. */
::method animate class
  use strict arg glyphs, colours, presses, flashMillis, gapMillis, leadMillis = 600
  n = self~CELL
  gap = self~GAP
  slots = glyphs~items
  width = slots * n + (slots + 1) * gap
  height = n + 2 * gap
  gif = .mutableBuffer~new
  gif~append("GIF89a")
  gif~append(self~le16(width) || self~le16(height))
  gif~append("f2"x || "00"x || "00"x)           /* global table, 8 entries */
  gif~append(x2c(self~palette))
  /* frame 1: everything idle */
  rows = .mutableBuffer~new
  do y = 0 to height - 1
    do s = 1 to slots
      if y < gap | y >= gap + n then rows~append("00"x~copies(n + gap))
      else do
        rows~append("00"x~copies(gap))
        rows~append(self~glyphCell(glyphs[s], colours[s], .false)~substr((y - gap) * n + 1, n))
      end
    end
    rows~append("00"x~copies(gap))
  end
  gif~append(self~frame(0, 0, width, height, rows~string, leadMillis))
  /* each press: light the cell, then restore it */
  do s over presses
    x = gap + (s - 1) * (n + gap)
    gif~append(self~frame(x, gap, n, n, self~glyphCell(glyphs[s], colours[s], .true), flashMillis))
    gif~append(self~frame(x, gap, n, n, self~glyphCell(glyphs[s], colours[s], .false), gapMillis))
  end
  gif~append(";")
  return gif~string

::method frame class
  use strict arg left, top, w, h, pixels, delayMillis
  out = .mutableBuffer~new
  /* graphic control: disposal 1 (leave in place), delay in 1/100 s */
  out~append("21f904"x || "04"x || self~le16(max(2, delayMillis % 10)) || "00"x || "00"x)
  out~append("2c"x || self~le16(left) || self~le16(top) || self~le16(w) || self~le16(h) || "00"x)
  out~append("03"x)                              /* LZW minimum code size */
  data = self~lzw(pixels)
  pos = 1
  do while pos <= data~length
    chunk = data~substr(pos, 255)
    out~append(chunk~length~d2c(1) || chunk)
    pos += 255
  end
  out~append("00"x)
  return out~string

/* Literal-code LZW: clear (8), then pixel codes with a clear every 6
 * codes, then end (9). Codes packed least significant bit first. */
::method lzw class
  use strict arg pixels
  codeBits = .array~new(10)
  do c = 0 to 9
    codeBits[c + 1] = c~d2x~x2b~right(4, "0")~reverse
  end
  bits = .mutableBuffer~new
  bits~append(codeBits[9])
  run = 0
  do i = 1 to pixels~length
    if run = 6 then do
      bits~append(codeBits[9])
      run = 0
    end
    bits~append(codeBits[pixels~substr(i, 1)~c2d + 1])
    run += 1
  end
  bits~append(codeBits[10])
  text = bits~string
  pad = (8 - text~length // 8) // 8
  text ||= "0"~copies(pad)
  out = .mutableBuffer~new
  do p = 1 to text~length by 8
    out~append(text~substr(p, 8)~reverse~b2x~x2c)
  end
  return out~string

::method le16 class
  use strict arg value
  return value~d2c(2)~reverse

/* Greyscale still image: 256-entry grey palette, LZW min code size 8 with
 * literal 9-bit codes and a clear code every 254 codes. */
::method grey class
  use strict arg w, h, pixels
  gif = .mutableBuffer~new
  gif~append("GIF89a" || self~le16(w) || self~le16(h) || "f7"x || "00"x || "00"x)
  do i = 0 to 255
    gif~append(i~d2c(1)~copies(3))
  end
  gif~append("2c"x || self~le16(0) || self~le16(0) || self~le16(w) || self~le16(h) || "00"x)
  gif~append("08"x)
  codeBits = .array~new(258)
  do c = 0 to 257
    codeBits[c + 1] = c~d2x~x2b~right(9, "0")~reverse
  end
  bits = .mutableBuffer~new
  bits~append(codeBits[257])
  run = 0
  do i = 1 to pixels~length
    if run = 254 then do
      bits~append(codeBits[257])
      run = 0
    end
    bits~append(codeBits[pixels~substr(i, 1)~c2d + 1])
    run += 1
  end
  bits~append(codeBits[258])
  text = bits~string
  text ||= "0"~copies((8 - text~length // 8) // 8)
  data = .mutableBuffer~new
  do p = 1 to text~length by 8
    data~append(text~substr(p, 8)~reverse~b2x~x2c)
  end
  data = data~string
  pos = 1
  do while pos <= data~length
    chunk = data~substr(pos, 255)
    gif~append(chunk~length~d2c(1) || chunk)
    pos += 255
  end
  gif~append("00"x || ";")
  return gif~string
