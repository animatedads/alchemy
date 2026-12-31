/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* t02_drive.rex: the whole application worked by events in ooDialog's native */
/* renderer for Android, without a finger, against a phone and a card made of */
/* folders.  It needs oorexx_android's test host and stand-in:                */
/*   OOD_RENDERER=native ANDROIDFAKE=1 hosttest FILES tests/t02_drive.rex --dir SRC --arg WORK */
/* SRC is this package's src folder (or the unpacked .rxa), WORK a folder for */
/* the made-up phone and card.  The last line is T02_DRIVE n passed, m failed.*/
/* Touches are put into the queue (.Android~inject), so the program's own     */
/* thread delivers them, as a real touch is.                                  */
parse arg work
work = work~strip || "/waa_t02_" || .DateTime~new~ticks
phone = work || "/phone/Media"
card = work || "/card"
call makeTree phone, card
settingsFile = work || "/whatsapp_archiver.cfg"
settings = .WaaSettings~new(settingsFile)
settings~mediaRoot = phone
settings~archiveRoot = card || "/WhatsApp_Archive"
settings~save
.Driver~new(phone, card, settingsFile)~start("drive")
call "WhatsAppArchiver.rex" settingsFile
return 0

makeTree: procedure
  use arg tPhone, tCard
  now = .DateTime~new
  day = .DateTime~new(now~year, now~month, now~day, 0, 0, 0)
  made = .File~new(tCard)~makeDirs
  call makeFile tPhone || "/WhatsApp Images/Sent/IMG-OLD-WA0001.jpg", day~addDays(-100)~addMinutes(570), 1000
  call makeFile tPhone || "/WhatsApp Video/Private/VID-OLD-WA0001.mp4", day~addDays(-100)~addMinutes(720), 5000
  call makeFile tPhone || "/WhatsApp Video/Private/.nomedia", day~addDays(-100), 0
  call makeFile tPhone || "/WhatsApp Audio/Sent/AUD-OLD-WA0001.opus", day~addDays(-100)~addMinutes(1430), 700
  call makeFile tPhone || "/WhatsApp Audio/Private/PTT-MID-WA0001.opus", day~addDays(-10)~addMinutes(600), 800
  call makeFile tPhone || "/WhatsApp Video/Sent/VID-MID-WA0001.mp4", day~addDays(-10)~addMinutes(700), 9000
  call makeFile tPhone || "/WhatsApp Documents/Sent/DOC-NEW-WA0001.pdf", day~addMinutes(5), 2000
  call makeFile tPhone || "/WhatsApp Images/Sent/IMG-NEW-WA0001.jpg", day~addMinutes(15), 1500
  return

makeFile: procedure
  use arg fPath, fMoment, fSize
  made = .File~new(filespec("location", fPath))~makeDirs
  fStream = .stream~new(fPath)
  fStream~open("write replace")
  if fSize > 0 then fStream~charOut(copies("x", fSize))
  fStream~close
  .File~new(fPath)~lastModified = fMoment
  return

::requires "WhatsAppArchive.cls"

::class Driver
::method init
  expose phone card settingsFile passed failed
  use strict arg phone, card, settingsFile
  passed = 0; failed = 0

::method check
  expose passed failed
  use strict arg name, ok, shown = ""
  if ok then do
    passed = passed + 1
    say "PASS " name
  end
  else do
    failed = failed + 1
    say "FAIL " name "[" || shown || "]"
  end

::method renderer
  page = .local~alchemy.js
  if page == .nil then return .nil
  return page~page~renderer
::method top
  renderer = self~renderer
  return renderer~dialog(renderer~topDialog)
::method touch                      -- a button of the top dialog, by its id
  use strict arg id
  .local~alchemy.android~inject(self~top~control(id)~nativeView, "click")
::method textOf
  use strict arg id
  return self~top~control(id)~text
/* wait until the control's text holds WANTED; its text when it does or time is up */
::method waitText
  use strict arg id, wanted, seconds = 10
  text = ""
  do tries = 1 to seconds * 10
    text = self~textOf(id)
    if text~pos(wanted) > 0 then return text
    call SysSleep 0.1
  end
  return text
::method preset                     -- a line of the Range combo box, by its place (1: Custom range)
  use strict arg place
  .local~alchemy.android~inject(self~top~control(106)~nativeView, "select", place)
  call SysSleep 0.3
::method tab
  use strict arg text
  do c over self~top~all
    if c~kind == "TAB" then c~touchText(text, .true)
  end
  call SysSleep 0.3
::method filesOn
  use strict arg root
  count = 0
  call SysFileTree root || "/*", "found.", "FS"
  do i = 1 to found.0
    name = filespec("name", found.i)
    if name~left(1) \== "." then do
      if name \== "WAA_INDEX.txt" then do
        if name \== "archiver.log" then count = count + 1
      end
    end
  end
  return count

::method drive unguarded
  expose phone card settingsFile passed failed
  do tries = 1 to 100
    renderer = self~renderer
    if renderer \== .nil then if renderer~keys~items > 0 then leave
    call SysSleep 0.1
  end
  call SysSleep 0.5
  main = self~top
  self~check("the window is up", main~caption == "WhatsApp Archiver", main~caption)
  text = self~waitText(108, "Preview")
  self~check("it says what to do first", text == "Choose a range, then Preview.", text)
  text = self~textOf(101)
  self~check("the direction and the card are shown", text~pos("Phone to card") > 0 & text~pos(card) > 0, text)
  text = self~textOf(113)
  self~check("free room is shown", text~pos("Free: phone") > 0, text)

  /* Archive, all dates: a preview moves nothing */
  self~touch(110)
  text = self~waitText(108, "Press Archive")
  self~check("preview of all dates: 7 files", text~pos("7 files, 20 KB") == 1 & text~pos("Press Archive 7 to move.") > 0, text)
  self~check("the button says how many", self~textOf(111) == "Archive 7", self~textOf(111))
  self~check("a preview moved nothing", self~filesOn(phone) == 7 & self~filesOn(card) == 0, self~filesOn(phone) self~filesOn(card))

  /* a preset: older than 30 days */
  self~preset(7)
  text = self~waitText(108, "Older than 30 days")
  self~check("the preset's range is said", text~pos("Older than 30 days: 2009-01-01 00:00 to") == 1, text)
  self~check("a new range ends the preview", self~textOf(111) == "Archive", self~textOf(111))
  self~touch(111)                                   -- (no preview yet: the button makes one)
  text = self~waitText(108, "Press Archive")
  self~check("older than 30 days: 3 files", text~pos("3 files, 7 KB") == 1 & self~textOf(111) == "Archive 3", text)
  self~touch(111)
  text = self~waitText(108, "Archived")
  self~check("3 archived", text == "Archived 3 files, 7 KB.", text)
  self~check("they are on the card, 4 are left on the phone", self~filesOn(phone) == 4 & self~filesOn(card) == 3, self~filesOn(phone) self~filesOn(card))
  self~check("the dot file stayed on the phone", SysFileExists(phone || "/WhatsApp Video/Private/.nomedia"))
  self~check("the button is itself again", self~textOf(111) == "Archive", self~textOf(111))

  /* a range of time inside today: from 00:10 */
  self~preset(3)                                    -- Today
  text = self~waitText(108, "Today:")
  .local~alchemy.android~inject(self~top~control(103)~nativeView, "change", "00:10")
  call SysSleep 0.3
  self~touch(110)
  text = self~waitText(108, "Press Archive")
  self~check("today from 00:10: 1 file of today's 2", text~pos("1 file, 1 KB") == 1, text)
  .local~alchemy.android~inject(self~top~control(103)~nativeView, "change", "7pm")
  call SysSleep 0.3
  self~touch(110)
  text = self~waitText(108, "hh:mm")
  self~check("a time that is not one is refused", text == "The From time must be hh:mm, 00:00 to 23:59.", text)
  .local~alchemy.android~inject(self~top~control(103)~nativeView, "change", "00:00")
  call SysSleep 0.3

  /* Retrieve: its own range (last 7 days) holds nothing that was archived */
  self~tab("Retrieve")
  text = self~waitText(101, "Card back")
  self~check("the Retrieve tab", text~pos("Card back to WhatsApp") == 1 & self~textOf(111) == "Retrieve", text "/" self~textOf(111))
  self~touch(110)
  text = self~waitText(108, "No files")
  self~check("last 7 days: nothing on the card", text~pos("No files") == 1, text)
  self~preset(2)                                    -- All dates
  call SysSleep 0.2
  self~touch(110)
  text = self~waitText(108, "Press Retrieve")
  self~check("all dates: the 3 that were archived", text~pos("3 files, 7 KB") == 1 & self~textOf(111) == "Retrieve 3", text)
  self~touch(111)
  text = self~waitText(108, "Retrieved")
  self~check("3 retrieved", text == "Retrieved 3 files, 7 KB.", text)
  self~check("all 7 are on the phone again, the card holds none", self~filesOn(phone) == 7 & self~filesOn(card) == 0, self~filesOn(phone) self~filesOn(card))
  old = .File~new(phone || "/WhatsApp Video/Private/VID-OLD-WA0001.mp4")~lastModified
  self~check("with the time it had", old~normalTime == "12:00:00" & (.DateTime~new - old)~days >= 99, old~isoDate)

  /* back on Archive: its range was kept */
  self~tab("Archive")
  text = self~waitText(101, "Phone to card")
  self~check("the Archive tab kept its own range", self~textOf(103) == "00:00" & self~textOf(111) == "Archive", self~textOf(103))

  /* a kind turned off: a second touch of the chosen row turns its box (the range is today's) */
  list = .nil
  do c over self~top~all
    if c~kind == "LISTVIEW" then list = c
  end
  .local~alchemy.android~inject(list~nativeView, "select", 1)
  call SysSleep 0.3
  .local~alchemy.android~inject(list~nativeView, "select", 1)
  call SysSleep 0.3
  self~touch(110)
  text = self~waitText(108, "Press Archive")
  self~check("today without Images sent: 1 file of 2", text~pos("1 file, 2 KB") == 1, text)
  .local~alchemy.android~inject(list~nativeView, "select", 1)
  call SysSleep 0.3
  self~check("a box turned ends the preview", self~textOf(111) == "Archive", self~textOf(111))

  /* All and None (D1.6), Verify (D1.2) */
  self~touch(115)                                   -- None
  call SysSleep 0.3
  self~touch(110)
  text = self~waitText(108, "at least one")
  self~check("None turns every box off", text == "Turn on at least one kind of media.", text)
  self~touch(114)                                   -- All
  call SysSleep 0.3
  self~touch(110)
  text = self~waitText(108, "Press Archive")
  self~check("All turns every box on: today's 2 files", text~pos("2 files") == 1, text)
  self~touch(116)                                   -- Verify
  text = self~waitText(108, "archived yet")
  self~check("Verify with nothing on the card", text == "Nothing has been archived yet.", text)

  /* Stop while a move runs (D1.1) */
  do i = 1 to 1500
    one = phone || "/WhatsApp Images/Sent/IMG-STOP-" || i || ".jpg"
    stream = .stream~new(one)
    stream~open("write replace")
    stream~charOut("xxxxxxxxxx")
    stream~close
    .File~new(one)~lastModified = .DateTime~new~addDays(-200)
  end
  self~preset(2)                                    -- All dates
  self~touch(110)
  total = self~filesOn(phone)
  text = self~waitText(108, "Press Archive" total "to", 60)
  self~touch(111)
  text = self~waitText(111, "Stop")
  self~touch(111)
  text = self~waitText(108, "stopped.", 30)
  self~check("Stop ends the move", text~pos("; stopped.") > 0, text)
  onPhone = self~filesOn(phone)
  onCard = self~filesOn(card)
  self~check("none lost, none doubled", onPhone + onCard == total & onCard > 0 & onPhone > 0, onPhone onCard total)
  self~touch(116)
  text = self~waitText(108, "Checked")
  self~check("and the stopped run verifies", text~pos("all as indexed") > 0, text)

  /* Setup */
  self~touch(112)
  call SysSleep 1
  setup = self~top
  self~check("Setup is up", setup~caption == "Setup", setup~caption)
  self~check("it shows the two folders", self~textOf(200) == phone & self~textOf(201) == card || "/WhatsApp_Archive", self~textOf(200) self~textOf(201))
  self~touch(204)
  text = self~waitText(202, "ooRexx")
  self~check("Allow file access asks Android for its screen", text~pos("Turn on") == 1, text)
  .local~alchemy.android~inject(setup~control(201)~nativeView, "change", card || "/Other_Archive/")
  call SysSleep 0.3
  self~touch(1)
  call SysSleep 1
  self~check("Save closed Setup", self~top~caption == "WhatsApp Archiver", self~top~caption)
  again = .WaaSettings~new(settingsFile)
  again~load
  self~check("the new folder is in the settings file, without its last slash", again~archiveRoot == card || "/Other_Archive", again~archiveRoot)
  text = self~textOf(101)
  self~check("and on the screen", text~pos(card || "/Other_Archive") > 0, text)

  say "T02_DRIVE" passed "passed," failed "failed"
  self~touch(1)                                     -- Close

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"
