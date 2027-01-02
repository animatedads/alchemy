/* PlDataBase.cls - record files of AS/400 PL/I: data base files with an arrival */
/* sequence and, for ENVIRONMENT(INDEXED), a keyed sequence access path.         */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                              */
/*                                                                               */
/* The rules are from IBM SC09-1156, AS/400 PL/I User's Guide and Reference,     */
/* chapters 7, 8 and 11 and appendixes C and D. In short: a file is CONSECUTIVE  */
/* unless it says INDEXED, and the key of a CONSECUTIVE file is the number of    */
/* the record; POSITION and KEYSEARCH say which record a READ means; a deleted   */
/* record leaves its number empty; OUTPUT adds to what is in the file.           */
/*                                                                               */
/* PlDbFile holds the records and knows nothing of PL/I. PlDataBase has the      */
/* statements; the engine inherits it.                                           */
::options digits 80 novalue error
::requires "PlRuntime.cls"
::requires "PlDds.cls"

/* ------------------------------------------------------------------------- */
/* The records of one file in the order of their arrival. Every file of the  */
/* program that is open on them has a view, and all see each change.         */
::class PlDbStore public
::attribute recs get       -- the records by number; .nil where one was deleted
::attribute top get        -- the highest number that has a place
::attribute views get      -- the PlDbFile objects that are open on it
::attribute handed         -- the array that the last CLOSE gave away
::attribute before         -- commitment control: (records, top) at the last boundary, .nil when nothing has changed
::attribute committable    -- .true: the files have ENVIRONMENT(COMMITTABLE)

::method init
  expose recs top views handed before committable
  use arg given
  views = .array~new
  handed = .nil
  before = .nil
  committable = .false
  recs = .array~new
  top = given~items
  do i = 1 to top
    recs[i] = given[i]
  end

/* the state at the last boundary is kept when the first change comes */
::method hold private
  expose recs top before committable
  if \committable | before \== .nil then return
  copy = .array~new
  do i = 1 to top
    if recs[i] \== .nil then copy[i] = recs[i]
  end
  before = .array~of(copy, top)

::method put
  expose recs top views
  use arg no, rec
  self~hold
  recs[no] = rec
  top = max(top, no)
  do v over views
    v~enter(no)
  end

::method replace
  expose recs views
  use arg no, rec
  self~hold
  old = recs[no]
  moved = .array~new
  do v over views
    if v~keyOf(rec) \== v~keyOf(old) then do
      v~leave(no)
      moved~append(v)
    end
  end
  recs[no] = rec
  do v over moved
    v~enter(no)
  end

::method remove
  expose recs views
  use arg no
  self~hold
  do v over views
    v~leave(no)
  end
  /* the place is kept: the next record keeps its number */
  recs[no] = .nil

/* PLIROLLBACK: the records of the last boundary again */
::method rollBack
  expose recs top views before
  if before == .nil then return
  do i = 1 to max(top, before[2])
    recs[i] = before[1][i]
  end
  top = before[2]
  before = .nil
  do v over views
    v~arrange
  end

/* the records without the deleted ones */
::method asArray
  expose recs top
  a = .array~new
  do i = 1 to top
    if recs[i] \== .nil then a~append(recs[i])
  end
  return a

/* ------------------------------------------------------------------------- */
/* A view of the records: the path through them and a place in it. Keys are  */
/* bytes, compared as bytes.                                                 */
::class PlDbFile public
::attribute store get
::attribute recs get       -- those of the store
::attribute path get       -- the numbers in the order of the access path
::attribute indexed get
::attribute parts get      -- the key: (start, length) of each of its parts in the record
::attribute keyEnd get     -- the last byte that belongs to the key
::attribute keyLen get
::attribute fields get     -- lengths of the fields of the key
::attribute dups           -- .true: two records may have one key
::attribute posKey get     -- the place in the file: after the record with this key ...
::attribute posNo get      -- ... and number; 0 before the first, -1 behind the last
::attribute mark           -- the place at the last commitment boundary

::method init
  expose store recs path indexed parts keyEnd keyLen fields dups posKey posNo mark
  use arg store, indexed, parts, fields
  recs = store~recs
  dups = .false
  posKey = ""
  posNo = 0
  mark = .array~of("", 0)
  keyLen = 0
  keyEnd = 0
  do k over parts
    keyLen = keyLen + k[2]
    keyEnd = max(keyEnd, k[1] + k[2] - 1)
  end
  if fields == .nil then do
    fields = .array~new
    do k over parts
      fields~append(k[2])
    end
  end
  self~arrange
  store~views~append(self)

::method close
  expose store
  i = store~views~index(self)
  if i \== .nil then store~views~delete(i)

/* the path, made from the records */
::method arrange
  expose store recs path indexed dups
  path = .array~new
  do i = 1 to store~top
    if recs[i] \== .nil then path~append(i)
  end
  if \indexed then return
  /* by key, and by arrival where keys are the same */
  sorted = .array~new
  do i over path
    sorted~append(self~keyOf(recs[i]) || d2c(i, 6))
  end
  sorted~sort
  path = .array~new
  last = .nil
  do s over sorted
    k = s~left(s~length - 6)
    if last \== .nil then if last == k then dups = .true
    last = k
    path~append(c2d(s~right(6)))
  end

::method keyOf
  expose indexed parts
  use arg rec
  if \indexed then return ""
  if parts~items = 1 then return rec~substr(parts[1][1], parts[1][2], "00"x)
  key = ""
  do k over parts
    key = key || rec~substr(k[1], k[2], "00"x)
  end
  return key

/* is the entry i of the path before (-1), at (0) or behind (1) a key and number */
::method compare private
  expose recs path
  use arg i, key, no
  n = path[i]
  k = self~keyOf(recs[n])
  if k << key then return -1
  if k >> key then return 1
  return (n - no)~sign

/* the first entry of the path that is at the place or behind it */
::method firstFrom private
  expose path
  use arg key, no
  lo = 1
  hi = path~items + 1
  do while lo < hi
    mid = (lo + hi) % 2
    if self~compare(mid, key, no) < 0 then lo = mid + 1
    else hi = mid
  end
  return lo

/* the first entry whose key does not lie before these first bytes of a key, */
/* or, with beyond, the first whose key lies behind them                      */
::method bound private
  expose recs path
  use arg lead, beyond
  lo = 1
  hi = path~items + 1
  n = lead~length
  do while lo < hi
    mid = (lo + hi) % 2
    k = self~keyOf(recs[path[mid]])~left(n)
    if k << lead then low = .true
    else low = beyond & k == lead
    if low then lo = mid + 1
    else hi = mid
  end
  return lo

::method placeAt
  expose recs posKey posNo
  use arg no
  posNo = no
  posKey = self~keyOf(recs[no])

::method placeAtEnd
  expose posNo
  posNo = -1

/* POSITION: the number of the record, 0 when there is none, -1 when the */
/* neighbour has another key (NXTEQL, PRVEQL)                             */
::method position
  expose recs path posKey posNo fields
  use arg how, count
  n = path~items
  if how == "FIRST" then i = 1
  else if how == "LAST" then i = n
  else do
    lead = posKey
    if count > 0 then do
      w = 0
      do j = 1 to min(count, fields~items)
        w = w + fields[j]
      end
      lead = posKey~left(w)
    end
    select
      when how == "NXTUNQ" then i = self~bound(lead, .true)
      when how == "PRVUNQ" then i = self~bound(lead, .false) - 1
      when how == "PREVIOUS" | how == "PRVEQL" then do
        if posNo = 0 then i = 0
        else if posNo < 0 then i = n
        else i = self~firstFrom(posKey, posNo) - 1
      end
      otherwise do
        if posNo = 0 then i = 1
        else if posNo < 0 then i = n + 1
        else i = self~firstFrom(posKey, posNo + 1)
      end
    end
    if how == "NXTEQL" | how == "PRVEQL" then do
      if i < 1 | i > n then return -1
      if self~keyOf(recs[path[i]])~left(lead~length) \== lead then return -1
    end
  end
  if i < 1 | i > n then return 0
  return path[i]

/* KEYSEARCH: the number of the record, 0 when there is none, -2 when EQLBFR */
/* finds more than one with the key                                           */
::method find
  expose path
  use arg lead, how
  low = self~bound(lead, .false)
  high = self~bound(lead, .true)
  select
    when how == "AFTER" then i = high
    when how == "BEFORE" then i = low - 1
    when how == "EQLAFT" then i = low
    when how == "EQLBFR" then do
      if high - low > 1 then return -2
      i = high - 1
    end
    otherwise i = (low < high)~?(low, 0)
  end
  if i < 1 | i > path~items then return 0
  return path[i]

::method holds
  expose recs store
  use arg no
  if no > store~top then return .false
  return recs[no] \== .nil

/* is there a record with this key, apart from the one with this number */
::method keyTaken
  expose path
  use arg key, no
  i = self~bound(key, .false)
  if i > path~items then return .false
  if path[i] = no then i = i + 1
  return i < self~bound(key, .true)

::method append
  expose store
  use arg rec
  store~put(store~top + 1, rec)

::method put
  expose store
  forward to (store)
::method replace
  expose store
  forward to (store)
::method remove
  expose store
  forward to (store)

/* the store has the record already, or has it still */
::method enter
  expose recs path
  use arg no
  i = self~firstFrom(self~keyOf(recs[no]), no)
  if i = 1 then path~insert(no, .nil)
  else if i > path~items then path~append(no)
  else path~insert(no, i - 1)
::method leave
  expose recs path
  use arg no
  path~delete(self~firstFrom(self~keyOf(recs[no]), no))

::method top
  expose store
  return store~top
::method gaps
  expose path store
  return store~top - path~items

::method goTo
  expose posKey posNo
  use arg place
  posKey = place[1]
  posNo = place[2]

/* ------------------------------------------------------------------------- */
::class PlDataBase public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* ENVIRONMENT of an AS/400 file as a directory of its options, and what is */
/* wrong with it as a refusal                                                */
::method dbEnvironment
  use arg fl
  d = .directory~new
  rest = ""
  if fl~env \== .nil then rest = fl~env~upper~changeStr(",", " ")
  do while rest~strip \== ""
    rest = rest~strip
    at = rest~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    if at = 0 then at = rest~length + 1
    word = rest~left(at - 1)
    rest = rest~substr(at)~strip
    arg = ""
    if rest~left(1) == "(" then parse var rest "(" arg ")" rest
    arg = arg~strip
    if "KEYDISP KEYLENGTH BUFSIZE"~wordPos(word) > 0 then do
      if \arg~dataType("W") then self~refuse("FLAVOUR", "file" fl~name":" word"("arg"): an integer constant is asked for in AS/400 PL/I (manual p. 7-2)")
    end
    else if "CONSECUTIVE INDEXED INTERACTIVE EXCL EXCLRD CTLASA DESCRIBED COMMITTABLE BLOCK NOINDARA"~wordPos(word) = 0 | arg \== "" then,
      self~refuse("FLAVOUR", "file" fl~name": ENVIRONMENT("word || (arg == "")~?("", "("arg")")") is not in AS/400 PL/I: it has CONSECUTIVE, INDEXED, INTERACTIVE, EXCL, EXCLRD, KEYDISP, KEYLENGTH, CTLASA, BUFSIZE, DESCRIBED, COMMITTABLE, BLOCK and NOINDARA (manual p. 7-2)")
    else arg = 1
    d[word] = arg~trunc
  end
  kd = d~hasIndex("KEYDISP")
  kl = d~hasIndex("KEYLENGTH")
  if kd \== kl then self~refuse("FLAVOUR", "file" fl~name": KEYDISP and KEYLENGTH are written together in AS/400 PL/I (manual p. 7-4)")
  if kd then do
    if d~hasIndex("DESCRIBED") | d~hasIndex("CONSECUTIVE") | d~hasIndex("INTERACTIVE") then,
      self~refuse("FLAVOUR", "file" fl~name": with KEYDISP there is no DESCRIBED, CONSECUTIVE or INTERACTIVE in AS/400 PL/I (manual p. 7-4)")
    d["INDEXED"] = 1
    if d["KEYLENGTH"] < 1 | d["KEYDISP"] < 0 then self~refuse("FLAVOUR", "file" fl~name": a key of" d["KEYLENGTH"] "bytes" d["KEYDISP"] "bytes into the record is no key")
  end
  if d~hasIndex("INDEXED") + d~hasIndex("CONSECUTIVE") + d~hasIndex("INTERACTIVE") > 1 then,
    self~refuse("FLAVOUR", "file" fl~name": CONSECUTIVE, INDEXED and INTERACTIVE exclude one another in AS/400 PL/I (manual p. 7-2)")
  if d~hasIndex("INDEXED") & \kd & \d~hasIndex("DESCRIBED") then,
    self~refuse("FLAVOUR", "file" fl~name": INDEXED without DESCRIBED needs KEYDISP and KEYLENGTH in AS/400 PL/I (manual p. 7-3)")
  if d~hasIndex("INTERACTIVE") & fl~attrs~wordPos("DIRECT") > 0 then self~refuse("FLAVOUR", "file" fl~name": an INTERACTIVE file cannot be DIRECT (manual, figure 11-1)")
  return d

/* TITLE: at most 33 characters, in upper case but for what stands in quotes */
::method dbTitle
  use arg title
  title = title~left(min(33, title~length))~strip
  out = ""
  do while title \== ""
    parse var title plain '"' quoted '"' title
    out = out || plain~upper
    if quoted \== "" then out = out || '"'quoted'"'
  end
  return out

/* the file as the operating system finds it: LIBRARY/FILE(MEMBER) or a part of it */
::method dbFileName
  use arg title
  parse var title name "("
  if name~pos("/") > 0 then parse var name "/" name
  return name~strip

/* the records of a file that an earlier CLOSE or the host left: by its title, by */
/* the name of the file in the title, by its name in the program                   */
::method dbGiven
  use arg fl
  at = self~dbHome(fl)
  if at \== fl~title then do
    ds = self~written[at]
    if ds == .nil then ds = self~datasets[at]
    if ds == .nil then ds = self~datasets[self~dbFileName(at)~upper]
    if ds == .nil then if self~dbKept[at] \== .nil then ds = .array~new
    if ds \== .nil then if ds~isA(.String) then ds = ds~makeArray("0A"x)
    return ds
  end
  ds = self~written[fl~title]
  do name over .array~of(fl~title~upper, self~dbFileName(fl~title)~upper)
    if ds == .nil then ds = self~datasets[name]
  end
  if ds == .nil & fl~title == fl~name then ds = self~datasets[fl~name]
  if ds \== .nil then if ds~isA(.String) then ds = ds~makeArray("0A"x)
  return ds

/* the name under which the records are kept: that of the physical file, when the DDS */
/* of a logical file was given                                                         */
::method dbHome
  use arg fl
  d = self~dbLayout(fl)
  want = fl~title
  if d \== .nil then if d~basedOn \== .nil then do
    pf = d~basedOn
    if \d~sameLayout(.PlDds~new(self~members[pf], self~members)) then,
      self~refuse("FILE", "file" fl~name "is the logical file" fl~title", whose fields are not those of" pf "one by one: its records would have to be made out of others, which is not done here")
    want = pf
    if fl~title~pos("/") > 0 then want = fl~title~left(fl~title~pos("/")) || pf
  end
  if self~dbKept[want] \== .nil then return want
  /* LIB/FILE and FILE are one file, as long as no second library comes in: without a */
  /* library the system takes the first FILE of its list                                 */
  do t over self~dbKept~allIndexes~sort
    if self~dbSameFile(t, want) then return t
  end
  return want

::method dbSameFile
  use arg a, b
  la = ""
  lb = ""
  if a~pos("/") > 0 then parse var a la "/" a
  if b~pos("/") > 0 then parse var b lb "/" b
  if a~strip \== b~strip then return .false
  return la == lb | la == "" | lb == ""

/* the DDS of a DESCRIBED file, when the host gave it as a member; .nil when not */
::method dbLayout
  use arg fl
  text = self~members[self~dbFileName(fl~title)~upper]
  if text == .nil then text = self~members[fl~name]
  if text == .nil then return .nil
  d = .PlDds~new(text, self~members)
  if d~problem \== "" then self~refuse("FILE", "file" fl~name":" d~problem)
  return d

/* a record against the DDS: its length, and key fields whose bytes have the order of their values */
::method dbFits
  use arg fl, rec, opt
  if rec~length \= opt["BYTES"] then self~refuse("FILE", "file" fl~name "has a record of" rec~length "bytes, and its DDS gives" opt["BYTES"])
  do k over opt["KEYPARTS"]
    if \k~numeric then iterate
    b = rec~substr(k~place, k~length)~c2x
    minus = .false
    if k~kind == "DECIMAL" & rec~length > 0 then minus = ("BD"~pos(b~right(1)) > 0 & k~length <= 8)
    if k~kind == "PICTURE" then minus = ("BD"~pos(b~substr(b~length - 1, 1)) > 0)
    if k~kind == "BINARY" then minus = ("89ABCDEF"~pos(b~left(1)) > 0)
    if minus then self~refuse("FILE", "file" fl~name": the key field" k~name "is below zero in a record: the place of such a key is not worked out here")
  end

/* the file is being opened: given are the records the host or an earlier CLOSE left */
::method dbOpen
  use arg fl, given
  opt = self~dbEnvironment(fl)
  if opt~hasIndex("INTERACTIVE") then self~refuse("FILE", "file" fl~name "is INTERACTIVE: a display or a program at the other end of a line is asked of a file host that answers RECORD-AT-A-TIME, and none is there")
  at = 0
  len = 0
  fields = .nil
  sp = self~keySpecs[fl~title]
  if sp == .nil then sp = self~keySpecs[self~dbFileName(fl~title)]
  if sp == .nil then sp = self~keySpecs[fl~name]
  indexed = opt~hasIndex("INDEXED")
  parts = .array~new
  dds = .nil
  if opt~hasIndex("DESCRIBED") & sp == .nil then dds = self~dbLayout(fl)
  if indexed then do
    if opt~hasIndex("KEYDISP") then do
      at = opt["KEYDISP"] + 1
      len = opt["KEYLENGTH"]
      if sp \== .nil then if sp[1] \= at | sp[2] \= len then,
        self~refuse("FILE", "file" fl~name "has the key in its bytes" at "to" at + len - 1 "by its ENVIRONMENT, and the host says bytes" sp[1] "to" sp[1] + sp[2] - 1)
    end
    else if dds \== .nil then do
      do k over dds~keyParts
        if k~special \== .nil then self~refuse("FILE", "file" fl~name": the key" k~name "has" k~special "in its DDS: the order that gives is not worked out here")
        parts~append(.array~of(k~place, k~length))
      end
      if parts~items = 0 then self~refuse("FILE", "file" fl~name "is INDEXED, and its DDS has no key (K in column 17)")
    end
    else if sp == .nil then self~refuse("FILE", "file" fl~name "is DESCRIBED: its key is known to the system and not to the program. Give its DDS, --include" fl~name"=FILE, or say where the key lies: --key" fl~name"=START,LENGTH, e~keyed(name, start, length)")
    else do
      at = sp[1]
      len = sp[2]
    end
    if sp \== .nil then fields = sp[3]
    if parts~items = 0 then parts~append(.array~of(at, len))
  end
  else if sp \== .nil then self~note("KEY_BY_NUMBER", "the host has told where the key of file" fl~name "lies, and the file is not declared INDEXED: in AS/400 PL/I it is then CONSECUTIVE, and a KEY is the number of a record (manual p. 7-3, 11-10)")
  if given == .nil then given = .array~new
  /* records that this run holds already: open under another name, or closed with their numbers known */
  at = self~dbHome(fl)
  store = self~dbKept[at]
  if store \== .nil then if store~views~items = 0 & self~written[at] \== store~handed then store = .nil
  if store == .nil then do
    store = .PlDbStore~new(given)
    self~dbKept[at] = store
  end
  safe = opt~hasIndex("COMMITTABLE")
  if store~views~items > 0 & store~committable \== safe then,
    self~refuse("FILE", "the file" fl~title "is open with COMMITTABLE and without it at the same time: a rollback would take back what was written without it (manual p. 8-62)")
  store~committable = (safe == 1 | safe == .true)
  fl~db = .PlDbFile~new(store, indexed, parts, fields)
  if dds \== .nil then do
    opt["BYTES"] = dds~recordBytes
    opt["KEYPARTS"] = dds~keyParts
    if \dds~unique then fl~db~dups = .true
    else if fl~db~dups then self~refuse("FILE", "file" fl~name "has two records with one key, and its DDS says UNIQUE")
    do i = 1 to store~top
      if store~recs[i] \== .nil then self~dbFits(fl, store~recs[i], opt)
    end
  end
  fl~dbOpt = opt
  fl~records = given
  fl~current = 0
  fl~dbKnown = (store~top > 0)
  fl~recLen = 0
  if opt~hasIndex("BUFSIZE") then fl~recLen = opt["BUFSIZE"]

/* what the statements may say, by the access of the file (appendix C) */
::method dbRules
  use arg s, fl, pos, ks, nbr
  direct = (fl~attrs~wordPos("DIRECT") > 0)
  keyed = (direct | fl~attrs~wordPos("KEYED") > 0)
  if s~options \== .nil & fl~dbOpt~hasIndex("BLOCK") then self~refuse("FLAVOUR", s~kind "with OPTIONS on file" fl~name", whose ENVIRONMENT has BLOCK: AS/400 PL/I does not allow both (manual p. 7-7)")
  if s~kind == "READ" then do
    if s~keyTo \== .nil & direct then self~raiseError(1009, "READ with KEYTO on file" fl~name", which is DIRECT: it needs KEY (manual, appendix C)")
    if pos \== .nil & direct then self~refuse("FLAVOUR", "READ with POSITION on file" fl~name", which is DIRECT (manual p. 11-12)")
    if ks \== .nil & \fl~db~indexed then self~refuse("FLAVOUR", "READ with KEYSEARCH on file" fl~name", which is not INDEXED (manual p. 7-17)")
    if pos \== .nil then if \fl~db~indexed then if "NXTUNQ PRVUNQ NXTEQL PRVEQL"~wordPos(pos) > 0 then,
      self~refuse("FLAVOUR", "READ with POSITION("pos") on file" fl~name", which is not INDEXED (manual p. 7-17)")
    if nbr > 0 then do
      if \fl~db~indexed then self~refuse("FLAVOUR", "READ with NBRKEYFLDS on file" fl~name", which is not INDEXED (manual p. 7-18)")
      if pos == .nil & s~keyE == .nil then pos = "NEXT"
      if pos \== .nil then if "NEXT PREVIOUS FIRST LAST"~wordPos(pos) > 0 then self~refuse("FLAVOUR", "READ with NBRKEYFLDS and POSITION("pos"): that is not allowed in AS/400 PL/I (manual p. 11-13)")
      if nbr > fl~db~fields~items then,
        self~refuse("FILE", "READ with NBRKEYFLDS("nbr") on file" fl~name": the key has" fl~db~fields~items "field(s) as far as it is known here. The host can tell the length of each: --key NAME=START,LENGTH,FIELD1,FIELD2 or e~keyed(name, start, length, lengths)")
    end
  end
  if s~kind == "WRITE" & fl~mode == "UPDATE" & \direct then,
    self~raiseError(1009, "WRITE on file" fl~name", which is open for SEQUENTIAL UPDATE: a data base file takes WRITE when it is OUTPUT or DIRECT UPDATE (manual p. 11-10)")

/* the key of a statement: the number of a record, or the bytes of a key */
::method dbKey
  use arg s, f, fl, count = 0
  e = s~keyE
  st = .nil
  v = .nil
  if e~kind == "REF" & fl~db~indexed then st = self~resolveRef(e, f)
  if st \== .nil then if \st~isA(.PlStruct) & \st~isA(.PlVar) then st = .nil
  if st == .nil | \fl~db~indexed then v = self~scalar(self~ev(e, f))
  if \fl~db~indexed then do
    shown = self~toChar(v)
    if shown~strip == "" then do
      self~dbKeyCond(fl, 55, "the key of" s~kind "on file" fl~name "is empty", shown)
      return .nil
    end
    n = self~convert(v, .PlType~fixed("BIN", 31, 0))
    n = n~trunc
    if n <= 0 then do
      self~dbKeyCond(fl, 54, "the key of" s~kind "on file" fl~name "is" n", and the numbers of records begin at 1", n)
      return .nil
    end
    return n
  end
  /* an element of a structure is taken as it lies in storage, like the field of the */
  /* data base; anything else as characters (manual p. 11-20)                         */
  raw = .false
  if st \== .nil then raw = self~dbInStructure(st)
  if raw then do
    if st~isA(.PlVar) then do
      self~dbSigned(st, fl)
      if st~t~varying = 1 then raw = .false
    end
    else do
      lv = .array~new
      self~leaves(st, lv)
      do x over lv
        self~dbSigned(x, fl)
      end
    end
  end
  if raw then do
    b = self~image(st)
    b = b~substr(self~leadPad(st) + 1)
  end
  else do
    if v == .nil | st \== .nil then v = self~load(st)
    b = self~dialect~toRecord(self~toChar(v))
  end
  if b == "" then do
    self~dbKeyCond(fl, 55, "the key of" s~kind "on file" fl~name "is the null string", "")
    return .nil
  end
  len = fl~db~keyLen
  if count > 0 then do
    len = 0
    do i = 1 to count
      len = len + fl~db~fields[i]
    end
    if b~length > len then b = b~left(len)
  end
  if b~length > len then self~refuse("FILE", "the key of" s~kind "on file" fl~name "has" b~length "bytes, and a key of the file has" len". What OS/400 makes of the rest is not in the manual; give the key its length")
  return b

::method dbInStructure
  use arg st
  if st~isA(.PlStruct) then return .true
  if st~home == .nil then return .false
  return st~home~isA(.PlStruct)

/* numbers below zero do not lie in the order of their values */
::method dbSigned
  use arg x, fl
  if x~t~kind == "CHAR" | x~t~kind == "BIT" then return
  n = self~intOf(self~load(x))
  if n < 0 then self~refuse("FILE", x~name "is below zero and part of a key of file" fl~name": the order of such keys depends on how the field is described to the system, which is not known here")

::method dbShown
  use arg fl, key
  if fl~db~indexed then return self~dialect~fromRecord(key)
  return key

::method dbKeyCond
  use arg fl, code, what, shown
  extra = .directory~new
  extra~onfile = fl~name
  extra~onkey = shown
  self~raiseCond("KEY:"fl~name, code, what, extra)

/* the record of a READ, or .nil when a condition has been raised */
::method dbRead
  use arg s, f, fl
  pos = .nil
  ks = .nil
  nbr = 0
  if s~options \== .nil then do
    o = self~readOptions(s, fl)
    pos = o[1]
    ks = o[2]
    nbr = o[3]
  end
  self~dbRules(s, fl, pos, ks, nbr)
  db = fl~db
  fl~current = 0
  if s~keyE \== .nil then do
    key = self~dbKey(s, f, fl, nbr)
    if key == .nil then return .nil
    if db~indexed then do
      if ks == .nil then ks = "EQUAL"
      no = db~find(key, ks)
      if no = -2 then self~refuse("FILE", "READ with KEYSEARCH(EQLBFR) on file" fl~name": several records have the key, and the manual says both that the first (p. 7-17) and that the last of them (p. 11-20) is read")
    end
    else no = db~holds(key)~?(key, 0)
    if no = 0 then do
      if db~posNo \= 0 then fl~dbLost = 1
      self~dbKeyCond(fl, 51, "no record of file" fl~name "has the key '"self~dbShown(fl, key)"'" || (ks == .nil | ks == "EQUAL")~?("", ", or the place that KEYSEARCH("ks") asks for"), self~dbShown(fl, key))
      return .nil
    end
  end
  else do
    if pos == .nil then pos = "NEXT"
    if "NXTUNQ PRVUNQ NXTEQL PRVEQL"~wordPos(pos) > 0 then if db~posNo < 1 then,
      self~refuse("FILE", "READ with POSITION("pos") on file" fl~name": it needs a current position, and no record is in hand (manual p. 7-18)")
    if fl~dbLost = 1 & pos \== "FIRST" & pos \== "LAST" then,
      self~note("PLACE_AFTER_KEY", "READ of the neighbour record on file" fl~name "after a READ that found no key: the manual does not say where the file stands then. The place before that READ is kept here")
    no = db~position(pos, nbr)
    if no = -1 then do
      self~dbKeyCond(fl, 62, "the" (pos == "NXTEQL")~?("next", "previous") "record of file" fl~name "has not the key of the record in hand", "")
      return .nil
    end
    if no = 0 then do
      if "NEXT NXTUNQ"~wordPos(pos) > 0 then db~placeAtEnd
      self~endfile(fl~name)
      return .nil
    end
  end
  fl~dbLost = 0
  db~placeAt(no)
  fl~current = no
  rec = db~recs[no]
  if fl~recLen > 0 then if rec~length > fl~recLen then rec = rec~left(fl~recLen)
  return rec

::method dbKeyTo
  use arg s, f, fl, rec
  db = fl~db
  st = self~resolveRef(s~keyTo, f)
  if db~indexed then do
    k = self~dialect~fromRecord(db~keyOf(db~recs[fl~current]))
    self~store(st, .PlVal~new(k, .PlType~char(k~length)))
    return
  end
  v = .PlVal~new(fl~current, .PlType~fixed("BIN", 31, 0))
  if st~isA(.PlVar) then if st~t~kind == "CHAR" then if st~t~varying \= 1 then do
    c = self~toChar(v)
    if c~length > st~t~len then if c~left(st~t~len) \= c then,
      self~note("KEYTO_CUT", "KEYTO gives" st~name "the record number" fl~current "as" c~length "characters, blanks in front, and the variable holds" st~t~len": the number is lost. Declare it CHARACTER("c~length") or longer")
  end
  self~store(st, v)

/* a record on its way into the file: filled with blanks or cut to the length */
/* the records have (manual p. 11-19), its key put in; .nil: RECORD raised      */
::method dbRecord
  use arg s, fl, rec, key, what, like
  db = fl~db
  len = 0
  if like \== .nil then len = like~length
  else if fl~dbOpt~hasIndex("BYTES") then len = fl~dbOpt["BYTES"]
  else if fl~dbKnown = 1 then if db~path~items > 0 then len = db~recs[db~path[1]]~length
  if fl~recLen > 0 then if len = 0 then do
    if rec~length > fl~recLen then len = fl~recLen
  end
  else len = min(len, fl~recLen)
  if rec~length = 0 | (db~indexed & rec~length < db~keyEnd) then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 23, what "has" rec~length "bytes, which is" (rec~length = 0)~?("no record", "too short to hold the key of file" fl~name), extra)
    return .nil
  end
  if len > 0 & rec~length \= len then do
    self~note("RECORD_FITTED", what "has" rec~length "bytes and the records of file" fl~name "have" len": it is" (rec~length < len)~?("filled with blanks", "cut on the right, and the rest is lost") "(manual p. 11-19)")
    rec = rec~left(len, self~dialect~toRecord(" "))
  end
  if key \== .nil & db~indexed then do
    if key~length < db~keyLen then do
      if s~kind == "REWRITE" then self~refuse("FILE", "REWRITE on file" fl~name "with a KEY of" key~length "bytes, and a key of the file has" db~keyLen": the key is put into the record, and a part of one cannot be")
      key = key~left(db~keyLen, self~dialect~toRecord(" "))
    end
    rec = rec~overlay(key, db~parts[1][1])
  end
  if fl~dbOpt~hasIndex("BYTES") then self~dbFits(fl, rec, fl~dbOpt)
  return rec

::method dbWrite
  use arg s, f, fl
  self~dbRules(s, fl, .nil, .nil, 0)
  db = fl~db
  key = .nil
  if s~keyE \== .nil then do
    if db~indexed & \fl~dbOpt~hasIndex("KEYDISP") then self~refuse("FLAVOUR", "WRITE with KEYFROM(expression) on file" fl~name", which has no KEYDISP and KEYLENGTH: a DESCRIBED file takes KEYFROM(*) (manual p. 7-6, 11-21)")
    key = self~dbKey(s, f, fl)
    if key == .nil then return
  end
  if s~keyStar = 1 & \db~indexed then self~refuse("FLAVOUR", "WRITE with KEYFROM(*) on file" fl~name", which is not INDEXED (manual p. 11-21)")
  st = self~resolveRef(s~into, f)
  rec = self~dbRecord(s, fl, self~outRecord(fl, st), key, self~dbName(st), .nil)
  if rec == .nil then return
  fl~current = 0
  if \db~indexed then do
    if key == .nil then db~append(rec)
    else do
      size = db~top
      if db~holds(key) then do
        self~dbKeyCond(fl, 52, "file" fl~name "has a record with the number" key "already", key)
        return
      end
      if key > size then do
        if fl~dbKnown = 1 then do
          self~dbKeyCond(fl, 51, "file" fl~name "has" size "places for records, and the key is" key": empty records must be put there first (manual p. 8-15)", key)
          return
        end
        if key > 2000000 then self~refuse("FILE", "record" key "of file" fl~name "would need" key "empty records before it")
        self~note("EMPTY_RECORDS", "WRITE puts a record under the number" key "into file" fl~name", which is new here. On the AS/400 the file must be there first, with as many empty records as the highest number (manual p. 8-15); they are taken for granted")
      end
      db~put(key, rec)
    end
    return
  end
  k = db~keyOf(rec)
  if \db~dups then if db~keyTaken(k, 0) then do
    self~dbKeyCond(fl, 52, "file" fl~name "has a record with the key '"self~dbShown(fl, k)"' already", self~dbShown(fl, k))
    return
  end
  db~append(rec)

::method dbName
  use arg st
  return st~name

/* the number of the record a REWRITE or DELETE means, 0 when KEY has been raised */
::method dbTarget
  use arg s, f, fl
  db = fl~db
  if s~keyE == .nil then do
    if fl~current = 0 then self~raiseError(1007, s~kind "on file" fl~name "without KEY, and no READ stands right before it: each REWRITE or DELETE needs a READ of its own (manual p. 11-15, 11-16)")
    return fl~current
  end
  key = self~dbKey(s, f, fl)
  if key == .nil then return 0
  if db~indexed then no = db~find(key, "EQUAL")
  else no = db~holds(key)~?(key, 0)
  if no = 0 then self~dbKeyCond(fl, 51, "no record of file" fl~name "has the key '"self~dbShown(fl, key)"'", self~dbShown(fl, key))
  return no

::method dbRewrite
  use arg s, f, fl
  self~dbRules(s, fl, .nil, .nil, 0)
  db = fl~db
  no = self~dbTarget(s, f, fl)
  fl~current = 0
  if no = 0 then return
  old = db~recs[no]
  key = .nil
  if s~keyE \== .nil & db~indexed then key = self~dbKey(s, f, fl)
  st = self~resolveRef(s~into, f)
  raw = self~outRecord(fl, st)
  if key \== .nil & \fl~dbOpt~hasIndex("KEYDISP") then do
    if raw~length >= db~keyEnd then if db~keyOf(raw)~left(key~length) \== key then,
      self~refuse("FILE", "REWRITE on file" fl~name": the KEY is '"self~dbShown(fl, key)"' and the record holds another. For a DESCRIBED file the result is unpredictable (manual p. 7-6)")
    key = .nil
  end
  rec = self~dbRecord(s, fl, raw, key, self~dbName(st), old)
  if rec == .nil then return
  if db~indexed then do
    k = db~keyOf(rec)
    if k \== db~keyOf(old) then do
      if \db~dups then if db~keyTaken(k, no) then do
        self~dbKeyCond(fl, 52, "REWRITE gives the record another key, '"self~dbShown(fl, k)"', and file" fl~name "has a record with it already", self~dbShown(fl, k))
        return
      end
      self~note("KEY_CHANGED", "REWRITE on file" fl~name "changes the key of the record from '"self~dbShown(fl, db~keyOf(old))"' to '"self~dbShown(fl, k)"': it moves to another place in the keyed sequence")
    end
  end
  db~replace(no, rec)

::method dbDelete
  use arg s, f, fl
  self~dbRules(s, fl, .nil, .nil, 0)
  no = self~dbTarget(s, f, fl)
  fl~current = 0
  if no > 0 then fl~db~remove(no)

/* what CLOSE keeps: the records by number for a later OPEN, and for the host */
/* the records that are there                                                  */
::method dbClose
  use arg fl
  db = fl~db
  fl~db = .nil
  db~close
  if fl~mode == "INPUT" then return .nil
  if \db~indexed & db~gaps > 0 & fl~attrs~wordPos("KEYED") + fl~attrs~wordPos("DIRECT") > 0 then,
    self~note("NUMBERS_CLOSE_UP", "file" fl~name "has" db~gaps "empty or deleted record(s) among its numbers. They are kept while the program runs; what the host gets has the other records only, and there their numbers are smaller")
  data = db~store~asArray
  db~store~handed = data
  self~written[self~dbHome(fl)] = data
  return data

/* CALL PLICOMMIT and CALL PLIROLLBACK (manual p. 8-58 to 8-62): every file with       */
/* COMMITTABLE, open or closed. The place in a file is that of the last boundary after */
/* a rollback, and a REWRITE or DELETE without KEY needs a new READ after both.         */
::method dbBoundary
  use arg back
  /* files that the host holds, one record at a time: the host has the boundary too */
  asked = .false
  do nm over self~files~allIndexes
    fl = self~files[nm]
    if fl~hostMode \= 1 | asked then iterate
    if fl~env == .nil then iterate
    if fl~env~upper~pos("COMMITTABLE") = 0 then iterate
    if \self~fileHost~hasMethod("boundary") then self~refuse("FILE", (back)~?("PLIROLLBACK", "PLICOMMIT") "on file" nm", which the host holds: the host has no method boundary(back) to make changes permanent or to take them back")
    self~fileHost~boundary(back)
    asked = .true
  end
  do t over self~dbKept~allIndexes~sort
    store = self~dbKept[t]
    if \store~committable then iterate
    if back & store~before \== .nil then do
      store~rollBack
      if store~views~items = 0 then do
        data = store~asArray
        store~handed = data
        if self~fileHost \== .nil then self~refuse("FILE", "PLIROLLBACK takes back changes to" t", which is closed: its records have been given to the host already")
        self~written[t] = data
      end
    end
    store~before = .nil
  end
  do nm over self~files~allIndexes
    fl = self~files[nm]
    if fl~db == .nil then iterate
    if \fl~db~store~committable then iterate
    fl~current = 0
    if back then fl~db~goTo(fl~db~mark)
    else fl~db~mark = .array~of(fl~db~posKey, fl~db~posNo)
  end

/* at the end of the run: changes that no PLICOMMIT has made permanent */
::method dbLeftOpen
  do t over self~dbKept~allIndexes~sort
    if self~dbKept[t]~before \== .nil then,
      self~note("NOT_COMMITTED", "file" t "has changes that no PLICOMMIT made permanent. They are shown here as they stand, and the end of the job takes them back on the AS/400 (manual p. 8-60)")
  end
