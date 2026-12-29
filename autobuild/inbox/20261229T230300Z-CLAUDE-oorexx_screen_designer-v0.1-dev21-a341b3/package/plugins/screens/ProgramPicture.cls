/* ProgramPicture.cls -- the pictures of a program at work: CALL 'GDDM' goes to
   Gddm400, and what that sends goes to a 5292 Model 2 of its own.
   An engine takes it as machine~environment~graphics (oorexx_asm_machine dev36
   and later); ScreenWorkstation gives it, and shows it while ASREAD waits.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The 5292: Terminal Machine. */
::requires "ScreenModel.cls"
::requires "Gddm400.cls"

::class ProgramPicture public subclass Gddm400
::attribute words get                      -- .Array of the texts drawn since the page was cleared last
::method init
  expose station model words
  use strict arg machine
  model = machine~findClass("PresentationSpace5250")~new
  station = machine~findClass("Station5292")~new(machine~findClass("DataStream5250Machine")~new(model, machine~findClass("CodePage037")~new))
  words = .array~new
  self~init:super(machine, station)
::method can class                         -- has this Terminal Machine a 5292?  (candidate24 and later)
  use strict arg machine
  return machine~findClass("Station5292") \== .nil
::method call
  expose words
  use strict arg name, args = (.array~new)
  back = self~call:super(name, args)
  select case name~strip~upper
    when "FSINIT", "GSCLR", "FSPCLR" then words = .array~new
    when "GSCHAR" then words~append(args[4]~left(min(args[3], args[4]~length))~strip)
    when "GSCHAP" then words~append(args[2]~left(min(args[1], args[2]~length))~strip)
    otherwise nop
  end
  return back
::method record                            -- as a screen that waits: it has a name and no fields
  return .ScreenRecord~new("GDDM")
::method textLines                          -- the 24 lines of characters
  expose model
  out = .array~new
  do i = 1 to 24; out~append(model~readLinearText(i, 1, 80)~translate(" ", "00"x)); end
  return out
::method svg                               -- the screen is 1 by .529663 on IBM's glass
  expose station
  return station~picture~svg(self~textLines, 2, "#f2f7f3")~changeStr('height="576"', 'height="508" preserveAspectRatio="none"')
::method sketch                            -- 24 lines of 80 for a place that has only text: each character is four quarters, 3 by 6 pels
  expose station
  quarter = .array~of(" ", "▘", "▝", "▀", "▖", "▌", "▞", "▛", "▗", "▚", "▐", "▜", "▄", "▙", "▟", "█")
  text = self~textLines; out = .array~new
  do i = 1 to 24
    half = .array~new
    do h = 0 to 1                                                        -- 480 pels -> 160 quarters: is any of the 18 lit?
      top = 287 - (i - 1) * 12 - h * 6; lit = copies("0", 160)
      do y = top to top - 5 by -1
        r = station~picture~row(y); p = r~verify("0")
        do while p > 0
          q = (p - 1) % 3; lit = lit~overlay("1", q + 1)
          p = q * 3 + 4; if p > 480 then leave
          p = r~verify("0", , p)
        end
      end
      half[h + 1] = lit
    end
    l = ""
    do c = 1 to 80
      ch = text[i]~substr(c, 1)
      if ch \== " " then do; l = l || ch; iterate; end
      n = half[1]~substr(2 * c - 1, 1) + 2 * half[1]~substr(2 * c, 1) + 4 * half[2]~substr(2 * c - 1, 1) + 8 * half[2]~substr(2 * c, 1)
      l = l || quarter[n + 1]
    end
    out~append(l)
  end
  return out
