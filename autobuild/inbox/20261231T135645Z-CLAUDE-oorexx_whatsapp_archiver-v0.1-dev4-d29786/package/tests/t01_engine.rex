/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* t01_engine.rex: WhatsAppArchive.cls against a phone and a card made of     */
/* folders in a work directory.  No screen.                                   */
/* usage: rexx tests/t01_engine.rex [WORK_DIRECTORY]                          */
/* The last line is T01_ENGINE n passed, m failed; the exit code is m.        */
numeric digits 20
parse arg work
work = work~strip
if work == "" then work = value("TMPDIR", , "ENVIRONMENT")
if work == "" then work = "/tmp"
work = work || "/waa_t01_" || .DateTime~new~ticks
t = .Checks~new
phone = work || "/phone/Media"
card = work || "/card"
call makeTree phone, card

settings = .WaaSettings~new(work || "/settings.cfg")
settings~mediaRoot = phone
settings~archiveRoot = card || "/WhatsApp_Archive"
t~check("settings saved", settings~save)
again = .WaaSettings~new(work || "/settings.cfg")
t~check("settings read back", again~load & again~mediaRoot == phone & again~archiveRoot == settings~archiveRoot & again~folders~items == 6)
t~check("a card is found in a storage folder", .WaaSettings~findCard(work || "/storage") == work || "/storage/1A2B-3C4D")
t~check("no card: nothing", .WaaSettings~findCard(work || "/storage/self") == "")

engine = .WhatsAppArchive~new(settings)
t~check("the phone's folder is read", engine~phoneState == "")
t~check("the archive folder can be made", engine~archiveState == "")
all = settings~folders

/* ---- ranges ---- */
now = .DateTime~fromIsoDate("2026-12-31T11:45:00.000000")
r = .WaaRange~preset("Last 7 days", now)
t~check("preset last 7 days", r~text == "2026-12-25 00:00 to 2026-12-31 23:59")
r = .WaaRange~preset("Older than 30 days", now)
t~check("preset older than 30 days", r~text == "2009-01-01 00:00 to 2026-12-01 23:59")
t~check("a time that is not one", .WaaRange~moment(now, "25:00") == .nil & .WaaRange~moment(now, "abc") == .nil)
t~check("a time", .WaaRange~moment(now, "9:05", 59)~isoDate~left(19) == "2026-12-31T09:05:59")

/* ---- what is on the phone: 7 files and a .nomedia ---- */
everything = .WaaRange~preset("All dates", now)
found = engine~scanPhone(everything, all)
t~check("all dates: 7 files, the dot file not one of them", found~items == 7)
august = .WaaRange~new(.DateTime~fromIsoDate("2026-08-01T00:00:00.000000"), .DateTime~fromIsoDate("2026-08-15T23:59:59.000000"))
found = engine~scanPhone(august, all)
t~check("1 to 15 August: 3 files", found~items == 3)
/* a time range inside one day */
morning = .WaaRange~new(.WaaRange~moment(.DateTime~fromIsoDate("2026-08-10T00:00:00.000000"), "09:00"), .WaaRange~moment(.DateTime~fromIsoDate("2026-08-10T00:00:00.000000"), "10:30", 59))
found = engine~scanPhone(morning, all)
t~check("10 August 09:00 to 10:30: 1 file", found~items == 1 & found[1]~name == "VID-20260810-WA0001.mp4")
onlyAudio = .array~new
do folder over all
  if folder~archiveName~left(5) == "Audio" then onlyAudio~append(folder)
end
found = engine~scanPhone(everything, onlyAudio)
t~check("audio only: 2 files", found~items == 2)

/* ---- archive August ---- */
watcher = .Watcher~new
outcome = engine~archive(engine~scanPhone(august, all), watcher)
t~check("August archived: 3 moved", outcome~moved == 3 & outcome~failed~items == 0 & outcome~problem == "")
t~check("the watcher was told of each", watcher~seen == 3)
run1 = outcome~runFolder
t~check("the file is on the card", SysFileExists(run1 || "/Video_Private/VID-20260810-WA0001.mp4"))
t~check("and gone from the phone", \SysFileExists(phone || "/WhatsApp Video/Private/VID-20260810-WA0001.mp4"))
t~check("the dot file stayed", SysFileExists(phone || "/WhatsApp Video/Private/.nomedia"))
t~check("its time went with it", .File~new(run1 || "/Video_Private/VID-20260810-WA0001.mp4")~lastModified~isoDate~left(19) == "2026-08-10T09:30:00")
t~check("the index was written", SysFileExists(run1 || "/WAA_INDEX.txt"))
t~check("the log was written", SysFileExists(settings~archiveRoot || "/archiver.log"))
t~check("4 files left on the phone", engine~scanPhone(everything, all)~items == 4)

/* ---- the card loses a file's time: the index still knows it ---- */
.File~new(run1 || "/Video_Private/VID-20260810-WA0001.mp4")~lastModified = .DateTime~fromIsoDate("2026-12-31T11:00:00.000000")
found = engine~scanArchive(morning, all)
t~check("found by its time on the phone, not the card's", found~items == 1 & found[1]~modified~isoDate~left(19) == "2026-08-10T09:30:00")

/* ---- a run made by the bash script: no index, a folder inside a kind ---- */
old = settings~archiveRoot || "/20260701_101500"
call SysMkDir old
call SysMkDir old || "/Images_Sent"
call SysMkDir old || "/Images_Sent/more"
call makeFile old || "/Images_Sent/IMG-20260620-WA0009.jpg", "2026-06-20T08:00:00", 300
call makeFile old || "/Images_Sent/more/IMG-20260621-WA0010.jpg", "2026-06-21T08:00:00", 400
call makeFile old || "/Unknown_Kind/thing.bin", "2026-06-21T08:00:00", 10
june = .WaaRange~new(.DateTime~fromIsoDate("2026-06-01T00:00:00.000000"), .DateTime~fromIsoDate("2026-06-30T23:59:59.000000"))
found = engine~scanArchive(june, all)
t~check("a script's run is read by file time, at any depth; an unknown kind is left", found~items == 2)
t~check("two runs", engine~runs~items == 2)

/* ---- retrieve ---- */
outcome = engine~retrieve(engine~scanArchive(morning, all), watcher)
t~check("the morning's video retrieved", outcome~moved == 1)
back = phone || "/WhatsApp Video/Private/VID-20260810-WA0001.mp4"
t~check("back on the phone with its own time", SysFileExists(back) & .File~new(back)~lastModified~isoDate~left(19) == "2026-08-10T09:30:00")
t~check("the run keeps its other two", engine~scanArchive(everything, all)~items == 4 & SysFileExists(run1 || "/WAA_INDEX.txt"))

/* a file of the same name already on the phone is not written over */
call makeFile phone || "/WhatsApp Images/Sent/IMG-20260620-WA0009.jpg", "2026-12-30T08:00:00", 5
outcome = engine~retrieve(engine~scanArchive(june, all), watcher)
t~check("one retrieved, one already there", outcome~moved == 1 & outcome~skipped~items == 1 & outcome~summary == "Retrieved 1 file, 400 B; 1 already there")
t~check("the one on the phone is untouched", .File~new(phone || "/WhatsApp Images/Sent/IMG-20260620-WA0009.jpg")~length == 5)
t~check("the one kept back is still on the card", SysFileExists(old || "/Images_Sent/IMG-20260620-WA0009.jpg"))

/* everything else back: the first run's folder goes when it is empty */
outcome = engine~retrieve(engine~scanArchive(august, all), watcher)
t~check("the rest of August retrieved", outcome~moved == 2)
t~check("the emptied run is gone", \.File~new(run1)~isDirectory)
t~check("the script's run stays: it still holds files", .File~new(old)~isDirectory)

/* ---- stopping ---- */
stopper = .Watcher~new
stopper~stopAfter = 2
outcome = engine~archive(engine~scanPhone(everything, all), stopper)
t~check("stopped after 2", outcome~stopped & outcome~moved == 2 & outcome~summary~pos("stopped") > 0)

/* ---- D1.2 verify: the card against its indexes ---- */
v = work || "/v"
vset = .WaaSettings~new(v || "/s.cfg")
vset~mediaRoot = v || "/phone/Media"
vset~archiveRoot = v || "/card/WhatsApp_Archive"
call makeTree vset~mediaRoot, v || "/card"
ve = .WhatsAppArchive~new(vset)
c = ve~verify
t~check("verify: nothing yet", c~summary == "Nothing has been archived yet.")
first = ve~archive(ve~scanPhone(everything, all), watcher)~runFolder
c = ve~verify
t~check("verify: all as indexed", c~files == 7 & c~sound & c~summary == "Checked 7 files in 1 run: all as indexed.")
/* a retrieve takes its lines out of the index, so it is not reported missing */
o = ve~retrieve(ve~scanArchive(august, all), watcher)
c = ve~verify
t~check("verify: sound after a retrieve", o~moved == 3 & c~files == 4 & c~sound)
call SysFileDelete first || "/Video_Sent/VID-20261201-WA0001.mp4"
call makeFile first || "/Documents_Sent/DOC-20261230-WA0001.pdf", "2026-12-30T18:00:00", 3
call makeFile first || "/Images_Sent/stray.jpg", "2026-12-30T18:00:00", 3
call SysMkDir vset~archiveRoot || "/20260101_000000"
call SysMkDir vset~archiveRoot || "/20260101_000000/Images_Sent"
call makeFile vset~archiveRoot || "/20260101_000000/Images_Sent/a.jpg", "2025-12-30T18:00:00", 3
c = ve~verify
t~check("verify: missing, wrong size, not indexed", c~missing~items == 1 & c~wrongSize~items == 1 & c~unindexed~items == 1 & \c~sound, c~summary)
t~check("verify: a run without an index is skipped and counted", c~skippedRuns == 1 & c~summary~pos("1 run without an index skipped") > 0)
t~check("verify: it changes nothing", SysFileExists(first || "/Images_Sent/stray.jpg") & SysFileExists(vset~archiveRoot || "/20260101_000000/Images_Sent/a.jpg"))

/* ---- D1.3 time from WhatsApp's name ---- */
n = work || "/n"
nset = .WaaSettings~new(n || "/s.cfg")
nset~mediaRoot = n || "/phone"
nset~archiveRoot = n || "/card"
run = n || "/card/20260701_101500"
names = .array~of("IMG-20260301-WA0001.jpg", "VID-20260302-WA0001.mp4", "AUD-20260303-WA0001.opus", "PTT-20260304-WA0001.opus", "DOC-20260305-WA0001.pdf", "STK-20260306-WA0001.webp")
do name over names
  call makeFile run || "/Images_Sent/" || name, "2026-08-01T09:00:00", 5
end
call makeFile run || "/Images_Sent/IMG-20261399-WA0001.jpg", "2026-08-01T09:00:00", 5
call makeFile run || "/Images_Sent/holiday-20260301.jpg", "2026-08-01T09:00:00", 5
call makeFile run || "/Images_Sent/IMG-20260307-WA0001.jpg", "2026-06-01T09:00:00", 5
ne = .WhatsAppArchive~new(nset)
times = .directory~new
do item over ne~scanArchive(everything, all)
  times[item~name] = item~modified~isoDate~left(19)
end
do i = 1 to names~items
  t~check("time from the name:" names[i]~left(3), times[names[i]] == "2026-03-0" || i || "T12:00:00", times[names[i]])
end
t~check("a date that is not one: the file's time", times["IMG-20261399-WA0001.jpg"] == "2026-08-01T09:00:00")
t~check("a name that does not fit: the file's time", times["holiday-20260301.jpg"] == "2026-08-01T09:00:00")
t~check("a time before the run is kept", times["IMG-20260307-WA0001.jpg"] == "2026-06-01T09:00:00")

/* ---- D1.4 two runs in one second ---- */
q = work || "/q"
qset = .WaaSettings~new(q || "/s.cfg")
qset~mediaRoot = q || "/phone/Media"
qset~archiveRoot = q || "/card/WhatsApp_Archive"
call makeTree qset~mediaRoot, q || "/card"
qe = .WhatsAppArchive~new(qset)
ticks = .DateTime~new
made = .array~new
do folder over all
  o = qe~archive(qe~scanPhone(everything, .array~of(folder)), watcher)
  made~append(o)
end
runsMade = .set~new
problems = 0
do o over made
  if o~problem \== "" then problems = problems + 1
  else runsMade~put(o~runFolder)
end
t~check("six runs at once: each its own folder", problems == 0 & runsMade~items == 6, problems runsMade~items)
t~check("and each is read", qe~scanArchive(everything, all)~items == 7)

/* ---- D1.5 the log is capped ---- */
logFile = qset~archiveRoot || "/archiver.log"
stream = .stream~new(logFile)
stream~open("write replace")
do i = 1 to 2000
  stream~lineOut("line" i)
end
stream~close
qe~log("the newest")
stream = .stream~new(logFile)
lines = stream~arrayIn
stream~close
t~check("log over 2000 lines keeps the last 1500", lines~items == 1500 & lines[1500]~pos("the newest") > 0 & lines[1] == "line 502", lines~items lines[1])

/* ---- D3.3 received media by folder= lines, as README gives them ---- */
m = work || "/m"
call makeTree m || "/phone/Media", m || "/card"
call makeFile m || "/phone/Media/WhatsApp Images/IMG-20260806-WA0002.jpg", "2026-08-06T10:00:00", 11
call makeFile m || "/phone/Media/WhatsApp Video/VID-20260807-WA0002.mp4", "2026-08-07T10:00:00", 12
call makeFile m || "/phone/Media/WhatsApp Documents/DOC-20260808-WA0002.pdf", "2026-08-08T10:00:00", 13
cfg = .stream~new(m || "/s.cfg")
cfg~open("write replace")
cfg~lineOut("media=" || m || "/phone/Media")
cfg~lineOut("archive=" || m || "/card/WhatsApp_Archive")
do line over .array~of("WhatsApp Images/Sent|Images_Sent|Images sent", "WhatsApp Video/Sent|Video_Sent|Video sent", "WhatsApp Video/Private|Video_Private|Video private", "WhatsApp Audio/Sent|Audio_Sent|Audio sent", "WhatsApp Audio/Private|Audio_Private|Audio private", "WhatsApp Documents/Sent|Documents_Sent|Documents sent", "WhatsApp Images|Images_Received|Images received", "WhatsApp Video|Video_Received|Video received", "WhatsApp Documents|Documents_Received|Documents received")
  cfg~lineOut("folder=" || line)
end
cfg~close
mset = .WaaSettings~new(m || "/s.cfg")
t~check("received media: nine folder lines load", mset~load & mset~folders~items == 9)
me = .WhatsAppArchive~new(mset)
found = me~scanPhone(everything, mset~folders)
t~check("received media are scanned, and no sent file twice", found~items == 10, found~items)
o = me~archive(found, watcher)
t~check("received media archived", o~moved == 10 & SysFileExists(o~runFolder || "/Images_Received/IMG-20260806-WA0002.jpg"))
o = me~retrieve(me~scanArchive(everything, mset~folders), watcher)
t~check("and each back where it was", o~moved == 10 & SysFileExists(m || "/phone/Media/WhatsApp Images/IMG-20260806-WA0002.jpg") & SysFileExists(m || "/phone/Media/WhatsApp Images/Sent/IMG-20260805-WA0001.jpg"))

/* ---- nothing, and no card ---- */
outcome = engine~archive(.array~new, watcher)
t~check("nothing to archive", outcome~problem == "Nothing to archive.")
settings~archiveRoot = work || "/nocard/WhatsApp_Archive"
t~check("no card is said", engine~archiveState~pos("No SD card") > 0)
settings~mediaRoot = work || "/nowhere"
t~check("no media folder is said", engine~phoneState~pos("can't be seen") > 0)
t~check("sizes for people", .WhatsAppArchive~bytesText(512) == "512 B" & .WhatsAppArchive~bytesText(1536) == "2 KB" & .WhatsAppArchive~bytesText(5 * 1048576) == "5.0 MB" & .WhatsAppArchive~bytesText(3 * 1073741824) == "3.00 GB")
free = engine~freeBytes(work)
t~check("free room is a whole number of bytes or unknown", free == "" | (free~datatype("W") & free~pos("E") == 0))
big = .array~of(.WaaItem~new("p", "n", all[1], 3000000000, now), .WaaItem~new("p", "n", all[1], 3000000000, now))
t~check("sizes over 9 digits add up", .WhatsAppArchive~totalBytes(big) == 6000000000 & .WhatsAppArchive~bytesText(.WhatsAppArchive~totalBytes(big)) == "5.59 GB")
do c over .array~of(.WaaFolder~new("a", "b"), settings, everything, .WaaItem~new("p", "n", all[1], 1, now), watcher, outcome, engine)
  t~check(c~class~id "answers module_version and module_lastChanged", c~module_version == "0.1-dev4" & c~module_lastChanged~length == 10)
end
say "T01_ENGINE" t~passed "passed," t~failed "failed"
return t~failed

makeTree: procedure
  use arg tPhone, tCard
  dirs = .array~of("WhatsApp Images/Sent", "WhatsApp Video/Sent", "WhatsApp Video/Private", "WhatsApp Audio/Sent", "WhatsApp Audio/Private", "WhatsApp Documents/Sent")
  do tDir over dirs
    made = .File~new(tPhone || "/" || tDir)~makeDirs
  end
  made = .File~new(tCard)~makeDirs
  made = .File~new(tPhone~left(tPhone~lastPos("/phone/")) || "storage/1A2B-3C4D")~makeDirs
  made = .File~new(tPhone~left(tPhone~lastPos("/phone/")) || "storage/emulated")~makeDirs
  made = .File~new(tPhone~left(tPhone~lastPos("/phone/")) || "storage/self")~makeDirs
  call makeFile tPhone || "/WhatsApp Images/Sent/IMG-20260805-WA0001.jpg", "2026-08-05T10:20:30", 1000
  call makeFile tPhone || "/WhatsApp Video/Private/VID-20260810-WA0001.mp4", "2026-08-10T09:30:00", 5000
  call makeFile tPhone || "/WhatsApp Video/Private/.nomedia", "2026-08-10T09:30:00", 0
  call makeFile tPhone || "/WhatsApp Audio/Sent/AUD-20260815-WA0001.opus", "2026-08-15T23:50:00", 700
  call makeFile tPhone || "/WhatsApp Audio/Private/PTT-20260901-WA0001.opus", "2026-09-01T12:00:00", 800
  call makeFile tPhone || "/WhatsApp Video/Sent/VID-20261201-WA0001.mp4", "2026-12-01T12:00:00", 9000
  call makeFile tPhone || "/WhatsApp Documents/Sent/DOC-20261230-WA0001.pdf", "2026-12-30T18:00:00", 2000
  call makeFile tPhone || "/WhatsApp Images/Sent/IMG-20261231-WA0001.jpg", "2026-12-31T08:15:00", 1500
  return

makeFile: procedure
  use arg fPath, fStamp, fSize
  made = .File~new(filespec("location", fPath))~makeDirs
  fStream = .stream~new(fPath)
  fStream~open("write replace")
  if fSize > 0 then fStream~charOut(copies("x", fSize))
  fStream~close
  .File~new(fPath)~lastModified = .DateTime~fromIsoDate(fStamp || ".000000")
  return

::requires "../src/WhatsAppArchive.cls"

::class Checks
::method init
  expose passed failed
  passed = 0; failed = 0
::attribute passed get
::attribute failed get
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

::class Watcher subclass WaaObserver
::method init
  expose seen stopAfter
  seen = 0; stopAfter = 0
::attribute seen get
::attribute stopAfter unguarded
::method progress
  expose seen
  use strict arg done, total, item, note
  seen = seen + 1
::method stopRequested
  expose seen stopAfter
  if stopAfter == 0 then return .false
  return seen >= stopAfter
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"
