/* RsScreenWords.cls - what 5250 and 3270 screens have in common for a reader: how a field is called, and what typing does to it.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026. */
/* a field is called by the words before it in its line; a column of a list by the words above it.  plain: the lines, with "00"x where fields are */
::routine rsFieldName public
  use strict arg plain, row, column
  l = plain[row]~left(column - 1); p = l~lastPos("00"x); if p > 0 then l = l~substr(p + 1); l = l~translate(" ", ".:_")~space
  if l \== "" then return l
  do r = row - 1 to 1 by -1
    above = plain[r]; if above~strip == "" | above~substr(column, 1) == "00"x then iterate
    p = column; if above~substr(p, 1) == " " then if above~substr(p + 1, 1) \== " " then p += 1; else iterate
    b = above~left(p)~lastPos("  ") + 1; e = above~pos("  ", p); if e = 0 then e = above~length + 1; w = above~substr(b, e - b)~translate(" ", "00"x || ".:_")~space
    if w \== "" then return w
  end
  return "the field in line" row
/* a terminal writes over what is there: the rest stays, as it does for the reader */
::routine rsTypeOver public
  use strict arg was, text
  if text~length >= was~length then return text
  return (text || was~substr(text~length + 1))~strip("T")
/* the sentence of a step that is the same on both */
::routine rsTypeSentence public
  use strict arg s, erase
  below = ""; if s["near"] \== "" then below = "Below """s["near"]""", "
  if s["verb"] == "erase" then t = "put the cursor at the start of **"s["label"]"** and press **"erase"**, so that it is empty."
  else if s["secret"] \== .nil then t = "type your password in **"s["label"]"**."
  else t = "type `"s["value"]"` in **"s["label"]"**."
  if below == "" then return t~left(1)~upper || t~substr(2); return below || t
