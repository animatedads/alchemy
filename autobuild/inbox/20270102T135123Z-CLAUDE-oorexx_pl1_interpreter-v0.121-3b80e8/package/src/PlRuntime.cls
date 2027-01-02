/* PlRuntime.cls - types, values, storage, frames, pictures and streams of    */
/* the Rexxmas PL/I interpreter.                                              */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
::options digits 80 novalue error

/* ------------------------------------------------------------------ types */
::class PlType public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute kind      -- FIXED FLOAT CHAR BIT PIC PTR LABEL ENTRY FILE
::attribute base      -- DEC BIN
::attribute p
::attribute q
::attribute len
::attribute varying
::attribute varKind   -- "4": VARYING4, "Z": VARYINGZ, "": VARYING or a fixed length
::attribute pic
::attribute unsigned  -- 1 for UNSIGNED FIXED BINARY
::attribute datePat    -- DATE('pattern'), where RESPECT(DATE) holds; .nil without one
::attribute labelNames -- LABEL(A, B): the names in the list; .nil without one
::attribute partType   -- COMPLEX: the type of each part
::attribute ordSet     -- ORDINAL: the set of members
::attribute handleOf   -- HANDLE T: the structure type; .nil for a POINTER
::attribute isNull     -- 1: the type of the built-in NULL, which goes into a HANDLE too
::attribute areaRef    -- OFFSET(a): the reference a
::attribute areaFrame
::attribute areaData   -- or the area itself, from the built-in OFFSET

::method init
  expose kind base p q len varying pic unsigned areaRef areaFrame areaData partType ordSet varKind labelNames datePat handleOf isNull
  varKind = ""
  handleOf = .nil
  isNull = 0
  labelNames = .nil
  datePat = .nil
  partType = .nil
  ordSet = .nil
  areaRef = .nil
  areaFrame = .nil
  areaData = .nil
  use arg kind, base = "", p = 0, q = 0, len = 0, varying = 0, pic = .nil, unsigned = 0

::method fixed class
  expose cache
  use arg base, p, q
  if \var("cache") then cache = .directory~new
  key = "F" base p q
  t = cache[key]
  if t == .nil then do
    t = self~new("FIXED", base, p, q)
    cache[key] = t
  end
  return t

::method ufixed class
  expose cache
  use arg p
  if \var("cache") then cache = .directory~new
  key = "U" p
  t = cache[key]
  if t == .nil then do
    t = self~new("FIXED", "BIN", p, 0, 0, 0, .nil, 1)
    cache[key] = t
  end
  return t

/* ORDINAL: the type is the set that DEFINE ORDINAL made; two sets are never  */
/* the same type. The value is the number of the member.                       */
::method ordinalOf class
  use arg set
  t = self~new("ORD")
  t~ordSet = set
  return t

/* HANDLE T: a pointer that goes with handles of its own type only. */
::method handleTo class
  use arg set
  if set~handleType == .nil then do
    t = self~new("PTR")
    t~handleOf = set
    set~handleType = t
  end
  return set~handleType

/* what NULL() gives: a POINTER that may be given to a HANDLE */
::method nullPointer class
  expose nullOne
  if \var("nullOne") then do
    nullOne = self~new("PTR")
    nullOne~isNull = 1
  end
  return nullOne

/* COMPLEX: two parts of one real type. The value is the text "re im". It is  */
/* a kind of its own, so that what does not know it refuses it.               */
::method complexOf class
  use arg partType
  t = self~new("CPLX", partType~base, partType~p, partType~q)
  t~partType = partType
  return t

::method area class
  use arg size
  return self~new("AREA", "", 0, 0, size)

/* an OFFSET type is its variable's own: it knows the area that OFFSET(name) gives */
::method offsetOf class
  use arg areaRef, areaFrame, areaData = .nil
  t = self~new("OFFSET")
  t~areaRef = areaRef
  t~areaFrame = areaFrame
  t~areaData = areaData
  return t

::method float class
  expose cache
  use arg base, p
  if \var("cache") then cache = .directory~new
  key = "E" base p
  t = cache[key]
  if t == .nil then do
    t = self~new("FLOAT", base, p, 0)
    cache[key] = t
  end
  return t

::method char class
  expose cache
  use arg len, varying = 0, vk = ""
  if \var("cache") then cache = .directory~new
  key = "C" len varying vk
  t = cache[key]
  if t == .nil then do
    t = self~new("CHAR", "", 0, 0, len, varying)
    t~varKind = vk
    cache[key] = t
  end
  return t

::method bit class
  expose cache
  use arg len, varying = 0
  if \var("cache") then cache = .directory~new
  key = "B" len varying
  t = cache[key]
  if t == .nil then do
    t = self~new("BIT", "", 0, 0, len, varying)
    cache[key] = t
  end
  return t

/* the bytes a varying string takes beside its characters */
::method extraBytes
  expose varying varKind
  if varying \= 1 then return 0
  if varKind == "4" then return 4
  if varKind == "Z" then return 1
  return 2

::method raw class                 -- the bytes of a UNION
  use arg len
  return self~new("RAW", "", 0, 0, len)
::method other class
  expose cache
  use arg kind
  if \var("cache") then cache = .directory~new
  t = cache[kind]
  if t == .nil then do
    t = self~new(kind)
    cache[kind] = t
  end
  return t

::method picture class
  use arg pic
  if pic~numeric then return self~new("PIC", "DEC", pic~p, pic~q, pic~len, 0, pic)
  return self~new("PIC", "", 0, 0, pic~len, 0, pic)

/* the least magnitude that does not fit a FIXED type; worked out once */
::method limit
  expose base p q lim
  if \var("lim") then do
    if base == "DEC" then lim = 10 ** (p - q)
    else lim = 2 ** (p - q)
  end
  return lim

::method isArith
  expose kind pic
  if kind == "FIXED" | kind == "FLOAT" then return .true
  if kind == "PIC" then return pic~numeric
  return .false

::method isString
  expose kind pic
  if kind == "CHAR" | kind == "BIT" then return .true
  if kind == "PIC" then return \pic~numeric
  return .false

/* how the type is written in PL/I, for messages */
::method text
  expose kind base p q len varying pic unsigned partType ordSet varKind handleOf
  select
    when kind == "ORD" then return "ORDINAL" ordSet~name
    when kind == "CPLX" then return "COMPLEX" partType~text
    when kind == "FIXED" then return (unsigned = 1)~?("UNSIGNED ", "")"FIXED" (base == "BIN")~?("BINARY", "DECIMAL")"("p","q")"
    when kind == "FLOAT" then return "FLOAT" (base == "BIN")~?("BINARY", "DECIMAL")"("p")"
    when kind == "CHAR" then return "CHARACTER("len")" || (varying = 1)~?(" VARYING" || varKind, "")
    when kind == "BIT" then return "BIT("len")" || (varying = 1)~?(" VARYING", "")
    when kind == "PIC" then return "PICTURE '"pic~spec"'"
    when kind == "PTR" then do
      if handleOf == .nil then return "POINTER"
      return "HANDLE" handleOf~name
    end
    otherwise return kind
  end

::method sig
  expose kind base p q len varying pic unsigned partType ordSet varKind handleOf
  if handleOf \== .nil then return "HANDLE" handleOf~name handleOf~number
  if kind == "ORD" then return "ORD" ordSet~name ordSet~number
  if kind == "CPLX" then return "CPLX" partType~sig
  if kind == "PIC" then return "P'"pic~spec"'"
  return kind base p q len varying || varKind || (unsigned = 1)~?(" U", "")

/* ------------------------------------------------------------------ value */
::class PlStructType public
/* DEFINE STRUCTURE: the members, as declarations. It is a strong type */
::attribute name
::attribute number
::attribute kids
::attribute line
::attribute isUnion    -- 1 when the members lie on one another
::attribute handleType -- the one PlType of HANDLE to it
::attribute located    -- what a handle to it is followed as: a BASED structure of the type
::method init
  expose name number kids isUnion handleType located
  isUnion = 0
  handleType = .nil
  located = .nil
  use arg name, number, kids

::class PlOrdinalSet public
/* DEFINE ORDINAL: the names of the members and their values, which increase */
::attribute name
::attribute number     -- which definition of the source it is
::attribute names
::attribute values
::attribute line
::attribute type       -- the one PlType of it
::method init
  expose name number names values type
  use arg name, number
  names = .array~new
  values = .array~new
  type = .PlType~ordinalOf(self)
::method add
  expose names values
  use arg n, v
  names~append(n)
  values~append(v)
/* the place of a value among the members, 0 when none has it */
::method place
  expose values
  use arg v
  i = 0
  do x over values
    i = i + 1
    if x = v then return i
  end
  return 0

::class PlAreaData public
/* What an AREA holds. size is the declared size; an allocation takes a    */
/* multiple of 8 bytes, and offsets are counted from the start of the      */
/* control information of 16 bytes (LR, Area data and attribute).          */
::attribute size
::attribute top        -- the extent
::attribute blocks     -- offset to storage
::attribute lengths    -- offset to bytes taken
::attribute gaps       -- offset to bytes of a freed place inside the extent
::method init
  expose size
  use arg size
  self~reset
::method reset
  expose top blocks lengths gaps
  top = 0
  blocks = .directory~new
  lengths = .directory~new
  gaps = .directory~new
/* the offset of a new place of n bytes; 0: there is no room; -1: the answer depends on the free chain */
::method take
  expose size top blocks lengths gaps
  use arg n, st
  off = 0
  do g over gaps~allIndexes
    if gaps[g] = n then do
      off = g
      gaps~remove(g)
      leave
    end
  end
  if off = 0 then do
    if top + n > size then do
      if gaps~items > 0 then return -1
      return 0
    end
    off = 16 + top
    top = top + n
  end
  blocks[off] = st
  lengths[off] = n
  return off
::method give
  expose top blocks lengths gaps
  use arg off
  n = lengths[off]
  blocks~remove(off)
  lengths~remove(off)
  if blocks~items = 0 then do
    top = 0
    gaps = .directory~new
    return
  end
  gaps[off] = n
  again = .true
  do while again
    again = .false
    do g over gaps~allIndexes
      if g - 16 + gaps[g] = top then do
        top = g - 16
        gaps~remove(g)
        again = .true
        leave
      end
    end
  end

::class PlVal public
::attribute v
::attribute t
::method init
  expose v t
  use arg v, t

/* the value of a numeric picture whose characters are not those that the value itself would be edited to: */
/* 005 in ZZ9, which came from a record or through a view                                                  */
::class PlPicVal public subclass PlVal
::attribute text

/* a numeric picture whose characters are no number, blanks in 99999: as characters they are what they are, */
/* and only who wants the number (v) has the data exception                                                 */
::class PlBadPic public subclass PlPicVal
::attribute engine private
::attribute what private
::method init
  expose engine what
  use arg engine, t, text, what
  self~init:super(.nil, t)
  self~text = text
::method v
  expose engine what
  return engine~badPicture(what, self~text)
::method raw                            -- what the storage holds, in hexadecimal
  return self~text~c2x

/* a packed number whose bytes are none, X'404040' */
::class PlBadNumber public subclass PlBadPic
::attribute raw
::method init
  expose raw engine what
  use arg engine, t, raw, what
  self~init:super(engine, t, "", what)
::method v
  expose engine what
  return engine~badNumber(what)

/* a packed number with a sign that arithmetic would not give, X'12345F' */
::class PlKeptNumber public subclass PlPicVal
::attribute raw
::method init
  expose raw
  use arg v, t, raw
  self~init:super(v, t)

/* ---------------------------------------------------------------- storage */
::class PlVar public
::attribute t
::attribute v
::attribute name
::attribute bad       -- hex of bytes that are not a value of the type
::attribute asIs      -- (bytes or characters, identity of the value) that it was filled from, when the value alone would give others
::attribute freed
::attribute origin    -- the declaration it was allocated from
::attribute home      -- the level-1 array or structure it lies in, where it lies in one
::attribute overlay   -- (storage, offset, view) when it is part of a view laid over other storage
::attribute holes     -- (text, mask) of a string of which only parts have been given a value, by SUBSTR(x, i, j) = ...;
                      -- of a COMPLEX variable its two parts, .nil for the one without a value. Counts while v is .nil
::attribute part      -- (bytes, mask) when only some of its bytes have been set, through a view
::attribute recAs     -- a CHARACTER variable that holds bytes of a record: (the characters, those bytes, which of them are as on the machine); counts while the value is still those characters
::attribute recBytes  -- the bytes of a record, when this is the buffer of READ ... SET
::attribute pad       -- bytes of padding in front of it in its structure, for its alignment
::attribute padBits   -- the same in bits, as the mapping worked it out
::attribute bitRun    -- a BIT variable with a byte model: the bit variables that share bytes with it, the first one carries the bytes
::attribute bitPos    -- its first bit in those bytes, from 0
::attribute bitBox     -- the bits a bit string takes: whole bytes when it is ALIGNED
::attribute runSize   -- the bytes of the run
::attribute unionOf   -- the UNION it lies in, or .nil: its value is then taken from the bytes of the union
::attribute unionMember -- the member of that UNION it belongs to, or is
::attribute areaData   -- the area it was allocated in, or .nil
::attribute areaOff    -- and its offset there
::attribute constant   -- 1 for a named constant (VALUE)
::attribute entryDecl unguarded  -- an ENTRY variable: its declaration, with the descriptors
::method init
  expose holes home t v name bad freed origin overlay part recBytes pad padBits bitRun bitPos bitBox runSize areaData areaOff constant unionOf unionMember entryDecl asIs recAs
  constant = 0
  recAs = .nil
  asIs = .nil
  holes = .nil
  entryDecl = .nil
  unionOf = .nil
  unionMember = .nil
  home = .nil
  areaData = .nil
  areaOff = 0
  use arg t, name
  pad = 0
  padBits = 0
  bitRun = .nil
  bitPos = 0
  bitBox = 0
  runSize = 0
  recBytes = .nil
  overlay = .nil
  part = .nil
  v = .nil
  bad = .nil
  freed = 0
  origin = .nil
::method sig
  expose t
  return t~sig

::class PlArray public
::attribute dims      -- array of (lo, hi)
::attribute cells
::attribute name
::attribute freed
::attribute origin
::attribute areaData   -- the area it was allocated in, or .nil
::attribute areaOff    -- and its offset there
::method init
  expose dims cells name freed origin areaData areaOff
  use arg name, dims, cells
  areaData = .nil
  areaOff = 0
  freed = 0
  origin = .nil
/* 0 when a subscript is outside its bounds; which is then in badDim */
::attribute badDim
::method offset
  expose dims badDim
  use arg subs
  off = 0
  i = 0
  do d over dims
    i = i + 1
    s = subs[i]
    if s < d[1] | s > d[2] then do
      badDim = i
      return 0
    end
    off = off * (d[2] - d[1] + 1) + (s - d[1])
  end
  return off + 1
::method sig
  expose dims cells
  s = "ARRAY"
  do d over dims
    s = s d[1]":"d[2]
  end
  if cells~items = 0 then return s
  return s "OF" cells[1]~sig

::class PlStruct public
::attribute names
::attribute kids
::attribute name
::attribute freed
::attribute origin
::attribute areaData   -- the area it was allocated in, or .nil
::attribute areaOff    -- and its offset there
::attribute structType  -- the PlStructType, or .nil
::attribute isUnion     -- .true for a UNION: its members are views of one piece of storage
::attribute cell        -- and this is that storage: a PlVar whose value is bytes
::method init
  expose names kids name freed origin areaData areaOff structType isUnion cell
  isUnion = .false
  cell = .nil
  use arg name
  structType = .nil
  areaData = .nil
  areaOff = 0
  names = .array~new
  kids = .directory~new
  freed = 0
  origin = .nil
::method add
  expose names kids
  use arg n, st
  names~append(n)
  kids[n] = st
::method sig
  expose names kids structType isUnion
  s = (isUnion)~?("UNION(", "STRUCT(")
  if structType \== .nil then s = "TYPE" structType~name structType~number s
  do n over names
    s = s || n":"kids[n]~sig";"
  end
  return s")"

::class PlEntry public
::attribute proc
::attribute frame
::attribute name
::attribute alt       -- the ENTRY statement, when this is a second entry point of proc
::method init
  expose proc frame name alt
  use arg proc, frame, name, alt = .nil

::class PlLabel public
::attribute name
::attribute frame
::method init
  expose name frame
  use arg name, frame

/* a GENERIC name: the declaration with its choices */
::class PlGeneric public
::attribute decl
::method init
  expose decl
  use arg decl

::class PlBased public
::attribute decl
::attribute frame
::attribute kept         -- the last view of other storage, as PlEngine~viewOf keeps it
::method init
  expose decl frame kept
  kept = .nil
  use arg decl, frame

/* a variable DEFINED on another: a view of the other's bytes */
::class PlDefined public
::attribute decl
::attribute frame
::attribute kept         -- the last view of its base, as PlEngine~viewOf keeps it
::method init
  expose decl frame kept
  kept = .nil
  use arg decl, frame

::class PlCtl public
::attribute decl
::attribute stack
::method init
  expose decl stack
  use arg decl
  stack = .array~new

::class PlFile public
::attribute name
::attribute title
::attribute isOpen
::attribute mode       -- INPUT OUTPUT
::attribute kind       -- STREAM RECORD
::attribute records    -- array, record files
::attribute next
::attribute stream     -- PlOutStream or PlInStream
::attribute attrs
::attribute declared   -- the attributes of its DECLARE; attrs adds those of the OPEN
::attribute current    -- index of the record read last, 0 when there is none
::attribute hostMode   -- 1: every record is asked of the host, one at a time
::attribute env        -- the text inside ENVIRONMENT(...), as written
::attribute pending    -- (storage, key text) of a LOCATE whose record is not written yet
::attribute recLen     -- the record length its ENVIRONMENT gives, 0 when it gives none
::attribute recFixed   -- 1: every record has that length (F); 0: it is the most a record may have (V, U)
::attribute regional   -- 1: ENVIRONMENT(REGIONAL(1)): record n + 1 of records is region n; 2, 3: see PlRegional.cls
::attribute db         -- AS/400: the data base file, a PlDbFile (PlDataBase.cls); .nil for every other file
::attribute dbOpt      -- its ENVIRONMENT as a directory
::attribute dbKnown    -- 1: there were records when it was opened
::attribute dbLost     -- 1: a READ with KEY has found nothing since the last record
::attribute disk       -- of REGIONAL(2) and (3): keyLen, per (records on a track), tracks, limct
::attribute track      -- of REGIONAL(3), SEQUENTIAL OUTPUT: the track that is being filled
::attribute keyFault   -- (code, words) of a key that names no region, until KEY is raised for it
::attribute scalarVar  -- 1: ENVIRONMENT(SCALARVARYING): the length prefix of a VARYING string is in the record
::attribute readBuf    -- the storage READ ... SET made for the record in hand, .nil after READ ... INTO
::method init
  expose name title isOpen mode kind records next stream attrs declared current hostMode env pending recLen recFixed scalarVar readBuf regional keyFault db dbOpt dbKnown dbLost disk track
  regional = 0
  db = .nil
  dbOpt = .nil
  dbKnown = 0
  dbLost = 0
  disk = .nil
  track = 0
  keyFault = .nil
  recLen = 0
  recFixed = 0
  scalarVar = 0
  readBuf = .nil
  use arg name
  pending = .nil
  env = ""
  declared = ""
  current = 0
  hostMode = 0
  title = name
  isOpen = 0
  mode = ""
  kind = ""
  records = .nil
  next = 1
  stream = .nil
  attrs = ""

/* a transfer of control travelling up through the statement lists */
::class PlJump public
::attribute kind      -- GOTO LEAVE ITERATE RETURN
::attribute name
::attribute frame
::attribute val
::method init
  expose kind name frame val
  use arg kind, name = "", frame = .nil, val = .nil

/* ------------------------------------------------------------------ frame */
::class PlOmitted public
/* an OPTIONAL parameter for which the call gave nothing */
::attribute name
::method init
  expose name
  use arg name

::class PlFetchEntry public
/* the entry constant of a procedure that FETCH, CALL or RELEASE can load */
::attribute name
::attribute frame    -- the outer frame of the compilation unit that names it
::attribute loaded   -- the name of the load module it stands for, or ''
::method init
  expose name frame loaded
  use arg name, frame
  loaded = ""

::class PlFrame public
::attribute startLabel   -- the name of the ENTRY statement it was entered by, or .nil
::attribute altParams    -- the parameters of that ENTRY statement
::attribute block
::attribute vars
::attribute parent     -- static: where the block is written
::attribute caller     -- dynamic: who invoked it
::attribute onUnits
::attribute enabled
::attribute checkDue     -- what was passed to procedures in the statement in hand, for CHECK; .nil when nothing was
::attribute blockEnabled -- while a statement with a prefix is under way: what holds for the block, .nil otherwise
::attribute procName
::attribute line
::attribute startLine   -- where the statement in hand begins, for SOURCELINE
::attribute isOnUnit
::attribute depth
::attribute pending      -- while the declarations of the block are worked out: name -> the declaration, "NOW" or "DONE"; else .nil
::attribute pendingCalls -- and what PlEngine~declareOne collects
::attribute pendingOwn
::attribute madeEarly
::method init
  expose block vars parent caller onUnits enabled procName line isOnUnit depth blockEnabled pending madeEarly
  pending = .nil
  madeEarly = .nil
  blockEnabled = .nil
  use arg block, parent, caller
  self~checkDue = .nil
  self~startLabel = .nil
  self~altParams = .nil
  vars = .directory~new
  onUnits = .directory~new
  enabled = .nil
  procName = ""
  line = 0
  isOnUnit = 0
  depth = 0
  if caller \== .nil then do
    depth = caller~depth + 1
    procName = caller~procName
  end
  if parent \== .nil then enabled = parent~enabled

/* --------------------------------------------------------------- pictures */
::class PlPic public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute spec
::attribute roles     -- array of role names
::attribute chars     -- array of picture characters, one per role
::attribute numeric
::attribute p
::attribute q
::attribute len
::attribute signed
::attribute problem
::attribute pointNoV
::attribute isFloat   -- .true: a mantissa field and an exponent field, parted by E or K
::attribute mantissa  -- the picture of each
::attribute exponent
::attribute mark      -- "E", or "" for K
::attribute currency  -- the string of <...>
::attribute blanksGo  -- .true: B among suppressed zeros is suppressed too (AS/400, SC09-1156 p. 12-24)

::method init
  expose spec roles chars numeric p q len signed problem pointNoV isFloat mantissa exponent mark currency
  use arg spec
  isFloat = .false
  self~blanksGo = .false
  currency = "$"
  problem = ""
  roles = .array~new
  chars = .array~new
  numeric = .true
  p = 0
  q = 0
  len = 0
  signed = .false
  pointNoV = .false
  x = ""
  s = spec~upper~space(0)
  /* <DM> is a currency symbol of its own, < before a character takes its meaning away */
  if s~pos("<") > 0 then do
    from = spec~pos("<")
    i = from + 1
    currency = ""
    do while i <= spec~length
      c = spec~subchar(i)
      if c == ">" then leave
      if c == "<" then do
        i = i + 1
        c = spec~subchar(i)
      end
      currency = currency || c
      i = i + 1
    end
    if i > spec~length | currency == "" then do
      problem = "the currency symbol in picture '"spec"' is not closed by >"
      return
    end
    s = (spec~left(from - 1) || "$" || spec~substr(i + 1)~translate("$", ">"))~upper~space(0)
  end
  /* F(n) at the end: the point of the value lies n places to the right of the V */
  shift = 0
  k = s~pos("F(")
  if k > 0 & s~right(1) == ")" then do
    shift = s~substr(k + 2, s~length - k - 2)
    if \shift~datatype("W") then do
      problem = "the scaling factor in picture '"spec"' is not a whole number in parentheses"
      return
    end
    s = s~left(k - 1)
  end
  i = 1
  do while i <= s~length
    c = s~subchar(i)
    if c == "(" then do
      e = s~pos(")", i)
      n = ""
      if e > 0 then n = s~substr(i + 1, e - i - 1)
      if e = 0 | \n~datatype("W") then do
        problem = "the repetition factor in picture '"spec"' is not a whole number in parentheses"
        return
      end
      x = x || s~subchar(e + 1)~copies(n)
      i = e + 2
    end
    else do
      x = x || c
      i = i + 1
    end
  end
  if x~pos("X") > 0 | x~pos("A") > 0 then do
    numeric = .false
    do c over x~makeArray("")
      if "XA9"~pos(c) = 0 then do
        problem = "'"c"' cannot stand in the character picture '"spec"'"
        return
      end
      roles~append(c)
      chars~append(c)
    end
    len = roles~items
    return
  end
  /* a floating-point picture: two fields */
  k = x~verify("EK", "M")
  if k > 0 then do
    isFloat = .true
    mark = (x~subchar(k) == "E")~?("E", "")
    mantissa = self~class~new(x~left(k - 1))
    exponent = self~class~new(x~substr(k + 1))
    bad = ""
    if mantissa~problem \== "" then bad = mantissa~problem
    else if exponent~problem \== "" then bad = exponent~problem
    else if exponent~isFloat | exponent~q > 0 | \exponent~numeric | \mantissa~numeric then bad = "the exponent field is a picture of a whole number"
    if bad \== "" | shift \= 0 then do
      problem = "picture '"spec"':" bad
      return
    end
    p = mantissa~p
    q = mantissa~q
    signed = mantissa~signed
    len = mantissa~len + exponent~len + mark~length
    pointNoV = mantissa~pointNoV
    return
  end
  tail = ""
  if x~right(2) == "CR" | x~right(2) == "DB" then do
    tail = x~right(2)
    x = x~left(x~length - 2)
    signed = .true
  end
  /* a field has one type of sign: +, -, S, CR, DB or an overpunch */
  kinds = 0
  do c over .array~of("+", "-", "S")
    if x~pos(c) > 0 then kinds = kinds + 1
  end
  if tail \== "" then kinds = kinds + 1
  over = x~countStr("R") + x~countStr("T") + x~countStr("I")
  if kinds + over > 1 then do
    problem = "picture '"spec"' has more than one sign; a numeric picture may have one type of +, -, S, CR, DB, T, I or R"
    return
  end
  problem = self~order(x, spec)
  if problem \== "" then return
  seenV = .false
  first = .directory~new
  do c over x~makeArray("")
    select
      when c == "9" then role = "9"
      when c == "Z" then role = "Z"
      when c == "Y" then role = "Y"
      when c == "*" then role = "*"
      when c == "V" then role = "V"
      when c == "$" | c == "+" | c == "-" | c == "S" then do
        if c \== "$" then signed = .true
        if x~countStr(c) > 1 then do
          if first~hasIndex(c) then role = "DRIFT"
          else do
            role = "DRIFT0"
            first[c] = 1
          end
        end
        else role = "STATIC"
      end
      when c == "," | c == "." | c == "/" | c == "'" | c == "B" then role = "INS"
      /* a digit that carries the sign in its zone, as a zoned field does:   */
      /* T always, I when not negative, R when negative                      */
      when c == "R" | c == "T" | c == "I" then do
        role = "OVP"
        /* what I writes for a negative number, a plain digit, is read as positive (LR, Overpunch) */
        if c \== "I" then signed = .true
      end
      otherwise
        problem = "'"c"' in picture '"spec"' is not supported"
        return
    end
    if role == "V" then seenV = .true
    if "9 Z * DRIFT OVP Y"~wordPos(role) > 0 then do
      p = p + 1
      if seenV then q = q + 1
    end
    roles~append(role)
    chars~append(c)
    if role \== "V" then len = len + 1
  end
  if tail \== "" then do
    roles~append("TAIL")
    chars~append(tail)
    len = len + 2
  end
  if p = 0 then problem = "picture '"spec"' has no digit position"
  if \seenV & x~pos(".") > 0 then pointNoV = .true
  q = q - shift
  len = len + x~countStr("$")~sign * (currency~length - 1)

/* what may stand beside what in a numeric picture, in words, "" when it is well made */
/* (LR, Digits and decimal points, Zero suppression, Signs and currency symbols)       */
::method order private
  use arg x, spec
  where = "picture '"spec"'"
  if x~countStr("V") > 1 then return where "has more than one V"
  drift = ""
  do c over .array~of("$", "+", "-", "S")
    if x~countStr(c) > 1 then drift = drift || c
  end
  if drift~length > 1 then return where "lets two characters drift," drift~left(1) "and" drift~substr(2, 1)": a field can have one"
  stars = (x~pos("*") > 0)
  zs = (x~pos("Z") > 0)
  if stars & zs then return where "has both Z and *"
  if drift \== "" & (stars | zs) then return where "has a drifting" drift "and" (stars)~?("*", "Z")
  digit = x~verify("9YTIR", "M")
  if digit > 0 then do
    if x~verify("Z*", "M", digit) > 0 then return where "has Z or * to the right of a digit position (" || x~subchar(digit) || ")"
    if drift \== "" then if digit < x~pos(drift) then return where "has a digit position in front of the drifting" drift
  end
  return ""

/* .true: the only sign in the picture is +, which has no sign for a negative number */
::method plusOnly
  expose roles chars
  plus = .false
  do c over chars
    if c == "+" then plus = .true
    if c == "-" | c == "S" | c == "CR" | c == "DB" | c == "T" | c == "I" | c == "R" then return .false
  end
  return plus

/* a floating-point picture: the digits of the mantissa, and the exponent as the picture shows it */
::method parted
  expose p q
  use arg value
  if value = 0 then return 0 0
  /* the value has p digits at most already; one digit more keeps FORMAT in order when p is 1 */
  numeric digits p + 1
  parse value value~abs~format(1, p - 1, 9, 0) with m "E" e
  if e == "" then e = 0
  numeric digits 40
  return m~strip~changeStr(".", "")~left(p, "0") e + 1 - (p - q)

/* the edited character form of a number that is known to fit */
::method edit
  expose roles chars p q len isFloat mantissa exponent mark currency blanksGo
  use arg value
  /* "-0" is a zero that was negative before its fraction was cut off: it keeps its sign */
  neg = (value < 0 | value~string~left(1) == "-")
  if isFloat then do
    if value = 0 then return mantissa~edit(0) || mark || exponent~edit(0)
    numeric digits 40
    parse value self~parted(value) with dg e
    v = dg / (10 ** q)
    if neg then v = -v
    return mantissa~edit(v) || mark || exponent~edit(e)
  end
  d = (value~abs * 10 ** q)~trunc~right(p, "0")
  out = ""
  sig = .false
  di = 0
  driftPos = 0
  driftSym = ""
  placed = .true
  fill = " "
  i = 0
  do role over roles
    i = i + 1
    c = chars[i]
    select
      when role == "9" then do
        di = di + 1
        if \placed then do
          out = out~overlay(driftSym, driftPos)
          placed = .true
        end
        sig = .true
        out = out || d~subchar(di)
      end
      when role == "OVP" then do
        di = di + 1
        if \placed then do
          out = out~overlay(driftSym, driftPos)
          placed = .true
        end
        sig = .true
        dg = d~subchar(di)
        if neg & (c == "R" | c == "T") then dg = "}JKLMNOPQR"~subchar(dg + 1)
        else if \neg & (c == "I" | c == "T") then dg = "{ABCDEFGHI"~subchar(dg + 1)
        out = out || dg
      end
      when role == "Z" | role == "*" then do
        di = di + 1
        dg = d~subchar(di)
        if role == "*" then fill = "*"
        if sig | dg \== "0" then do
          sig = .true
          out = out || dg
        end
        else out = out || fill
      end
      when role == "V" then do
        if \placed then do
          out = out~overlay(driftSym, driftPos)
          placed = .true
        end
        sig = .true
      end
      when role == "DRIFT0" then do
        out = out || " "
        driftPos = out~length
        driftSym = self~symbol(c, neg)
        placed = .false
      end
      when role == "DRIFT" then do
        di = di + 1
        dg = d~subchar(di)
        if sig | dg \== "0" then do
          if \placed then do
            out = out~overlay(driftSym, driftPos)
            placed = .true
          end
          sig = .true
          out = out || dg
        end
        else do
          out = out || " "
          driftPos = out~length
        end
      end
      when role == "Y" then do
        di = di + 1
        if \placed then do
          out = out~overlay(driftSym, driftPos)
          placed = .true
        end
        sig = .true
        out = out || d~subchar(di)~translate(" ", "0")
      end
      when role == "INS" then do
        if c == "B" & \blanksGo then out = out || " "
        else if c == "B" & (sig | (di = 0 & driftPos = 0)) then out = out || " "
        else if sig then out = out || c
        else if di = 0 & driftPos = 0 then out = out || c
        else do
          out = out || fill
          if \placed then driftPos = out~length
        end
      end
      when role == "STATIC" then out = out || self~symbol(c, neg)
      when role == "TAIL" then out = out || neg~?(c, "  ")
      otherwise nop
    end
  end
  if \placed then out = out~overlay(driftSym, driftPos)
  money = (currency \== "$")
  /* a zero value under a picture whose every digit place, after the V as well, */
  /* suppresses zeros leaves the whole field blank, or all asterisks; so does   */
  /* one whose digit places are all drifting characters. B stays a blank, and   */
  /* an insertion character before the drifting string stays                    */
  if d~verify("0") = 0 then do
    afterV = .false
    allSupp = .true
    suppAfter = .false
    do role over roles
      if role == "V" then afterV = .true
      if role == "9" | role == "OVP" | role == "Y" then allSupp = .false
      if role == "DRIFT" then suppAfter = .true
      if afterV then if role == "Z" | role == "*" | role == "DRIFT" then suppAfter = .true
    end
    if allSupp & suppAfter then do
      out = ""
      begun = .false
      do i = 1 to roles~items
        if roles[i] == "V" then iterate
        if "Z * DRIFT DRIFT0"~wordPos(roles[i]) > 0 then begun = .true
        if roles[i] == "TAIL" then out = out || fill~copies(2)
        else if roles[i] == "INS" & chars[i] == "B" & \blanksGo then out = out || " "
        else if roles[i] == "INS" & \begun then out = out || chars[i]
        else out = out || fill
      end
      if money then out = out~right(len)
    end
  end
  if money then out = out~changeStr("$", currency)
  return out

::method symbol
  use arg c, neg
  select
    when c == "$" then return "$"
    when c == "S" then return neg~?("-", "+")
    when c == "+" then return neg~?(" ", "+")
    otherwise return neg~?("-", " ")
  end

/* the number a character form stands for; .nil when it is not such a form */
::method value
  expose roles chars q isFloat mantissa exponent mark currency
  use arg s
  if isFloat then do
    m = mantissa~value(s~left(mantissa~len))
    if s~substr(mantissa~len + 1, mark~length) \== mark then return .nil
    e = exponent~value(s~substr(mantissa~len + mark~length + 1))
    if m == .nil | e == .nil then return .nil
    numeric digits 34
    return m * 10 ** e
  end
  if currency \== "$" then s = s~changeStr(currency, "$")
  digs = ""
  neg = .false
  pos = 0
  i = 0
  do role over roles
    i = i + 1
    if role == "V" then iterate
    if role == "TAIL" then do
      t = s~substr(pos + 1, 2)
      if t == chars[i] then neg = .true
      else if t \== "  " then return .nil
      iterate
    end
    pos = pos + 1
    c = s~subchar(pos)
    select
      when role == "9" then do
        if c~verify("0123456789") > 0 | c == "" then return .nil
        digs = digs || c
      end
      when role == "OVP" then do
        if c == "" then return .nil
        pc = chars[i]
        plus = "{ABCDEFGHI"~pos(c)
        minus = "}JKLMNOPQR"~pos(c)
        plain = "0123456789"~pos(c)
        select
          when minus > 0 & (pc == "R" | pc == "T") then do
            neg = .true
            digs = digs || (minus - 1)
          end
          when plus > 0 & (pc == "I" | pc == "T") then digs = digs || (plus - 1)
          when plain > 0 then digs = digs || c
          otherwise return .nil
        end
      end
      when role == "Z" | role == "*" then do
        if c == " " | c == "*" then digs = digs || "0"
        else if c~verify("0123456789") = 0 & c \== "" then digs = digs || c
        else return .nil
      end
      when role == "Y" then do
        if c == " " then digs = digs || "0"
        else if c~verify("0123456789") = 0 & c \== "" then digs = digs || c
        else return .nil
      end
      when role == "DRIFT" | role == "DRIFT0" | role == "STATIC" then do
        if c == "-" then neg = .true
        if c~verify("0123456789") = 0 & c \== "" & role == "DRIFT" then digs = digs || c
        else do
          if " +-$"~pos(c) = 0 | c == "" then return .nil
          if role == "DRIFT" then digs = digs || "0"
        end
      end
      otherwise nop
    end
  end
  if digs == "" then return .nil
  v = digs / (10 ** q)
  if neg then v = -v
  return v

/* does a string fit a character picture */
::method fits
  use arg s
  return self~firstBad(s) = 0

/* the place of the first character that its picture character does not allow; 0 when all fit */
::method firstBad
  expose roles
  use arg s
  i = 0
  do role over roles
    i = i + 1
    c = s~subchar(i)
    if role == "9" then if c~verify("0123456789 ") > 0 then return i
    if role == "A" then if c~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ ") > 0 then return i
  end
  return 0

/* ---------------------------------------------------------------- streams */
::class PlOutStream public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute name
::attribute text
::attribute col
::attribute lineNo
::attribute pageNo
::attribute linesize
::attribute pagesize
::attribute isPrint
::attribute endpage
::attribute count      -- data items of the last GET or PUT
::attribute started    -- 1 when the file has been opened, by OPEN or by the first PUT
::attribute closed     -- 1 after CLOSE, until it is opened again
::method init
  expose started closed name text col lineNo pageNo linesize pagesize isPrint endpage count
  use arg name, isPrint = 1
  started = 0
  closed = 0
  count = 0
  text = ""
  col = 1
  lineNo = 1
  pageNo = 1
  linesize = 120
  pagesize = 60
  endpage = 0

::method put
  expose text col linesize
  use arg str
  do while str \== ""
    room = linesize - col + 1
    if room <= 0 then do
      self~newline
      room = linesize
    end
    piece = str~left(min(room, str~length))
    text = text || piece
    col = col + piece~length
    str = str~substr(piece~length + 1)
  end

/* the file is opened: after a CLOSE it begins again, on a new page */
::method start
  expose started closed col lineNo pageNo linesize pagesize endpage
  if started = 1 then return
  started = 1
  if closed \= 1 then return
  closed = 0
  self~page
  pageNo = 1
  linesize = 120
  pagesize = 60

::method newline
  expose text col lineNo pagesize isPrint endpage
  text = text || "0A"x
  col = 1
  lineNo = lineNo + 1
  if isPrint = 1 & lineNo = pagesize + 1 then endpage = 1

::method skip
  expose text col endpage isPrint
  use arg n
  /* a file without PRINT has no SKIP(0): it counts as 1 */
  if n <= 0 & isPrint \= 1 then n = 1
  if n <= 0 then do
    text = text || "0D"x
    col = 1
    return
  end
  /* ENDPAGE ends the SKIP: what is left of it is ignored (LR, ENDPAGE) */
  do n
    self~newline
    if endpage = 1 then leave
  end

::method page
  expose text col lineNo pageNo endpage
  text = text || "0C"x
  col = 1
  lineNo = 1
  pageNo = pageNo + 1
  endpage = 0

/* the next tab stop of list-directed output: 1, 25, 49, 73, 97, 121 */
::method tab
  expose col linesize isPrint
  if col = 1 then return
  if isPrint \= 1 then do
    self~put(" ")
    return
  end
  t = ((col - 1) % 24 + 1) * 24 + 1
  if t > linesize then self~newline
  else self~put(" "~copies(t - col))

::method toCol
  expose col linesize
  use arg n
  if n > linesize | n < 1 then n = 1
  if col > n then self~newline
  if n > col then self~put(" "~copies(n - col))

::class PlInStream public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute text
::attribute broken     -- the last take met the end of the text after it had taken a part
::attribute pos
::attribute count      -- data items of the last GET or PUT
::method init
  expose text pos count broken
  use arg text
  broken = .false
  count = 0
  pos = 1

::method atEnd
  expose text pos
  return text~verify(" ,"||"0A0D09"x, "N", pos) = 0

/* COLUMN(n) on input: go on to column n of this line; when the line is */
/* already past it, to column n of the next line                         */
::method toColumn
  expose text pos
  use arg n
  if n < 1 then n = 1
  lineStart = 1
  if pos > 1 then lineStart = text~lastPos("0A"x, pos - 1) + 1
  if pos - lineStart + 1 > n then do
    nl = text~pos("0A"x, pos)
    if nl = 0 then do
      pos = text~length + 1
      return
    end
    lineStart = nl + 1
  end
  lineEnd = text~pos("0A"x, lineStart)
  if lineEnd = 0 then lineEnd = text~length + 1
  pos = min(lineStart + n - 1, lineEnd)

/* next item of list-directed input: .nil at the end, else (value, quoted) */
::method listItem
  expose text pos
  white = " " || "0A0D09"x
  s = text~verify(white, "N", pos)
  if s = 0 then do
    pos = text~length + 1
    return .nil
  end
  if text~subchar(s) == "," then do
    /* an empty field: the target keeps its value */
    pos = s + 1
    return .array~of("", 2)
  end
  c = text~subchar(s)
  if c == "'" | c == '"' then do
    val = ""
    p = s + 1
    do forever
      e = text~pos(c, p)
      if e = 0 then do
        val = val || text~substr(p)
        p = text~length + 1
        leave
      end
      val = val || text~substr(p, e - p)
      if text~subchar(e + 1) == c then do
        val = val || c
        p = e + 2
      end
      else do
        p = e + 1
        leave
      end
    end
    isBit = 1
    /* the suffixes of string constants: B, BX or B4, X */
    e = text~verify(white || ",", "M", p)
    if e = 0 then e = text~length + 1
    sfx = text~substr(p, e - p)~upper
    select
      when sfx == "B" & val~verify("01") = 0 then do
        p = p + 1
        isBit = 3
      end
      when (sfx == "BX" | sfx == "B4") & val~datatype("X") & val~pos(" ") = 0 then do
        p = p + 2
        val = val~x2b
        isBit = 3
      end
      when sfx == "X" & val~datatype("X") & val~pos(" ") = 0 & val~length // 2 = 0 then do
        p = p + 1
        val = val~x2c
        isBit = 4
      end
      when text~subchar(p)~upper == "B" then do
        p = p + 1
        isBit = 3
      end
      otherwise nop
    end
    pos = self~pastComma(p)
    return .array~of(val, isBit)
  end
  e = text~verify(white || ",", "M", s)
  if e = 0 then e = text~length + 1
  val = text~substr(s, e - s)
  pos = self~pastComma(e)
  return .array~of(val, 0)

::method pastComma
  expose text
  use arg p
  s = text~verify(" " || "09"x, "N", p)
  if s = 0 then return text~length + 1
  if text~subchar(s) == "," then return s + 1
  return p

/* the next w characters of edit-directed input; line ends are passed over */
::method take
  expose text pos broken
  use arg w
  out = ""
  broken = .false
  do while out~length < w
    if pos > text~length then do
      broken = (out \== "")
      return .nil
    end
    c = text~subchar(pos)
    pos = pos + 1
    if c == "0A"x | c == "0D"x then iterate
    out = out || c
  end
  return out

/* the format items L and V: what is left of the line; L goes on to the next line */
::method restOfLine
  expose text pos broken
  use arg goOn
  broken = .false
  if pos > text~length then return .nil
  e = text~pos("0A"x, pos)
  if e = 0 then e = text~length + 1
  out = text~substr(pos, e - pos)~changeStr("0D"x, "")
  if goOn then pos = e + 1
  return out

::method skipLines
  expose text pos
  use arg n
  if n <= 0 then n = 1
  do n
    e = text~pos("0A"x, pos)
    if e = 0 then do
      pos = text~length + 1
      return
    end
    pos = e + 1
  end

/* An arithmetic constant in its text: .nil when it is none, else (value, scale, base, p, q). */
/* 12.5  1.5E-3  101.1B  1.01E3B, and with S, D or Q for E in the precision of the letter    */
/* (LR, chapter 2, Data elements). No sign, no blank.                                         */
::routine plNumber public
  use arg t, extended = 33
  t = t~upper
  base = "DEC"
  if t~right(1) == "B" then do
    base = "BIN"
    t = t~left(t~length - 1)
  end
  e = t~verify("ESDQ", "M")
  mant = t
  power = ""
  if e > 0 then do
    mant = t~left(e - 1)
    power = t~substr(e + 1)
    n = power
    if "+-"~pos(n~left(1)) > 0 & n \== "" then n = n~substr(2)
    if n == "" | n~verify("0123456789") > 0 then return .nil
  end
  parse var mant ip "." fp
  digits = ip || fp
  if digits == "" | digits~verify((base == "BIN")~?("01", "0123456789")) > 0 then return .nil
  q = fp~length
  if base == "DEC" then v = (ip || "0")~left(max(1, ip~length)) || (q > 0)~?("." || fp, "")
  else do
    v = 0
    do ch over digits~makeArray("")
      v = v * 2 + ch
    end
    v = v / 2 ** q
  end
  if e = 0 then return .array~of(v, "FIXED", base, digits~length, q)
  if base == "DEC" then v = (v || "E" || power) * 1
  else if power < 0 then v = v / 2 ** power~abs
  else v = v * 2 ** power~abs
  p = digits~length
  letter = t~subchar(e)
  if base == "DEC" then lim = extended
  else lim = 109
  select case letter
    when "S" then p = (base == "DEC")~?(6, 21)
    when "D" then p = (base == "DEC")~?(16, 53)
    when "Q" then p = lim
    otherwise nop
  end
  return .array~of(v, "FLOAT", base, p, 0)
