/* DeskTheme.cls -- Cornerman desktop: colours, type and the drawing the views share. The tokens are Teach's own
 * (cm.css), so the two apps are plainly one family. Colour means something: green passed, amber needs your yes,
 * plum "never go here"; blue is the one main action. Nothing is said by colour alone.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "OodSurface.cls"
::class DeskTheme public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::method c class                          -- a colour by name, as a COLORREF
  expose table
  use strict arg name
  if \var("TABLE") then do
    table = .stringTable~new
    do l over .resources["COLOURS"]
      parse var l n r g b .
      table[n] = .OodGfx~rgb(x2d(r), x2d(g), x2d(b))
    end
  end
  return table[name]
::method uiFont class                     -- CORNERMAN_FONT, else a plain one the platform is likely to have
  set = value("CORNERMAN_FONT", , "ENVIRONMENT")
  if set \== "" then return set
  if .RexxInfo~platform~caselessPos("WINDOWS") > 0 then return "Segoe UI"
  return "Inter"
::method fonts class                      -- the font keys on a surface's cache
  use strict arg cache
  windows = .RexxInfo~platform~caselessPos("WINDOWS") > 0
  ui = self~uiFont; mono = "DejaVu Sans Mono"
  if windows then mono = "Consolas"
  cache~defineFont("BODY", ui, 10)
  cache~defineFont("STRONG", ui, 10, .true)
  cache~defineFont("SMALL", ui, 9)
  cache~defineFont("SMALLB", ui, 9, .true)
  cache~defineFont("H1", ui, 19, .true)
  cache~defineFont("H2", ui, 12, .true)
  cache~defineFont("MONO", mono, 9)
  cache~defineFont("NORMAL", ui, 10)
/* a filled box with round corners; an edge in its own colour when one is given */
::method box class
  use strict arg g, x, y, w, h, r, fill, edge = .nil
  if edge \== .nil then do
    self~box(g, x, y, w, h, r, edge)
    self~box(g, x + 1, y + 1, w - 2, h - 2, r - 1, fill)
    return
  end
  x = trunc(x); y = trunc(y); w = trunc(w); h = trunc(h)
  if w <= 0 | h <= 0 then return
  r = min(r, w % 2, h % 2)
  if r > 1 then do
    d = 2 * r
    g~ellipse(x, y, d, d, fill, fill);         g~ellipse(x + w - d - 1, y, d, d, fill, fill)
    g~ellipse(x, y + h - d - 1, d, d, fill, fill); g~ellipse(x + w - d - 1, y + h - d - 1, d, d, fill, fill)
  end
  g~fill(x + r, y, w - 2 * r, h, fill)
  g~fill(x, y + r, w, h - 2 * r, fill)
/* the mark: a corner of the ring, a post with three ropes running from it */
::method mark class
  use strict arg g, x, y, s, post, rope
  u = s / 24
  do i = 0 to 2
    yy = y + (6 + 6 * i) * u
    g~line(x + 5 * u, yy, x + 23 * u, yy - 4 * u, rope, max(1, trunc(1.6 * u)))
  end
  g~fill(x + 2 * u, y + 1 * u, 5 * u, 22 * u, post)
::resource COLOURS
ground EE F1 F3
paper FF FF FF
sunk E3 E8 EC
line CD D5 DC
ink 1E 25 2B
soft 5D 68 72
steel 2F 6A 99
steelpale E4 EE F6
onsteel FF FF FF
green 2F 7D 4A
greenpale E6 F2 EA
amber 8A 58 00
amberpale FB F1 DC
plum A3 43 7A
plumpale F8 E9 F1
red B3 2A 22
redpale FB E9 E7
rail 20 26 2C
rail2 31 3A 43
railink DD E3 E8
railsoft 98 A3 AD
railsteel 84 AB CC
::END
