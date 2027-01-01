/* notnotesplay.rex: notNotes' own screen steps (tests/tNN.steps of notnotes_oodialog, written
   for a page) played in ooDialog's native renderer, unchanged, and every dialog measured where
   the steps take a picture.  notNotes is another lane's: it is tested against, not changed.
   usage (stand-in, OOD_RENDERER=native, NOTNOTES_LAYOUT=PHONE, from the unpacked application):
     hosttest FILES notnotesplay.rex --dir APP --arg "STEPS DATAFOLDER"
   The last line: PLAY NAME taken N, not taken M, failed F, faults P
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                  */
parse arg steps data .
player = .Player~new(steps)
player~start("play")
signal on any name broke
call "notNotes.rex" data
player~report
return 0
broke:
  c = condition("O")
  say "PROGRAM ERROR" condition("C") c~message "(line" c~position "of" c~program || ")"
  player~report
  return 1

::requires "oodplacewatch.cls"

::class Player
::method init
  expose lines name taken skipped failed watch done
  use strict arg file
  lines = .stream~new(file)~arrayIn
  name = filespec("name", file)
  taken = 0; skipped = 0; failed = 0; done = .false
  watch = .PlaceWatch~new
::method report unguarded
  expose name taken skipped failed watch done
  if done then return
  done = .true
  say "PLAY" name "taken" taken || ", not taken" skipped || ", failed" failed || ", faults" watch~faults
::method renderer
  return .local~alchemy.js~page~renderer
::method android
  return .local~alchemy.android
/* the shown dialogs, the oldest first */
::method dialogs
  r = self~renderer
  found = .array~new
  do key over r~keys
    d = r~dialog(key)
    if d \== .nil then if d~shown then found~append(d)
  end
  return found
/* those a selector means: with a title in it, by number, or any, the top one first */
::method meant
  use strict arg selector
  all = self~dialogs
  found = .array~new
  if selector~pos('has-text("') > 0 then do
    parse var selector 'has-text("' title '")'
    do i = all~items to 1 by -1
      if all[i]~caption~caselessPos(title) > 0 then found~append(all[i])
    end
    return found
  end
  if selector~abbrev(".ood-dlg >> nth=") then do
    parse var selector "nth=" n .
    if n + 1 <= all~items then found~append(all[n + 1])
    return found
  end
  do i = all~items to 1 by -1
    found~append(all[i])
  end
  return found
/* the Nth (from 0) of the kind of element a selector ends in */
::method element
  use strict arg d, what, nth
  seen = -1
  do c over d~all
    if \c~isShown then iterate
    several = (c~opts~pos("MULTILINE") > 0)
    select case what
      when "input" then hit = (c~kind == "EDIT" & \several) | c~kind == "CHECK" | c~kind == "RADIO" | (c~kind == "COMBO" & c~opts~pos("LIST") == 0)
      when "textarea" then hit = (c~kind == "EDIT" & several)
      otherwise hit = (c~kind == "COMBO" & c~opts~pos("LIST") > 0) | c~kind == "LIST"
    end
    if hit then seen = seen + 1
    if hit & seen == nth then return c
  end
  return .nil
::method textOf
  use strict arg rest
  at = rest~lastPos(">> text=")
  if at == 0 then return ""
  parse value rest~substr(at + 8) with text " >> nth=" .
  return text~strip~strip("B", '"')
::method showing
  use strict arg rest
  text = self~textOf(rest)
  if text == "" & rest~pos(" input >> nth=") > 0 then do
    parse var rest "input >> nth=" n .
    do d over self~meant(rest)
      if self~element(d, "input", n) \== .nil then return .true
    end
    return .false
  end
  if text == "" & rest~strip~right(9) == " textarea" then do
    do d over self~meant(rest)
      if self~element(d, "textarea", 0) \== .nil then return .true
    end
    return .false
  end
  if rest~abbrev(".ood-title") then do d over self~dialogs
    if d~caption~caselessPos(text) > 0 then return .true
  end
  else do d over self~meant(rest)
    if rest~pos(" th >>") > 0 then do c over d~all
      if c~kind == "LISTVIEW" then if c~titleIndex(text) > 0 then return .true
    end
    else if rest~pos(".ood-lv") > 0 then do c over d~all
      if c~kind == "LISTVIEW" then if c~touchText(text, .false) then return .true
    end
    else do
      if d~caption~caselessPos(text) > 0 then return .true
      do c over d~all
        if c~isShown then if c~shownText~caselessPos(text) > 0 then return .true
        if c~kind == "EDIT" then iterate
        if c~touchText(text, .false) then return .true
      end
    end
  end
  return .false
::method until
  use strict arg rest
  do 150
    if self~showing(rest) then return .true
    call SysSleep 0.1
  end
  return .false
::method click
  use strict arg rest
  text = self~textOf(rest)
  do 50
    do d over self~meant(rest)
      if text == "" then do
        parse var rest "input >> nth=" n .
        c = self~element(d, "input", n)
        if c \== .nil then do
          if c~kind == "EDIT" then self~android~inject(c~nativeView, "focus", 1)
          else c~touch
          return .true
        end
        iterate
      end
      do c over d~all
        if \c~isShown then iterate
        if rest~pos(".ood-lv") > 0 & c~kind \== "LISTVIEW" then iterate
        if rest~pos(" button") > 0 & c~kind \== "BUTTON" then iterate
        if "STATIC GROUP EDIT"~wordPos(c~kind) > 0 then iterate
        if c~touchText(text, .true) then return .true
      end
    end
    call SysSleep 0.1
  end
  return .false
::method fill
  use strict arg rest
  parse var rest selector " => " text
  what = "input"
  if selector~pos("textarea") > 0 then what = "textarea"
  parse value selector~substr(selector~lastPos(what)) with "nth=" n .
  if \n~datatype("W") then n = 0
  do 50
    do d over self~meant(selector)
      c = self~element(d, what, n)
      if c == .nil then iterate
      self~android~inject(c~nativeView, "change", text~strip("T"))
      return .true
    end
    call SysSleep 0.1
  end
  return .false
::method choose
  use strict arg rest
  parse var rest selector " => " text
  parse value selector~substr(selector~lastPos("select")) with "nth=" n .
  if \n~datatype("W") then n = 0
  do 50
    do d over self~meant(selector)
      c = self~element(d, "select", n)
      if c == .nil then iterate
      do i = 1 to c~itemList~items
        if c~itemList[i] == text~strip then do
          self~android~inject(c~nativeView, "select", i)
          return .true
        end
      end
    end
    call SysSleep 0.1
  end
  return .false
/* the few questions to the page that can be put to the controls: .true, .false, or .nil for any other */
::method expected
  use strict arg rest
  parse var rest script " ==> " want
  want = want~strip
  list = .nil
  do d over self~dialogs
    do c over d~all
      if c~kind == "LISTVIEW" & list == .nil then list = c
    end
  end
  if script~strip == "document.querySelectorAll('.ood-lv tbody tr').length" then do
    have = ""
    do 30
      if list \== .nil then have = list~rowCount
      if have == want then return .true
      call SysSleep 0.1
    end
    say "  rows:" have
    return .false
  end
  if script~abbrev("document.querySelectorAll('.ood-lv tbody tr')[") | script~strip == "document.querySelector('.ood-lv tbody tr').textContent" then do
    parse var script "tr')[" row "]"
    if \row~datatype("W") then row = 0
    if script~pos("textContent") == 0 | list == .nil then return .nil
    words = ""
    do k = 0 to list~operation("lv.colCount", "", "", "") - 1
      words = words || list~operation("lv.cell", row, k, "")
    end
    if words \== want then say "  the row:" words
    return words == want
  end
  if script~abbrev("document.body.innerText.includes('") then do
    parse var script "includes('" text "')"
    found = .false
    do d over self~dialogs
      do c over d~all
        if c~isShown then if c~shownText~pos(text) > 0 then found = .true
      end
    end
    return found == (want == "True")
  end
  if script~strip == "document.querySelectorAll('.ood-dlg').length" then return self~dialogs~items == want
  if script~strip == "document.querySelectorAll('.ood-lv').length" then return (list == .nil) == (want == "0")
  if script~pos("input[type=password]').length") > 0 then do
    found = 0
    do d over self~dialogs
      do c over d~all
        if c~isShown & c~kind == "EDIT" & c~opts~pos("PASSWORD") > 0 then found = found + 1
      end
    end
    return found == want
  end
  /* a box of dialog K: its text, a part of it, its beginning, or whether it is read only */
  which = 0
  if script~abbrev("document.querySelectorAll('.ood-dlg')[") then parse var script "('.ood-dlg')[" which "]" asked
  else if script~abbrev("document.querySelector('.ood-dlg textarea')") then asked = script
  else return .nil
  all = self~dialogs
  if \which~datatype("W") then return .nil
  if which + 1 > all~items then return .false
  d = all[which + 1]
  if asked~strip == ".querySelectorAll('tbody tr').length" then do
    do c over d~all
      if c~kind == "LISTVIEW" & c~isShown then return c~rowCount == want
    end
    return .false
  end
  n = 0; what = "textarea"
  if asked~pos("querySelectorAll('input')[") > 0 then do
    what = "input"
    parse var asked "('input')[" n "]"
  end
  else if asked~pos("textarea") == 0 then return .nil
  if asked~pos("readOnly") == 0 & asked~pos(".value") == 0 then return .nil
  do 30
    c = self~element(d, what, n)
    if c \== .nil then do
      have = c~shownText
      select
        when asked~pos("readOnly") > 0 then hit = ((c~opts~pos("READONLY") > 0) == (want == "True"))
        when asked~pos("includes('") > 0 then do
          parse var asked "includes('" part "')"
          hit = ((have~pos(part) > 0) == (want == "True"))
        end
        when asked~pos("startsWith('") > 0 then do
          parse var asked "startsWith('" part "')"
          hit = (have~abbrev(part) == (want == "True"))
        end
        otherwise hit = (have == want)
      end
      if hit then return .true
    end
    call SysSleep 0.1
  end
  if c == .nil then say "  no such box"
  else say "  the box:" have~left(min(300, have~length))
  return .false
::method play unguarded
  expose lines taken skipped failed watch
  signal on any name broke
  do 200
    if .local~alchemy.js \== .nil then if .local~alchemy.js~page \== .nil then if self~dialogs~items > 0 then leave
    call SysSleep 0.1
  end
  do line over lines                -- the boxes to come: which button each gets
    if line~abbrev("click .ood-msgbox button >> text=") then self~android~post("test.answer", self~textOf(line))~flush
  end
  do line over lines
    line = line~strip
    if line == "" | line~abbrev("#") then iterate
    parse var line verb rest
    ok = .true
    select
      when rest~pos(".ood-msgbox") > 0 then ok = .nil
      when verb == "wait" then ok = self~until(rest)
      when verb == "click" then do; ok = self~click(rest); call SysSleep 0.4; end
      when verb == "fill" then do; ok = self~fill(rest); call SysSleep 0.15; end
      when verb == "select" then do; ok = self~choose(rest); call SysSleep 0.4; end
      when verb == "press" & rest == "Backspace" then do   -- (after Control+A: the box is emptied)
        d = self~dialogs; d = d[d~items]
        c = d~control(d~focusId)
        if c == .nil then ok = .false
        else self~android~inject(c~nativeView, "change", "")
        call SysSleep 0.3
      end
      when verb == "sleep" then call SysSleep rest / 1000
      when verb == "shot" then do
        call SysSleep 0.3
        watch~look(self~renderer, rest)
      end
      when verb == "expect" then ok = self~expected(rest)
      otherwise ok = .nil
    end
    if ok == .nil then skipped = skipped + 1
    else do
      taken = taken + 1
      if \ok then do
        failed = failed + 1
        say "STEP FAILED:" line
        text = ""
        do d over self~dialogs; text = text "["d~caption"]"; end
        say "  open:" text
        if verb == "wait" | verb == "click" then leave
      end
    end
  end
  self~report
  do 30                             -- Back closes what is left
    if self~dialogs~items == 0 then leave
    self~android~inject(.nil, "back"); call SysSleep 0.3
  end
  return
broke:
  c = condition("O")
  say "PLAYER BROKE" c~message "line" c~position; say c~traceBack~makeString
  failed = failed + 1
  self~report
  do 30
    self~android~inject(.nil, "back"); call SysSleep 0.3
  end
