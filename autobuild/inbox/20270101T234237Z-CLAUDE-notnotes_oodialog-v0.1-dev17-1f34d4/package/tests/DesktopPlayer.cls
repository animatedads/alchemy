/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* DesktopPlayer.cls: plays notNotes' own screen steps (the .steps files, made  */
/* for the browser page) on the Java/Swing renderer of ooDialog, in a second  */
/* activity of the same program. Mouse and keys are the system's own          */
/* (java.awt.Robot).                                                          */
/* What a step says is found by its kind, its window and its text. A step the */
/* player does not know ends the run as NOT PLAYED; it is never passed over.  */

::class DesktopPlayer public
::constant patience 20                 -- seconds a step waits for its thing

::method init
  expose steps shots log played
  use strict arg stepsFile, shots, log
  steps = .array~new
  file = .stream~new(stepsFile)
  do line over file~arrayIn
    line = line~strip
    if line \== "" & line~left(1) \== "#" then steps~append(line)
  end
  file~close
  played = 0
  self~prepareKinds

/* the layout the steps were written for                                     */
::method layout
  expose steps
  parse value steps[1] with verb width .
  if verb == "viewport" & width < 600 then return "PHONE"
  return "WIDE"

::method prepareKinds private
  expose kinds robot windowClass
  kinds = .directory~new
  kinds["input"] = .array~of(bsf.loadClass("javax.swing.JTextField"))
  kinds["textarea"] = .array~of(bsf.loadClass("javax.swing.JTextArea"), bsf.loadClass("javax.swing.JEditorPane"))
  kinds["select"] = .array~of(bsf.loadClass("javax.swing.JComboBox"), bsf.loadClass("javax.swing.JList"))
  kinds["list"] = .array~of(bsf.loadClass("javax.swing.JList"))
  kinds["button"] = .array~of(bsf.loadClass("javax.swing.JButton"))
  kinds["check"] = .array~of(bsf.loadClass("javax.swing.JCheckBox"))
  kinds["table"] = .array~of(bsf.loadClass("javax.swing.JTable"))
  kinds["label"] = .array~of(bsf.loadClass("javax.swing.JLabel"))
  kinds["container"] = .array~of(bsf.loadClass("java.awt.Container"))
  kinds["password"] = .array~of(bsf.loadClass("javax.swing.JPasswordField"))
  windowClass = bsf.loadClass("java.awt.Window")
  robot = .bsf~new("java.awt.Robot")
  robot~setAutoDelay(4)

::method is private
  expose kinds
  use strict arg component, kind
  do class over kinds[kind]
    if class~isInstance(component) then return .true
  end
  /* the tick of a date box: an input to the page, a check box without words  */
  /* to Swing                                                                 */
  if kind == "input" then if kinds["check"][1]~isInstance(component) then return component~getText == ""
  return .false

/* plays in its own activity and ends the program                            */
::method play
  expose steps played log
  reply
  signal on syntax
  count = 0
  do step over steps
    answer = self~step(step)
    if answer \== "" then do
      log~lineout("PLAYER" answer":" step)
      log~lineout("PLAYER showing:" self~showing)
      self~shoot("failed")
      self~finish(log, "FAILED after" played "of" steps~items "steps", 1)
    end
    played += 1
  end
  call SysSleep 1
  self~finish(log, "passed," played "steps", 0)
  return
  syntax:
  co = condition("O")
  log~lineout("PLAYER error" co~code co~message "line" co~position)
  self~finish(log, "FAILED by an error of the player", 1)

::method finish private
  use strict arg log, words, code
  log~lineout("PLAYER" words)
  log~close
  bsf.loadClass("java.lang.Runtime")~getRuntime~halt(code)

/* answers "" when the step was done, else why not                            */
::method step private
  use strict arg step
  parse var step verb rest
  rest = rest~strip
  select case verb
    when "viewport" then return ""
    when "sleep" then do
      call SysSleep rest / 1000
      return ""
    end
    when "shot" then do
      self~shoot(rest)
      return ""
    end
    when "press" then return self~press(rest)
    when "larger" then do                  -- larger WIDTH HEIGHT: the front window, as if its edge were dragged
      parse var rest width height .
      shown = self~windows
      window = shown[shown~items]
      window~setLocation(20, 20)
      window~setSize(width, height)
      call SysSleep 1
      return ""
    end
    when "expect" then return self~expect(rest)
    when "wait", "click" then do
      target = .DesktopTarget~new(rest)
      found = self~await(target)
      if found == .nil then return "NOT FOUND"
      if verb == "click" then self~click(found)
      return ""
    end
    when "fill", "select" then do
      cut = rest~lastPos(" => ")
      if cut = 0 then return "NOT PLAYED"
      target = .DesktopTarget~new(rest~left(cut - 1))
      text = rest~substr(cut + 4)
      found = self~await(target)
      if found == .nil then return "NOT FOUND"
      if verb == "select" then return self~choose(found["component"], text)
      return self~fill(found, text)
    end
    otherwise return "NOT PLAYED"
  end

/* what a step names, waited for: a directory with component, and row, column */
::method await private
  use strict arg target
  call time "R"
  do forever
    found = self~find(target)
    if found \== .nil then return found
    if time("E") > self~patience then return .nil
    call SysSleep .15
  end

::method windows private
  expose windowClass
  answer = .array~new
  all = windowClass~getWindows
  do window over all
    if window~isShowing then answer~append(window)
  end
  return answer

::method backwards private
  use strict arg list
  answer = .array~new
  do i = list~items to 1 by -1
    answer~append(list[i])
  end
  return answer

::method titleOf private
  use strict arg window
  signal on syntax
  return window~getTitle
  syntax:
  return ""

::method parts private
  use strict arg component, answer = (.array~new)
  if \component~isVisible then return answer
  answer~append(component)
  if self~is(component, "container") then do part over component~getComponents
    self~parts(part, answer)
  end
  return answer

::method plain private
  use strict arg text
  if text == .nil then return ""
  text = text~string
  if text~caselessPos("<html>") = 1 then do
    clean = ""
    do while text~pos("<") > 0
      parse var text before "<" . ">" text
      clean ||= before
    end
    text = clean || text
  end
  return text

::method textOf private
  use strict arg component
  if self~is(component, "list") then return self~plain(component~getSelectedValue)
  if self~is(component, "select") then return self~plain(component~getSelectedItem)
  do kind over .array~of("button", "check", "label", "input", "textarea")
    if self~is(component, kind) then return self~plain(component~getText)
  end
  return ""

/* The program goes on while its window is read: a list may be filled anew    */
/* between one question and the next.  Then it is looked at again.            */
::method find private
  use strict arg target
  signal on syntax name again
  return self~look(target)
again:
  return .nil
::method look private
  use strict arg target
  shown = self~windows
  if target~kind == "title" then do
    do window over shown
      if self~titleOf(window)~pos(target~text) > 0 then return self~thing(window)
    end
    return .nil
  end
  if target~title \== "" then do
    chosen = .array~new
    do window over shown
      if self~titleOf(window)~pos(target~title) > 0 then chosen~append(window)
    end
    shown = chosen
  end
  if target~window \= -1 then do
    if target~window >= shown~items then return .nil
    shown = .array~of(shown[target~window + 1])
  end
  seen = -1
  /* the page answers the last thing drawn when it is told only a text       */
  if target~nth = -1 then shown = self~backwards(shown)
  do window over shown
    do component over self~parts(window)
      hit = self~match(component, target)
      if hit == .nil then iterate
      seen += 1
      if seen >= target~nth then return hit
    end
  end
  return .nil

::method thing private
  use strict arg component, row = (-1), column = (-1)
  found = .directory~new
  found["component"] = component
  found["row"] = row
  found["column"] = column
  return found

::method match private
  use strict arg component, target
  kind = target~kind
  text = target~text
  if kind == "header" | kind == "table" | kind == "any" then do
    if self~is(component, "table") then do
      if text == "" then return self~thing(component)
      if kind \== "table" then do column = 0 for component~getColumnCount
        if self~plain(component~getColumnName(column))~pos(text) > 0 then return self~thing(component, -1, column)
      end
      if kind \== "header" then do row = 0 for component~getRowCount
        do column = 0 for component~getColumnCount
          if self~plain(component~getValueAt(row, column))~pos(text) > 0 then return self~thing(component, row, column)
        end
      end
      return .nil
    end
    if kind \== "any" then return .nil
  end
  if kind == "any" then do
    if self~textOf(component)~pos(text) > 0 then return self~thing(component)
    return .nil
  end
  if \self~is(component, kind) then return .nil
  if text \== "" then if self~textOf(component)~pos(text) = 0 then return .nil
  return self~thing(component)

/* the system's own mouse                                                    */
::method click private
  expose robot
  use strict arg found
  component = found["component"]
  /* a person waits for the window to come to the front before clicking      */
  window = bsf.loadClass("javax.swing.SwingUtilities")~getWindowAncestor(component)
  call time "R"
  do while \window~isActive & time("E") < 3
    call SysSleep .05
  end
  robot~waitForIdle
  row = found["row"]
  if row >= 0 then do
    cell = component~getCellRect(row, found["column"], .true)
    component~scrollRectToVisible(cell)
    robot~waitForIdle
    call SysSleep .1
    x = cell~x + min(20, cell~width % 2)
    y = cell~y + cell~height % 2
  end
  else do
    x = component~getWidth % 2
    y = component~getHeight % 2
  end
  self~point(component, x, y)

::method point private
  expose robot
  use strict arg component, x, y
  place = component~getLocationOnScreen
  robot~mouseMove(place~x + x, place~y + y)
  robot~mousePress(1024)
  call SysSleep .05
  robot~mouseRelease(1024)
  robot~waitForIdle
  call SysSleep .1

/* the system's own keys                                                     */
::method fill private
  use strict arg found, text
  self~click(found)
  component = found["component"]
  self~press("Control+A")
  self~press("Backspace")
  self~type(text)
  call time "R"
  do while time("E") < 3
    if component~getText~string == text then return ""
    call SysSleep .1
  end
  return "TYPED TEXT IS NOT THERE ("component~getText~string")"

::method type private
  expose robot
  use strict arg text
  plainKeys = "abcdefghijklmnopqrstuvwxyz0123456789-=[]\;',./ "
  codes = .array~new
  do letter over xrange("A", "Z")~makeArray("")
    codes~append(letter~c2d)
  end
  do digit over xrange("0", "9")~makeArray("")
    codes~append(digit~c2d)
  end
  codes~appendAll(.array~of(45, 61, 91, 93, 92, 59, 222, 44, 46, 47, 32))
  shiftedKeys = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ)!@#$%^&*(_+{}|:"<>?'
  do key over text~makeArray("")
    if key == .endOfLine then code = 10
    else do
      at = plainKeys~pos(key)
      shifted = at = 0
      if shifted then at = shiftedKeys~pos(key)
      if at = 0 then raise syntax 93.900 array("no key for" key)
      code = codes[at]
      if shifted then robot~keyPress(16)
      robot~keyPress(code)
      robot~keyRelease(code)
      if shifted then robot~keyRelease(16)
      iterate
    end
    robot~keyPress(code)
    robot~keyRelease(code)
  end
  robot~waitForIdle

::method press private
  expose robot
  use strict arg combination
  names = .directory~new
  names["Control"] = 17
  names["Shift"] = 16
  names["Enter"] = 10
  names["Escape"] = 27
  names["Tab"] = 9
  names["Backspace"] = 8
  codes = .array~new
  do name over combination~makeArray("+")
    if names~hasIndex(name) then codes~append(names[name])
    else if name~length = 1 then codes~append(name~upper~c2d)
    else return "NOT PLAYED"
  end
  do code over codes
    robot~keyPress(code)
  end
  do code over self~backwards(codes)
    robot~keyRelease(code)
  end
  robot~waitForIdle
  return ""

/* a list box, or a drop-down list that is opened first                       */
::method choose private
  use strict arg component, text
  list = component
  if \self~is(component, "list") then do
    self~click(self~thing(component))
    call time "R"
    do until component~isPopupVisible | time("E") > 3
      call SysSleep .1
    end
    if \component~isPopupVisible then return "THE LIST DID NOT OPEN"
    list = component~getAccessibleContext~getAccessibleChild(0)~getList
  end
  names = list~getModel
  do i = 0 for names~getSize
    if self~plain(names~getElementAt(i)) == text then do
      list~ensureIndexIsVisible(i)
      call SysSleep .1
      cell = list~getCellBounds(i, i)
      self~point(list, cell~x + min(20, cell~width % 2), cell~y + cell~height % 2)
      call time "R"
      do while time("E") < 3
        if self~textOf(component) == text then return ""
        call SysSleep .1
      end
      return "THE CHOICE WAS NOT TAKEN"
    end
  end
  return "NO SUCH CHOICE"

/* the questions the steps ask of the page, by what they mean                */
::method expect private
  use strict arg rest
  parse var rest question " ==> " wanted
  call time "R"
  do forever
    got = self~asked(question~strip)
    if got == .nil then return "NOT PLAYED"
    if got == wanted then return ""
    if time("E") > 8 then return "GOT" got
    call SysSleep .2
  end

::method asked private
  use strict arg question
  signal on syntax name again
  return self~answer(question)
again:
  return "(the window was changing)"
::method answer private
  use strict arg question
  shown = self~windows
  q = question~changeStr("document.", "")
  /* one dialog of the page, or all of them */
  if q~pos("querySelectorAll('.ood-dlg')[") > 0 then do
    parse var q before "querySelectorAll('.ood-dlg')[" index "]." after
    if index >= shown~items then return "no such dialog"
    shown = .array~of(shown[index + 1])
    q = before || after
  end
  parts = .array~new
  do window over shown
    self~parts(window, parts)
  end
  tables = self~only(parts, "table")
  select
    when q == "querySelectorAll('.ood-lv tbody tr').length" | q == "querySelectorAll('tbody tr').length" then do
      rows = 0
      do table over tables
        rows += table~getRowCount
      end
      return rows
    end
    when q == "querySelectorAll('.ood-dlg').length" then return shown~items
    when q == "querySelectorAll('.ood-lv').length" then return tables~items
    when q == "querySelector('.ood-lv tbody tr').textContent" then return self~rowText(tables, 0)
    when q~match(1, "querySelectorAll('.ood-lv tbody tr')[") & q~endsWith("].textContent") then do
      parse var q "[" row "]"
      return self~rowText(tables, row)
    end
    when q == "querySelectorAll('.ood-dlg input[type=password]').length" then return self~only(parts, "password")~items
    when q~match(1, "querySelectorAll('input')[") then do
      parse var q "[" which "]." what
      boxes = self~only(parts, "input")
      if which >= boxes~items then return "no such box"
      if what == "value" then return boxes[which + 1]~getText~string
      if what == "readOnly" then return (\boxes[which + 1]~isEditable)~?("True", "False")
    end
    when q~match(1, "querySelector('textarea').value.") | q~match(1, "querySelector('.ood-dlg textarea').value.") then do
      areas = self~only(parts, "textarea")
      if areas~items = 0 then return "no text area"
      parse var q ".value." what "('" text "')"
      return self~holds(areas[1]~getText~string, what, text)
    end
    when q~match(1, "querySelector('.ood-msgtext').textContent.") | q~match(1, "body.innerText.") then do
      if q~left(4) == "body" then parse var q "innerText." what "('" text "')"
      else parse var q "textContent." what "('" text "')"
      whole = ""
      do part over parts
        whole ||= self~textOf(part) || .endOfLine
      end
      return self~holds(whole, what, text)
    end
    when q~pos(".filter(b=>b.disabled)") > 0 then do
      names = .array~new
      do button over self~only(parts, "button")
        if \button~isEnabled then names~append(self~textOf(button))
      end
      return names~toString("L", ",")
    end
    when q~pos("filter(t=>t=='") > 0 then do
      count = 0
      do button over self~only(parts, "button")
        if q~pos("'" || self~textOf(button) || "'", q~pos("filter(")) > 0 then count += 1
      end
      return count
    end
    otherwise nop
  end
  return .nil

::method holds private
  use strict arg whole, what, text
  if what == "includes" then return (whole~pos(text) > 0)~?("True", "False")
  if what == "startsWith" then return (whole~pos(text) = 1)~?("True", "False")
  return .nil

::method only private
  use strict arg parts, kind
  answer = .array~new
  do part over parts
    if self~is(part, kind) then answer~append(part)
  end
  return answer

::method rowText private
  use strict arg tables, row
  if tables~items = 0 then return "no list"
  table = tables[1]
  if row >= table~getRowCount then return "no such row"
  answer = ""
  do column = 0 for table~getColumnCount
    answer ||= self~plain(table~getValueAt(row, column))
  end
  return answer

::method showing private
  answer = ""
  do window over self~windows
    answer ||= "["self~titleOf(window)"]"
    do part over self~parts(window)
      text = self~textOf(part)
      if text \== "" then answer ||= " |" text~left(min(60, text~length))
    end
  end
  return answer~changeStr(.endOfLine, " ")

::method shoot private
  expose robot shots
  use strict arg name
  call SysSleep .3
  size = bsf.loadClass("java.awt.Toolkit")~getDefaultToolkit~getScreenSize
  area = .bsf~new("java.awt.Rectangle", 0, 0, size~width, size~height)
  picture = robot~createScreenCapture(area)
  bsf.loadClass("javax.imageio.ImageIO")~write(picture, "png", .bsf~new("java.io.File", shots || "/" || name || ".png"))

/* what a step names: the window, the kind, which one, and its text           */
::class DesktopTarget public
::attribute title get
::attribute window get
::attribute kind get
::attribute nth get
::attribute text get

::method init
  expose title window kind nth text
  use strict arg words
  title = ""
  window = -1
  nth = -1
  text = ""
  kind = "any"
  at = words~pos(">> text=")
  if at > 0 then do
    text = words~substr(at + 8)
    words = words~left(at - 1)~strip
    if text~pos(" >> nth=") > 0 then parse var text text " >> nth=" nth .
  end
  if words~pos(':has(.ood-title:has-text("') > 0 then do
    parse var words before ':has(.ood-title:has-text("' title '"))' after
    words = before after
  end
  if words~match(1, ".ood-dlg >> nth=") then parse var words ".ood-dlg >> nth=" window words
  if words~pos(">> nth=") > 0 then parse var words words ">> nth=" nth .
  words = words~changeStr(">>", " ")~changeStr(".ood-dlg", " ")~changeStr(".ood-msgbox", " ")~space
  select case words
    when "" then kind = "any"
    when ".ood-title" then kind = "title"
    when ".ood-lv" then kind = "table"
    when ".ood-lv th", "th" then kind = "header"
    when ".ood-static" then kind = "label"
    when "input", "textarea", "select", "button" then kind = words
    otherwise raise syntax 93.900 array("the desktop player does not know" words)
  end

::requires "BSF.CLS"
