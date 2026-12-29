/* As400Graphics.cls - the graphics of a job: CALL 'GDDM' goes to Gddm400 of the screen designer, and what that sends goes
 * through here to the display.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), lane screen-designer.  The 5292 is the
 * Terminal Machine's (ChatGPT and Claude).
 * Everything is shown first on a 5292 of our own: what that refuses is not sent. */
::requires "As400Core.cls"
::requires "Gddm400.cls"

::class As400GraphicsPort public inherit As400Module
::attribute shown get                      /* is there a picture on the display? */
::method init
  expose terminal model own writes shown
  use strict arg terminal
  writes = .array~new; shown = .false; model = terminal~findClass("PresentationSpace5250")~new
  own = terminal~findClass("Station5292")~new(terminal~findClass("DataStream5250Machine")~new(model, terminal~findClass("CodePage037")~new))
::method routines                          /* for one program: GDDM as FSINIT expects it */
  expose terminal
  return .Gddm400~new(terminal, self)
::method consume                           /* one write of the data stream -> "", or why the 5292 refuses it */
  expose own writes shown
  use strict arg s
  graphic = s~left(2) == "0411"x & (s~substr(5, 1) == "FF"x | own~picture~graphics)
  why = own~consume(s); if why \== "" then return why
  if graphic then shown = .true
  writes~append(.array~of(word("TEXT GRAPHIC", 1 + graphic), s))
  return ""
::method take                              /* .Array of .Array(TEXT or GRAPHIC, bytes), and they are gone from here */
  expose writes
  w = writes; writes = .array~new; return w
::method dark                              /* before a screen of text comes: the picture goes */
  expose terminal shown
  if \shown then return
  pen = terminal~findClass("Pen5292")~new; pen~background(0)~off
  do s over pen~streams; why = self~consume(s); end
  shown = .false
::method lines                             /* the 24 lines of characters over the picture */
  expose model
  o = .array~new; do i = 1 to 24; o~append(model~readLinearText(i, 1, 80)); end; return o
::method svg
  expose own
  return own~picture~svg(self~lines, 2, "#f2f7f3")~changeStr('height="576"', 'height="508" preserveAspectRatio="none"')      /* the screen is 1 by .529663 */
