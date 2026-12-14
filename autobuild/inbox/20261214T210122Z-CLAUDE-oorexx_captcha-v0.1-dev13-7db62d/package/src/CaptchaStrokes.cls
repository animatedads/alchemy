/* CaptchaStrokes.cls -- glyph-stroke training material, paid as admission.
 *
 * Architecture: Tom Dyer (14 Dec 2026: a new class of LLM job -- stroke
 * material for ChatGPT's OCR stroke SLAM; "we can check the strokes supplied
 * match the image relatively easily"). Coding: Claude (Opus 5.5).
 *
 * A visitor gets image crops and returns, per crop, the text and for every
 * glyph a bounding box and strokes (polylines with a pen width). Geometry is
 * judged by machine against the binarised crop:
 *   recall     ink pixels covered by the drawn pen (pen dilated by 1 px)
 *   precision  drawn pen pixels landing on ink (ink dilated by 1 px)
 *   per glyph  ink inside a glyph's box covered by that glyph's own strokes
 * Pixels cannot tell an 'e' labelled 'c', so text is only trusted when two
 * independent accounts agree; agreed crops become gold, and later tasks
 * carry a gold crop whose text must match. No submitted code is executed.
 *
 * Submission format (plain text):
 *   CROP n
 *   TEXT the words as written
 *   GLYPH c x0 y0 x1 y1          one per non-space character, reading order
 *   STROKE w x,y x,y [x,y ...]    pen width w px; one or more per glyph
 */

::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaLlmLane.cls"
::requires "CaptchaGif.cls"

/* ------------------------------------------------------------------ */
/* Greyscale image: width, height, one byte per pixel, row-major. */
::class CaptchaRaster public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"
::attribute width
::attribute height
::attribute pixels

::method init
  expose width height pixels
  use strict arg width, height, pixels = ""
  if pixels == "" then pixels = "ff"x~copies(width * height)
  if pixels~length \= width * height then raise syntax 88.900 array("raster size mismatch")

/* P5 PGM, maxval <= 255, comments allowed. */
::method fromPgm class
  use strict arg data
  if data~left(2) \== "P5" then raise syntax 88.900 array("not a binary PGM (P5)")
  pos = 3
  fields = .array~new
  do while fields~items < 3
    c = data~substr(pos, 1)
    if c == "#" then do
      nl = data~pos("0a"x, pos)
      if nl = 0 then raise syntax 88.900 array("bad PGM header")
      pos = nl + 1
      iterate
    end
    if c == "" then raise syntax 88.900 array("bad PGM header")
    if "0123456789"~pos(c) = 0 then do
      pos += 1
      iterate
    end
    start = pos
    do while "0123456789"~pos(data~substr(pos, 1)) > 0
      pos += 1
    end
    fields~append(data~substr(start, pos - start))
  end
  pos += 1                              /* the single whitespace after maxval */
  w = fields[1]
  h = fields[2]
  if fields[3] > 255 then raise syntax 88.900 array("16-bit PGM not supported")
  if w < 1 | h < 1 | w * h > 4000000 then raise syntax 88.900 array("PGM dimensions out of range")
  pixels = data~substr(pos, w * h)
  if pixels~length \= w * h then raise syntax 88.900 array("PGM pixel data short")
  return .CaptchaRaster~new(w, h, pixels)

::method toPgm
  expose width height pixels
  return "P5" || "0a"x || width height || "0a"x || "255" || "0a"x || pixels

::method crop
  expose width height pixels
  use strict arg x, y, w, h
  if x < 0 | y < 0 | w < 1 | h < 1 | x + w > width | y + h > height then raise syntax 88.900 array("crop outside image")
  out = .mutableBuffer~new
  do row = y to y + h - 1
    out~append(pixels~substr(row * width + x + 1, w))
  end
  return .CaptchaRaster~new(w, h, out~string)

/* Otsu threshold; returns an ink mask ('01'x ink, '00'x paper) as a raster.
 * Ink is the darker class unless it covers more than half the crop. */
::method inkMask
  expose width height pixels
  hist = .array~new(256)
  do i = 1 to 256
    hist[i] = 0
  end
  do i = 1 to pixels~length
    v = pixels~substr(i, 1)~c2d + 1
    hist[v] = hist[v] + 1
  end
  total = pixels~length
  sumAll = 0
  do i = 0 to 255
    sumAll += i * hist[i + 1]
  end
  sumB = 0
  wB = 0
  best = 0
  threshold = 127
  do t = 0 to 255
    wB += hist[t + 1]
    if wB = 0 then iterate
    wF = total - wB
    if wF = 0 then leave
    sumB += t * hist[t + 1]
    mB = sumB / wB
    mF = (sumAll - sumB) / wF
    between = wB * wF * (mB - mF) * (mB - mF)
    if between > best then do
      best = between
      threshold = t
    end
  end
  table = "01"x~copies(threshold + 1) || "00"x~copies(255 - threshold)
  mask = pixels~translate(table, xrange("00"x, "ff"x))
  if mask~countStr("01"x) * 2 > total then mask = mask~bitxor("01"x~copies(total))
  return .CaptchaRaster~new(width, height, mask)

/* 3x3 dilation of a '00'x/'01'x mask with string operations. */
::method dilate
  expose width height pixels
  rows = .array~new
  do y = 0 to height - 1
    row = pixels~substr(y * width + 1, width)
    left = row~substr(2) || "00"x
    right = "00"x || row~left(width - 1)
    rows~append(row~bitor(left)~bitor(right))
  end
  out = .mutableBuffer~new
  do y = 1 to height
    r = rows[y]
    if y > 1 then r = r~bitor(rows[y - 1])
    if y < height then r = r~bitor(rows[y + 1])
    out~append(r)
  end
  return .CaptchaRaster~new(width, height, out~string)

::method count
  expose pixels
  return pixels~countStr("01"x)

::method both
  expose width height pixels
  use strict arg other
  return .CaptchaRaster~new(width, height, pixels~bitand(other~pixels))

/* Inside a box (inclusive), count of '01'x. */
::method countIn
  expose width height pixels
  use strict arg x0, y0, x1, y1
  x0 = max(0, x0)
  y0 = max(0, y0)
  x1 = min(width - 1, x1)
  y1 = min(height - 1, y1)
  if x1 < x0 | y1 < y0 then return 0
  n = 0
  do y = y0 to y1
    n += pixels~substr(y * width + x0 + 1, x1 - x0 + 1)~countStr("01"x)
  end
  return n

/* Draw strokes (Array of Directory: width, points Array of x,y pairs) as a
 * '01'x mask; a pixel is pen if its centre is within width/2 of a segment. */
::method penMask class
  use strict arg w, h, strokes
  rows = .array~new(h)
  do y = 1 to h
    rows[y] = "00"x~copies(w)
  end
  do stroke over strokes
    r = stroke["width"] / 2
    pts = stroke["points"]
    do i = 1 to pts~items
      ax = pts[i][1]
      ay = pts[i][2]
      if i < pts~items then do
        bx = pts[i + 1][1]
        by = pts[i + 1][2]
      end
      else do
        if pts~items > 1 then iterate
        bx = ax
        by = ay
      end
      xs = max(0, trunc(min(ax, bx) - r - 1))
      xe = min(w - 1, trunc(max(ax, bx) + r + 1))
      ys = max(0, trunc(min(ay, by) - r - 1))
      ye = min(h - 1, trunc(max(ay, by) + r + 1))
      dx = bx - ax
      dy = by - ay
      len2 = dx * dx + dy * dy
      do py = ys to ye
        row = rows[py + 1]
        do px = xs to xe
          cx = px + 0.5
          cy = py + 0.5
          if len2 = 0 then t = 0
          else t = max(0, min(1, ((cx - ax) * dx + (cy - ay) * dy) / len2))
          ex = ax + t * dx - cx
          ey = ay + t * dy - cy
          if ex * ex + ey * ey <= r * r then row = row~overlay("01"x, px + 1)
        end
        rows[py + 1] = row
      end
    end
  end
  return .CaptchaRaster~new(w, h, rows~makeString("L", ""))

/* Greyscale GIF for serving a crop to a visitor. */
::method toGif
  expose width height pixels gif
  if symbol("GIF") \= "VAR" then gif = .CaptchaGif~grey(width, height, pixels)
  return gif


/* ------------------------------------------------------------------ */
/* Parse a submission into crops: Directory n -> Directory text, glyphs. */
::class CaptchaStrokeSubmission public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"
::constant MAX_BYTES 262144

::method parse class
  use strict arg text
  out = .directory~new
  out["error"] = ""
  out["crops"] = .directory~new
  if text~length > self~MAX_BYTES then do
    out["error"] = "submission larger than 256 KB"
    return out
  end
  crop = .nil
  glyph = .nil
  lineNo = 0
  do line over text~makeArray("0a"x)
    lineNo += 1
    line = line~strip("T", "0d"x)
    if line~strip = "" then iterate
    parse var line keyword rest
    keyword = keyword~upper
    select
      when keyword = "CROP" then do
        crop = .directory~new
        crop["text"] = ""
        crop["glyphs"] = .array~new
        out["crops"][rest~strip] = crop
        glyph = .nil
      end
      when keyword = "TEXT" then do
        if crop == .nil then return self~bad(out, lineNo, "TEXT before CROP")
        crop["text"] = rest~strip
      end
      when keyword = "GLYPH" then do
        if crop == .nil then return self~bad(out, lineNo, "GLYPH before CROP")
        parse var rest ch x0 y0 x1 y1 extra
        if extra \= "" | \self~allNumbers(.array~of(x0, y0, x1, y1)) | .CaptchaStrokeSubmission~chars(ch)~items \= 1 then return self~bad(out, lineNo, "GLYPH needs: one character (UTF-8) and four numbers")
        glyph = .directory~new
        glyph["char"] = ch
        glyph["box"] = .array~of(x0, y0, x1, y1)
        glyph["strokes"] = .array~new
        crop["glyphs"]~append(glyph)
      end
      when keyword = "STROKE" then do
        if glyph == .nil then return self~bad(out, lineNo, "STROKE before GLYPH")
        parse var rest w pointsText
        if \self~allNumbers(.array~of(w)) then return self~bad(out, lineNo, "STROKE width must be a number")
        if w <= 0 | w > 40 then return self~bad(out, lineNo, "STROKE width must be 0 < w <= 40")
        pts = .array~new
        do pair over pointsText~space~makeArray(" ")
          parse var pair px "," py
          if \self~allNumbers(.array~of(px, py)) then return self~bad(out, lineNo, "STROKE points are x,y")
          pts~append(.array~of(px, py))
        end
        if pts~items = 0 | pts~items > 200 then return self~bad(out, lineNo, "STROKE needs 1 to 200 points")
        s = .directory~new
        s["width"] = w
        s["points"] = pts
        glyph["strokes"]~append(s)
      end
      otherwise return self~bad(out, lineNo, "unknown keyword" keyword)
    end
  end
  return out

/* Split UTF-8 text into characters (1-4 bytes each). Real print has
 * multi-byte glyphs such as the pound sign, curly quotes and dashes. */
::method chars class
  use strict arg text
  out = .array~new
  i = 1
  do while i <= text~length
    b = text~substr(i, 1)~c2d
    select
      when b < 128 then n = 1
      when b >= 240 & b < 248 then n = 4
      when b >= 224 then n = 3
      when b >= 192 then n = 2
      otherwise n = 1
    end
    out~append(text~substr(i, n))
    i += n
  end
  return out

::method bad class
  use strict arg out, lineNo, message
  out["error"] = "line" lineNo || ":" message
  return out

::method allNumbers class
  use strict arg values
  do v over values
    if v == .nil then return .false
    if \v~datatype("N") then return .false
  end
  return .true


/* ------------------------------------------------------------------ */
/* Judge one crop's geometry. Returns a Directory: ok, recall, precision,
 * worstGlyph, detail. */
::class CaptchaStrokeJudge public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"
::attribute minRecall
::attribute minPrecision
::attribute minGlyphRecall
::attribute maxStrokesPerGlyph

/* maxStrokesPerGlyph: a printed glyph needs a handful of strokes; a cloud of
 * skeleton fragments covers the ink but is poor training material for a
 * stroke-learning SLAM, so it is refused. */
::method init
  expose minRecall minPrecision minGlyphRecall maxStrokesPerGlyph
  use strict arg minRecall = 0.90, minPrecision = 0.85, minGlyphRecall = 0.75, maxStrokesPerGlyph = 16

::method judgeCrop
  expose minRecall minPrecision minGlyphRecall maxStrokesPerGlyph
  use strict arg raster, crop
  r = .directory~new
  r["ok"] = .false
  r["recall"] = "-"
  r["precision"] = "-"
  r["worstGlyph"] = "-"
  glyphs = crop["glyphs"]
  letters = .CaptchaStrokeSubmission~chars(crop["text"]~space(0))
  if letters~items = 0 then do
    r["detail"] = "TEXT is empty"
    return r
  end
  if glyphs~items \= letters~items then do
    r["detail"] = "TEXT has" letters~items "non-space characters but" glyphs~items "GLYPH lines"
    return r
  end
  do i = 1 to glyphs~items
    if glyphs[i]["char"] \== letters[i] then do
      r["detail"] = "GLYPH" i "is '" || glyphs[i]["char"] || "' but TEXT has '" || letters[i] || "'"
      return r
    end
    if glyphs[i]["strokes"]~items = 0 then do
      r["detail"] = "GLYPH" i "has no STROKE"
      return r
    end
    if glyphs[i]["strokes"]~items > maxStrokesPerGlyph then do
      r["detail"] = "GLYPH" i "has" glyphs[i]["strokes"]~items "strokes; at most" maxStrokesPerGlyph "-- trace pen strokes as polylines, not pixel fragments"
      return r
    end
  end
  ink = raster~inkMask
  inkNear = ink~dilate
  all = .array~new
  do g over glyphs
    do s over g["strokes"]
      all~append(s)
    end
  end
  pen = .CaptchaRaster~penMask(raster~width, raster~height, all)
  penNear = pen~dilate
  inkCount = ink~count
  penCount = pen~count
  if inkCount = 0 then do
    r["detail"] = "crop has no ink"
    return r
  end
  if penCount = 0 then do
    r["detail"] = "strokes draw nothing inside the crop"
    return r
  end
  recall = ink~both(penNear)~count / inkCount
  precision = pen~both(inkNear)~count / penCount
  r["recall"] = format(recall, , 3)
  r["precision"] = format(precision, , 3)
  worst = 1
  worstAt = 0
  do i = 1 to glyphs~items
    g = glyphs[i]
    box = g["box"]
    own = .CaptchaRaster~penMask(raster~width, raster~height, g["strokes"])~dilate
    boxInk = ink~countIn(box[1], box[2], box[3], box[4])
    if boxInk = 0 then do
      r["detail"] = "GLYPH" i "box holds no ink"
      return r
    end
    gr = ink~both(own)~countIn(box[1], box[2], box[3], box[4]) / boxInk
    if gr < worst then do
      worst = gr
      worstAt = i
    end
  end
  r["worstGlyph"] = format(worst, , 3)
  problems = ""
  if recall < minRecall then problems = problems "recall" format(recall, , 3) "<" minRecall "(ink not covered)"
  if precision < minPrecision then problems = problems "precision" format(precision, , 3) "<" minPrecision "(pen off the ink)"
  if worst < minGlyphRecall then problems = problems "glyph" worstAt "covers" format(worst, , 3) "of its box ink <" minGlyphRecall
  if problems = "" then do
    r["ok"] = .true
    r["detail"] = "geometry passed"
  end
  else r["detail"] = problems~strip
  return r


/* ------------------------------------------------------------------ */
/* Material: posted images cut into crops; crops collect labels until two
 * accounts agree, then become gold training samples. */
::class CaptchaMaterialDesk public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"

::attribute strokeSetsNeeded

::method init
  expose root entropy log items strokeSetsNeeded
  use strict arg root, entropy, log, strokeSetsNeeded = 2
  items = .directory~new
  call SysMkDir root

/* boxes: "x,y,w,h;x,y,w,h". texts (optional): known text per box, e.g. from
 * a PDF text layer; such crops need strokes only. Returns Directory ok,
 * material, crops or error. */
::method post
  expose root entropy log items
  use strict arg account, public, raster, boxesText, note = "", texts = .nil
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  if public~lower \= "yes" then do
    out["error"] = "material is shown to anonymous agents: post only public material, with public=yes (no bills, account numbers or personal letters)"
    return out
  end
  materialId = entropy~hex(8)
  cropIds = .array~new
  do box over boxesText~makeArray(";")
    if box~strip = "" then iterate
    parse var box x "," y "," w "," h
    if \(x~datatype("W") & y~datatype("W") & w~datatype("W") & h~datatype("W")) then do
      out["error"] = "boxes are x,y,w,h;x,y,w,h in whole pixels"
      return out
    end
    if w > 1200 | h > 400 then do
      out["error"] = "a crop is at most 1200 x 400 px (a word or a line)"
      return out
    end
    crop = raster~crop(x, y, w, h)
    item = .directory~new
    item["id"] = materialId || "-" || (cropIds~items + 1)
    item["account"] = account
    item["raster"] = crop
    item["labels"] = .array~new
    item["gold"] = ""
    item["source"] = "agreement"
    if texts \== .nil then do
      item["gold"] = texts[cropIds~items + 1]
      item["source"] = "text layer"
    end
    item["complete"] = .false
    item["note"] = note
    item["posted"] = .CaptchaClock~seconds
    items[item["id"]] = item
    cropIds~append(item["id"])
    s = .stream~new(root || "/" || item["id"] || ".pgm")
    s~open("write replace")
    s~charout(crop~toPgm)
    s~close
  end
  if cropIds~items = 0 then do
    out["error"] = "give at least one box"
    return out
  end
  log~info(self, "post", "material" materialId "from" account "crops" cropIds~items)
  out["ok"] = .CaptchaJson~flag(.true)
  out["material"] = materialId
  out["crops"] = cropIds
  return out

::method item
  expose items
  use strict arg itemId
  return items[itemId]

/* Real work left on a crop: text still unknown, or fewer passing stroke
 * sets than needed. */
::method needsWork
  expose strokeSetsNeeded
  use strict arg item
  if item["complete"] then return .false
  if item["gold"] == "" then return .true
  return item["labels"]~items < strokeSetsNeeded

/* A crop needing work that this account has not labelled or posted,
 * fewest labels first; .nil if none. */
::method pickOpen
  expose items
  use strict arg account
  best = .nil
  do item over items~allItems
    if \self~needsWork(item) then iterate
    if item["account"] = account then iterate
    labelled = .false
    do l over item["labels"]
      if l["account"] = account then labelled = .true
    end
    if labelled then iterate
    if best == .nil then best = item
    else if item["labels"]~items < best["labels"]~items then best = item
  end
  return best

::method pickGold
  expose items entropy
  use strict arg account
  golds = .array~new
  do item over items~allItems
    if item["gold"] \== "" then if item["account"] \= account then if item["labels"]~items > 0 then golds~append(item)
  end
  if golds~items = 0 then return .nil
  return golds[entropy~below(golds~items)]

/* Record a geometry-passed label. Unknown text: two accounts agreeing make
 * it gold. Known text (or once gold): the crop is complete when it holds
 * strokeSetsNeeded passing stroke sets; the training sample is written then.
 * Returns .true when this label made the text gold. */
::method label
  expose root log strokeSetsNeeded
  use strict arg itemId, account, model, crop
  item = self~item(itemId)
  if item == .nil then return .false
  if \self~needsWork(item) then return .false
  l = .directory~new
  l["account"] = account
  l["model"] = model
  l["text"] = crop["text"]~space
  l["crop"] = crop
  item["labels"]~append(l)
  agreed = .false
  if item["gold"] == "" then do
    do other over item["labels"]
      if other == l then iterate
      if other["account"] = account then iterate
      if other["text"] == l["text"] then do
        item["gold"] = l["text"]
        agreed = .true
        log~info(self, "label", "crop" itemId "agreed by" other["model"] "and" model ": '" || l["text"] || "' -> gold")
        leave
      end
    end
  end
  if item["gold"] \== "" then do
    matching = .array~new
    do one over item["labels"]
      if one["text"] == item["gold"] then matching~append(one)
    end
    if matching~items >= strokeSetsNeeded then do
      item["complete"] = .true
      self~writeSample(item, matching)
      log~info(self, "label", "crop" itemId "complete:" matching~items "stroke sets (" || item["source"] || ")")
    end
  end
  return agreed

::method writeSample
  expose root
  use strict arg item, labelSets
  nl = "0a"x
  models = .array~new
  do one over labelSets
    models~append(one["model"])
  end
  t = "# oorexx_captcha glyph-stroke sample. Architecture: Tom Dyer. Format and checks: Claude (Opus 5.5)." || nl
  t ||= "# Text from: " || item["source"] || "; strokes by: " || models~makeString("L", ", ") || nl
  if item["note"] \= "" then t ||= "# Source: " || item["note"] || nl
  t ||= "IMAGE" item["id"] || ".pgm" item["raster"]~width item["raster"]~height || nl
  t ||= "TEXT" item["gold"] || nl
  do labelSet over labelSets
    t ||= "SOURCE" labelSet["model"] || nl
    do g over labelSet["crop"]["glyphs"]
      b = g["box"]
      t ||= "GLYPH" g["char"] b[1] b[2] b[3] b[4] || nl
      do s over g["strokes"]
        pairs = .array~new
        do p over s["points"]
          pairs~append(p[1] || "," || p[2])
        end
        t ||= "STROKE" s["width"] pairs~makeString("L", " ") || nl
      end
    end
  end
  s = .stream~new(root || "/" || item["id"] || ".sample.txt")
  s~open("write replace")
  s~charout(t)
  s~close
  return .true

/* .true when every listed crop is complete. */
::method allComplete
  expose items
  use strict arg itemIds
  do id over itemIds
    item = items[id]
    if item \== .nil then if \item["complete"] then return .false
  end
  return .true

/* Drop finished crops from memory (their samples and crop images stay). */
::method forget
  expose items
  use strict arg itemIds
  do id over itemIds
    items~remove(id)
  end
  return .true

::method openCount
  use strict arg account = ""
  n = 0
  do item over self~items
    if \self~needsWork(item) then iterate
    if item["account"] = account then iterate
    labelled = .false
    do l over item["labels"]
      if l["account"] = account then labelled = .true
    end
    if \labelled then n += 1
  end
  return n

::method items
  expose items
  return items~allItems

::method goldCount
  expose items
  n = 0
  do item over items~allItems
    if item["gold"] \== "" then n += 1
  end
  return n


/* ------------------------------------------------------------------ */
/* Task family: one open crop, plus one gold crop when any exist. */
::class CaptchaStrokeFamily public
::constant module_version "0.1-dev13"
::constant module_lastChanged "2026-12-14"

::method init
  expose desk
  use strict arg desk

::method familyId
  return "strokes"

::method describe
  return "glyph-stroke tracing of text crops for OCR training material"

::method generate
  expose desk
  use strict arg stream, tag, task
  /* a task always carries real work: an open crop; gold is only the check */
  open = desk~pickOpen(task~account)
  if open == .nil then return .nil
  /* a known-text crop checks itself; an unknown one is paired with gold */
  gold = .nil
  if open["gold"] == "" then gold = desk~pickGold(task~account)
  crops = .array~new
  if open \== .nil then crops~append(open)
  if gold \== .nil then crops~append(gold)
  /* gold position is not given away */
  if crops~items = 2 then if stream~below(2) = 2 then crops = .array~of(crops[2], crops[1])
  task~kind = "strokes"
  task~strokeCrops = crops
  nl = "0a"x
  s = "Trace the text in" crops~items "image crop(s) for OCR training (ChatGPT's glyph-stroke SLAM)." || nl
  do n = 1 to crops~items
    s ||= "Crop" n || ": GET /captcha/material/crop.gif?task=" || task~taskId || "&n=" || n "(" || crops[n]["raster"]~width || " x" crops[n]["raster"]~height "px)" || nl
    if crops[n]["source"] = "text layer" then s ||= "  Its text (from the document's text layer): " || crops[n]["gold"] || nl
  end
  s ||= "Reply as plain text, for each crop:" || nl
  s ||= "  CROP n" || nl
  s ||= "  TEXT the words exactly as written (case, punctuation)" || nl
  s ||= "  GLYPH c x0 y0 x1 y1        one per non-space character, in reading order; box in crop pixels, origin top left" || nl
  s ||= "  STROKE w x,y x,y ...        the pen's centreline as a polyline, pen width w px; as many STROKE lines as the glyph needs" || nl
  s ||= "Checked by machine: the strokes drawn at their width must cover at least 90% of the ink (within 1 px)," || nl
  s ||= "at least 85% of the drawn pen must land on ink, and each glyph's own strokes must cover 75% of the ink in its box." || nl
  s ||= "Trace pen strokes as polylines: at most 16 STROKE lines per glyph (pixel fragments are refused)." || nl
  s ||= "Text is trusted when independent agents agree; a crop already agreed must match its agreed text." || nl
  task~spec = s
  return task
