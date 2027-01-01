/* PlRegional.cls - files with ENVIRONMENT(REGIONAL(2)) and (REGIONAL(3)) of    */
/* PL/I (F): records with recorded keys, on the tracks of a disk in memory.     */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                             */
/*                                                                              */
/* The rules are from PL/I (F) Programmer's Guide, IBM C28-6594-4, chapter      */
/* Managing Data. In short: the last eight characters of a source key name the  */
/* region, which is a record in (2) and a track in (3); the first KEYLEN        */
/* characters are the recorded key. A search begins at the start of the track   */
/* and goes on over LIMCT records or tracks, or to the end of the data set when */
/* LIMCT is not given. A new record goes into the first dummy record that the   */
/* search meets. Reading in sequence gives the records as they lie.             */
/*                                                                              */
/* So results depend on how many records a track holds. That is not guessed:    */
/* the host says it, e~regional(name, keylen, records, tracks, limct).          */
/*                                                                              */
/* A record lies in fl~records with its key in front; a dummy has a key that    */
/* begins with a byte of all ones. Only F records: how many V or U records go   */
/* on a track depends on their lengths.                                         */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlRegional public mixinclass Object
::method module_version
  return "0.103"
::method module_lastChanged
  return "2027-01-01"

/* the file is being opened: its tracks, with what is on them */
::method regionOpen
  use arg fl, ds
  if fl~hostMode = 1 then self~refuse("FILE", "file" fl~name "is REGIONAL("fl~regional") and held by the host record by record: that is not supported. Give the records as a whole")
  if fl~recLen = 0 | fl~recFixed = 0 then self~refuse("FILE", "file" fl~name "is REGIONAL("fl~regional") and its ENVIRONMENT gives no record length of form F. How many records of another form a track holds depends on each of them: that is not modelled")
  d = self~diskSpecs[fl~title~upper]
  if d == .nil then d = self~diskSpecs[fl~name]
  if d == .nil then self~refuse("FILE", "file" fl~name "is REGIONAL("fl~regional"): where a record lands depends on the disk. Say it: --regional" fl~name"=KEYLEN,RECORDS ON A TRACK,TRACKS[,LIMCT], or e~regional(...). KEYLEN and LIMCT stand in the DD statement")
  fl~disk = d
  slots = d~per * d~tracks
  recs = .array~new
  if ds \== .nil then do r over ds
    need = d~keyLen + fl~recLen
    if r~length > need then self~refuse("FILE", "file" fl~name": record" recs~items + 1 "has" r~length "bytes, and the key and the record have" need)
    recs~append(r || self~dialect~toRecord(" "~copies(need - r~length)))
  end
  if recs~items > slots then self~refuse("FILE", "file" fl~name "has" recs~items "records, and" d~tracks "track(s) of" d~per "hold" slots)
  fl~records = recs
  fl~next = 1
  fl~current = 0
  fl~track = 0
  /* DIRECT OUTPUT makes the whole space at once, SEQUENTIAL OUTPUT as it goes on and at CLOSE */
  if ds \== .nil | fl~attrs~wordPos("DIRECT") > 0 then self~regionFill(fl, slots)

::method regionFill
  use arg fl, upTo
  blank = self~regionDummy(fl)
  do while fl~records~items < upTo
    fl~records~append(blank)
  end

::method regionDummy
  use arg fl
  return "FF"x || "00"x~copies(fl~disk~keyLen + fl~recLen - 1)

/* the recorded key of a source key: its first characters, filled with blanks */
::method regionKey
  use arg fl, keyText
  return self~dialect~toRecord(keyText~left(fl~disk~keyLen))

/* the region of a source key; -1, with the reason in keyFault */
::method regionOfKey
  use arg fl, keyText
  n = self~regionNumber(fl, keyText)
  if n < 0 then return -1
  if fl~regional = 2 then have = fl~disk~per * fl~disk~tracks
  else have = fl~disk~tracks
  if n >= have then do
    fl~keyFault = .array~of(56, "file" fl~name "has the regions 0 to" have - 1 "and the key '"keyText"' names region" n)
    return -1
  end
  if keyText \== "" then if self~regionKey(fl, keyText)~left(1) \== self~dialect~toRecord(self~dialect~fromStorage("FF"x)) then return n
  fl~keyFault = .array~of(55, "the key of file" fl~name "is empty or begins with a byte of all ones, which is the mark of a dummy record")
  return -1

/* the first and the last record that a search from a region looks at */
::method regionRange
  use arg fl, n
  d = fl~disk
  if fl~regional = 2 then do
    first = n % d~per
    last = (n + d~limct - 1) % d~per
  end
  else do
    first = n
    last = n + d~limct - 1
  end
  if d~limct = 0 then last = d~tracks - 1
  last = min(last, d~tracks - 1)
  return .array~of(first * d~per + 1, (last + 1) * d~per)

/* the record with a key, 0 when the search does not meet it */
::method regionFind
  use arg fl, keyText
  n = self~regionOfKey(fl, keyText)
  if n < 0 then return 0
  want = self~regionKey(fl, keyText)
  parse value self~regionRange(fl, n)~makeString("L", " ") with first last
  do i = first to last
    if fl~records[i]~left(want~length) == want then return i
  end
  fl~keyFault = .array~of(51, "no record of file" fl~name "with the recorded key '"self~dialect~fromRecord(want)"' is met from region" n "on" || (fl~disk~limct = 0)~?("", ", LIMCT" fl~disk~limct))
  return 0

/* a new record */
::method regionWrite
  use arg fl, rec, keyText
  if keyText == .nil then self~raiseError(1009, "WRITE without KEYFROM on file" fl~name", which is REGIONAL("fl~regional"): the region and the recorded key must be given")
  n = self~regionOfKey(fl, keyText)
  if n >= 0 then do
    new = self~regionKey(fl, keyText) || rec
    if fl~mode == "OUTPUT" & fl~attrs~wordPos("DIRECT") = 0 then self~regionAppend(fl, n, new, keyText)
    else self~regionInsert(fl, n, new)
  end
  if fl~keyFault \== .nil then self~keyCond(fl, 0, "", keyText)

/* SEQUENTIAL OUTPUT: regions upwards; what is passed over is filled with dummies */
::method regionAppend
  use arg fl, n, new, keyText
  have = fl~records~items
  per = fl~disk~per
  if fl~regional = 2 then do
    if n = have - 1 then fl~keyFault = .array~of(52, "region" n "of file" fl~name "has just been written")
    else if n < have then fl~keyFault = .array~of(53, "region" n "of file" fl~name "comes after region" have - 1": a SEQUENTIAL file is written in the order of its regions")
    else self~regionFill(fl, n)
  end
  else do
    /* a track that is full is left: its number comes too late then */
    if n < fl~track then fl~keyFault = .array~of(53, "track" n "of file" fl~name "is" || (n = fl~track - 1 & have = fl~track * per)~?(" full", " behind track" fl~track) || ": a SEQUENTIAL file is written in the order of its tracks")
    else self~regionFill(fl, n * per)
  end
  if fl~keyFault \== .nil then return
  fl~records~append(new)
  if fl~regional = 3 then fl~track = fl~records~items % per

/* DIRECT OUTPUT and UPDATE: the first dummy that the search meets gives its place */
::method regionInsert
  use arg fl, n, new
  len = fl~disk~keyLen
  parse value self~regionRange(fl, n)~makeString("L", " ") with first last
  at = 0
  twice = 0
  do i = first to last
    k = fl~records[i]~left(len)
    if k~left(1) == "FF"x then do
      if at = 0 then at = i
    end
    else if k == new~left(len) then twice = i
  end
  if at = 0 then do
    fl~keyFault = .array~of(57, "file" fl~name "has no room for a record between" self~regionPlace(fl, first) "and" self~regionPlace(fl, last))
    return
  end
  if twice > 0 then self~note("DUPLICATE_KEY", "file" fl~name "has a record with the recorded key '"self~dialect~fromRecord(new~left(len))"' already," self~regionPlace(fl, twice)"; the new one is" self~regionPlace(fl, at)". PL/I (F) does not look for that: READ with this key gives the one that the search meets first")
  fl~records[at] = new

::method regionPlace
  use arg fl, i
  return "track" (i - 1) % fl~disk~per "record" (i - 1) // fl~disk~per + 1

/* the next record that is no dummy, from p on; 0 at the end */
::method regionNext
  use arg fl, p
  do i = p to fl~records~items
    if fl~records[i]~left(1) \== "FF"x then return i
  end
  return 0

/* what a statement sees of a record; and back again */
::method regionData
  use arg fl, rec
  if fl~regional < 2 then return rec
  return rec~substr(fl~disk~keyLen + 1)
::method regionPut
  use arg fl, i, rec
  if fl~regional > 1 then rec = fl~records[i]~left(fl~disk~keyLen) || rec
  fl~records[i] = rec
