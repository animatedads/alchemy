/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* WhatsAppArchiverDialogs.cls: WhatsAppArchive.cls shown with ooDialog.      */
/* Plain UserDialogs made in the program (no resource file), sized for a      */
/* phone held upright: 220 dialog units wide, what a finger touches 20 high.  */
/* An ordinary ooDialog program: it runs where ooDialog runs (Windows, Qt,    */
/* the web page, Android's native views).  The one Android-only thing, the    */
/* settings screen for file access, is asked for by name and its absence is   */
/* said, not assumed.                                                         */
/*                                                                            */
/* The screen: two tabs (Archive: phone to card; Retrieve: card to phone),    */
/* each with its own range of date and time; the kinds of media with a box    */
/* each; Preview counts what the range holds and moves nothing; the action    */
/* button then says how many and moves them on a thread of its own, with a    */
/* progress bar, and is Stop while it runs.                                   */

::requires "ooDialog.cls"
::requires "WhatsAppArchive.cls"

/* ---- the move's watcher: passes each file to the dialog ------------------- */
::class WaaDialogWatcher subclass WaaObserver
::method init
  expose dialog
  use strict arg dialog
::method progress unguarded
  expose dialog
  use strict arg done, total, item, note
  dialog~moved(done, total, item, note)
::method stopRequested unguarded
  expose dialog
  return dialog~stopWanted
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- the main window ------------------------------------------------------ */
::class WaaMainDialog public subclass UserDialog

::constant ID_TAB        100
::constant ID_DIRECTION  101
::constant ID_FROM_DATE  102
::constant ID_FROM_TIME  103
::constant ID_TO_DATE    104
::constant ID_TO_TIME    105
::constant ID_PRESET     106
::constant ID_LIST       107
::constant ID_STATUS     108
::constant ID_PROGRESS   109
::constant ID_PREVIEW    110
::constant ID_ACTION     111
::constant ID_SETUP      112
::constant ID_FREE       113
::constant ID_ALL        114
::constant ID_NONE       115
::constant ID_VERIFY     116
::constant CUSTOM        "Custom range"

::method init
  expose engine mode ranges presets preview working stopWanted loading shownRange shownKinds
  use strict arg engine
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  mode = "ARCHIVE"
  presets = .directory~new
  presets["ARCHIVE"] = "All dates"
  presets["RETRIEVE"] = "Last 7 days"
  ranges = .directory~new
  ranges["ARCHIVE"] = .WaaRange~preset(presets["ARCHIVE"])
  ranges["RETRIEVE"] = .WaaRange~preset(presets["RETRIEVE"])
  preview = .nil
  working = .false
  stopWanted = .false
  loading = .false
  shownRange = ""
  shownKinds = ""
  self~create(6, 6, 220, 290, "WhatsApp Archiver", "CENTER")

::attribute stopWanted unguarded
::attribute working unguarded

::method defineDialog
  self~createTab(self~ID_TAB, 6, 6, 208, 20)
  self~createStaticText(self~ID_DIRECTION, 6, 29, 208, 18, , "")
  self~createStaticText(-1, 6, 55, 26, 10, , "From")
  self~createDateTimePicker(self~ID_FROM_DATE, 34, 50, 96, 20, "SHORT")
  self~createEdit(self~ID_FROM_TIME, 134, 50, 40, 20)
  self~createStaticText(-1, 6, 79, 26, 10, , "To")
  self~createDateTimePicker(self~ID_TO_DATE, 34, 74, 96, 20, "SHORT")
  self~createEdit(self~ID_TO_TIME, 134, 74, 40, 20)
  self~createStaticText(-1, 178, 55, 36, 10, , "hh:mm")
  self~createStaticText(-1, 178, 79, 36, 10, , "hh:mm")
  self~createStaticText(-1, 6, 103, 26, 10, , "Range")
  self~createComboBox(self~ID_PRESET, 34, 98, 180, 100, "LIST")
  self~createListView(self~ID_LIST, 6, 122, 208, 70, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createPushButton(self~ID_ALL, 6, 193, 49, 16, , "All", onAll)
  self~createPushButton(self~ID_NONE, 59, 193, 49, 16, , "None", onNone)
  self~createPushButton(self~ID_VERIFY, 165, 193, 49, 16, , "Verify", onVerify)
  self~createStaticText(self~ID_STATUS, 6, 211, 208, 20, , "")
  self~createProgressBar(self~ID_PROGRESS, 6, 235, 208, 8)
  self~createPushButton(self~ID_PREVIEW, 6, 249, 49, 20, , "Preview", onPreview)
  self~createPushButton(self~ID_ACTION, 59, 249, 49, 20, , "Archive", onAction)
  self~createPushButton(self~ID_SETUP, 112, 249, 49, 20, , "Setup", onSetup)
  self~createPushButton(IDOK, 165, 249, 49, 20, , "Close")
  self~createStaticText(self~ID_FREE, 6, 274, 208, 10, , "")
  self~connectTabEvent(self~ID_TAB, "SELCHANGE", onTab)
  self~connectComboBoxEvent(self~ID_PRESET, "SELCHANGE", onPreset)
  self~connectDateTimePickerEvent(self~ID_FROM_DATE, "DATETIMECHANGE", onRangeTouched)
  self~connectDateTimePickerEvent(self~ID_TO_DATE, "DATETIMECHANGE", onRangeTouched)
  self~connectEditEvent(self~ID_FROM_TIME, "CHANGE", onRangeTouched)
  self~connectEditEvent(self~ID_TO_TIME, "CHANGE", onRangeTouched)
  self~connectListViewEvent(self~ID_LIST, "CHECKBOXCHANGED", onKindTouched)

::method initDialog
  expose engine loading shownKinds
  loading = .true
  self~newTab(self~ID_TAB)~addSequence("Archive", "Retrieve")
  list = self~newListView(self~ID_LIST)
  list~addExtendedStyle("FULLROWSELECT CHECKBOXES")
  list~insertColumn(0, "Media", 100)
  list~insertColumn(1, "Files", 40)
  list~insertColumn(2, "Size", 56)
  do folder over engine~settings~folders
    row = list~addRow( , , folder~title, "", "")
    list~check(row)
  end
  combo = self~newComboBox(self~ID_PRESET)
  combo~add(self~CUSTOM)
  do name over .WaaRange~presetNames
    combo~add(name)
  end
  self~newProgressBar(self~ID_PROGRESS)~setRange(0, 100)
  shownKinds = self~kindsKey
  loading = .false
  self~showMode
  self~showFree
  self~status(self~readiness)

/* what stands in the way of the shown operation, or what to do next */
::method readiness unguarded
  expose engine mode
  state = engine~phoneState
  if state \== "" then return state
  state = engine~archiveState
  if state \== "" then return state
  if mode == "ARCHIVE" then return "Choose a range, then Preview."
  if engine~runs~items == 0 then return "Nothing has been archived yet."
  return "Choose a range, then Preview."

/* the shown operation's words, range and button */
::method showMode unguarded
  expose engine mode ranges presets loading
  settings = engine~settings
  card = settings~archiveRoot
  if card == "" then card = "(no archive folder: Setup)"
  if mode == "ARCHIVE" then text = "Phone to card, by the file's date." || .endOfLine || card
  else text = "Card back to WhatsApp, by the date it had." || .endOfLine || card
  self~newStatic(self~ID_DIRECTION)~setText(text)
  loading = .true
  self~showRange(ranges[mode])
  self~choosePreset(presets[mode])
  loading = .false
  self~forgetPreview

/* the Range box put on a name: by its place, which every renderer has (Custom is the first) */
::method choosePreset unguarded
  use strict arg name
  place = 1
  at = 1
  do candidate over .WaaRange~presetNames
    at = at + 1
    if candidate == name then place = at
  end
  self~newComboBox(self~ID_PRESET)~selectIndex(place)

::method showRange unguarded
  expose shownRange
  use strict arg range
  self~newDateTimePicker(self~ID_FROM_DATE)~setDateTime(range~from)
  self~newEdit(self~ID_FROM_TIME)~setText(.WaaRange~timeText(range~from))
  self~newDateTimePicker(self~ID_TO_DATE)~setDateTime(range~to)
  self~newEdit(self~ID_TO_TIME)~setText(.WaaRange~timeText(range~to))
  shownRange = self~rangeKey

/* What the four range controls show, as one text.  A renderer may tell of a  */
/* value the program set itself, and later, through its queue of events; a    */
/* change is a person's only when the controls no longer show what was set.   */
::method rangeKey unguarded
  key = self~newDateTimePicker(self~ID_FROM_DATE)~getDateTime~isoDate~left(10)
  key = key self~newEdit(self~ID_FROM_TIME)~getText~strip
  key = key self~newDateTimePicker(self~ID_TO_DATE)~getDateTime~isoDate~left(10)
  key = key self~newEdit(self~ID_TO_TIME)~getText~strip
  return key

/* the boxes of the kinds, as one text (the same reason) */
::method kindsKey unguarded
  expose engine
  list = self~newListView(self~ID_LIST)
  key = ""
  row = 0
  do folder over engine~settings~folders
    key = key || list~isChecked(row)
    row = row + 1
  end
  return key

/* the range the controls show, or .nil with the reason in the status line */
::method readRange unguarded
  from = .WaaRange~moment(self~newDateTimePicker(self~ID_FROM_DATE)~getDateTime, self~newEdit(self~ID_FROM_TIME)~getText, 0)
  if from == .nil then do
    self~status("The From time must be hh:mm, 00:00 to 23:59.")
    return .nil
  end
  to = .WaaRange~moment(self~newDateTimePicker(self~ID_TO_DATE)~getDateTime, self~newEdit(self~ID_TO_TIME)~getText, 59)
  if to == .nil then do
    self~status("The To time must be hh:mm, 00:00 to 23:59.")
    return .nil
  end
  range = .WaaRange~new(from, to)
  if \range~valid then do
    self~status("From is after To.")
    return .nil
  end
  return range

/* the kinds whose box is turned on */
::method chosenFolders unguarded
  expose engine
  list = self~newListView(self~ID_LIST)
  chosen = .array~new
  row = 0
  do folder over engine~settings~folders
    if list~isChecked(row) then chosen~append(folder)
    row = row + 1
  end
  return chosen

::method verb unguarded
  expose mode
  if mode == "ARCHIVE" then return "Archive"
  return "Retrieve"

/* a preview is for the range and kinds it was made with: a change ends it */
::method forgetPreview unguarded
  expose engine preview working
  if working then return
  preview = .nil
  self~newPushButton(self~ID_ACTION)~setText(self~verb)
  list = self~newListView(self~ID_LIST)
  row = 0
  do folder over engine~settings~folders
    list~setItemText(row, 1, "")
    list~setItemText(row, 2, "")
    row = row + 1
  end
  self~newProgressBar(self~ID_PROGRESS)~setPos(0)

::method status unguarded
  use strict arg text
  self~newStatic(self~ID_STATUS)~setText(text)
  say "WhatsApp Archiver:" text

::method showFree unguarded
  expose engine
  settings = engine~settings
  phone = engine~freeBytes(settings~mediaRoot)
  card = engine~freeBytes(settings~archiveRoot)
  if card == "" then do
    if settings~archiveRoot \== "" then card = engine~freeBytes(.File~new(settings~archiveRoot)~parent)
  end
  self~newStatic(self~ID_FREE)~setText("Free: phone" .WhatsAppArchive~bytesText(phone) || ", card" .WhatsAppArchive~bytesText(card))

/* ---- events ---- */
::method onTab unguarded
  expose mode ranges working
  chosen = self~newTab(self~ID_TAB)~selected~upper
  if working then do                       -- (a move runs: the tab goes back)
    if chosen \== mode then self~newTab(self~ID_TAB)~selectIndex((mode == "RETRIEVE")~?(1, 0))
    return
  end
  if chosen \== "ARCHIVE" then do
    if chosen \== "RETRIEVE" then return
  end
  if chosen == mode then return
  kept = self~readRange                    -- (what was typed for the tab that is left)
  if kept \== .nil then ranges[mode] = kept
  mode = chosen
  self~showMode
  self~status(self~readiness)

::method onPreset unguarded
  expose mode ranges presets loading
  if loading then return
  name = self~newComboBox(self~ID_PRESET)~selected
  if name == "" then return
  presets[mode] = name
  if name == self~CUSTOM then return
  ranges[mode] = .WaaRange~preset(name)
  loading = .true
  self~showRange(ranges[mode])
  loading = .false
  self~forgetPreview
  self~status(name || ":" ranges[mode]~text)

::method onRangeTouched unguarded
  expose mode presets loading shownRange
  if loading then return
  now = self~rangeKey
  if now == shownRange then return
  shownRange = now
  presets[mode] = self~CUSTOM
  loading = .true
  self~choosePreset(self~CUSTOM)
  loading = .false
  self~forgetPreview

::method onKindTouched unguarded
  expose loading shownKinds
  if loading then return
  now = self~kindsKey
  if now == shownKinds then return
  shownKinds = now
  self~forgetPreview

/* all the boxes at once: in native views one box takes two touches */
::method onAll unguarded
  self~setBoxes(.true)

::method onNone unguarded
  self~setBoxes(.false)

::method setBoxes unguarded
  expose engine working loading shownKinds
  use strict arg on
  if working then return
  list = self~newListView(self~ID_LIST)
  loading = .true
  row = 0
  do folder over engine~settings~folders
    if on then list~check(row)
    else list~uncheck(row)
    row = row + 1
  end
  shownKinds = self~kindsKey
  loading = .false
  self~forgetPreview

/* Verify: the card against its indexes; no file is changed. */
::method onVerify unguarded
  expose engine working
  if working then return
  state = engine~archiveState
  if state \== "" then do
    self~status(state)
    return
  end
  self~status("Checking the card.")
  self~status(engine~verify~summary)

/* Preview: count what the range holds; nothing is moved. */
::method onPreview unguarded
  expose engine mode ranges preview working
  numeric digits 20
  if working then return
  range = self~readRange
  if range == .nil then return
  ranges[mode] = range
  folders = self~chosenFolders
  if folders~items == 0 then do
    self~status("Turn on at least one kind of media.")
    return
  end
  if mode == "ARCHIVE" then state = engine~phoneState
  else state = engine~archiveState
  if state \== "" then do
    self~status(state)
    return
  end
  if mode == "ARCHIVE" then found = engine~scanPhone(range, folders)
  else found = engine~scanArchive(range, folders)
  counts = .directory~new
  sizes = .directory~new
  do item over found
    key = item~folder~archiveName
    if \counts~hasIndex(key) then do
      counts[key] = 0
      sizes[key] = 0
    end
    counts[key] = counts[key] + 1
    sizes[key] = sizes[key] + item~size
  end
  list = self~newListView(self~ID_LIST)
  row = 0
  do folder over engine~settings~folders
    key = folder~archiveName
    if counts~hasIndex(key) then do
      list~setItemText(row, 1, counts[key])
      list~setItemText(row, 2, .WhatsAppArchive~bytesText(sizes[key]))
    end
    else do
      list~setItemText(row, 1, "")
      list~setItemText(row, 2, "")
    end
    row = row + 1
  end
  self~newProgressBar(self~ID_PROGRESS)~setPos(0)
  self~showFree
  if found~items == 0 then do
    preview = .nil
    self~newPushButton(self~ID_ACTION)~setText(self~verb)
    self~status("No files" range~text || ".")
    return
  end
  preview = found
  self~newPushButton(self~ID_ACTION)~setText(self~verb found~items)
  self~status(found~items "file" || self~plural(found~items) || "," .WhatsAppArchive~bytesText(.WhatsAppArchive~totalBytes(found)) || "," range~text || ". Press" self~verb found~items "to move.")

::method plural unguarded
  use strict arg count
  if count = 1 then return ""
  return "s"

/* The action button: Stop while a move runs; a preview first if there is     */
/* none; else the move, on a thread of its own so the screen stays alive.     */
::method onAction unguarded
  expose preview working stopWanted
  if working then do
    stopWanted = .true
    self~status("Stopping after this file.")
    return
  end
  if preview == .nil then do
    self~onPreview
    return
  end
  working = .true
  stopWanted = .false
  self~newPushButton(self~ID_ACTION)~setText("Stop")
  self~newPushButton(self~ID_PREVIEW)~disable
  self~newPushButton(self~ID_SETUP)~disable
  self~newPushButton(self~ID_ALL)~disable
  self~newPushButton(self~ID_NONE)~disable
  self~newPushButton(self~ID_VERIFY)~disable
  self~start("work")

::method work unguarded
  expose engine mode preview working stopWanted
  items = preview
  watcher = .WaaDialogWatcher~new(self)
  if mode == "ARCHIVE" then outcome = engine~archive(items, watcher)
  else outcome = engine~retrieve(items, watcher)
  working = .false
  stopWanted = .false
  self~newPushButton(self~ID_PREVIEW)~enable
  self~newPushButton(self~ID_SETUP)~enable
  self~newPushButton(self~ID_ALL)~enable
  self~newPushButton(self~ID_NONE)~enable
  self~newPushButton(self~ID_VERIFY)~enable
  self~forgetPreview
  if outcome~problem == "" then do
    if \outcome~stopped then self~newProgressBar(self~ID_PROGRESS)~setPos(100)
  end
  text = outcome~summary || "."
  if outcome~failed~items > 0 then text = text "First:" outcome~failed[1]
  self~showFree
  self~status(text)

/* told by the watcher after each file, on the move's thread */
::method moved unguarded
  use strict arg done, total, item, note
  self~newProgressBar(self~ID_PROGRESS)~setPos(done * 100 % total)
  if note == "" then note = "moved"
  else if note == "exists" then note = "already there"
  self~status(done "of" total || ":" item~name || "," note)

::method onSetup unguarded
  expose engine working
  if working then return
  setup = .WaaSetupDialog~new(engine~settings)
  setup~execute("SHOWTOP")
  if \setup~saved then return
  self~showMode
  self~showFree
  self~status(self~readiness)

/* Close and Back: not while files are on their way */
::method ok unguarded
  expose working
  if working then do
    self~status("A move is running: press Stop first.")
    return 0
  end
  return self~ok:super

::method cancel unguarded
  expose working
  if working then do
    self~status("A move is running: press Stop first.")
    return 0
  end
  return self~cancel:super

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- Setup: the two folders, and Android's file access -------------------- */
::class WaaSetupDialog public subclass UserDialog

::constant ID_MEDIA    200
::constant ID_ARCHIVE  201
::constant ID_NOTE     202
::constant ID_FIND     203
::constant ID_ACCESS   204
::constant ANDROID_PACKAGE "com.rasenfalcon.oorexx"

::method init
  expose settings saved
  use strict arg settings
  self~init:super
  self~noAutoDetection
  saved = .false
  self~create(6, 6, 220, 172, "Setup", "CENTER")

::attribute saved get

::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 10, , "WhatsApp's media folder on the phone")
  self~createEdit(self~ID_MEDIA, 6, 18, 208, 20, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 44, 208, 10, , "Archive folder on the SD card")
  self~createEdit(self~ID_ARCHIVE, 6, 56, 208, 20, "AUTOSCROLLH")
  self~createPushButton(self~ID_FIND, 6, 82, 102, 20, , "Find SD card", onFind)
  self~createPushButton(self~ID_ACCESS, 112, 82, 102, 20, , "Allow file access", onAccess)
  self~createStaticText(self~ID_NOTE, 6, 108, 208, 36, , "")
  self~createPushButton(IDOK, 6, 148, 102, 20, , "Save")
  self~createPushButton(IDCANCEL, 112, 148, 102, 20, , "Cancel")

::method initDialog
  expose settings
  self~newEdit(self~ID_MEDIA)~setText(settings~mediaRoot)
  self~newEdit(self~ID_ARCHIVE)~setText(settings~archiveRoot)
  self~note("On Android the app needs 'All files access' to reach WhatsApp's media and the card.")

::method note unguarded
  use strict arg text
  self~newStatic(self~ID_NOTE)~setText(text)
  say "WhatsApp Archiver setup:" text

::method onFind unguarded
  expose settings
  card = .WaaSettings~findCard
  if card == "" then do
    self~note("No SD card is seen under /storage. Type the folder, or allow file access first.")
    return
  end
  self~newEdit(self~ID_ARCHIVE)~setText(card || "/" || settings~ARCHIVE_NAME)
  self~note("Card found:" card)

/* Android's own screen where a person allows this app all files.  Only       */
/* Android has it: the Intent class is asked for by name, and its absence is  */
/* said.                                                                      */
::method onAccess unguarded
  signal on syntax name noAccessScreen
  intents = .context~package~loadPackage("intent.cls")
  intentClass = intents~findPublicClass("Intent")
  intentClass~new("android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION", "package:" || self~ANDROID_PACKAGE)~start
  self~note("Turn on 'Allow access to manage all files' for ooRexx, then come back.")
  return
noAccessScreen:
  say "WhatsApp Archiver setup: the file access screen could not be opened: rc" rc "line" sigl condition("C") condition("D")
  self~note("The file access screen could not be opened here. On Android: Settings, Apps, ooRexx, All files access.")
  return

::method ok unguarded
  expose settings saved
  media = self~trimmed(self~newEdit(self~ID_MEDIA)~getText)
  archive = self~trimmed(self~newEdit(self~ID_ARCHIVE)~getText)
  if media == "" then do
    self~note("The media folder can't be empty.")
    return 0
  end
  settings~mediaRoot = media
  settings~archiveRoot = archive
  if \settings~save then say "WhatsApp Archiver setup: the settings file could not be written:" settings~file
  saved = .true
  return self~ok:super

/* a folder as typed, without blanks around it or a slash at its end */
::method trimmed
  use strict arg text
  text = text~strip
  do while text~length > 1 & text~right(1) == "/"
    text = text~left(text~length - 1)
  end
  return text

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"
