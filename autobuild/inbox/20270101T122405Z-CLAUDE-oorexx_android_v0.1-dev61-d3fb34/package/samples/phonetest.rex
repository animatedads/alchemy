/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.           */
/* This program is made available under the terms of the Common Public        */
/* License v1.0. A copy is at https://www.oorexx.org/license.html             */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2027-01-01.            */
/*----------------------------------------------------------------------------*/
/* phonetest.rex: what only a phone can prove of ooDialog's native dialogs.
 * One dialog after another, each with one thing to try and three buttons: Yes, No, Skip.
 * After a No it asks what was seen.  Back ends it early; the report holds what was done.
 * The report is shown, written to the console and put on the clipboard.
 * usage: phonetest.rex [the number of the first test]                              */
parse arg first .
if \first~datatype("W") then first = 1
if \.js~native then do
  say "phonetest: switch on 'Mode: native views' in the app's menu, then run this again."
  return 1
end
parse source . . me
.local~phoneFolder = filespec("location", me)
call writePicture .phoneFolder"phonetest_red.bmp", "2020E0"x          -- (blue, green, red)
call writePicture .phoneFolder"phonetest_grey.bmp", "A0A0A0"x

tests = .array~of(.TestKeyboard, .TestGo, .TestPassword, .TestTabs, .TestTurn, .TestDates, -
                  .TestPictures, .TestColours, .TestDrag, .TestHeld, .TestLong, .TestScroll, -
                  .TestSliders, .TestTree, .TestSmall)
report = .array~new
report~append("ooRexx on Android" .Android~value("appVersion") || ", native dialogs," .Android~model || ", Android" .Android~value("release"))
report~append("screen" .Android~widthPx "x" .Android~heightPx "density" .Android~density)
count. = 0
do i = first to tests~items
  test = tests[i]~new
  test~number = i; test~total = tests~items
  test~create(0, 0, 170, 190, "Test" i "of" tests~items, "CENTER")
  test~execute("SHOWTOP")
  word = test~answer
  if word == "" then do
    report~append(i "stopped here")
    leave
  end
  count.word = count.word + 1
  line = i test~name || ":" word
  if test~saw \== "" then line = line "| program saw:" test~saw~strip
  if test~remark \== "" then line = line "|" test~remark
  report~append(line)
end
report~append("Yes" count.YES || ", No" count.NO || ", Skip" count.SKIP)
text = report~makeString("L", "0a"x)
say text
.Android~clipboard = text
last = .Report~new
last~text = text
last~create(0, 0, 170, 190, "Report", "CENTER")
last~execute("SHOWTOP")
.local~phoneReport = report
return 0

/* a 24 by 24 bitmap of one colour (24 bit) */
writePicture: procedure
  use arg file, colour
  row = colour~copies(24)
  size = row~length * 24
  head = "BM" || le(54 + size) || le(0) || le(54) || le(40) || le(24) || le(24) || "01001800"x || le(0) || le(size) || le(2835) || le(2835) || le(0) || le(0)
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(head || row~copies(24))
  stream~close
  return
le: procedure
  return reverse(d2c(arg(1), 4))

::requires "ooDialog.cls"

/* ---- the frame of every test ------------------------------------------------ */
::class PhoneTest subclass UserDialog inherit CustomDraw
::attribute number
::attribute total
::attribute answer unguarded
::attribute remark unguarded
::attribute saw unguarded              -- what the program was told, for the report
::method init
  forward class (super) continue
  self~answer = ""; self~remark = ""; self~saw = ""
  return result
::method name abstract                 -- a few words for the report
::method ask abstract                  -- what to do and what should happen
::method body                          -- the controls of the test, from y 52 to y 160
::method ready                         -- their contents
::method defineDialog
  self~createStaticText(800, 6, 4, 158, 46, , self~ask)
  self~body
  self~createPushButton(901, 6, 170, 50, 16, , "Yes", onYes)
  self~createPushButton(902, 60, 170, 50, 16, , "No", onNo)
  self~createPushButton(903, 114, 170, 50, 16, , "Skip", onSkip)
::method initDialog
  self~ready
::method note unguarded
  use strict arg what
  if self~saw~length < 160 then self~saw = self~saw what
::method onYes unguarded
  self~answer = "YES"
  return self~finish
::method onNo unguarded
  self~answer = "NO"
  self~remark = .Android~askText("", "What did you see?")
  if self~remark == .nil then self~remark = ""
  return self~finish
::method onSkip unguarded
  self~answer = "SKIP"
  return self~finish

::method collect unguarded             -- what the controls hold at the end, into SAW
::method finish unguarded              -- (a fault in a test must not keep anybody in its dialog)
  signal on any name broke
  self~collect
  return self~ok
broke:
  self~saw = self~saw "(fault:" condition("o")~message")"
  return self~ok

/* ---- the tests -------------------------------------------------------------- */
::class TestKeyboard subclass PhoneTest
::method name;  return "keyboard keeps the size"
::method ask;   return "Tap the lower box and type a few letters. The dialog should keep its size, and the box should stay in sight above the keyboard. Did it?"
::method body
  self~createEdit(100, 10, 60, 150, 13)
  self~createEdit(101, 10, 146, 150, 13)
::method collect unguarded
  self~saw = '"'self~newEdit(101)~getText'"'

::class TestGo subclass PhoneTest
::method name;  return "space bar and Go key"
::method ask;   return "Type two words with a space between them, then press Go (or Enter) on the keyboard. The line below should show both words. Does it?"
::method body
  self~createEdit(100, 10, 60, 150, 13)
  self~createStaticText(101, 10, 84, 150, 12, , "(nothing yet)")
  self~createPushButton(102, 10, 104, 60, 15, "DEFAULT", "Find", onFind)
::method onFind unguarded
  text = self~newEdit(100)~getText
  self~newStatic(101)~setText("Found:" text)
  self~note('"'text'"')
  return 0

::class TestPassword subclass PhoneTest
::method name;  return "password dots, number keys"
::method ask;   return "Type in the upper box: it should show dots. Tap the lower box: the keyboard should change to numbers. Did both happen? (Use no real password.)"
::method body
  self~createEdit(100, 10, 60, 150, 13, "PASSWORD")
  self~createEdit(101, 10, 84, 150, 13, "NUMBER")
::method collect unguarded
  self~saw = self~newEdit(100)~getText~length "letters, number" self~newEdit(101)~getText     -- (never the letters themselves)

::class TestTabs subclass PhoneTest
::method name;  return "tabs"
::method ask;   return "Touch each of the three titles. The line in the tab should name the one you touched. Does it?"
::method body
  self~createTab(100, 10, 56, 150, 90)
  self~createStaticText(101, 24, 100, 110, 12, , "First")
  self~connectTabEvent(100, "SELCHANGE", onTab)
::method ready
  self~newTab(100)~addSequence("First", "Second", "Third")
::method onTab unguarded
  text = self~newTab(100)~selected
  self~newStatic(101)~setText(text)
  self~note(text)
  return 0

::class TestTurn subclass PhoneTest
::method name;  return "turned sideways"
::method ask;   return "Turn the phone on its side. All of this should be reached by scrolling, down to Yes and No, in letters as large as before. Turn it back. Was all well?"
::method body
  do i = 1 to 6
    self~createCheckBox(100 + i, 10, 50 + 16 * i, 150, 12, , "Line" i)
  end

::class TestDates subclass PhoneTest
::method name;  return "date and time"
::method ask;   return "Touch the date and choose another day. Touch the time and choose another time. Do both show what you chose?"
::method body
  self~createDateTimePicker(100, 10, 64, 150, 15, "SHORT")
  self~createDateTimePicker(101, 10, 90, 150, 15, "TIME")
::method collect unguarded
  self~saw = self~newDateTimePicker(100)~getDateTime~isoDate~left(10) self~newDateTimePicker(101)~getDateTime~isoDate~substr(12, 5)

::class TestPictures subclass PhoneTest
::method name;  return "pictures on buttons"
::method ask;   return "The first button should have a red square left of its word, the second above it, the third a red square alone. Turn off greys the first one's square. Is it so?"
::method body
  self~createPushButton(100, 10, 58, 74, 20, , "Left")
  self~createPushButton(101, 90, 58, 70, 40, , "Above")
  self~createPushButton(102, 10, 84, 30, 20, , "")
  self~createPushButton(103, 10, 120, 74, 16, , "Turn off", onOff)
::method ready
  do pair over .array~of(.array~of(100, "LEFT"), .array~of(101, "TOP"), .array~of(102, "CENTER"))
    list = .ImageList~create(.Size~new(24, 24), 24, 5, 0)
    do name over .array~of("red", "red", "red", "grey", "red")
      list~add(.Image~getImage(.phoneFolder"phonetest_"name".bmp"))
    end
    self~newPushButton(pair[1])~setImageList(list, .Rect~new(2, 2, 2, 2), pair[2])
  end
::method onOff unguarded
  self~newPushButton(100)~disable
  self~note("turned off")
  return 0

::class TestColours subclass PhoneTest
::method name;  return "coloured rows"
::method ask;   return "Every second row should have white letters on green. Scroll to the end and back: the colours should stay with their rows. Do they?"
::method init
  forward class (super) continue
  self~CustomDraw
  return 0
::method body
  self~createListView(100, 10, 54, 150, 108, "REPORT")
  self~customDrawControl(100, "ListView", onRow)
::method ready
  list = self~newListView(100)
  list~insertColumn(0, "Row", 60); list~insertColumn(1, "Kind", 60)
  do i = 1 to 30
    list~addRow(, , "Row" i, word("plain green", 1 + (i // 2 == 0)))
  end
::method onRow unguarded
  use arg it
  if it~item // 2 == 0 then return .false
  it~clrText = .Image~colorRef(255, 255, 255)
  it~clrTextBk = .Image~colorRef(0, 110, 50)
  return .true

::class TestDrag subclass PhoneTest
::method name;  return "a row dragged"
::method ask;   return "Rest a finger on a row of the left list until the phone buzzes, drag it to the right list and let go. It should go there. A quick drag should still scroll. Is it so?"
::method body
  self~createListView(100, 4, 54, 78, 108, "REPORT SHOWSELALWAYS")
  self~createListView(101, 88, 54, 78, 108, "REPORT")
::method ready
  expose dragging
  dragging = .false
  do id over .array~of(100, 101)
    self~newListView(id)~insertColumn(0, word("From To", id - 99), 60)
  end
  do i = 1 to 20
    self~newListView(100)~addRow(, , "Row" i)
  end
  mouse = .Mouse~new(self~newListView(100))
  mouse~connectEvent("LBUTTONDOWN", onDown)
  mouse~connectEvent("LBUTTONUP", onUp)
::method onDown unguarded
  expose dragging row
  use arg state, p, mouse
  row = self~newListView(100)~hitTestInfo(p)
  if row < 0 then return .false
  dragging = mouse~dragDetect(p)
  self~note("held row" row + 1)
  if dragging then mouse~capture
  return .true
::method onUp unguarded
  expose dragging row
  use arg state, p, mouse
  if \dragging then return .true
  dragging = .false
  mouse~releaseCapture
  from = self~newListView(100); to = self~newListView(101)
  from~mapWindowPoints(to~hwnd, p)
  box = to~clientRect
  if p~x >= box~left & p~x < box~right & p~y >= box~top & p~y < box~bottom then do
    to~addRow(, , from~itemText(row))
    from~delete(row)
    self~note("dropped")
  end
  else self~note("let go outside")
  return .true

::class TestHeld subclass PhoneTest
::method name;  return "arrow held down"
::method ask;   return "Hold the plus down. The number should go on by itself until you let go, and then stop. Does it?"
::method body
  self~createEdit(100, 10, 64, 60, 14, "NUMBER")
  self~createUpDown(101, 72, 64, 20, 14, "AUTOBUDDY BUDDYINT ARROWKEYS")
::method ready
  self~newUpDown(101)~setRange(0, 200)
  self~newUpDown(101)~setPosition(0)
::method collect unguarded
  self~saw = "stopped at" self~newUpDown(101)~getPosition

::class TestLong subclass PhoneTest
::method name;  return "long press menu"
::method ask;   return "Rest a finger on a row of the list. A menu should open. Choose Second. The line below should say so. Does it?"
::method body
  self~createListView(100, 10, 54, 150, 80, "REPORT SHOWSELALWAYS")
  self~createStaticText(101, 10, 142, 150, 12, , "(nothing yet)")
::method ready
  expose menu
  list = self~newListView(100)
  list~insertColumn(0, "Row", 100)
  do i = 1 to 5
    list~addRow(, , "Row" i)
  end
  menu = .PopupMenu~new(200)
  menu~insertItem(1, 201, "First", , , .true)
  menu~insertItem(2, 202, "Second", , , .true)
  menu~assignTo(self)
  menu~connectContextMenu(onMenu, list~hwnd)
::method onMenu unguarded
  expose menu
  use arg hwnd, x, y
  chosen = menu~track(.Point~new(x, y))
  words = "nothing"
  if chosen == 201 then words = "First"
  if chosen == 202 then words = "Second"
  self~newStatic(101)~setText("Chosen:" words)
  self~note(words)
  return .true

::class TestScroll subclass PhoneTest
::method name;  return "a long list stays"
::method ask;   return "Scroll to the end of the list and touch Line 58. The list should not jump, and Line 58 should stay marked. Is it so?"
::method body
  self~createListBox(100, 10, 54, 150, 90, "VSCROLL")
  self~createStaticText(101, 10, 150, 150, 12, , "(nothing yet)")
  self~connectListBoxEvent(100, "SELCHANGE", onLine)
::method ready
  do i = 1 to 60
    self~newListBox(100)~add("Line" i)
  end
::method onLine unguarded
  text = self~newListBox(100)~selected
  self~newStatic(101)~setText("Touched:" text)
  self~note(text)
  return 0

::class TestSliders subclass PhoneTest
::method name;  return "sliders"
::method ask;   return "Move the level slider and the upright one. Each should follow the finger, and the numbers should change. Do they?"
::method body
  self~createTrackBar(100, 10, 60, 110, 16)
  self~createTrackBar(101, 136, 56, 20, 100, "VERTICAL")
  self~createStaticText(102, 10, 90, 100, 12, , "level 0, upright 0")
  self~connectTrackBarEvent(100, "ENDTRACK", onSlide)
  self~connectTrackBarEvent(101, "ENDTRACK", onSlide)
::method onSlide unguarded
  text = "level" self~newTrackBar(100)~pos || ", upright" self~newTrackBar(101)~pos
  self~newStatic(102)~setText(text)
  self~saw = text
  return 0

::class TestTree subclass PhoneTest
::method name;  return "tree, and a label changed"
::method ask;   return "Touch Animals to open it. Touch Cat, then Cat again: a box should open to change its name. Change it. Does the tree show the new name?"
::method body
  self~createTreeView(100, 10, 54, 150, 104, "HASBUTTONS EDIT SHOWSELALWAYS")
  self~connectTreeViewEvent(100, "DEFAULTEDIT")
  self~connectTreeViewEvent(100, "SELCHANGED", onNode)
::method ready
  expose cat
  tree = self~newTreeView(100)
  top = tree~add("Animals")
  cat = tree~insert(top, , "Cat")
  tree~insert(top, , "Dog")
  tree~add("Plants")
::method onNode unguarded
  tree = self~newTreeView(100)
  self~note(tree~itemText(tree~selected))
  return 0
::method collect unguarded
  expose cat
  self~note("Cat is now" self~newTreeView(100)~itemText(cat))

::class TestSmall subclass PhoneTest
::method name;  return "letters large enough"
::method ask;   return "Are the letters in these dialogs large enough to read with ease, and the buttons large enough to touch without care?"
::method body
  self~createStaticText(100, 10, 60, 150, 24, , "The quick brown fox jumps over the lazy dog. 0123456789")
  self~createCheckBox(101, 10, 92, 150, 12, , "A check box")
  self~createRadioButton(102, 10, 108, 70, 12, , "One")
  self~createRadioButton(103, 84, 108, 70, 12, , "Other")

/* ---- the report ------------------------------------------------------------- */
::class Report subclass UserDialog
::attribute text
::method defineDialog
  self~createStaticText(800, 6, 4, 158, 20, , "Done. The report is on the clipboard: paste it into the chat.")
  self~createEdit(100, 6, 28, 158, 136, "MULTILINE READONLY VSCROLL")
  self~createPushButton(200, 6, 170, 70, 16, , "Copy again", onCopy)
  self~createPushButton(1, 94, 170, 70, 16, "DEFAULT", "Close")
::method initDialog
  self~newEdit(100)~setText(self~text)
::method onCopy unguarded
  .Android~clipboard = self~text
  .Android~toast("Copied")
  return 0
