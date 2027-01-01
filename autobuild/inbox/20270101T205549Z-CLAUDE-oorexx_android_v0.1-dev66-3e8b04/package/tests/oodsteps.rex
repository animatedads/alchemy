/* oodsteps.rex: one test of ooDialog/WASM's suite run in ooDialog's NATIVE renderer on the
   stand-in.  The suite's tests are a program (tNN_name.rex), the steps a user takes
   (tNN_name.steps, written for a browser page) and the lines the program must print
   (tNN_name.expect).  This runs the program and takes the steps that have a meaning without
   a page:
     wait SELECTOR >> text=T     until a control shows T
     click SELECTOR >> text=T    the control that shows T is touched
     click ... button.ood-def    the top dialog's default button; press Enter is the same
     press Escape                Back: the top dialog closes
     click .ood-ud button        an up-down's arrow (the first is up)
     fill SELECTOR => V          V into the entry field (the first that can be written)
     sleep MS
   of a page's own: .ood-menu >> text=T is the menu entry's command; .ood-menubar and
   .ood-msgbox steps do nothing (the stand-in answers a box with its first button).
   Steps that ask the page itself (expect, eval, mouse, press, type, select, shot ...) are
   not taken; they are counted.  The program's own lines are what is judged: compare them
   with the .expect file (tools/oodnativesuite.rex does).
   usage (stand-in, OOD_RENDERER=native ANDROIDFAKE=1):  hosttest FILES oodsteps.rex --dir TESTDIR --arg TEST.rex
   The last line printed: STEPS taken N, not taken M (kinds), failed F
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                  */
parse arg test
test = test~strip
steps = test~left(test~lastPos(".") - 1) || ".steps"
driver = .StepDriver~new(steps)
driver~start("run")
signal on syntax name broke
call (test)
driver~report
return 0
broke:
  say "PROGRAM ERROR" condition("O")~code condition("O")~message "(line" condition("O")~position || ")"
  driver~report
  return 1

::class StepDriver
::method init
  expose lines taken skipped kinds failed done
  use strict arg file
  lines = .array~new
  if SysFileExists(file) then do
    stream = .stream~new(file)
    lines = stream~arrayIn
    stream~close
  end
  taken = 0; menuLast = .false; skipped = 0; failed = 0; kinds = .set~new; done = .false

::method report
  expose taken skipped kinds failed done
  if done then return
  done = .true
  say "STEPS taken" taken || ", not taken" skipped "(" || kinds~makeArray~sort~makeString("L", " ") || "), failed" failed

::method renderer
  page = .local~alchemy.js
  if page == .nil then return .nil
  return page~page~renderer

/* the control that shows TEXT, in the dialog the selector names (nth=N: the N-th made, from 0), else in any, the top one first */
::method find
  use strict arg selector, text, act
  renderer = self~renderer
  if renderer == .nil then return .false
  keys = renderer~keys
  if keys~items == 0 then return .false
  order = .array~new
  if selector~pos(".ood-dlg >> nth=") > 0 then do
    parse var selector ".ood-dlg >> nth=" n .
    if n~datatype("W") then if n + 1 <= keys~items then order~append(keys[n + 1])
  end
  else do i = keys~items to 1 by -1
    order~append(keys[i])
  end
  do key over order
    d = renderer~dialog(key)
    if d == .nil then iterate
    if \d~shown & d~host == .nil then iterate      -- (it is still being made)
    if text == "" then return .true
    if d~caption~caselessPos(text) > 0 & \act then return .true
    do c over d~all
      -- (a tab's title, not a label that says the same)
      if selector~pos(".ood-tabbtn") > 0 then if c~kind \== "TAB" then iterate
      if selector~pos("button:text-is(") > 0 then do        -- (a button, by the whole of its words)
        if c~kind \== "BUTTON" | \c~isShown then iterate
        if c~shownText \== text then iterate
        if act then c~touch
        return .true
      end
      if \act & text~length > 2 & text~left(1) == "/" & text~right(1) == "/" then do
        if self~likeText(c~shownText, text~substr(2, text~length - 2)) then return .true
      end
      else if c~touchText(text, act) then return .true
    end
  end
  return .false

/* the page's /patterns/: the plain stretches must appear in order; \d+, [..]+ and
   .* stand for anything */
::method likeText
  use strict arg shown, pattern
  anything = "01"x
  do token over .array~of("\d+", "[0-9.]+", ".*")
    pattern = pattern~changeStr(token, anything)
  end
  pattern = pattern~changeStr("\", "")
  at = 1
  do while pattern \== ""
    parse var pattern piece (anything) pattern
    if piece == "" then iterate
    found = shown~pos(piece, at)
    if found == 0 then return .false
    at = found + piece~length
  end
  return .true

::method nthControl           -- the top dialog's Nth control (from 0), or .nil
  use strict arg nth
  renderer = self~renderer
  if renderer == .nil then return .nil
  d = renderer~dialog(renderer~topDialog)
  if d == .nil then return .nil
  if nth >= d~all~items then return .nil
  return d~all[nth + 1]

::method firstOf
  use strict arg wanted
  renderer = self~renderer
  if renderer == .nil then return .false
  do key over renderer~keys
    d = renderer~dialog(key)
    if d == .nil then iterate
    if \d~shown then iterate
    do c over d~all
      if c~kind == wanted then do
        if wanted == "CHECK" then return c~touch      -- (a tick is a change, not a click)
        .local~alchemy.android~inject(c~nativeView, "click")
        return .true
      end
    end
  end
  return .false

/* A phone asks for a label, or an entry of a pop-up menu, in a box of its own that the
   stand-in answers at once: when the steps after this one type a label or choose an entry,
   the answer is laid ready before this step is taken, and those steps are done with it.
   The place of the last step so used. */
::method ahead
  expose lines taken
  use strict arg at
  last = at
  typed = .nil
  do i = at + 1 to lines~items
    line = lines[i]~strip
    if line == "" | line~left(1) == "#" | line~abbrev("sleep ") then iterate
    if line~abbrev("click text=") then do
      .local~alchemy.android~post("test.answer", line~substr(12))~flush
      taken = taken + 1
      return i
    end
    if line \== "wait .ood-labeledit" then return at
    do k = i + 1 to lines~items
      step = lines[k]~strip
      if step~abbrev("type ") then typed = step~substr(6)
      if step == "press Enter" | step == "press Escape" then do
        if step == "press Enter" & typed \== .nil then .local~alchemy.android~post("test.answer", "OK", typed)~flush
        else .local~alchemy.android~post("test.answer", "Cancel")~flush
        taken = taken + k - i + 1
        return k
      end
    end
    return at
  end
  return last

::method run unguarded
  expose lines taken skipped kinds failed
  do tries = 1 to 100                      -- until the program has a dialog up
    renderer = self~renderer
    if renderer \== .nil then if renderer~keys~items > 0 then leave
    call SysSleep 0.1
  end
  do line over lines                      -- the message boxes to come: which button each gets
    if line~pos(".ood-msgbox button >> text=") == 0 then iterate
    parse var line . ".ood-msgbox button >> text=" label
    .local~alchemy.android~post("test.answer", label~strip~strip("B", '"'))~flush
  end
  do place = 1 to lines~items
    line = lines[place]~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line verb rest
    if verb == "click" | verb == "press" then place = self~ahead(place)
    text = ""
    if rest~pos(">> text=") > 0 then text = rest~substr(rest~lastPos(">> text=") + 8)~strip
    if text == "" & rest~pos('button:text-is("') > 0 then do    -- the same, the page's other spelling
      parse var rest 'button:text-is("' text '")'
    end
    if text~left(1) == '"' & text~right(1) == '"' & text~length > 1 then text = text~substr(2, text~length - 2)
    if text~length > 2 & text~left(1) == "/" & text~right(1) == "/" then do
      inside = text~substr(2, text~length - 2)
      if inside~verify("\[]*+?^$|()", "M") == 0 then text = inside
    end
    if verb \== "press" & verb \== "sleep" & verb \== "shot" & verb \== "expect" & \(verb == "click" & rest~pos(".ood-menu ") > 0) then menuLast = .false
    select
      when verb == "sleep" then do
        if rest~strip~datatype("N") then call SysSleep rest~strip / 1000
        taken = taken + 1
      end
      when verb == "shot" | verb == "viewport" | verb == "pdf" then nop
      when verb == "click" & rest~pos(" th >> text=") > 0 then do   -- a list-view's column title
        taken = taken + 1
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          at = c~titleIndex(text)
          if at > 0 then do
            .local~alchemy.android~inject(c~nativeView, "header", at)
            done = .true
            leave
          end
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      /* a list row's check box, as the page's click on it: the row is not chosen */
      when verb == "click" & rest~pos("tr:nth-child(") > 0 & rest~pos(".ood-lvchk") > 0 then do
        taken = taken + 1
        call SysSleep 0.6                  -- (what was touched before is told first)
        parse var rest "tr:nth-child(" n ")"
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          if c~kind == "LISTVIEW" then do
            if \c~boxTouch(n - 1) then iterate
            done = .true
            leave
          end
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      /* the page's script that enters a folder in the file box: a second touch of its line */
      when verb == "eval" & rest~pos("dblclick") > 0 & rest~pos("textContent === '") > 0 then do
        taken = taken + 1
        parse var rest "textContent === '" name "'"
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          if c~kind \== "LIST" then iterate
          do i = 1 to c~itemList~items
            if c~itemList[i] == name then do
              do 2
                .local~alchemy.android~inject(c~nativeView, "select", i)
                call SysSleep 0.3
              end
              done = .true
              leave
            end
          end
          if done then leave
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
      end
      when verb == "click" & rest~strip == "button.ood-bmp" then do   -- the button that is a picture
        taken = taken + 1
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          if c~kind == "BUTTON" then if c~hasBitmap then do
            .local~alchemy.android~inject(c~nativeView, "click")
            done = .true
            leave
          end
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.3
      end
      /* the page's script that chooses lines of a multiple-selection list: those whose
         text starts as one of the words in /^(a|b)/ or /^a/ */
      when verb == "eval" & rest~pos("o.selected = /^") > 0 then do
        taken = taken + 1
        parse var rest "o.selected = /^" starts "/.test"
        starts = starts~strip("B", "(")~strip("B", ")")~changeStr("|", " ")
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          if c~kind \== "LIST" then iterate
          if \c~isMulti then iterate
          do i = 1 to c~itemList~items
            wanted = .false
            do word over starts~makeArray(" ")
              if c~itemList[i]~abbrev(word) then wanted = .true
            end
            if wanted \== c~isMarked(i) then do
              .local~alchemy.android~inject(c~nativeView, "select", i)
              call SysSleep 0.3
            end
          end
          done = .true
          leave
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
      end
      when rest~pos(".ood-msgbox") > 0 | rest~pos(".ood-menubar") > 0 then taken = taken + 1
      when verb == "wait" & (text \== "" | rest~strip == ".ood-dlg") then do
        found = .false
        do tries = 1 to 100
          if self~find(rest, text, .false) then do
            found = .true
            leave
          end
          call SysSleep 0.1
        end
        taken = taken + 1
        if \found then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
      end
      when verb == "click" & rest~pos(".ood-menu ") > 0 & text \== "" then do
        taken = taken + 1
        menuLast = .true
        if \self~menu(text) then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "click" & text \== "" then do
        taken = taken + 1
        if \self~find(rest, text, .true) then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "press" & (rest~strip == "Escape") then do      -- Escape is Back: the top dialog closes
        taken = taken + 1
        /* straight after a menu entry the page's Escape only shuts the open menu, and a
           menu here is never left open: nothing to do */
        if menuLast then menuLast = .false
        else .local~alchemy.android~inject(.nil, "back")
        call SysSleep 0.15
      end
      when verb == "press" then do     -- a hardware key, as Android tells it: code and S C A
        mods = ""
        key = rest~strip
        do while key~pos("+") > 1
          parse var key held "+" key
          mods = mods || held~left(1)~upper
        end
        code = 0
        if key~length == 1 then do
          if key~datatype("M") then code = key~upper~c2d - 36
          else if key~datatype("W") then code = key + 7
        end
        else if key~length == 4 & key~left(3) == "Key" then code = key~right(1)~upper~c2d - 36
        else if key~left(1) == "F" & key~substr(2)~datatype("W") then code = 130 + key~substr(2)
        else do
          names = "Enter 66 Backspace 67 Delete 112 Escape 111 Tab 61 Space 62 ArrowUp 19 ArrowDown 20 ArrowLeft 21 ArrowRight 22 Home 122 End 123 PageUp 92 PageDown 93"
          at = names~wordPos(key)
          if at > 0 then code = names~word(at + 1)
        end
        if code == 0 then skipped = skipped + 1
        else do
          taken = taken + 1
          .local~alchemy.android~inject(.nil, "hwkey", code mods)
          call SysSleep 0.25
        end
      end
      when verb == "mouse" & (rest~abbrev("dblclick .ood-tb ") | rest~abbrev("rclick .ood-tbbtn ")) then do
        taken = taken + 1              -- a tool bar: both are a long press, beside the buttons or on one
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        parse var rest . 'text="' wanted '"'
        target = .nil
        if d \== .nil then do c over d~all
          if c~kind \== "TOOLBAR" then iterate
          if rest~abbrev("dblclick") then target = c~nativeView
          else do pair over c~buttonViews
            if pair[2]~text == wanted then target = pair[1]
          end
        end
        if target == .nil then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        else .local~alchemy.android~inject(target, "long", 0)
        call SysSleep 0.5
      end
      when verb == "click" & rest~abbrev(".ood-dlg tbody tr >> nth=") then do      -- a row of the first list-view
        taken = taken + 1
        parse var rest "nth=" row .
        d = self~renderer~dialog(self~renderer~topDialog)
        if d \== .nil then do c over d~all
          if c~kind \== "LISTVIEW" then iterate
          .local~alchemy.android~inject(c~nativeView, "select", row + 1)
          leave
        end
        call SysSleep 0.3
      end
      when (verb == "eval" & rest~pos(".focus()") > 0 & (rest~pos("select") > 0 | rest~pos("type=range") > 0)) -
         | (verb == "mouse" & (rest~abbrev("click .ood-stb ") | rest~abbrev("click .ood-mc "))) then do
        taken = taken + 1              -- the focus to a list or a track bar; a touch on a status bar or a calendar
        wanted = "LIST"
        if rest~pos("type=range") > 0 then wanted = "TRACKBAR"
        if rest~abbrev("click .ood-stb ") then wanted = "STATUSBAR"
        if rest~abbrev("click .ood-mc ") then wanted = "MONTHCALENDAR"
        d = self~renderer~dialog(self~renderer~topDialog)
        if d \== .nil then do c over d~all
          if c~kind \== wanted then iterate
          if verb == "eval" then d~takeFocus(c)
          else if wanted == "STATUSBAR" then .local~alchemy.android~inject(c~partViews[1], "click")
          else .local~alchemy.android~inject(c~nativeView, "click")
          leave
        end
        call SysSleep 0.3
      end
      when verb == "click" & rest~pos(".ood-ud button") > 0 then do   -- an up-down's arrows: the first is up
        taken = taken + 1
        up = (rest~pos("first-child") > 0 | rest~pos("nth=0") > 0)
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        target = .nil
        if d \== .nil then do c over d~all
          if c~kind == "UPDOWN" then do
            target = c
            leave
          end
        end
        if target \== .nil then .local~alchemy.android~inject(target~extraView(up~?(2, 1)), "click")
        else do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when (verb == "press" & rest~strip == "Enter") | (verb == "click" & rest~pos("button.ood-def") > 0) then do
        taken = taken + 1
        renderer = self~renderer
        c = .nil                          -- the default button of the top dialog that has one
        keys = renderer~keys
        do i = keys~items to 1 by -1 while c == .nil
          d = renderer~dialog(keys[i])
          if d \== .nil then c = d~control(d~defaultId)
        end
        if c \== .nil then .local~alchemy.android~inject(c~nativeView, "click")
        else do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "click" & (rest~strip == ".ood-dlg textarea" | rest~pos(".ood-dlg input[placeholder") == 1) then do
        taken = taken + 1                -- a tap into the first box of several lines, or of one
        several = rest~pos("textarea") > 0
        d = self~renderer~dialog(self~renderer~topDialog)
        done = .false
        if d \== .nil then do c over d~all
          if c~kind \== "EDIT" then iterate
          if (c~opts~pos("MULTILINE") > 0) \== several then iterate
          c~nativeView~focus
          .local~alchemy.android~flush
          done = .true
          leave
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "click" & rest~pos(".ood-lv >> nth=") > 0 & rest~pos(">> .ood-lvchk >> nth=") > 0 then do
        taken = taken + 1                -- a row's box in the Nth list-view
        parse var rest "nth=" nth " " . "nth=" n
        d = self~renderer~dialog(self~renderer~topDialog)
        seen = -1; done = .false
        if d \== .nil then do c over d~all
          if c~kind \== "LISTVIEW" then iterate
          seen = seen + 1
          if seen == nth then done = c~boxTouch(n~strip)
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "click" & rest~pos(".ood-dlg input >> nth=") == 1 then do   -- a tap into an edit box
        taken = taken + 1
        parse var rest . "nth=" nth
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        target = .nil
        seen = -1
        if d \== .nil then do c over d~all
          if c~kind == "EDIT" then do
            seen = seen + 1
            if seen == nth~strip then do
              target = c
              leave
            end
          end
        end
        if target \== .nil then target~nativeView~focus
        else do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      /* the mouse of the page, as the finger: ".ood-c >> nth=N" is the Nth control of
         the top dialog, "@ X Y" a point in it; glide is a move */
      when verb == "mouse" & (rest~pos(".ood-c >> nth=") > 0 | rest~pos('button:text-is("') > 0) then do
        taken = taken + 1
        if rest~pos('button:text-is("') > 0 then do     -- (a drawn button, by its text)
          parse var rest what . '") @' x y
          c = .nil
          d = self~renderer~dialog(self~renderer~topDialog)
          if d \== .nil then do b over d~all
            if b~kind == "BUTTON" & b~shownText == text then c = b
          end
        end
        else do
          parse var rest what . "nth=" nth "@" x y
          c = self~nthControl(nth~strip)
        end
        if what == "glide" then what = "move"
        layer = .nil
        if c \== .nil then layer = c~layer(.false)
        droid = .local~alchemy.android
        if layer \== .nil then do
          dots = droid~density
          droid~inject(layer~view, "touch", what format(x * dots, , 0) format(y * dots, , 0))
        end
        else if c \== .nil & what == "up" then droid~inject(c~nativeView, "click")
        else if c == .nil then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.08
      end
      when verb == "select" & rest~pos("select[size]") > 0 then do       -- the list box that is seen
        taken = taken + 1
        parse var rest "=>" label
        label = label~strip
        done = .false
        d = self~renderer~dialog(self~renderer~topDialog)
        if d \== .nil then do c over d~all
          if c~kind \== "LIST" | \c~isShown then iterate
          do i = 1 to c~itemList~items
            if c~itemList[i] \== label then iterate
            .local~alchemy.android~inject(c~nativeView, "select", i)
            done = .true
          end
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "type" then do       -- typed into the box that has the focus, all of it marked before
        taken = taken + 1
        d = self~renderer~dialog(self~renderer~topDialog)
        c = .nil
        if d \== .nil then c = d~control(d~focusId)
        if c \== .nil then if c~kind \== "EDIT" then c = .nil
        if c == .nil then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        else .local~alchemy.android~inject(c~nativeView, "change", rest)
        call SysSleep 0.15
      end
      when verb == "select" & rest~pos("select:has(option") > 0 then do       -- the combo box with that line
        taken = taken + 1
        parse var rest "=>" label
        label = label~strip
        done = .false
        d = self~renderer~dialog(self~renderer~topDialog)
        if d \== .nil then do c over d~all
          if c~kind \== "COMBO" then iterate
          do i = 1 to c~itemList~items
            if c~itemList[i] \== label then iterate
            .local~alchemy.android~inject(c~nativeView, "select", i)
            done = .true
          end
        end
        if \done then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "select" & rest~pos("select >> nth=") > 0 then do
        taken = taken + 1
        parse var rest before "select >> nth=" nth "=>" label
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        if before~pos(".ood-dlg >> nth=") > 0 then do
          parse var before ".ood-dlg >> nth=" which .
          if which~datatype("W") then if which < renderer~keys~items then d = renderer~dialog(renderer~keys[which + 1])
        end
        target = .nil
        seen = -1
        if d \== .nil then do c over d~all
          listed = (c~kind == "LIST")       -- (the page makes both of its own select element)
          if c~kind == "COMBO" then listed = (c~operation("isDropList", "", "", "") == 1)
          if listed then do
            seen = seen + 1
            if seen == nth~strip then do
              target = c
              leave
            end
          end
        end
        at = 0
        if target \== .nil then do i = 1 to target~itemList~items
          if target~itemList[i] == label~strip then at = i
        end
        if at > 0 then .local~alchemy.android~inject(target~nativeView, "select", at)
        else do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      when verb == "fill" & rest~pos("=>") > 0 then do
        taken = taken + 1
        parse var rest . "=>" value
        value = value~strip
        renderer = self~renderer
        d = renderer~dialog(renderer~topDialog)
        /* the dialog and those inside it that show, the innermost first; ".ood-child" only
           those inside, :has-text("T") only one that shows T, input[list] a combo's field */
        parse var rest ':has-text("' words '")'
        target = .nil
        members = .array~new
        if d \== .nil then members = renderer~family(d)
        do i = members~items to 1 by -1 while target == .nil
          member = members[i]
          if \member~shown then iterate
          if rest~pos(".ood-child") > 0 & member~host == .nil then iterate
          if words \== "" then do
            seen = .false
            do c over member~all while \seen
              seen = c~touchText(words, .false)
            end
            if \seen then iterate
          end
          do c over member~all while target == .nil
            if rest~pos("input[list]") > 0 then do
              if c~kind == "COMBO" then if c~operation("isDropList", "", "", "") \== "1" then target = c
            end
            else if c~kind == "EDIT" & c~opts~pos("READONLY") == 0 then target = c
          end
        end
        lined = .false                -- a combo's field and one of its lines: a finger takes it from the arrow's menu
        if target \== .nil then if target~kind == "COMBO" then lined = target~itemList~hasItem(value)
        if lined then do
          .local~alchemy.android~post("test.answer", value)~flush
          .local~alchemy.android~inject(target~nativeView~arrow, "click")
          call SysSleep 0.3
        end
        else if target \== .nil then .local~alchemy.android~inject(target~nativeView, "change", value)
        else do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      /* a click that names a control by its place in the page, not by its words: the
         first of that kind, the oldest dialog first (the owner before its pages) */
      when verb == "click" & (rest~strip == ".ood-dlg > .ood-client > button" | rest~pos(".ood-check input") > 0) then do
        taken = taken + 1
        wanted = "BUTTON"
        if rest~pos(".ood-check") > 0 then wanted = "CHECK"
        if \self~firstOf(wanted) then do
          failed = failed + 1
          say "STEP FAILED:" line
        end
        call SysSleep 0.15
      end
      otherwise
        skipped = skipped + 1
        kinds~put(verb)
    end
  end
  call SysSleep 0.5
  self~report
  /* a program still up after its steps is closed: its top dialogs, one after another */
  do tries = 1 to 10
    renderer = self~renderer
    if renderer == .nil then leave
    if renderer~keys~items == 0 then leave
    .local~alchemy.android~inject(.nil, "back")      -- (Back closes the top dialog, on the program's own thread)
    call SysSleep 0.3
  end

/* a menu entry by its text: its command goes to the top dialog that has a menu */
::method menu
  use strict arg text
  renderer = self~renderer
  keys = renderer~keys
  do i = keys~items to 1 by -1
    d = renderer~dialog(keys[i])
    tree = d~menuTree
    if tree == .nil then iterate
    item = self~entry(tree, text)
    if item \== .nil then do
      renderer~fire(d~key, "CMD", item~id, 0)
      return .true
    end
    return .true                         -- (the entry is off, or not there: nothing happens, as on a page)
  end
  return .false
::method entry
  use strict arg item, text
  do kid over item~kids
    if kid~kids~items == 0 & kid~text~changeStr("&", "")~caselessPos(text) > 0 then do
      if kid~flags~pos(" DISABLED ") > 0 | kid~flags~pos(" GRAYED ") > 0 then return .nil   -- (an entry that is off takes no touch)
      return kid
    end
    found = self~entry(kid, text)
    if found \== .nil then return found
  end
  return .nil

::method module_version
  return '0.1-dev31'
::method module_lastChanged
  return '2026-12-31'
