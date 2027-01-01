/* Plan42EmitRpg3.cls -- write a Plan42 construction as an RPG III program
 * with a display file (DDS), for an AS/400.
 *
 * One thing with actions becomes one screen: its number fields, one input
 * field for each value an action is given, one function key for each
 * action, and one message for each rule.  A limit on a value becomes the
 * field's length and decimal positions, its RANGE at the display, and its
 * edit code.  Every line is laid out by column; nothing is typed free.
 *
 * The derived test drives the screen on AlchemyOS4 (oorexx_as400_platform),
 * used as it is.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), plan42-harvest chat,
 * 29 Dec 2026.
 */

::class P42EmitRpg3 public subclass P42Emitter

::method language
  return "rpg3"

/* dev45: "order" and "order line" begin with the same letters, and a name here
   has room for few: the second is made from both its words, ORLINE */
::method apart
  use arg name, c
  if name~words < 2 then return name
  do other over c~classes
    if other~name \== name & other~name~space(0)~left(4) == name~space(0)~left(4) then return name~word(1)~left(2)~strip || name~word(name~words)
  end
  return name

/* an RPG III name: capitals, letters and digits, 6 at most, not used yet */
::method short
  expose taken
  use arg name, most = 6
  compact = name~upper~space(0)~translate("", "_")~space(0)
  try = compact~left(most)~strip
  n = 1
  do while taken~hasIndex(try)
    n = n + 1
    try = compact~left(most - n~length)~strip || n
  end
  taken[try] = name
  return try

/* a new set of names, for the objects of one list */
::method freshNames
  expose taken
  taken = .directory~new

::method reserve
  expose taken
  use arg word
  taken[word] = word

/* digits before the point that a value's limits need */
::method wholeDigits
  use arg v
  low = v~low~abs~trunc
  high = v~high~abs~trunc
  return max(low~length, high~length)

/* one DDS line, by position */
::method dds
  use arg ind, type, name, length, decimals, usage, row, col, keywords
  line = "     A"
  if ind == "" then line = line || " "~copies(10)
  else line = line || "  " || ind~right(2, "0") || " "~copies(6)
  line = line || type~left(1) || " " || name~left(10) || " "
  kind = " "
  if length \== "" & decimals == "" then kind = "A"
  line = line || length~right(5) || kind || decimals~right(2) || usage~left(1)
  line = line || row~right(3) || col~right(3) || keywords
  return line~strip("T")

/* a constant that may be longer than the keyword area: carried on with - */
::method constant
  use arg lines, ind, row, col, text
  quoted = "'" || text~changestr("'", "''") || "'"
  first = .true
  do while quoted~length > 36
    part = quoted~left(35) || "-"
    quoted = quoted~substr(36)
    if first then lines~append(self~dds(ind, "", "", "", "", "", row, col, part))
    else lines~append(self~dds("", "", "", "", "", "", "", "", part))
    first = .false
  end
  if first then lines~append(self~dds(ind, "", "", "", "", "", row, col, quoted))
  else lines~append(self~dds("", "", "", "", "", "", "", "", quoted))

/* one RPG III calculation line, by position */
::method calc
  use arg factor1, opcode, factor2, result = "", length = "", decimals = "", indicators = "", half = " "
  line = "     C" || " "~copies(11) || factor1~left(10) || opcode~left(5) || factor2~left(10) || result~left(6)
  line = line || length~right(3) || decimals~left(1) || half~left(1) || indicators
  return line~strip("T")

::method sentence
  use arg text
  return text~left(1)~upper || text~substr(2)

::method emit
  expose taken work vias
  use arg c
  out = .array~new
  ranges = .directory~new
  do v over c~values
    ranges[v~name] = v
  end
  do cls over c~classes
    /* a kind of thing has no screen of its own: it is a field on the screen of the thing it was made from */
    if cls~base \== "" then iterate
    kinds = .array~new
    do k over c~classes
      if k~parent == cls then kinds~append(k)
    end
    screenActions = .array~new
    do act over cls~actions
      if \act~composite then do
        if act~effects~items > 0 then do
          if screenActions~items < 6 then screenActions~append(act)
        end
      end
    end
    /* an action that only a kind has gets a key too */
    ownerOf = .directory~new
    do k over kinds
      do act over k~actions
        if act~override == .true | act~composite then iterate
        if screenActions~items < 6 then do
          screenActions~append(act)
          ownerOf[act~name] = k
        end
      end
    end
    if screenActions~items == 0 then iterate
    do act over cls~actions
      if act~composite then self~notes~append("'"act~name"' of '"cls~name"' is an action on two things: the screen holds one thing, so it is not in the RPG III program.")
    end

    taken = .directory~new
    do word over .array~of("WORK", "MSG", "KIND", "FEE", "TODAY", "DUE", "CW", "CT")
      taken[word] = word
    end
    library = "P42"
    if cls~package \== "" then library = cls~package~upper~space(0)~left(10)~strip
    base = self~short(self~apart(cls~name, c), 6)
    program = base
    display = base"D"
    format = base"R"

    /* the fields on the screen: name, digits, decimal positions, usage, row */
    shown = .array~new
    names = .directory~new
    left = .array~new
    row = 3
    do f over cls~fields
      if f~ofCls \== .nil then do
        row = self~backing(f, shown, names, ranges, row, taken)
        iterate
      end
      if \self~numeric(f~type) then do
        left~append(f~name)
        iterate
      end
      row = row + 1
      shown~append(self~place(f~name, self~short(f~name), ranges, f~type, "O", row))
      names[f~name] = shown~lastItem
      if f~initial == .nil then shown~lastItem~usage = "B"
      shown~lastItem~initial = f~initial
    end
    row = row + 1
    do act over screenActions
      do a over act~args
        if names~hasIndex(a~name) then iterate
        row = row + 1
        shown~append(self~place(a~name, self~short(a~name), ranges, a~type, "B", row))
        names[a~name] = shown~lastItem
        shown~lastItem~initial = .nil
      end
    end

    /* a fee is shown, and so is the value of a named thing that an action here changes */
    do act over screenActions
      if act~fee \== .nil & \names~hasIndex("fee") then do
        row = row + 1
        shown~append(self~place(act~fee~field, "FEE", ranges, "double", "O", row))
        shown~lastItem~name = "fee"
        shown~lastItem~initial = 0
        shown~lastItem~signed = .false
        names["fee"] = shown~lastItem
      end
      do e over act~effects
        if e~thing == .nil | e~thing == "" then iterate
        key = e~thing"."e~field
        if names~hasIndex(key) then iterate
        row = row + 1
        shown~append(self~place(e~field, self~short(e~thing), ranges, "double", "O", row))
        shown~lastItem~name = e~thing
        shown~lastItem~initial = 0
        names[key] = shown~lastItem
      end
    end

    /* the values worked out from other values: shown, and worked out before each showing */
    worked = .array~new
    do comp over cls~computed
      worked~append(comp)
    end
    do k over kinds
      do comp over k~computed
        worked~append(comp)
      end
    end
    do comp over worked
      row = row + 1
      shown~append(self~place(comp~name, self~short(comp~name), ranges, "double", "O", row))
      shown~lastItem~initial = 0
      if \ranges~hasIndex(comp~name) then shown~lastItem~decimals = comp~places
      names[comp~name] = shown~lastItem
    end

    /* the kinds: their own number fields, the other things they change, and the field for the kind */
    kindRow = 0
    letters = .directory~new
    if kinds~items > 0 then do
      do k over kinds
        do f over k~fields
          if f~ofCls \== .nil then do
            row = self~backing(f, shown, names, ranges, row, taken)
            iterate
          end
          if \self~numeric(f~type) then do
            left~append(f~name)
            iterate
          end
          row = row + 1
          shown~append(self~place(f~name, self~short(f~name), ranges, f~type, "O", row))
          names[f~name] = shown~lastItem
          if f~initial == .nil then shown~lastItem~usage = "B"
          shown~lastItem~initial = f~initial
        end
        do act over k~actions
          do e over act~effects
            if e~thing == .nil | e~thing == "" then iterate
            key = e~thing"."e~field
            if names~hasIndex(key) then iterate
            row = row + 1
            shown~append(self~place(e~field, self~short(e~thing), ranges, "double", "O", row))
            shown~lastItem~name = e~thing
            shown~lastItem~initial = 0
            names[key] = shown~lastItem
          end
        end
      end
      /* an action with a date: the day is typed, and what is due is worked out */
      do k over kinds
        do act over k~actions
          if act~cond == .nil | names~hasIndex("today") then iterate
          row = row + 1
          shown~append(self~place("today", "TODAY", ranges, "date", "B", row))
          shown~lastItem~initial = 0
          names["today"] = shown~lastItem
          due = self~place(act~cond~operand, "DUE", ranges, "double", "O", 0)
          names["due"] = due
        end
      end
      row = row + 1
      kindRow = row
      letters[cls~name] = cls~name~left(1)~upper
      do k over kinds
        letters[k~name] = k~name~left(1)~upper
      end
    end

    /* one message and one indicator for each rule text */
    messages = .array~new
    indicatorOf = .directory~new
    next = 40
    checked = .array~new
    do act over screenActions
      checked~append(act)
    end
    do k over kinds
      do act over k~actions
        checked~append(act)
      end
    end
    do act over checked
      do chk over act~checks
        /* dev28: the places are the display field's own; it refuses more */
        if chk~kind == "places" then iterate
        if \indicatorOf~hasIndex(chk~text) then do
          next = next + 1
          indicatorOf[chk~text] = next
          messages~append(chk~text)
        end
      end
    end
    vias = .directory~new
    do act over checked
      do e over act~effects
        if e~thing == .nil | e~thing == "" then iterate
        key = e~thing"."e~field
        if \vias~hasIndex(key) then do
          th = self~thingNamed(c, e~thing)
          via = .nil
          if th \== .nil then via = self~viaAction(th, e~field)
          if via \== .nil then vias[key] = via
        end
        if \vias~hasIndex(key) then iterate
        do chk over vias[key]~checks
          if "least argrange limit"~wordPos(chk~kind) == 0 then do
            self~notes~append("A rule of '"e~thing"' is not checked in RPG III: '"chk~text"'.")
            iterate
          end
          text = e~thing":" chk~text
          if \indicatorOf~hasIndex(text) then do
            next = next + 1
            indicatorOf[text] = next
            messages~append(text)
          end
        end
      end
    end
    do act over screenActions
      if ownerOf~hasIndex(act~name) then do
        text = self~onlyText(ownerOf[act~name], act)
        next = next + 1
        indicatorOf[text] = next
        messages~append(text)
      end
    end

    /* ---- the places: what the author said about the screen, then the rest */
    said = .array~new
    do lf over cls~layout
      said~append(lf)
    end
    do k over kinds
      do lf over k~layout
        said~append(lf)
      end
    end
    kindRow = self~layout(shown, said, kindRow)
    title = self~sentence(cls~name)
    do lf over said
      if lf~what == "title" then title = lf~text
    end

    /* ---- the display file */
    D = .array~new
    D~append("     A*" self~header)
    D~append("     A* Display file" display "for" self~pascal(cls~name)": record format" format".")
    do name over left
      D~append("     A* '"name"' is not on the screen: what it is was not said.")
    end
    D~append(self~dds("", "", "", "", "", "", "", "", "DSPSIZ(24 80 *DS3)"))
    D~append(self~dds("", "R", format, "", "", "", "", "", ""))
    D~append(self~dds("", "", "", "", "", "", "", "", "CA03(03 'Exit')"))
    key = 5
    keyOf = .directory~new
    do act over screenActions
      key = key + 1
      keyOf[act~name] = key
      D~append(self~dds("", "", "", "", "", "", "", "", "CF"key~right(2, "0")"("key~right(2, "0") "'"self~sentence(act~phrase)~left(20)~strip"')"))
    end
    self~constant(D, "", 1, max(2, (80 - title~length) % 2), title)
    do s over shown
      self~constant(D, "", s~row, s~labelCol, s~label)
      edit = "EDTCDE(1)"
      if s~signed then edit = "EDTCDE(J)"
      if s~isDate == .true then edit = "EDTCDE(3)"
      D~append(self~dds("", "", s~short, s~digits, s~decimals, s~usage, s~row, s~col, edit))
      if s~usage == "B" then do
        if s~hasRange then D~append(self~dds("", "", "", "", "", "", "", "", "RANGE("s~low~format(, s~decimals)~strip s~high~format(, s~decimals)~strip")"))
      end
    end
    if kindRow > 0 then do
      self~constant(D, "", kindRow, 5, "Kind:")
      all = "'"letters[cls~name]"'"
      legend = letters[cls~name]"="self~sentence(cls~name)
      do k over kinds
        all = all "'"letters[k~name]"'"
        legend = legend"  "letters[k~name]"="self~sentence(k~name)
      end
      D~append(self~dds("", "", "KIND", 1, "", "B", kindRow, 24, "VALUES("all")"))
      legendRow = kindRow
      line = ""
      do entry over legend~makeArray("  ")
        if line \== "" & (line"  "entry)~length > 50 then do
          self~constant(D, "", legendRow, 28, line)
          legendRow = legendRow + 1
          line = ""
        end
        if line == "" then line = entry
        else line = line"  "entry
      end
      if line \== "" then self~constant(D, "", legendRow, 28, line)
    end
    do text over messages
      self~constant(D, indicatorOf[text], 22, 2, self~sentence(text))
    end
    /* dev26: a choice is kept as its number; the screen shows the word beside it */
    worded = .array~new
    do s over shown
      if \c~choices~hasIndex(s~name) then iterate
      at = s~col + s~digits + 2
      longest = 0
      do word over c~choices[s~name]
        longest = max(longest, word~length)
      end
      taken42 = .false
      do o over shown
        if o~row == s~row & o~col > s~col & o~labelCol <= at + longest then taken42 = .true
      end
      if taken42 | at + longest > 79 | next + c~choices[s~name]~items > 99 then do
        self~notes~append("'"s~name"': no room to show its words; the screen shows the number.")
        iterate
      end
      do n = 1 to c~choices[s~name]~items
        next = next + 1
        self~constant(D, next, s~row, at, c~choices[s~name][n])
        entry = .directory~new
        entry~field = s~short
        entry~value = n
        entry~ind = next
        entry~name = s~name
        entry~row = s~row
        entry~word = c~choices[s~name][n]
        worded~append(entry)
      end
    end
    self~constant(D, "", 24, 2, "F3=Exit")
    col = 12
    do act over screenActions
      label = "F"keyOf[act~name]"="self~sentence(act~phrase)
      if col + label~length > 79 then leave
      self~constant(D, "", 24, col, label)
      col = col + label~length + 2
    end
    out~append(self~file(library"/"display".dspf", D))

    /* ---- the RPG III program */
    R = .array~new
    R~append("      *" self~header)
    R~append("      * Program" program": the screen" display "for" self~pascal(cls~name)", RPG III.")
    R~append("     F" || display~left(8) || "CF  E" || " "~copies(20) || "WORKSTN")
    do s over shown
      if s~initial \== .nil then R~append(self~calc("", "Z-ADD", s~initial, s~short))
      else do
        start = 0
        if s~hasRange then do
          if s~low > 0 | s~high < 0 then start = s~low
        end
        R~append(self~calc("", "Z-ADD", start, s~short))
      end
    end
    if kindRow > 0 then R~append(self~calc("", "MOVE", "'"letters[cls~name]"'", "KIND"))
    /* dev26: what changes by itself.  A new thing whose every value has a start is
       settled before the first showing; typed values are settled after EXFMT. */
    typed = .false
    do s over shown
      if s~usage == "B" & s~initial == .nil then typed = .true
    end
    if \typed then self~settle(R, cls, names)
    R~append(self~calc("*IN03", "DOWEQ", "'0'"))
    do comp over worked
      self~formula(R, comp, names)
    end
    do entry over worded
      R~append(self~calc("", "SETOF", "", "", "", "", entry~ind))
      R~append(self~calc(entry~field, "IFEQ", entry~value))
      R~append(self~calc("", "SETON", "", "", "", "", entry~ind))
      R~append(self~calc("", "END", ""))
    end
    R~append(self~calc("", "EXFMT", format))
    self~settle(R, cls, names)
    if names~hasIndex("fee") then R~append(self~calc("", "Z-ADD", 0, "FEE"))
    off = ""
    do text over messages
      off = off || indicatorOf[text]
      if off~length == 6 then do
        R~append(self~calc("", "SETOF", "", "", "", "", off))
        off = ""
      end
    end
    if off \== "" then R~append(self~calc("", "SETOF", "", "", "", "", off))
    work = 0
    do act over screenActions
      R~append("      * F"keyOf[act~name]":" act~phrase)
      R~append(self~calc("*IN"keyOf[act~name]~right(2, "0"), "IFEQ", "'1'"))
      if ownerOf~hasIndex(act~name) then do
        owner = ownerOf[act~name]
        R~append(self~calc("KIND", "IFEQ", "'"letters[owner~name]"'"))
        self~logic(R, act, names, indicatorOf)
        R~append(self~calc("", "ELSE", ""))
        R~append(self~calc("", "SETON", "", "", "", "", indicatorOf[self~onlyText(owner, act)]))
        R~append(self~calc("", "END", ""))
        R~append(self~calc("", "END", ""))
        iterate
      end
      overriding = .array~new
      do k over kinds
        do ka over k~actions
          if ka~override == .true & ka~line == act~line then overriding~append(.array~of(k, ka))
        end
      end
      do pair over overriding
        R~append(self~calc("KIND", "IFEQ", "'"letters[pair[1]~name]"'"))
        self~logic(R, pair[2], names, indicatorOf)
        R~append(self~calc("", "ELSE", ""))
      end
      self~logic(R, act, names, indicatorOf)
      do overriding~items
        R~append(self~calc("", "END", ""))
      end
      R~append(self~calc("", "END", ""))
    end
    self~settle(R, cls, names)
    R~append(self~calc("", "END", ""))
    R~append(self~calc("", "SETON", "", "", "", "", "LR"))
    out~append(self~file(library"/"program".rpg", R))

    /* ---- the test, on AlchemyOS4 */
    T = .array~new
    T~append("/* Test of" program "and" display "on AlchemyOS4:" self~header "*/")
    T~append("signal on syntax")
    T~append('root = SysTempFileName("/tmp/p42-os4-??????")')
    T~append("s = .As400System~new(root)")
    T~append('j = s~newJob("D", "QSECOFR")')
    T~append('made = s~attach(j, "'library'", "'library'")~toString')
    T~append('if made~pos("NOT created") > 0 | made~pos("'program' *PGM") == 0 then do')
    T~append("  say made")
    T~append('  say "FAIL the display file or the program is not created"')
    T~append("  exit 1")
    T~append("end")
    T~append('w = .As400Session~new(s, "DSP01")')
    T~append('ignore = w~send("USER=QSECOFR")')
    T~append('ignore = w~send("CMDLINE=CHGCURLIB' library'")')
    T~append("checks = 0")
    stale = .false
    do s over c~tests
      mine = (s~cls == cls)
      prefix = ""
      if \mine then do
        if s~cls~parent == cls then do
          mine = .true
          prefix = "KIND="letters[s~cls~name]"; "
        end
      end
      if \mine then iterate
      /* the screen holds one thing: a second thing, and an action on two things, are not tested here */
      if s~op == "both" | s~op == "bothRefused" then do
        stale = .true
        iterate
      end
      if s~var == "b" then iterate
      if s~op == "new" then stale = .false
      if stale then iterate
      select
        when s~op == "new" then do
          T~append('if w~state == "PROGRAM" then ignore = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' program'")')
          T~append('call check w~state == "PROGRAM", "the program is at its screen", w')
          if s~givens \== .nil then do
            typed = prefix
            given = .array~new
            do f over cls~fields
              given~append(f)
            end
            if s~cls \== cls then do f over s~cls~fields
              if f~initial == .nil then given~append(f)
            end
            do f over given
              if s~givens~hasIndex(f~name) & names~hasIndex(f~name) then typed = typed || names[f~name]~short"="s~givens[f~name]"; "
              if f~ofCls \== .nil then do g over f~ofCls~allFields
                key = g~name "of the" f~name
                if s~givens~hasIndex(key) & names~hasIndex(key) then typed = typed || names[key]~short"="s~givens[key]"; "
              end
            end
            if typed \== "" then T~append('ignore = w~send("'typed'ENTER")')
          end
        end
        when s~op == "call" then do
          day = ""
          if s~today \== .nil then day = "TODAY="s~today"; "
          T~append('answer = w~send("'prefix || day || self~given(s, names)'F'keyOf[s~act~name]'")')
          T~append('call check answer == "" & w~screen[22]~strip == "", "'s~act~phrase s~value 'is done", w')
        end
        when s~op == "refused" then do
          day = ""
          if s~today \== .nil then day = "TODAY="s~today"; "
          T~append('answer = w~send("'prefix || day || self~given(s, names)'F'keyOf[s~act~name]'")')
          T~append('call check answer \== "" | w~screen[22]~strip \== "", "'s~act~phrase s~value 'is refused", w')
        end
        when s~op == "thingBefore" then T~append('before = shown(w,' names[s~thing"."s~field]~row',' names[s~thing"."s~field]~col')')
        when s~op == "thingDelta" then T~append('call check shown(w,' names[s~thing"."s~field]~row',' names[s~thing"."s~field]~col') - before =' s~value', "'s~field 'of' s~thing 'went up by' s~value'", w')
        when s~op == "expect" then do
          T~append('call check shown(w,' names[s~field]~row',' names[s~field]~col') =' s~value', "'s~field 'is' s~value'", w')
          do entry over worded
            if entry~name == s~field & entry~value = s~value then T~append('call check w~screen['entry~row']~pos("'entry~word'") > 0, "the screen says' entry~word'", w')
          end
        end
        otherwise nop
      end
    end
    T~append("s~powerDown")
    T~append('say "PASS rpg3 on AlchemyOS4:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("syntax:")
    T~append('  say "condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append('  say condition("O")~message')
    T~append("  exit 9")
    T~append("")
    T~append("check: procedure expose checks")
    T~append("  use arg ok, what, w")
    T~append("  if \ok then do")
    T~append("    do line over w~screen")
    T~append('      if line~strip \== "" then say line')
    T~append("    end")
    T~append('    say "FAIL" what')
    T~append("    exit 1")
    T~append("  end")
    T~append("  checks = checks + 1")
    T~append("  return")
    T~append("")
    T~append("/* the number that stands in the field of a row */")
    T~append("shown: procedure")
    T~append("  use arg w, row, col")
    T~append('  text = w~screen[row]~substr(col)~word(1)~translate(" ", "_,")~space(0)')
    T~append('  if text~right(1) == "-" then text = "-" || text~left(text~length - 1)')
    T~append('  if text == "" then text = 0')
    T~append("  return text")
    T~append("")
    T~append('::requires "As400System.cls"')
    T~append('::requires "As400Session.cls"')
    out~append(self~file("test_"program~lower"_os4.rex", T))
    self~addRun("", "rexx test_"program~lower"_os4.rex")
    /* the Screen Designer's own reader as a second referee, where it is reachable */
    if self~designerReachable then do
      parse source . . me
      checker = filespec("location", me)"../bin/screen_check.rex"
      self~addRun("", "rexx" checker library"/"display".dspf")
    end
    else self~notes~append("The Screen Designer is not on REXX_PATH: the display file is not checked by its reader.")
  end
  .P42ListRpg3~new~emit(c, self, out)
  return out

/* dev26: the value typed with a function key, when the action takes one */
::method given
  use arg step, names
  if step~act~args~items == 0 then return ""
  field = names[step~act~args[1]~name]
  value = step~value
  /* a whole value is typed with the places the field has; one that does not fit
     is typed as it is, and the display refuses it */
  if datatype(value, "N") then do
    if value~format(, field~decimals) = value then value = value~format(, field~decimals)~strip
  end
  return field~short"="value"; "

/* dev26: each change by itself, as many times over as there are changes */
::method settle
  use arg R, cls, names
  if cls~autos == .nil then return
  do cls~autos~items
    do a over cls~autos
      if \names~hasIndex(a~field) | \names~hasIndex(a~target) then do
        self~notes~append("A change by itself of '"a~target"' is not in the RPG III program: it is not on the screen.")
        iterate
      end
      compare = "IFEQ"
      if a~op == "over" then compare = "IFGT"
      if a~op == "under" then compare = "IFLT"
      R~append(self~calc(names[a~field]~short, compare, a~value))
      R~append(self~calc("", "Z-ADD", a~tvalue, names[a~target]~short))
      R~append(self~calc("", "END", ""))
    end
  end

::method designerReachable
  path = value("REXX_PATH", , "ENVIRONMENT")
  do dir over path~makeArray(":")
    if SysFileExists(dir"/Dspf5250Target.cls") then return .true
  end
  return .false

/* The places on the screen.  First what the author said, in the order said;
   then every value nobody placed, in the order the engine met it.
     order   "The screen shows the X, the Y and the Z."
     under   "Put the X under the Y."   X comes straight after Y
     beside  "Put the X beside the Y."  X is on Y's line, in the right half
     label   "Call the X TEXT on the screen."
   A label that does not fit its place is cut, and the report says so: the
   Screen Designer's checker refuses a label that runs into its field. */
::method layout
  use arg shown, said, kindRow
  byName = .directory~new
  do s over shown
    byName[s~name] = s
    s~label = self~sentence(s~name)":"
    s~col = 24
    s~labelCol = 5
  end
  order = .array~new
  do s over shown
    order~append(s)
  end
  beside = .directory~new
  do lf over said
    select
      when lf~what == "order" then do
        first = .array~new
        do name over lf~names
          if byName~hasIndex(name) then do
            first~append(byName[name])
            order~removeItem(byName[name])
          end
          else self~notes~append("The screen cannot show '"name"': it is not a value of the screen.")
        end
        do s over order
          first~append(s)
        end
        order = first
      end
      when lf~what == "under" | lf~what == "beside" then do
        if \byName~hasIndex(lf~name) | \byName~hasIndex(lf~other) then do
          self~notes~append("Line" lf~line": '"lf~name"' or '"lf~other"' is not a value of the screen.")
          iterate
        end
        moved = byName[lf~name]
        order~removeItem(moved)
        if lf~what == "beside" then beside[lf~other] = moved
        else do
          at = order~index(byName[lf~other])
          if at == .nil then order~append(moved)
          else order~insert(moved, at)
        end
      end
      when lf~what == "label" then do
        if byName~hasIndex(lf~name) then byName[lf~name]~label = lf~text":"
        else self~notes~append("Line" lf~line": '"lf~name"' is not a value of the screen.")
      end
      otherwise nop
    end
  end
  /* one column of fields: the fields stand after the longest label.
     two columns: each half has room for a label of 18 letters */
  fieldCol = 24
  if beside~items == 0 then do s over order
    fieldCol = max(fieldCol, 5 + s~label~length + 1)
  end
  fieldCol = min(fieldCol, 60)
  room = fieldCol - 5 - 1
  row = 2
  do s over order
    row = row + 1
    s~row = row
    s~col = fieldCol
    s~labelCol = 5
    call fit s, room, self
    if beside~hasIndex(s~name) then do
      right = beside[s~name]
      right~row = row
      right~labelCol = 42
      right~col = 62
      call fit right, 19, self
    end
  end
  if row > 20 then self~notes~append("The screen has" row - 2 "lines of values; a screen of 24 lines has room for 18. Put values beside others.")
  if kindRow > 0 then return row + 1
  return 0

fit: procedure
  use arg s, room, emitter
  if s~label~length > room then do
    emitter~notes~append("The label '"s~label"' has no room on the screen; it is cut to '"s~label~left(room - 1)":'. Say a shorter one: Call the" s~name "TEXT on the screen.")
    s~label = s~label~left(room - 1)":"
  end
  return

/* a worked-out value: a wide work field takes each step in the order written,
   then the result is moved to the shown field, with half adjust unless the
   choice was "always down" */
::method formula
  use arg R, comp, names
  first = .true
  do part over comp~parts
    if part~kind == "number" then one = part~value
    else do
      key = part~name
      if part~via \== "" then key = part~name "of the" part~via
      if \names~hasIndex(key) then do
        self~notes~append("'"comp~name"' is not worked out in RPG III: '"key"' is not on the screen.")
        return
      end
      one = names[key]~short
    end
    target = "CW"
    if \first & part~percent \== "" then target = "CT"
    if part~percent \== "" then do
      if first then R~append(self~calc(one, "MULT", part~percent, "CW", 15, 5))
      else R~append(self~calc(one, "MULT", part~percent, "CT", 15, 5))
      R~append(self~calc(target, "DIV", 100, target))
      one = "CT"
    end
    select
      when first then do
        if part~percent == "" then R~append(self~calc("", "Z-ADD", one, "CW", 15, 5))
      end
      when part~op == "plus" then R~append(self~calc("CW", "ADD", one, "CW"))
      when part~op == "minus" then R~append(self~calc("CW", "SUB", one, "CW"))
      when part~op == "times" then R~append(self~calc("CW", "MULT", one, "CW"))
      otherwise R~append(self~calc("CW", "DIV", one, "CW"))
    end
    first = .false
  end
  half = "H"
  if comp~round == "down" then half = " "
  R~append(self~calc("", "Z-ADD", "CW", names[comp~name]~short, "", "", "", half))

/* the thing that backs this one has no screen of its own here: each of its
   number values is a field that is typed, under the name "X of the NAME" */
::method backing
  use arg f, shown, names, ranges, row, taken
  do g over f~ofCls~allFields
    if \self~numeric(g~type) then iterate
    row = row + 1
    shown~append(self~place(g~name, self~short(g~name), ranges, g~type, "B", row))
    shown~lastItem~initial = g~initial
    shown~lastItem~name = g~name "of" f~name
    names[g~name "of the" f~name] = shown~lastItem
  end
  return row

/* the message when a thing of another kind asks for an action that one kind has */
/* dev30: the list program uses the logic of an action on the fields of a record */
::method freshLogic
  expose work vias
  work = 0
  vias = .directory~new

::method onlyText
  use arg owner, act
  article = "a"
  if "aeiou"~pos(owner~name~left(1)~lower) > 0 then article = "an"
  return "only" article owner~name "permits" act~name~translate(" ", "_")"s"

/* what one action does: each check, then the changes */
::method logic
  expose work vias
  use arg R, act, names, indicatorOf
  depth = 0
  if act~cond \== .nil then do
    due = names["due"]
    R~append(self~calc("", "Z-ADD", 0, "DUE", due~digits, due~decimals))
    R~append(self~calc("TODAY", "IFLT", names[act~cond~date]~short))
    R~append(self~calc("", "Z-ADD", names[act~cond~operand]~short, "DUE"))
    R~append(self~calc("", "END", ""))
  end
  /* 3. a fee is shown only when it is taken */
  feed = (act~fee \== .nil)
  do chk over act~checks
    if chk~kind == "never" then feed = .false
  end
  if feed then do
    fee = act~fee
    given = names[fee~arg]~short
    do i = fee~bands~items to 1 by -1
      band = fee~bands[i]
      if i > 1 then R~append(self~calc(given, "IFGE", band~from))
      if band~rate = 0 then R~append(self~calc("", "Z-ADD", band~fixed, "FEE"))
      else do
        half = "H"
        if fee~round == "down" then half = " "
        R~append(self~calc(given, "MULT", band~rate, "FEE", "", "", "", half))
        if band~fixed \= 0 then R~append(self~calc("", "ADD", band~fixed, "FEE"))
      end
      if i > 1 then R~append(self~calc("", "ELSE", ""))
    end
    do fee~bands~items - 1
      R~append(self~calc("", "END", ""))
    end
  end
  do chk over act~checks
    if chk~kind == "places" then iterate
    ind = indicatorOf[chk~text]
    if chk~kind == "never" then do
      R~append(self~calc("", "SETON", "", "", "", "", ind))
      iterate
    end
    select
      when chk~kind == "state" then do
        /* dev26: what the thing must be like before the action; refused when it is not */
        compare = "IFNE"
        if chk~op == "not" then compare = "IFEQ"
        if chk~op == "over" then compare = "IFGT"
        if chk~op == "under" then compare = "IFLT"
        R~append(self~calc(names[chk~field]~short, compare, chk~value))
        depth = depth + 1
      end
      when chk~kind == "least" then do
        R~append(self~calc(names[chk~arg]~short, "IFLE", chk~least))
        depth = depth + 1
      end
      when chk~kind == "argfield" then do
        R~append(self~calc(names[chk~arg]~short, "IFGT", names[chk~field]~short))
        depth = depth + 1
      end
      when chk~kind == "argrange" then do
        R~append(self~calc(names[chk~arg]~short, "IFLT", chk~low))
        R~append(self~calc("", "SETON", "", "", "", "", ind))
        if feed then R~append(self~calc("", "Z-ADD", 0, "FEE"))
        R~append(self~calc("", "ELSE", ""))
        R~append(self~calc(names[chk~arg]~short, "IFGT", chk~high))
        depth = depth + 2
      end
      otherwise do
        target = names[chk~field]
        work = work + 1
        w = "W"work
        op = "ADD"
        compare = "IFGT"
        if chk~dir == "down" | chk~dir == "under" then do
          op = "SUB"
          compare = "IFLT"
        end
        if chk~terms == .nil then R~append(self~calc(target~short, op, names[chk~arg]~short, w, target~digits + 1, target~decimals))
        else do
          first = .true
          do t over chk~terms
            if first then R~append(self~calc(target~short, op, names[t~name]~short, w, target~digits + 1, target~decimals))
            else R~append(self~calc(w, op, names[t~name]~short, w))
            first = .false
          end
        end
        if chk~kind == "limit" then R~append(self~calc(w, compare, chk~limit))
        else R~append(self~calc(w, compare, names[chk~bound]~short))
        depth = depth + 1
      end
    end
    R~append(self~calc("", "SETON", "", "", "", "", ind))
    if feed then R~append(self~calc("", "Z-ADD", 0, "FEE"))
    R~append(self~calc("", "ELSE", ""))
  end
  /* the named things this action adds to: their own checks, before anything changes */
  do e over act~effects
    if e~thing == .nil | e~thing == "" then iterate
    key = e~thing"."e~field
    if \vias~hasIndex(key) then iterate
    target = names[key]
    given = names[e~arg]~short
    do chk over vias[key]~checks
      ind = indicatorOf[e~thing":" chk~text]
      if ind == .nil then iterate
      if e~cond == .true & chk~kind == "least" then do
        if chk~least <= 0 then iterate
      end
      select
        when chk~kind == "least" then do
          R~append(self~calc(given, "IFLE", chk~least))
          depth = depth + 1
        end
        when chk~kind == "argrange" then do
          R~append(self~calc(given, "IFLT", chk~low))
          R~append(self~calc("", "SETON", "", "", "", "", ind))
          if feed then R~append(self~calc("", "Z-ADD", 0, "FEE"))
          R~append(self~calc("", "ELSE", ""))
          R~append(self~calc(given, "IFGT", chk~high))
          depth = depth + 2
        end
        otherwise do
          work = work + 1
          w = "W"work
          R~append(self~calc(target~short, "ADD", given, w, target~digits + 1, target~decimals))
          if chk~dir == "down" | chk~dir == "under" then R~append(self~calc(w, "IFLT", chk~limit))
          else R~append(self~calc(w, "IFGT", chk~limit))
          depth = depth + 1
        end
      end
      R~append(self~calc("", "SETON", "", "", "", "", ind))
      if feed then R~append(self~calc("", "Z-ADD", 0, "FEE"))
      R~append(self~calc("", "ELSE", ""))
    end
  end
  do e over act~effects
    if e~dir == "set" then do
      if names~hasIndex(e~field) then R~append(self~calc("", "Z-ADD", e~value, names[e~field]~short))
      else self~notes~append("'"e~field"' is not on the screen: that it becomes" e~word "is not in the RPG III program.")
      iterate
    end
    op = "ADD"
    if e~dir == "down" then op = "SUB"
    if e~thing \== .nil & e~thing \== "" then R~append(self~calc("", "ADD", names[e~arg]~short, names[e~thing"."e~field]~short))
    else R~append(self~calc("", op, names[e~arg]~short, names[e~field]~short))
  end
  do depth
    R~append(self~calc("", "END", ""))
  end

/* a field's place on the screen */
::method place
  use arg name, short, ranges, type, usage, row
  s = .directory~new
  s~name = name
  s~short = short
  s~usage = usage
  s~row = row
  s~hasRange = ranges~hasIndex(name)
  s~isDate = (type == "date")
  if s~isDate then do
    s~hasRange = .false
    s~decimals = 0
    s~digits = 8
    s~signed = .false
    return s
  end
  if s~hasRange then do
    v = ranges[name]
    s~decimals = v~places
    s~digits = self~wholeDigits(v) + v~places
    s~signed = (v~low < 0)
    s~low = v~low
    s~high = v~high
  end
  else do
    s~decimals = 0
    if type == "double" then s~decimals = 2
    s~digits = 9 + s~decimals
    s~signed = .true
  end
  return s

::requires "Plan42Emit.cls"

::requires "Plan42EmitList.cls"
