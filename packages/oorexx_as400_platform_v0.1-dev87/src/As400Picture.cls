/* As400Picture.cls - what stands on the 5250 as a picture (SVG): the cells of the terminal, and how the DDS wants them shown.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Nothing is drawn that is not on the screen. */
::requires "As400Core.cls"

::class As400Picture public inherit As400Module
::constant W 10
::constant H 21
::method of class                          /* a session -> SVG text; caption stands under the glass, not on it */
  use strict arg session, caption = ""
  lines = session~screen; marks = session~marks; w = self~W; h = self~H
  high = 24 * h + 40; if caption \== "" then high += 26
  o = .array~of('<svg xmlns="http://www.w3.org/2000/svg" width="'80 * w + 40'" height="'high'" viewBox="0 0' 80 * w + 40 high'">', '<rect width="100%" height="100%" fill="#1b1d1f"/>', '<rect x="8" y="8" width="'80 * w + 24'" height="'24 * h + 24'" rx="10" fill="#050a06"/>', '<g font-family="DejaVu Sans Mono, Menlo, Consolas, monospace" font-size="16" fill="#35d068" xml:space="preserve">')
  grid = .array~new; do i = 1 to 24; grid[i] = copies("n", 80); end
  do m over marks                          /* row, column, cells, input or not, bright or not */
    r = m[1]; c = m[2]
    do k = 1 to m[3]
      if c > 80 then do; c = 1; r += 1; end; if r > 24 then leave
      code = "n"; if m[5] then code = "h"; if m[4] then code = "i"
      grid[r] = grid[r]~overlay(code, c)
      if m[4] & lines[r]~substr(c, 1) == "_" then lines[r] = lines[r]~overlay(" ", c)      /* session~screen marks empty input cells so */
      c += 1
    end
  end
  do r = 1 to 24
    t = lines[r]~translate(" ", "00"x)~left(80); g = grid[r]; at = 1; y = 20 + r * h - 6
    do while at <= 80
      k = g~substr(at, 1); e = g~verify(k, "N", at); if e = 0 then e = 81
      s = t~substr(at, e - at); x = 20 + (at - 1) * w
      if k == "i" then o~append('<path d="M' || x y + 4'H' || x + (e - at) * w'" stroke="#35d068" stroke-width="1"/>')
      p = s~verify(" ")
      if p > 0 then do
        s = s~strip("T")~substr(p); a = ""; if k == "h" then a = ' fill="#f2f7f3"'
        o~append('<text x="' || x + (p - 1) * w'" y="'y'" textLength="'s~length * w'"'a'>'s~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(" ", "&#160;")'</text>')
      end
      at = e
    end
  end
  o~append("</g>")
  if caption \== "" then o~append('<text x="20" y="'high - 12'" font-family="DejaVu Sans, sans-serif" font-size="14" fill="#c9d1cb">'caption~changeStr("&", "&amp;")~changeStr("<", "&lt;")'</text>')
  o~append("</svg>")
  return o~makeString("L", "0A"x)
