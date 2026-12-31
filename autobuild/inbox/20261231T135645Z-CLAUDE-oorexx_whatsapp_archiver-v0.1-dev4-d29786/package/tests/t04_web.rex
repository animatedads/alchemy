/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                      */
/*----------------------------------------------------------------------------*/
/* t04_web.rex: makes a phone and a card of made-up files, then runs the app  */
/* on ooDialog/WASM; t04_web.steps works the page.  From the package folder:  */
/*   python3 OODIALOG_WASM/tools/oodtest.py --tree . tests/t04_web.rex        */
work = "/home/rexx/waa_t04"
media = work || "/phone/Media"
now = .DateTime~new
call put media || "/WhatsApp Images/Sent/IMG-OLD-WA0001.jpg", now~addDays(-100), 1000
call put media || "/WhatsApp Video/Private/VID-OLD-WA0001.mp4", now~addDays(-100), 5000
call put media || "/WhatsApp Audio/Sent/AUD-OLD-WA0001.opus", now~addDays(-100), 700
call put media || "/WhatsApp Audio/Private/PTT-MID-WA0001.opus", now~addDays(-10), 800
call put media || "/WhatsApp Video/Sent/VID-MID-WA0001.mp4", now~addDays(-10), 9000
call put media || "/WhatsApp Documents/Sent/DOC-NEW-WA0001.pdf", now, 2000
call put media || "/WhatsApp Images/Sent/IMG-NEW-WA0001.jpg", now, 1500
made = .File~new(work || "/card")~makeDirs
settingsFile = work || "/whatsapp_archiver.cfg"
stream = .stream~new(settingsFile)
stream~open("write replace")
stream~lineOut("media=" || media)
stream~lineOut("archive=" || work || "/card/WhatsApp_Archive")
stream~close
call "src/WhatsAppArchiver.rex" settingsFile
return 0

put: procedure
  use arg path, moment, size
  made = .File~new(filespec("location", path))~makeDirs
  stream = .stream~new(path)
  stream~open("write replace")
  stream~charOut(copies("x", size))
  stream~close
  .File~new(path)~lastModified = moment
  return
