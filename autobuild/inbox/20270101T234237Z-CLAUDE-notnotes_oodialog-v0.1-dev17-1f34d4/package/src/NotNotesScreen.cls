/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesScreen.cls: what notNotes' ooDialog screens share.                 */

/* ---- what the screens share ---------------------------------------------- */
::class NotNotesScreen public mixinclass Object
/* PHONE or WIDE: NOTNOTES_LAYOUT, else by the width of the screen.           */
::method layout class
  wanted = value("NOTNOTES_LAYOUT", , "ENVIRONMENT")~strip~upper
  if wanted == "PHONE" | wanted == "WIDE" then return wanted
  if value("ANDROID_DATA", , "ENVIRONMENT") \== "" then return "PHONE"   -- a phone counts its fine pixels
  signal on syntax name narrow
  if .SM~cxScreen >= 1000 then return "WIDE"
narrow:
  return "PHONE"
/* How high a window may be here, in dialog units: a phone's whole screen.    */
/* The display fits a window's width to the screen, so the screen's shape     */
/* says how many units go down it.  The window's title takes 24.              */
::method highest class
  use strict arg atLeast, atMost
  signal on syntax name unknown
  across = .SM~cxScreen
  down = .SM~cyScreen
  if across < 1 | down < 1 then return atLeast
  return max(atLeast, min(atMost, trunc(232 * down / across) - 30))
unknown:
  return atLeast
/* Widths for columns, by what stands in them: an Array that adds up to room. */
::method widthsFor unguarded
  use strict arg names, rows, room
  lengths = .array~new
  all = 0
  do column = 1 to names~items
    longest = names[column]~length + 1
    do row over rows
      longest = max(longest, row[column]~length)
    end
    lengths[column] = max(9, min(26, longest)) + 2
    all += lengths[column]
  end
  widths = .array~new
  do column = 1 to names~items
    widths[column] = trunc(room * lengths[column] / all)
  end
  return widths
/* columns: an Array of (label, width); rows: an Array of Arrays of texts    */
::method fillList unguarded
  use strict arg id, columns, rows
  list = self~newListView(id)
  list~deleteAll
  do while list~getColumnCount > 0
    list~deleteColumn(0)
  end
  number = 0
  do column over columns
    list~insertColumn(number, column[1], column[2])
    number += 1
  end
  do row over rows
    arguments = .array~new
    do i = 1 to row~items
      arguments[i + 2] = row[i]
    end
    list~sendWith("addRow", arguments)
  end
/* The number of the chosen row, 0 for none.                                  */
::method chosenRow unguarded
  use strict arg id
  return self~newListView(id)~selected + 1
::method fillCombo unguarded
  use strict arg id, texts, chosen = ""
  box = self~newComboBox(id)
  box~deleteAll
  at = 1
  number = 0
  do text over texts
    box~add(text)
    number += 1
    if text == chosen then at = number
  end
  if number > 0 then box~selectIndex(at)
::method tell unguarded
  use strict arg text, title = "notNotes"
  call MessageDialog text, self~hwnd, title, "OK", "INFORMATION"
::method sure unguarded
  use strict arg text
  return MessageDialog(text, self~hwnd, "notNotes", "YESNO", "QUESTION") = 6
::method pick unguarded             -- one of a few texts, or ""
  use strict arg title, texts
  ask = .NotNotesChooseDialog~new(title, texts)
  ask~execute("SHOWTOP")
  return ask~chosen
/* A file of this device: the phone's own picker, else the file box; or "".   */
::method askForFile unguarded
  signal on syntax name none
  android = .local~at("NOTNOTES.ANDROID")
  if android == .nil then do
    home = value("HOME", , "ENVIRONMENT")
    if home == "" then home = value("USERPROFILE", , "ENVIRONMENT")
    if home \== "" then home = home || .file~separator
    file = FileNameDialog(home, self~hwnd, "All files" || "00"x || "*.*" || "00"x, "LOAD", "Choose a file")
  end
  else file = android~pickFile
  if file == .nil | file == 0 then return ""
  return file~string~strip
none:
  notNotesLogger()~warn("no file could be asked for: line" sigl condition("C") condition("D"))
  self~tell("This device gave no way to choose a file.")
  return ""
/* A barcode: by the camera where there is one, else typed, or read by a hand */
/* scanner, which types.  "" when the person gave none.                       */
/* The ooRexx app 0.1-dev65 and an app of its own have a scanner (scan.cls);  */
/* before that another app on the phone is asked.                             */
::constant CODE_KINDS "QR_CODE DATA_MATRIX CODE_128 CODE_39 CODE_93 EAN_13 EAN_8"
::method askForCode unguarded
  use strict arg hint = "Hold the barcode in the frame"
  why = ""
  if .local~at("NOTNOTES.ANDROID") \== .nil then do
    scanner = self~classFrom("scan.cls", "SCANNER")
    if scanner \== .nil then do
      signal on syntax name noScan
      camera = self~classFrom("access.cls", "ACCESS")~of("CAMERA")
      if \camera~granted then camera~request
      code = scanner~scan(self~CODE_KINDS, hint)
      if code~ok then return code~text~strip
      if code~cancelled then return ""
      why = (code~answer code~howToFix)~strip
    end
    else do
      signal on syntax name noScan
      back = self~classFrom("intent.cls", "INTENT")~new("com.google.zxing.client.android.SCAN")~startForResult
      if back == .nil then return ""
      if back~ok then return back~extras["SCAN_RESULT"]~string~strip
      return ""
    end
  end
typed:
  signal off syntax
  ask = .NotNotesCodeDialog~new(why)
  if ask~execute("SHOWTOP") \= 1 then return ""
  return ask~code
noScan:
  notNotesLogger()~warn("no scan:" condition("C") condition("D"))
  why = "This phone could not scan."
  signal typed
/* A class of the Android app's own, or .nil in an app that has not got it.   */
::method classFrom private unguarded
  use strict arg file, name
  signal on syntax name none
  return .context~package~loadPackage(file)~publicClasses~at(name)
none:
  return .nil
/* Is there a way to open a file with the system's own program?  A starter    */
/* puts an object with the message "open" there.                              */
::method opener unguarded
  return .local~at("NOTNOTES.OPENER")
/* A rule's flow chart.  Its window is loaded the first time.                 */
::method showChart unguarded
  use strict arg title, text, said
  dialogs = .local~at("NOTNOTES.CHART")
  if dialogs == .nil then do
    dialogs = .context~package~loadPackage("NotNotesChart.cls")~publicClasses
    .local["NOTNOTES.CHART"] = dialogs
  end
  dialogs~at("NOTNOTESCHARTDIALOG")~new(title, text, said)~execute("SHOWTOP")
/* A person reads "Requests", notNotes calls it "Requests/1".                 */
::method said unguarded
  use strict arg identity
  if identity~right(2) == "/1" then return identity~left(identity~length - 2)
  return identity

/* ---- type a barcode -------------------------------------------------------- */
::class NotNotesCodeDialog public subclass UserDialog
::constant ID_CODE 100
::constant ID_SAID 101
::method init
  expose code why
  use strict arg why = ""
  self~init:super
  self~noAutoDetection
  code = ""
  self~create(6, 6, 220, 96, "Barcode", "CENTER")
::attribute code get unguarded
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 10, , "Type it, or use a hand scanner:")
  self~createEdit(self~ID_CODE, 6, 18, 208, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, 38, 208, 30, , "")
  self~createPushButton(IDOK, 59, 72, 74, 20, "DEFAULT", "OK")
  self~createPushButton(IDCANCEL, 140, 72, 74, 20, , "Cancel")
::method initDialog
  expose why
  self~newStatic(self~ID_SAID)~setText(why)
  self~newEdit(self~ID_CODE)~assignFocus
::method validate unguarded
  expose code
  code = self~newEdit(self~ID_CODE)~getText~strip
  return .true
::method module_version
  return "0.1-dev17"
::method module_lastChanged
  return "2027-01-01"

/* ---- choose one of a few names ------------------------------------------- */
::class NotNotesChooseDialog public subclass UserDialog
::constant ID_NAMES 100
::method init
  expose names chosen
  use strict arg title, names
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  chosen = ""
  self~create(6, 6, 220, 160, title, "CENTER")
::attribute chosen get unguarded
::method defineDialog
  self~createListBox(self~ID_NAMES, 6, 6, 208, 120, "NOTIFY")
  self~createPushButton(IDOK, 59, 134, 74, 20, "DEFAULT", "OK")
  self~createPushButton(IDCANCEL, 140, 134, 74, 20, , "Cancel")
  self~connectListBoxEvent(self~ID_NAMES, "DBLCLK", ok)
::method initDialog
  expose names
  box = self~newListBox(self~ID_NAMES)
  do name over names
    box~add(name)
  end
  if names~items > 0 then box~selectIndex(1)
::method validate unguarded
  expose chosen
  chosen = self~newListBox(self~ID_NAMES)~selected
  return .true
::method module_version
  return "0.1-dev17"
::method module_lastChanged
  return "2026-12-31"

::requires "ooDialog.cls"
::requires "NotNotesLog.cls"
