/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), Claude (Sonnet 5.6).  */
/*----------------------------------------------------------------------------*/
/* WhatsAppArchive.cls: WhatsApp's media moved from the phone to the SD card  */
/* and back, by date and time.  No screen in it: WhatsAppArchiverDialogs.cls  */
/* shows it with ooDialog.                                                    */
/*                                                                            */
/* It does what Tom Dyer's two bash scripts did (archive_whatsapp.sh,         */
/* retrieve_whatsapp.sh) and keeps their layout, so archives they made are    */
/* read as they are:                                                          */
/*   ARCHIVE_ROOT/YYYYMMDD_HHMMSS/Audio_Private/...     one folder a run      */
/* What is new against the scripts:                                           */
/*   - both ways take a range of date and time, and the media kinds wanted;   */
/*   - each run folder gets WAA_INDEX.txt: kind, name, size and the file's    */
/*     time on the phone.  A card may not keep a file's time (FAT has two     */
/*     seconds, some Android versions refuse to set it), so the index is the  */
/*     time that counts; a run without one (a script's) goes by file time;    */
/*   - a file is copied, its size checked, its time set, and only then is the */
/*     original removed; a file already there is never written over;          */
/*   - names that begin with a dot (.nomedia) stay where they are.            */
/* 0.1-dev2: verify; a file with no index line and a time later than its run  */
/* goes by the date in WhatsApp's name; two runs in one second get _2, _3;    */
/* a retrieve takes its lines out of the index; the log is capped.            */
/* 0.1-dev3: no trace lines where there is no df.                             */

/* ---- one kind of media: where WhatsApp keeps it, where the archive does -- */
::class WaaFolder public
::method init
  expose phonePath archiveName title
  use strict arg phonePath, archiveName, title = ""
  if title == "" then title = archiveName~changeStr("_", " ")
::attribute phonePath get
::attribute archiveName get
::attribute title get
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- the two roots and the kinds of media; kept in a small text file ----- */
::class WaaSettings public
::constant DEFAULT_MEDIA "/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media"
::constant ARCHIVE_NAME  "WhatsApp_Archive"

::method init
  expose mediaRoot archiveRoot folders file
  use strict arg file = ""
  mediaRoot = self~DEFAULT_MEDIA
  archiveRoot = ""
  folders = self~class~defaultFolders

::attribute mediaRoot unguarded
::attribute archiveRoot unguarded
::attribute file unguarded
::method folders
  expose folders
  return folders~copy

/* the six kinds the scripts moved */
::method defaultFolders class
  list = .array~new
  list~append(.WaaFolder~new("WhatsApp Images/Sent", "Images_Sent", "Images sent"))
  list~append(.WaaFolder~new("WhatsApp Video/Sent", "Video_Sent", "Video sent"))
  list~append(.WaaFolder~new("WhatsApp Video/Private", "Video_Private", "Video private"))
  list~append(.WaaFolder~new("WhatsApp Audio/Sent", "Audio_Sent", "Audio sent"))
  list~append(.WaaFolder~new("WhatsApp Audio/Private", "Audio_Private", "Audio private"))
  list~append(.WaaFolder~new("WhatsApp Documents/Sent", "Documents_Sent", "Documents sent"))
  return list

/* An SD card on Android is a folder of /storage that is not the phone's own. */
/* "" when none is seen.                                                      */
::method findCard class
  use strict arg storage = "/storage"
  base = .File~new(storage)
  if \base~isDirectory then return ""
  entries = base~listFiles
  if entries == .nil then return ""
  names = .array~new
  do entry over entries
    if entry~isDirectory then do
      if \.set~of("emulated", "self", "enc_emulated")~hasIndex(entry~name) then names~append(entry~name)
    end
  end
  if names~items == 0 then return ""
  names~sort
  return storage || "/" || names[1]

/* media=PATH, archive=PATH, folder=PHONE PATH|ARCHIVE NAME|TITLE (one a kind) */
::method load
  expose mediaRoot archiveRoot folders file
  if file == "" then return .false
  if \SysFileExists(file) then return .false
  stream = .stream~new(file)
  lines = stream~arrayIn
  stream~close
  listed = .array~new
  do line over lines
    line = line~strip
    if line == "" then iterate
    if line~left(1) == "#" then iterate
    parse var line key "=" value
    key = key~strip~lower
    value = value~strip
    select case key
      when "media" then mediaRoot = value
      when "archive" then archiveRoot = value
      when "folder" then do
        parse var value phonePath "|" archiveName "|" title
        if phonePath~strip \== "" then do
          if archiveName~strip \== "" then listed~append(.WaaFolder~new(phonePath~strip, archiveName~strip, title~strip))
        end
      end
      otherwise nop
    end
  end
  if listed~items > 0 then folders = listed
  return .true

::method save
  expose mediaRoot archiveRoot folders file
  if file == "" then return .false
  stream = .stream~new(file)
  if stream~open("write replace") \== "READY:" then return .false
  stream~lineOut("# WhatsApp Archiver settings")
  stream~lineOut("media=" || mediaRoot)
  stream~lineOut("archive=" || archiveRoot)
  do folder over folders
    stream~lineOut("folder=" || folder~phonePath || "|" || folder~archiveName || "|" || folder~title)
  end
  stream~close
  return .true

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- a range of date and time, both ends in it --------------------------- */
::class WaaRange public
::method init
  expose from to
  use strict arg from, to
::attribute from get
::attribute to get
::method holds
  expose from to
  use strict arg moment
  if moment < from then return .false
  if moment > to then return .false
  return .true
::method valid
  expose from to
  return from <= to
::method text
  expose from to
  return self~class~momentText(from) "to" self~class~momentText(to)

::method momentText class
  use strict arg moment
  return moment~isoDate~left(16)~changeStr("T", " ")

/* a date (a DateTime, its time not used) and a time written HH:MM make a     */
/* moment; .nil when the time is not one.  SECONDS is 0 for a start, 59 for   */
/* an end.                                                                    */
::method moment class
  use strict arg date, timeText, seconds = 0
  parse value timeText~strip with hours ":" minutes
  if \hours~datatype("W") then return .nil
  if \minutes~datatype("W") then return .nil
  if hours < 0 then return .nil
  if hours > 23 then return .nil
  if minutes < 0 then return .nil
  if minutes > 59 then return .nil
  return .DateTime~new(date~year, date~month, date~day, hours, minutes, seconds)

::method timeText class
  use strict arg moment
  return moment~hours~right(2, "0") || ":" || moment~minutes~right(2, "0")

/* the ranges a person asks for most; the first is the one a screen starts on */
::method presetNames class
  return .array~of("All dates", "Today", "Last 7 days", "Last 30 days", "Older than 7 days", "Older than 30 days")

::method preset class
  use strict arg name, now = (.DateTime~new)
  dayStart = .DateTime~new(now~year, now~month, now~day, 0, 0, 0)
  dayEnd = .DateTime~new(now~year, now~month, now~day, 23, 59, 59)
  first = .DateTime~new(2009, 1, 1, 0, 0, 0)          -- (WhatsApp is from 2009)
  select case name
    when "Today" then return self~new(dayStart, dayEnd)
    when "Last 7 days" then return self~new(dayStart~addDays(-6), dayEnd)
    when "Last 30 days" then return self~new(dayStart~addDays(-29), dayEnd)
    when "Older than 7 days" then return self~new(first, dayEnd~addDays(-7))
    when "Older than 30 days" then return self~new(first, dayEnd~addDays(-30))
    otherwise return self~new(first, dayEnd)
  end

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- one file found by a scan -------------------------------------------- */
::class WaaItem public
::method init
  expose path name folder size modified run
  use strict arg path, name, folder, size, modified, run = ""
::attribute path get
::attribute name get
::attribute folder get              -- its .WaaFolder
::attribute size get
::attribute modified get            -- a DateTime: its time on the phone
::attribute run get                 -- the run folder's path, "" for a file on the phone
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- who watches a move: told of each file, asked whether to go on ------- */
::class WaaObserver public
::method progress
  use strict arg done, total, item, note
  return
::method stopRequested
  return .false
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- what a move did ------------------------------------------------------ */
::class WaaOutcome public
::method init
  expose verb moved bytes skipped failed stopped runFolder problem
  use strict arg verb
  moved = 0; bytes = 0; stopped = .false; runFolder = ""; problem = ""
  skipped = .array~new
  failed = .array~new
::attribute verb get
::attribute moved unguarded
::attribute bytes unguarded
::attribute stopped unguarded
::attribute runFolder unguarded
::attribute problem unguarded       -- why nothing was done, "" when it ran
::attribute skipped get
::attribute failed get
::method summary
  expose verb moved bytes skipped failed stopped problem
  if problem \== "" then return problem
  text = verb moved "file" || self~plural(moved) || "," .WhatsAppArchive~bytesText(bytes)
  if skipped~items > 0 then text = text || ";" skipped~items "already there"
  if failed~items > 0 then text = text || ";" failed~items "failed"
  if stopped then text = text || "; stopped"
  return text
::method plural
  use strict arg count
  if count = 1 then return ""
  return "s"
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- what a verify found --------------------------------------------------- */
::class WaaCheck public
::method init
  expose runs skippedRuns files missing wrongSize unindexed
  runs = 0; skippedRuns = 0; files = 0
  missing = .array~new
  wrongSize = .array~new
  unindexed = .array~new
::attribute runs
::attribute skippedRuns
::attribute files
::attribute missing get
::attribute wrongSize get
::attribute unindexed get
::method sound
  expose missing wrongSize unindexed
  if missing~items > 0 then return .false
  if wrongSize~items > 0 then return .false
  return unindexed~items == 0
::method summary
  expose runs skippedRuns files missing wrongSize unindexed
  if runs + skippedRuns == 0 then return "Nothing has been archived yet."
  text = "Checked" files "file" || self~plural(files) "in" runs "run" || self~plural(runs)
  if self~sound then text = text || ": all as indexed"
  else do
    parts = .array~new
    if missing~items > 0 then parts~append(missing~items "missing")
    if wrongSize~items > 0 then parts~append(wrongSize~items "of the wrong size")
    if unindexed~items > 0 then parts~append(unindexed~items "not in the index")
    first = missing~firstItem
    if first == .nil then first = wrongSize~firstItem
    if first == .nil then first = unindexed~firstItem
    text = text || " as indexed;" parts~makeString("L", ", ") || ". First:" first
  end
  if skippedRuns > 0 then text = text || ";" skippedRuns "run" || self~plural(skippedRuns) "without an index skipped"
  return text || "."
::method plural
  use strict arg count
  if count = 1 then return ""
  return "s"
::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"

/* ---- the archive itself --------------------------------------------------- */
::class WhatsAppArchive public
::constant INDEX_NAME "WAA_INDEX.txt"
::constant LOG_NAME   "archiver.log"

::method init
  expose settings
  use strict arg settings

::attribute settings get

/* "" when WhatsApp's media folder can be read, else why not, for a person */
::method phoneState
  expose settings
  root = settings~mediaRoot
  if root == "" then return "WhatsApp's media folder is not set. Open Setup."
  folder = .File~new(root)
  if \folder~isDirectory then return "WhatsApp's media folder can't be seen:" root || ". Allow file access in Setup."
  if folder~listFiles == .nil then return "WhatsApp's media folder can't be read. Allow file access in Setup."
  return ""

/* "" when the archive folder is there (MAKE: or can be made) and written to */
::method archiveState
  expose settings
  use strict arg make = .false
  root = settings~archiveRoot
  if root == "" then return "The archive folder is not set. Open Setup."
  folder = .File~new(root)
  if \folder~isDirectory then do
    if \make then do
      if \.File~new(folder~parent)~isDirectory then return "No SD card at" folder~parent || ". Check Setup."
      return ""
    end
    if \folder~makeDirs then return "The archive folder can't be made:" root || ". Allow file access in Setup."
  end
  if make then do
    probe = root || "/.waa_probe"
    stream = .stream~new(probe)
    if stream~open("write replace") \== "READY:" then return "The archive folder can't be written:" root || ". Allow file access in Setup."
    stream~close
    call SysFileDelete probe
  end
  return ""

/* the files of the wanted kinds on the phone whose time is in the range */
::method scanPhone
  expose settings
  use strict arg range, folders
  found = .array~new
  do folder over folders
    directory = .File~new(settings~mediaRoot || "/" || folder~phonePath)
    if \directory~isDirectory then iterate
    entries = directory~listFiles
    if entries == .nil then iterate
    do entry over entries
      if entry~name~left(1) == "." then iterate
      if \entry~isFile then iterate
      modified = entry~lastModified
      if range~holds(modified) then found~append(.WaaItem~new(entry~absolutePath, entry~name, folder, entry~length, modified))
    end
  end
  return found

/* the run folders of the archive, oldest first */
::method runs
  expose settings
  list = .array~new
  root = .File~new(settings~archiveRoot)
  if \root~isDirectory then return list
  entries = root~listFiles
  if entries == .nil then return list
  do entry over entries
    if entry~isDirectory then list~append(entry~absolutePath)
  end
  list~sort
  return list

/* a run's index: kind/name -> the file's time on the phone (ISO text) */
::method readIndex
  use strict arg run
  index = .directory~new
  file = run || "/" || self~INDEX_NAME
  if \SysFileExists(file) then return index
  stream = .stream~new(file)
  lines = stream~arrayIn
  stream~close
  tab = "09"x
  do line over lines
    parse var line kind (tab) name (tab) . (tab) stamp
    if stamp~strip \== "" then index[kind || "/" || name] = stamp~strip
  end
  return index

/* the files of the wanted kinds in every run whose time on the phone was in the range */
::method scanArchive
  use strict arg range, folders
  found = .array~new
  do run over self~runs
    index = self~readIndex(run)
    do folder over folders
      directory = .File~new(run || "/" || folder~archiveName)
      if \directory~isDirectory then iterate
      self~gather(directory, "", folder, run, index, range, found)
    end
  end
  return found

/* (the scripts' retrieve took files at any depth under a kind's folder: so does this) */
::method gather
  use strict arg directory, inner, folder, run, index, range, found
  entries = directory~listFiles
  if entries == .nil then return
  do entry over entries
    if entry~name~left(1) == "." then iterate
    if entry~isDirectory then do
      self~gather(entry, inner || entry~name || "/", folder, run, index, range, found)
      iterate
    end
    if \entry~isFile then iterate
    modified = entry~lastModified
    stamp = index[folder~archiveName || "/" || inner || entry~name]
    if stamp \== .nil then modified = self~stampMoment(stamp, modified)
    else modified = self~nameMoment(run, entry~name, modified)
    if range~holds(modified) then found~append(.WaaItem~new(entry~absolutePath, entry~name, folder, entry~length, modified, run))
  end

::method stampMoment
  use strict arg stamp, fallback
  signal on syntax name badStamp
  return .DateTime~fromIsoDate(stamp)
badStamp:
  say "WhatsAppArchive: an index time could not be read, the file's own time is used: rc" rc "line" sigl condition("C") condition("D")
  return fallback

/* A file with no index line, whose own time is later than the run it is in,  */
/* has lost its time on the way: WhatsApp's name (IMG-YYYYMMDD-WA0001.jpg)    */
/* then gives the date, at noon.  Any other file keeps the time it has.       */
::method nameMoment
  use strict arg run, name, modified
  ran = self~runMoment(run)
  if ran == .nil then return modified
  if modified <= ran then return modified
  parse var name prefix "-" day "-" counter "."
  if \.set~of("IMG", "VID", "AUD", "PTT", "DOC", "STK")~hasIndex(prefix) then return modified
  if counter~left(2) \== "WA" then return modified
  if \counter~substr(3)~datatype("W") then return modified
  named = self~dayMoment(day, 12, 0, 0)
  if named == .nil then return modified
  return named

/* when the run folder YYYYMMDD_HHMMSS (or ..._2) was made; .nil if another name */
::method runMoment
  use strict arg run
  folder = .File~new(run)~name
  parse var folder day "_" time "_" .
  if time~length \== 6 then return .nil
  if \time~verify("0123456789") == 0 then return .nil
  return self~dayMoment(day, time~substr(1, 2), time~substr(3, 2), time~substr(5, 2))

/* YYYYMMDD and a time as a DateTime; .nil when there is no such day */
::method dayMoment
  use strict arg day, hours, minutes, seconds
  if day~length \== 8 then return .nil
  if day~verify("0123456789") \== 0 then return .nil
  signal on syntax name noSuchDay
  return .DateTime~new(day~substr(1, 4), day~substr(5, 2), day~substr(7, 2), hours, minutes, seconds)
noSuchDay:
  say "WhatsAppArchive: not a date:" day "rc" rc "line" sigl condition("C") condition("D")
  return .nil

/* The card against its indexes.  Nothing is changed. */
::method verify
  check = .WaaCheck~new
  do run over self~runs
    if \SysFileExists(run || "/" || self~INDEX_NAME) then do
      check~skippedRuns = check~skippedRuns + 1
      iterate
    end
    check~runs = check~runs + 1
    sizes = self~indexSizes(run)
    there = .directory~new
    self~listRun(.File~new(run), "", there)
    do key over sizes~allIndexes~sort
      if \there~hasIndex(key) then check~missing~append(key)
      else do
        if there[key] \== sizes[key] then check~wrongSize~append(key)
        else check~files = check~files + 1
      end
    end
    do key over there~allIndexes~sort
      if \sizes~hasIndex(key) then check~unindexed~append(key)
    end
  end
  self~log(check~summary)
  return check

::method indexSizes
  use strict arg run
  sizes = .directory~new
  stream = .stream~new(run || "/" || self~INDEX_NAME)
  lines = stream~arrayIn
  stream~close
  tab = "09"x
  do line over lines
    parse var line kind (tab) name (tab) size (tab) .
    if name \== "" then sizes[kind || "/" || name] = size~strip
  end
  return sizes

/* every file of a run as kind/name -> size; dot files and the index are not media */
::method listRun
  use strict arg directory, inner, there
  entries = directory~listFiles
  if entries == .nil then return
  do entry over entries
    if entry~name~left(1) == "." then iterate
    if entry~isDirectory then do
      self~listRun(entry, inner || entry~name || "/", there)
      iterate
    end
    if inner == "" then iterate               -- (the index itself)
    there[inner || entry~name] = entry~length
  end

/* the lines of the files that left a run go out of its index; the new index   */
/* is written beside the old one first, so a time is never only in memory      */
::method unindex
  use strict arg run, keys
  file = run || "/" || self~INDEX_NAME
  if \SysFileExists(file) then return
  stream = .stream~new(file)
  lines = stream~arrayIn
  stream~close
  tab = "09"x
  beside = file || ".new"
  stream = .stream~new(beside)
  if stream~open("write replace") \== "READY:" then do
    self~log("the index could not be rewritten in" run)
    return
  end
  do line over lines
    parse var line kind (tab) name (tab) .
    if \keys~hasIndex(kind || "/" || name) then stream~lineOut(line)
  end
  stream~close
  call SysFileDelete file
  moved = SysFileMove(beside, file)
  if moved \== 0 then self~log("the new index is left as" beside || " (" || moved || ")")

/* One file moved.  "" when done, "exists" when the target is already there,  */
/* else why it failed.  The original goes only after the copy is checked.     */
::method moveFile
  use strict arg from, to, size, modified
  if SysFileExists(to) then return "exists"
  if SysFileMove(from, to) == 0 then do            -- (the same file system: a rename)
    if SysFileExists(to) then do
      if \SysFileExists(from) then do
        .File~new(to)~lastModified = modified       -- (its time on the phone, whatever the card kept)
        return ""
      end
    end
  end
  if SysFileExists(to) then call SysFileDelete to   -- (a half-made move)
  copied = SysFileCopy(from, to)
  if copied \== 0 then do
    call SysFileDelete to
    return "copy failed (" || copied || ")"
  end
  target = .File~new(to)
  if target~length \== size then do
    call SysFileDelete to
    return "the copy is" target~length "bytes, not" size
  end
  target~lastModified = modified                    -- (a card may refuse: the index holds the time)
  removed = SysFileDelete(from)
  if removed \== 0 then do
    call SysFileDelete to                           -- (never two copies: the original stays the one)
    return "the original could not be removed (" || removed || ")"
  end
  return ""

/* the bytes free where PATH is, "" when it can't be told */
::method freeBytes
  use strict arg path
  numeric digits 20
  if \.File~new(path)~exists then return ""
  trace off                                     -- (no df: "?" is the answer, not a traceback)
  o. = ""
  o.0 = 0
  e.0 = 0
  address system 'df -k "' || path || '"' with output stem o. error stem e.
  if rc \== 0 then return ""
  if o.0 < 2 then return ""
  last = o.0
  line = o.last
  if line~words < 4 then return ""
  available = line~word(line~words - 2)             -- (... 1K-blocks Used Available Use% Mounted)
  if \available~datatype("W") then return ""
  return available * 1024

::method bytesText class
  use strict arg bytes
  numeric digits 20
  if bytes == "" then return "?"
  if bytes < 1024 then return bytes "B"
  if bytes < 1048576 then return format(bytes / 1024, , 0) "KB"
  if bytes < 1073741824 then return format(bytes / 1048576, , 1) "MB"
  return format(bytes / 1073741824, , 2) "GB"

::method totalBytes class
  use strict arg items
  numeric digits 20
  total = 0
  do item over items
    total = total + item~size
  end
  return total

::method log
  expose settings
  use strict arg text
  say "WhatsAppArchive:" text
  if settings~archiveRoot == "" then return
  if \.File~new(settings~archiveRoot)~isDirectory then return
  stream = .stream~new(settings~archiveRoot || "/" || self~LOG_NAME)
  if stream~open("write append") \== "READY:" then return
  stream~lineOut(.DateTime~new~isoDate~left(19) text)
  stream~close
  self~capLog(settings~archiveRoot || "/" || self~LOG_NAME)

/* past 2,000 lines the last 1,500 are kept */
::method capLog
  use strict arg file
  stream = .stream~new(file)
  lines = stream~arrayIn
  stream~close
  if lines~items <= 2000 then return
  stream = .stream~new(file)
  if stream~open("write replace") \== "READY:" then return
  do i = lines~items - 1499 to lines~items
    stream~lineOut(lines[i])
  end
  stream~close

/* Phone to card: the items (of scanPhone) into one new run folder. */
::method archive
  expose settings
  use strict arg items, observer = (.WaaObserver~new)
  outcome = .WaaOutcome~new("Archived")
  numeric digits 20
  if items~items == 0 then do
    outcome~problem = "Nothing to archive."
    return outcome
  end
  state = self~archiveState(.true)
  if state \== "" then do
    outcome~problem = state
    return outcome
  end
  needed = self~class~totalBytes(items)
  free = self~freeBytes(settings~archiveRoot)
  if free \== "" then do
    if free < needed then do
      outcome~problem = "Not enough room on the card:" self~class~bytesText(needed) "wanted," self~class~bytesText(free) "free."
      return outcome
    end
  end
  now = .DateTime~new
  stem = settings~archiveRoot || "/" || now~standardDate || "_" || now~normalTime~changeStr(":", "")
  run = stem
  do again = 2 to 99 while .File~new(run)~exists
    run = stem || "_" || again
  end
  if \.File~new(run)~makeDirs then do
    outcome~problem = "The run folder can't be made:" run
    return outcome
  end
  outcome~runFolder = run
  index = .stream~new(run || "/" || self~INDEX_NAME)
  if index~open("write append") \== "READY:" then do
    outcome~problem = "The index can't be written in" run
    return outcome
  end
  self~log("archive to" run || ":" items~items "file(s)," self~class~bytesText(needed))
  tab = "09"x
  done = 0
  do item over items
    if observer~stopRequested then do
      outcome~stopped = .true
      leave
    end
    done = done + 1
    directory = run || "/" || item~folder~archiveName
    if \.File~new(directory)~isDirectory then call SysMkDir directory
    note = self~moveFile(item~path, directory || "/" || item~name, item~size, item~modified)
    select
      when note == "" then do
        outcome~moved = outcome~moved + 1
        outcome~bytes = outcome~bytes + item~size
        index~lineOut(item~folder~archiveName || tab || item~name || tab || item~size || tab || item~modified~isoDate)
        index~flush
      end
      when note == "exists" then outcome~skipped~append(item~name)
      otherwise
        outcome~failed~append(item~name || ":" note)
        self~log("failed" item~path || ":" note)
    end
    observer~progress(done, items~items, item, note)
  end
  index~close
  self~prune(run)
  self~log(outcome~summary)
  return outcome

/* Card to phone: the items (of scanArchive) back where WhatsApp keeps them. */
::method retrieve
  expose settings
  use strict arg items, observer = (.WaaObserver~new)
  outcome = .WaaOutcome~new("Retrieved")
  numeric digits 20
  if items~items == 0 then do
    outcome~problem = "Nothing to retrieve."
    return outcome
  end
  state = self~phoneState
  if state \== "" then do
    outcome~problem = state
    return outcome
  end
  needed = self~class~totalBytes(items)
  free = self~freeBytes(settings~mediaRoot)
  if free \== "" then do
    if free < needed then do
      outcome~problem = "Not enough room on the phone:" self~class~bytesText(needed) "wanted," self~class~bytesText(free) "free."
      return outcome
    end
  end
  self~log("retrieve to" settings~mediaRoot || ":" items~items "file(s)," self~class~bytesText(needed))
  touched = .directory~new                     -- run -> the set of kind/name taken out
  done = 0
  do item over items
    if observer~stopRequested then do
      outcome~stopped = .true
      leave
    end
    done = done + 1
    directory = settings~mediaRoot || "/" || item~folder~phonePath
    if \.File~new(directory)~isDirectory then made = .File~new(directory)~makeDirs
    note = self~moveFile(item~path, directory || "/" || item~name, item~size, item~modified)
    select
      when note == "" then do
        outcome~moved = outcome~moved + 1
        outcome~bytes = outcome~bytes + item~size
        if \touched~hasIndex(item~run) then touched[item~run] = .set~new
        kindRoot = item~run || "/" || item~folder~archiveName || "/"
        touched[item~run]~put(item~folder~archiveName || "/" || item~path~substr(kindRoot~length + 1))
      end
      when note == "exists" then outcome~skipped~append(item~name)
      otherwise
        outcome~failed~append(item~name || ":" note)
        self~log("failed" item~path || ":" note)
    end
    observer~progress(done, items~items, item, note)
  end
  do run over touched~allIndexes
    self~unindex(run, touched[run])
    self~prune(run)
  end
  self~log(outcome~summary)
  return outcome

/* A run folder that holds no file any more is taken away, its index with it. */
::method prune
  use strict arg run
  base = .File~new(run)
  if \base~isDirectory then return
  self~pruneFolders(base)
  entries = base~listFiles
  if entries == .nil then return
  do entry over entries
    if entry~name \== self~INDEX_NAME then return     -- (something is still kept here)
  end
  call SysFileDelete run || "/" || self~INDEX_NAME
  call SysRmDir run

::method pruneFolders
  use strict arg directory
  entries = directory~listFiles
  if entries == .nil then return
  do entry over entries
    if entry~isDirectory then do
      self~pruneFolders(entry)
      call SysRmDir entry~absolutePath                -- (it goes only when it is empty)
    end
  end

::method module_version
  return "0.1-dev4"
::method module_lastChanged
  return "2026-12-31"
