#!/usr/bin/env rexx
/* sleeperhold_threads.rex -- replay a conversation through the theme slots
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  rexx sleeperhold_threads.rex <folder> [db=FILE] [bridge=FILE] [fresh] [blocks] [quiet]
 *
 *  The folder holds a conversation, one file per turn:
 *    T01_user.txt, T02_user.txt ...   the user's messages
 *    R06_model.txt ...                 the model's reply to message 06
 *    themes.src, fact_slots.txt, fact_aliases.txt   optional seeds
 *  Turns run in number order, the user's message before the model's reply.
 *  For each turn it prints one line per event (RELOAD, MATCH, COMMITMENT,
 *  DUPLICATE, CONTRADICTS-DECISION, COMMITMENT-CANDIDATE), or NONE.
 *    db=FILE      slot store (SQLite); default <folder>slots.sqlite
 *    bridge=FILE  crypto.cls foreign-runtime bridge for SHA-256 via libcrypto
 *    fresh        delete the store first
 *    blocks       also print what the gateway would load for each RELOAD
 *    quiet        no progress log on the console (it still goes to the file)
 */
parse arg folder opts
folder = strip(folder)
if folder = '' then do
  say 'usage: rexx sleeperhold_threads.rex <folder> [db=FILE] [bridge=FILE] [fresh] [blocks] [quiet]'
  exit 2
end
sep = .File~separator
if right(folder, 1) \= sep then folder = folder || sep
db = folder || 'slots.sqlite'
bridge = ''
fresh = .false
blocks = .false
quiet = .false
do w over opts~makeArray(' ')
  parse var w k '=' v
  select
    when translate(k) = 'DB' then db = v
    when translate(k) = 'BRIDGE' then bridge = v
    when translate(k) = 'FRESH' then fresh = .true
    when translate(k) = 'BLOCKS' then blocks = .true
    when translate(k) = 'QUIET' then quiet = .true
    otherwise if strip(w) \= '' then say 'ignored option:' w
  end
end
if fresh then call SysFileDelete db
logFile = filespec('location', db) || 'threads_progress.log'
call SysFileDelete logFile
slots = .ShSlots~new(db, logFile, \quiet, bridge)
seeded = slots~seed(folder)
if \quiet then say 'seeded:' seeded~THEMES 'theme(s)' seeded~FACTS 'fact slot(s); store' db

turns = .array~new
call SysFileTree folder || '*.txt', 'found.', 'FO'
do i = 1 to found.0
  name = filespec('name', found.i)
  parse var name kind 2 num '_' role '.txt'
  if \datatype(num, 'W') then iterate
  if kind = 'T' & role = 'user' then turns~append(right(num, 4, '0') || '0' name found.i)
  if kind = 'R' & role = 'model' then turns~append(right(num, 4, '0') || '1' name found.i)
end
turns~sort

do t over turns
  parse var t . name file
  label = name~left(3)
  text = .stream~new(file)~arrayIn~makeString('L', '0a'x)
  if name~left(1) = 'T' then events = slots~themes~beforeModel(text)
  else events = slots~themes~afterModel(text)
  if events~items = 0 then say label 'NONE'
  do e over events
    say label e~LINE
    if blocks & e~KIND = 'RELOAD' then do l over slots~themes~reloadLines(e~THEME)
      say '    |' l
    end
    if blocks & name~left(1) = 'R' then say '    |' slots~themes~systemItem(e)
  end
end
slots~close
exit 0

::requires "SleeperHoldSlots.cls"
