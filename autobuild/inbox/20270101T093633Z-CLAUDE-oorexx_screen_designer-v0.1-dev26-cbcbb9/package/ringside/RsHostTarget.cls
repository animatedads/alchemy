/* RsHostTarget.cls - a transaction under KICKS on AlchemyOS3xx (MVS 3.8, a 3270) as a product that Ringside's writer can use.
   Ringside (oorexx_ringside, lane ringside) is used unchanged: target class, class RsHostTarget.cls RsHostTarget, speech RsHostTarget.cls RsHostSpeech.
     with SCRIPT=FILE.kicks     its lines job, map, program, file and transaction make the system; the rest is not used
     with AOS=FOLDER            alchemyos3xx; VOLUMES and WORK as for  sh aos.sh
   A 3270 screen says itself where one can type, how much, and what is hidden; so this works on every screen of the host, and needs no map.
   Every task begins on the same machine: the state after KICKS has started is kept in the work folder of Ringside and laid back.
   The writer reaches only the transactions of the script: no other name can be opened, and TSO is not reached.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026. */
::options digits 20
::requires "RsView.cls"
::requires "RsScreenWords.cls"
::requires "AosBuild.cls"
::requires "Kicks.cls"

::class RsHostSpeech public
::method init; use arg d
::method sentence
  use strict arg s
  select case s["verb"]
    when "open" then return "On the empty screen, type `"s["value"]~upper"` and press **Enter**."
    when "press" then do; k = s["value"]; if k == "" then k = s["label"]; return "Press **"self~keyName(k)"**."; end
    when "type", "erase" then return rsTypeSentence(s, "Erase EOF")
    otherwise return ""
  end
::method keyName class; use strict arg k; k = k~strip~upper; if k == "ENTER" then return "Enter"; if k == "CLEAR" then return "Clear"; if k~left(1) == "F" & k~substr(2)~datatype("W") then k = "P"k; return k
::method keyName; use strict arg k; return self~class~keyName(k)

::class RsHostTarget public
::attribute name get
::constant VERBS "open type erase press"
::method init
  expose name with folder build system state speech opened
  use strict arg d
  name = d["name"]; with = d["with"]; folder = d["folder"]; speech = .RsHostSpeech~new; build = .nil; opened = .false; state = folder"/ready.state"
::method sentence; expose speech; use strict arg s; return speech~sentence(s)
/* the system is made once; then a fresh start is that state again */
::method reset
  expose build system state with opened
  if build == .nil then self~make
  else if opened then do; .S370State~load(build~machine, state); system~again; end
  opened = .false
::method make private
  expose build system state with folder
  do k over .array~of("SCRIPT", "AOS", "VOLUMES", "WORK"); if with[k] == .nil then raise syntax 93.900 array("the target file has no line: with" k"=..."); end
  b = .AosBuild~new(with["AOS"], with["VOLUMES"], with["WORK"], value("AOS_EMULATOR", , "ENVIRONMENT")); b~useCard(b~path("jobcard.txt")); b~unpack; b~load(b~path("aos.state")); k = .KicksSystem~new(b)
  s = .stream~new(with["SCRIPT"]); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" with["SCRIPT"]); lines = s~arrayIn; s~close
  do l over lines
    if l~strip == "" | l~strip~left(1) == "#" then iterate
    why = k~setUp(l, filespec("location", with["SCRIPT"])); if why == .nil then iterate; if why \== "" then raise syntax 93.900 array(l":" why)
  end
  k~start; .S370State~save(b~machine, state); build = b; system = k
::method see; expose build; if build == .nil then .RsFault~raise("NOT_OPEN", "nothing is open yet. Verb open, value: the name of the transaction"); return self~screen
::method act
  expose system opened with
  use strict arg verb, control = .nil, value = "", at = ""
  if wordPos(verb, self~VERBS) = 0 then .RsFault~raise("INVALID", "a terminal knows:" self~VERBS)
  self~start; space = system~panel~space
  select case verb
    when "open" then do
      id = value~strip~upper; if \system~transactions~hasItem(id) then .RsFault~raise("NOT_THERE", "there is no transaction" id". There is:" system~transactions~toString("L", " "))
      if system~panel~rows~toString("L", "")~strip \== "" then .RsFault~raise("NOT_TAKEN", "the screen is not empty. A program that still runs must be left first; then the key Clear empties the screen")
      opened = .true; system~enter(id)
    end
    when "type", "erase" then do
      if control == .nil then .RsFault~raise("INVALID", "label is missing"); if \control~kind~abbrev("field") then .RsFault~raise("INVALID", control~label "is a key: verb press")
      parse value control~ref with row column length
      if verb == "type" then do; if value == "" then .RsFault~raise("INVALID", "nothing to type. Verb erase makes a field empty"); do i = 1 to value~length; if value~substr(i, 1) < " " then .RsFault~raise("NOT_TAKEN", "that cannot be typed"); end; if value~length > length then .RsFault~raise("NOT_TAKEN", """"control~label""" has" length "places, and that has" value~length); end
      was = system~panel~rows[row]~substr(column, length); if control~secret then was = ""; if verb == "erase" then v = ""; else v = rsTypeOver(was~strip("T"), value)
      opened = .true; if \system~panel~type(row, column, v~left(length)) then .RsFault~raise("NOT_TAKEN", "the terminal does not take it")
    end
    when "press" then do
      if control \== .nil then value = control~ref; k = value~strip~upper~changeStr(" ", ""); if k~left(1) == "F" & k~substr(2)~datatype("W") then k = "P"k
      ok = wordPos(k, "ENTER CLEAR") > 0; if k~left(2) == "PF" then do; n = k~substr(3); if n~datatype("W") then if n >= 1 & n <= 24 & n~verify("0123456789") = 0 then do; ok = .true; k = "PF"n + 0; end; end
      if \ok then .RsFault~raise("NOT_TAKEN", "there is no key" value~left(40)~strip". A 3270 has Enter, Clear and PF1 to PF24")
      opened = .true; system~key(k)
    end
  end
  return self~screen
::method start private; expose build; if build == .nil then self~reset
::method screen private
  expose system
  panel = system~panel; space = panel~space; lines = .array~new; plain = .array~new; do l over panel~rows; lines~append(l~left(space~columns)); plain~append(l~left(space~columns)); end; cs = .array~new; wide = space~columns; all = .array~new
  do f over space~fields                                                   -- a field begins behind its attribute; one that runs into the next line ends for us with its own
    a = (f~address + 1) // space~size; n = space~fieldDataBytes(f)~length; if n = 0 then iterate; row = space~rowForAddress(a); column = space~columnForAddress(a); n = min(n, wide - column + 1)
    if f~protected then iterate; plain[row] = plain[row]~overlay(copies("00"x, n), column); all~append(.array~of(f, row, column, n))
  end
  do x over all
    f = x[1]; label = rsFieldName(plain, x[2], x[3]); kind = "field, up to" x[4] word("characters character", 1 + (x[4] = 1)); if f~numeric then kind = kind", the terminal wants numbers"
    v = lines[x[2]]~substr(x[3], x[4])~strip("T"); if f~nonDisplay then v = ""
    cs~append(.RsControl~new(kind, label, x[2], x[2] x[3] x[4], v, f~nonDisplay))
  end
  had = .set~new; cs~append(.RsControl~new("key", "Enter", lines~items, "ENTER"))
  do l over plain                                                          -- the keys that the screen names: PF6=Add, F3 Exit
    p = 1; do forever; q = l~pos("F", p); if q = 0 then leave; p = q + 1; if q > 1 then if l~substr(q - 1, 1)~datatype("A") then if l~substr(q - 1, 1) \== "P" then iterate; else if q > 2 then if l~substr(q - 2, 1)~datatype("A") then iterate
      n = l~substr(q + 1, 2); if \n~left(1)~datatype("W") then iterate; if \n~datatype("W") | n~right(1) == " " then n = n~left(1); if n = 0 | n > 24 | had~hasIndex(n + 0) then iterate; had~put(n + 0); cs~append(.RsControl~new("key", "PF" || (n + 0), lines~items, "PF" || (n + 0))); end
  end
  title = ""; do l over lines; if l~strip \== "" then do; title = l~space; leave; end; end; if title == "" then title = "The empty screen"
  if title == "The empty screen" then lines[1] = "(the screen is empty)"
  if title == "The empty screen" then cs = .array~new~~append(.RsControl~new("key", "Clear", 1, "CLEAR")); else cs~append(.RsControl~new("key", "Clear", lines~items, "CLEAR"))
  return .RsView~new(title, title, lines, cs)
