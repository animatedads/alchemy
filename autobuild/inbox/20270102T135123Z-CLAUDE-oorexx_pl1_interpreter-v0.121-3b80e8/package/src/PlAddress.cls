/* PlAddress.cls - pointers that move: places in storage, made-up addresses,  */
/* storage taken by the byte, and the built-in functions that came with the   */
/* compilers after PL/I (F) and work on them.                                 */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                           */
/*                                                                            */
/* A POINTER holds the storage it points to. After arithmetic it holds a      */
/* PlPlace: a level-1 variable, or what ALLOCATE made, and a number of bytes  */
/* from its start. What depends on where a machine puts two separate          */
/* variables (their distance, their order) is refused.                        */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlAddress public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"

/* the built-in functions of this file */
::method laterNames
  return "ALLCOMPARE ENDFILE NULLENTRY PICSPEC PRECVAL SCALEVAL POINTERADD PTRADD POINTERSUBTRACT PTRSUBTRACT POINTERDIFF PTRDIFF POINTERVALUE PTRVALUE ADDRDATA ALLOCATE ALLOC AUTOMATIC AUTO ALLOCSIZE LOCATION LOC BITLOCATION BITLOC COMPARE HEXIMAGE HEXDECODE",
         "MEMINDEX MEMSEARCH MEMSEARCHR MEMVERIFY MEMVERIFYR WSCOLLAPSE WSREPLACE EXPONENT SCALE RANDOM POPCNT ICLZ ISIGNED ONLINE ONPROCEDURE ONPROC ONPACKAGE ONCONDID ONSUBCODE ONOFFSET ONTEXT ONACTUAL ONEXPECTED ONOPERATOR VALIDVALUE",
         "MICROSECS MICROSECSTODATE MICROSECSTODAYS DAYSTOMICROSECS JULIANTOSMF SMFTOJULIAN UTCDATETIME UTCSECS UTCMICROSECS SCRUBOUT REPLACEBY2" self~textNames

/* ------------------------------------------------------------- places */
/* (level-1 storage, bytes from its start) of what a pointer holds; .nil for NULL */
::method placeOf
  use arg target
  if target~isA(.PlPlace) then return .array~of(target~top, target~off)
  if target~isA(.String) then return .nil
  lv = .array~new
  self~leaves(target, lv)
  if lv~items = 0 then return .array~of(target, 0)
  first = lv[1]
  /* storage laid over other storage has the address of that */
  link = first~overlay
  if link \== .nil then if \link~hasIndex(4) then do
    at = self~leafStart(link[3], first)
    under = self~placeOf(link[1])
    return .array~of(under[1], under[2] + link[2] + at)
  end
  w = self~within(target)
  if w == .nil then return .array~of(target, 0)
  return w

/* the bytes from the start of st to one of its elements */
::method leafStart
  use arg st, leaf
  map = self~leafMap(st)
  do i = 1 to map[1]~items
    if map[1][i] == leaf then return map[2][i]
  end
  return 0

/* (the elements of a variable, where each begins): worked out once */
::method leafMap
  use arg st
  map = self~leafMaps[st]
  if map \== .nil then return map
  lv = .array~new
  starts = .array~new
  self~leaves(st, lv)
  pos = 0
  do k = 1 to lv~items
    if k > 1 then pos = pos + lv[k]~pad
    starts~append(pos)
    pos = pos + self~recordSize(lv[k])
  end
  map = .array~of(lv, starts)
  self~leafMaps[st] = map
  return map

/* the element in which byte off lies, and where that begins; .nil for none */
::method leafAt
  use arg top, off
  map = self~leafMap(top)
  lo = 1
  hi = map[1]~items
  if hi = 0 then return .nil
  do while lo < hi
    m = (lo + hi + 1) % 2
    if map[2][m] <= off then lo = m
    else hi = m - 1
  end
  return .array~of(map[1][lo], map[2][lo])

/* the bytes of a level-1 variable, or of the buffer of READ ... SET: (bytes, mask of those that are set) */
::method topBytes
  use arg top, who
  if top~isA(.PlVar) then if top~recBytes \== .nil then return .array~of(top~recBytes, "1"~copies(top~recBytes~length))
  if \self~layoutable(top) then self~refuse("OVERLAY", who "on" top~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
  bm = self~rawBytes(top)
  return .array~of(bm[1]~string, bm[2]~string)

/* the same with the bytes as a record has them and their mask: see recImage */
::method bothImages
  use arg top, who
  bm = self~topBytes(top, who)
  if top~isA(.PlVar) then if top~recBytes \== .nil then,
    return .array~of(self~dialect~toStorage(self~dialect~fromRecord(bm[1])), bm[2], bm[1], "1"~copies(bm[1]~length))
  rec = self~recImage(top, .true)
  return .array~of(bm[1], bm[2], rec[1], rec[2])

::method topSize
  use arg top
  if top~isA(.PlVar) then if top~recBytes \== .nil then return top~recBytes~length
  if \self~layoutable(top) then return 16
  return self~recordSize(top)

/* what a pointer that was moved reaches, seen as the BASED variable d */
::method atPlace
  use arg place, d, f
  top = place~top
  off = place~off
  size = self~topSize(top)
  if off < 0 then self~refuse("OVERLAY", d~name "is reached through a pointer that stands" off~abs "bytes before the start of" top~name)
  if off >= size then self~refuse("OVERLAY", d~name "is reached through a pointer that stands" off "bytes from the start of" top~name", which has" size": the real program would read or write other storage")
  if top~isA(.PlVar) then if top~recBytes \== .nil then return self~overlayView(top, d, f, off, .true)
  at = self~leafAt(top, off)
  if at \== .nil then if at[1]~t~kind \== "BIT" then do
    if at[2] = off then if at[1]~sig == self~declSig(d, f) then return at[1]
    return self~overlayView(at[1], d, f, off - at[2], .true)
  end
  return self~overlayView(top, d, f, off, .true)

/* a pointer moved by n bytes */
::method movePointer
  use arg val, n, who
  if val~t~kind \== "PTR" then self~refuse("ARGUMENTS", who "takes a POINTER, and is given" val~t~text)
  if val~v~isA(.String) then self~refuse("NULL_POINTER", who "moves a pointer that is NULL: an address of its own, as that of a control block of the system, leads to nothing here")
  if n = 0 then return val
  self~addressTaken = .true
  p = self~placeOf(val~v)
  off = p[2] + n
  if off = 0 then return .PlVal~new(p[1], val~t)
  return .PlVal~new(.PlPlace~new(p[1], off), val~t)

::method pointerDistance
  use arg a, b, who
  if a~v == b~v then return 0
  if a~v~isA(.String) | b~v~isA(.String) then self~refuse("NULL_POINTER", who": one of the two pointers is NULL")
  x = self~placeOf(a~v)
  y = self~placeOf(b~v)
  if x[1] \== y[1] then self~refuse("SEPARATE_STORAGE", who":" x[1]~name "and" y[1]~name "are separate variables, and how far apart they lie, and which comes first, is up to the machine")
  return x[2] - y[2]

/* the pointer whose bits are all zero: where NULL() is X'FF000000' it is another value */
::method sysNull
  if self~dialect~nullPointerHex == "00000000" then return "NULL"
  return "SYSNULL"

/* what '' is where a pointer is wanted: DEFAULT(NULLSTRPTR(...)) says it */
::method nullOfText
  w = self~dialect~nullText
  if w == "STRICT" then self~refuse("TYPE", "'' is used for a POINTER, and the option DEFAULT(NULLSTRPTR(STRICT)) does not allow it: write NULL() or SYSNULL()")
  if w == "SYSNULL" then return self~sysNull
  return "NULL"

/* .true when two pointers hold the same address */
::method samePointer
  use arg a, b
  if a == b then return .true
  if a~isA(.String) & b~isA(.String) then self~note("NULL_AND_SYSNULL", "NULL() is compared with SYSNULL(): here they are X'FF000000' and zero, and not equal. The manual says that a program should not depend on it")
  if a~isA(.String) | b~isA(.String) then return .false
  x = self~placeOf(a)
  y = self~placeOf(b)
  return (x[1] == y[1] & x[2] = y[2])

/* pointers in an operation: P + n, n + P, P - n, P - Q, and comparisons (LR, Pointer operations); .nil: none of these */
::method pointerOp
  use arg op, a, b
  ka = a~t~kind
  kb = b~t~kind
  if self~dialect~name == "f" | self~dialect~subsetG then return .nil
  int31 = .PlType~fixed("BIN", 31, 0)
  if op == "+" then do
    if ka == "PTR" & kb \== "PTR" then return self~movePointer(a, self~intOf(b), "POINTER + number")
    if kb == "PTR" & ka \== "PTR" then return self~movePointer(b, self~intOf(a), "number + POINTER")
  end
  if op == "-" & ka == "PTR" then do
    if kb == "PTR" then return .PlVal~new(self~pointerDistance(a, b, "POINTER - POINTER"), int31)
    return self~movePointer(a, -self~intOf(b), "POINTER - number")
  end
  return .nil

/* ---------------------------------------------------------- addresses */
/* The engine makes its addresses up. The first time one is wanted as a      */
/* number, the level-1 variable gets a range: X'00100000' and up, a multiple */
/* of 16, with a gap behind it. An element lies where it lies in there.      */
::method addressOf
  use arg target
  if target == "SYSNULL" then return 0
  if target~isA(.String) then return self~dialect~nullPointerHex~x2d
  p = self~placeOf(target)
  top = p[1]
  a = self~addrOf[top]
  if a == .nil then do
    a = self~addrNext
    size = self~topSize(top)
    self~addrNext = a + size % 16 * 16 + 16
    self~addrOf[top] = a
    self~addrTops~append(.array~of(a, size, top))
  end
  self~addrBack[a + p[2]] = target
  return a + p[2]

/* what lies at an address that addressOf gave, or inside or right behind storage that has one; .nil for none */
::method targetAt
  use arg a
  t = self~addrBack[a]
  if t \== .nil then return t
  list = self~addrTops
  lo = 1
  hi = list~items
  do while lo <= hi
    m = (lo + hi) % 2
    e = list[m]
    if a < e[1] then hi = m - 1
    else if a > e[1] + e[2] then lo = m + 1
    else do
      if a = e[1] then return e[3]
      return .PlPlace~new(e[3], a - e[1])
    end
  end
  return .nil

/* -------------------------------------------------- bytes at a pointer */
/* (level-1 storage, offset) of a POINTER or OFFSET argument, for n bytes */
::method rangeAt
  use arg name, node, f, n, writes = .false
  if n < 0 then self~refuse("ARGUMENTS", name "of" n "bytes")
  v = self~scalar(self~ev(node, f))
  if v~t~kind == "OFFSET" then st = self~offsetTarget(v, "an argument of" name)
  else if v~t~kind == "PTR" then st = v~v
  else self~refuse("ARGUMENTS", name "takes a POINTER or an OFFSET, and is given" v~t~text)
  if st~isA(.String) then self~refuse("NULL_POINTER", name "is given a pointer that is NULL")
  if st~freed = 1 then self~refuse("USE_AFTER_FREE", name "is given a pointer to storage that has been freed")
  p = self~placeOf(st)
  size = self~topSize(p[1])
  if p[2] < 0 | p[2] + n > size then,
    self~refuse("OVERLAY", name "of" n "bytes" (writes)~?("into", "from") p[1]~name || (p[2] = 0)~?("", " from byte" (p[2] + 1)) || ", which has" size": the real program would" (writes)~?("write into", "read") "other storage")
  return p

/* the bytes of a range, all of them set */
::method readRange
  use arg name, p, n
  if n = 0 then return ""
  bm = self~topBytes(p[1], name)
  if bm[2]~substr(p[2] + 1, n)~pos("0") > 0 then self~refuse("UNINITIALIZED", name "reads bytes of" p[1]~name "that were never given a value")
  got = bm[1]~substr(p[2] + 1, n)
  /* the buffer of READ ... SET: text that has the code of the file is text of this machine to the built-in functions */
  if self~twoCodes then if p[1]~isA(.PlVar) then if p[1]~recBytes \== .nil then if got~verify(xrange(" ", "~")) = 0 then return self~dialect~toStorage(got)
  return got

/* REC: the same bytes as a record has them, and the mask of recImage, where the caller knows them */
::method writeRange
  use arg name, p, bytes, mask = .nil, rec = .nil
  n = bytes~length
  if n = 0 then return
  if mask == .nil then mask = "1"~copies(n)
  top = p[1]
  self~notConstant(top, name "would change it")
  bm = self~topBytes(top, name)
  all = bm[1]~overlay(bytes, p[2] + 1)
  if rec == .nil & self~twoCodes then do
    text = self~dialect~fromStorage(bytes)
    rec = .array~of(self~dialect~toRecord(text), "0"~copies(n))
    if top~isA(.PlVar) then if top~recBytes \== .nil then if text~verify(xrange(" ", "~")) > 0 then rec[1] = bytes
  end
  if top~isA(.PlVar) then if top~recBytes \== .nil then do
    if rec \== .nil then all = bm[1]~overlay(rec[1], p[2] + 1)
    top~recBytes = all
    return
  end
  if rec \== .nil then do
    if \self~pairSeen & rec[2]~pos("1") = 0 & bm[2]~pos("0") = 0 then rec = .nil
    else do
      own = self~recImage(top, .true)
      rec = .array~of(own[1]~overlay(rec[1], p[2] + 1), own[2]~overlay(rec[2], p[2] + 1))
    end
  end
  self~fillFrom(top, all, bm[2]~overlay(mask, p[2] + 1), 1, p[2] + 1, p[2] + n, .false, rec)
  self~flushStorage(top)

/* storage by the byte: what the functions ALLOCATE and AUTOMATIC give */
::method byteStorage
  use arg name, n
  if n < 0 then self~refuse("ARGUMENTS", name "of" n "bytes")
  st = .PlVar~new(.PlType~char(n), "the storage of" name"("n")")
  self~addressTaken = .true
  return st

/* ------------------------------------------------- built-in functions */
::method laterBuiltin
  use arg name, argNodes, f, node
  argc = 0
  if argNodes \== .nil then argc = argNodes~items
  int31 = .PlType~fixed("BIN", 31, 0)
  long = .PlType~fixed("BIN", 63, 0)
  ptr = .PlType~other("PTR")
  select
    when self~textNames~wordPos(name) > 0 then return self~textBuiltin(name, argNodes, f, node)
    when "POINTERADD PTRADD POINTERSUBTRACT PTRSUBTRACT"~wordPos(name) > 0 then do
      self~needArgs(name, argNodes, 2, 2)
      n = self~intOf(self~ev(argNodes[2], f))
      if name~pos("SUB") > 0 then n = -n
      return self~movePointer(self~scalar(self~ev(argNodes[1], f)), n, name)
    end
    when name == "PRECVAL" | name == "SCALEVAL" then do
      self~needArgs(name, argNodes, 1, 1)
      x = self~scalar(self~ev(argNodes[1], f))
      if \x~t~isArith then self~refuse("ARGUMENTS", name "takes a numeric expression, and is given" x~t~text)
      if name == "PRECVAL" then return .PlVal~new(x~t~p, int31)
      return .PlVal~new((x~t~kind == "FLOAT")~?(0, x~t~q), int31)
    end
    when name == "NULLENTRY" then do
      self~needArgs(name, argNodes, 0, 0)
      return .PlVal~new("NULL", .PlType~other("ENTRY"))
    end
    when name == "ENDFILE" then do
      self~needArgs(name, argNodes, 1, 1)
      x = self~scalar(self~ev(argNodes[1], f))
      if x~t~kind \== "FILE" then self~refuse("ARGUMENTS", "ENDFILE takes a file")
      fl = x~v
      if fl~isOpen \= 1 then self~raiseError(1009, "ENDFILE of file" fl~name", which is not open")
      if fl~mode == "OUTPUT" then self~refuse("ARGUMENTS", "ENDFILE of file" fl~name", which is open for OUTPUT: it has no end to reach")
      if fl~hostMode = 1 then self~refuse("UNSUPPORTED", "ENDFILE of file" fl~name": the host holds its records, and only a READ shows whether there is another")
      if fl~kind == "STREAM" then done = fl~stream~atEnd
      else done = (fl~next > fl~records~items)
      return .PlVal~new(done, .PlType~bit(1))
    end
    when name == "PICSPEC" then do
      /* characters taken for a picture as they are: no conversion */
      self~needArgs(name, argNodes, 2, 2)
      x = self~scalar(self~ev(argNodes[1], f))
      if x~t~kind \== "CHAR" | x~t~varying = 1 then self~refuse("ARGUMENTS", "PICSPEC takes CHARACTER of a fixed length, and is given" x~t~text)
      if argNodes[2]~kind \== "STR" then self~refuse("ARGUMENTS", "PICSPEC takes a picture that is written out, as in PICSPEC(X, '(5)9')")
      pic = .PlPic~new(argNodes[2]~val)
      if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
      if pic~len \= x~v~length then self~refuse("ARGUMENTS", "PICSPEC: the picture '"argNodes[2]~val"' has" pic~len "character(s) and the string has" x~v~length)
      t = .PlType~picture(pic)
      if \pic~numeric then return .PlVal~new(x~v, t)
      v = pic~value(x~v)
      if v == .nil then self~refuse("UNINITIALIZED", "PICSPEC: '"||x~v"' does not fit the picture '"argNodes[2]~val"'. The real program uses it unchecked")
      return .PlVal~new(v, t)
    end
    when name == "ALLCOMPARE" then do
      self~needArgs(name, argNodes, 2, 3)
      how = "EQ"
      if argc = 3 then how = self~toChar(self~scalar(self~ev(argNodes[3], f)))~upper
      at = wordPos(how, "EQ LE LT GT GE NE")
      if at = 0 then self~refuse("ARGUMENTS", "ALLCOMPARE: the third argument is EQ, LE, LT, GT, GE or NE, and '"how"' is given")
      op = word("= <= < > >= ^=", at)
      do i = 1 to 2
        if \self~isVarRef(argNodes[i], f) then self~refuse("ARGUMENTS", "ALLCOMPARE takes two structures")
      end
      x = self~resolveRef(argNodes[1], f)
      y = self~resolveRef(argNodes[2], f)
      if \x~isA(.PlStruct) | \y~isA(.PlStruct) then self~refuse("ARGUMENTS", "ALLCOMPARE takes two structures")
      if self~shapeOf(x) \== self~shapeOf(y) then self~refuse("AGGREGATE", "ALLCOMPARE:" x~name "and" y~name "have different structuring," self~shapeOf(x) "and" self~shapeOf(y))
      lx = .array~new
      ly = .array~new
      self~leaves(x, lx)
      self~leaves(y, ly)
      r = 1
      do i = 1 to lx~items
        if \self~compare(op, self~load(lx[i]), self~load(ly[i])) then r = 0
      end
      return .PlVal~new(r, .PlType~bit(1))
    end
    when name == "POINTERDIFF" | name == "PTRDIFF" then do
      self~needArgs(name, argNodes, 2, 2)
      x = self~scalar(self~ev(argNodes[1], f))
      y = self~scalar(self~ev(argNodes[2], f))
      if x~t~kind \== "PTR" | y~t~kind \== "PTR" then self~refuse("ARGUMENTS", name "takes two POINTERs")
      return .PlVal~new(self~pointerDistance(x, y, name), int31)
    end
    when name == "POINTERVALUE" | name == "PTRVALUE" then do
      self~needArgs(name, argNodes, 1, 1)
      x = self~scalar(self~ev(argNodes[1], f))
      if x~t~kind == "PTR" then if x~t~handleOf \== .nil then return .PlVal~new(x~v, ptr)
      n = self~intOf(x)
      if n < 0 then n = n + 4294967296
      if n = 0 then return .PlVal~new(self~sysNull, ptr)
      if n = self~dialect~nullPointerHex~x2d then return .PlVal~new("NULL", ptr)
      t = self~targetAt(n)
      if t == .nil then self~refuse("BAD_POINTER", name "of" n": that is the address of no storage of this run. Storage of the system, such as the CVT at 16, is not there")
      return .PlVal~new(t, ptr)
    end
    when name == "ADDRDATA" then do
      self~needArgs(name, argNodes, 1, 1)
      if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "ADDRDATA needs a variable")
      st = self~resolveRef(argNodes[1], f)
      if st~isA(.PlEntry) | st~isA(.PlLabel) | st~isA(.PlFile) then self~refuse("ARGUMENTS", "ADDRDATA needs a variable")
      self~notConstant(st, "ADDRDATA of it is not modelled", .true)
      self~addressTaken = .true
      v = .PlVal~new(st, ptr)
      if st~isA(.PlVar) then if st~t~kind == "CHAR" & st~t~varying = 1 & st~t~varKind \== "Z" then return self~movePointer(v, st~t~extraBytes, name)
      return v
    end
    when name == "ALLOCATE" | name == "ALLOC" then do
      self~needArgs(name, argNodes, 1, 2)
      if argc = 2 then self~refuse("UNSUPPORTED", name "in an AREA is not supported: use the ALLOCATE statement with IN")
      st = self~byteStorage("ALLOCATE", self~intOf(self~ev(argNodes[1], f)))
      self~heap[st] = 1
      self~heapTaken(st)
      return .PlVal~new(st, ptr)
    end
    when name == "AUTOMATIC" | name == "AUTO" then do
      self~needArgs(name, argNodes, 1, 1)
      st = self~byteStorage("AUTOMATIC", self~intOf(self~ev(argNodes[1], f)))
      if self~autoStore[f] == .nil then self~autoStore[f] = .array~new
      self~autoStore[f]~append(st)
      return .PlVal~new(st, ptr)
    end
    when name == "ALLOCSIZE" then do
      self~needArgs(name, argNodes, 1, 1)
      v = self~scalar(self~ev(argNodes[1], f))
      if v~t~kind \== "PTR" then self~refuse("ARGUMENTS", "ALLOCSIZE takes a POINTER")
      if v~v~isA(.String) then return .PlVal~new(0, int31)
      p = self~placeOf(v~v)
      if p[1]~freed = 1 then return .PlVal~new(0, int31)
      made = (self~heap[p[1]] \== .nil | (p[1]~origin \== .nil & p[1]~areaData == .nil))
      if \made | p[2] % 8 \= 0 | p[2] < 0 then return .PlVal~new(0, int31)
      return .PlVal~new(self~topSize(p[1]), int31)
    end
    when "LOCATION LOC BITLOCATION BITLOC"~wordPos(name) > 0 then do
      self~needArgs(name, argNodes, 1, 1)
      if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", name "needs the name of a member")
      do part over argNodes[1]~parts
        if part~args \== .nil then self~refuse("ARGUMENTS", name": the name has no subscripts (LR)")
      end
      st = self~resolveRef(argNodes[1], f)
      lv = .array~new
      self~leaves(st, lv)
      bit = .false
      if lv~items > 0 then bit = (lv[1]~t~kind == "BIT")
      if name~left(3) == "BIT" then do
        if \bit then return .PlVal~new(0, int31)
        if lv[1]~bitRun == .nil then return .PlVal~new(0, int31)
        return .PlVal~new(lv[1]~bitPos // 8, int31)
      end
      if lv~items = 0 then return .PlVal~new(0, int31)
      top = lv[1]~home
      if top == .nil | top == st then return .PlVal~new(0, int31)
      if \self~layoutable(top) then self~refuse("OVERLAY", name "in" top~name": only CHARACTER, PICTURE, FIXED, FLOAT, COMPLEX, POINTER and BIT of fixed length have their bytes modelled")
      if bit then if lv[1]~bitRun \== .nil then return .PlVal~new(self~leafStart(top, lv[1]~bitRun[1]) + lv[1]~bitPos % 8, int31)
      return .PlVal~new(self~leafStart(top, lv[1]), int31)
    end
    /* ---- bytes at an address ---- */
    when name == "COMPARE" then do
      self~needArgs(name, argNodes, 3, 3)
      n = self~intOf(self~ev(argNodes[3], f))
      x = self~readRange(name, self~rangeAt(name, argNodes[1], f, n), n)
      y = self~readRange(name, self~rangeAt(name, argNodes[2], f, n), n)
      r = 0
      if x << y then r = -1
      else if x >> y then r = 1
      return .PlVal~new(r, int31)
    end
    when name == "HEXIMAGE" then do
      self~needArgs(name, argNodes, 2, 3)
      n = self~intOf(self~ev(argNodes[2], f))
      h = self~readRange(name, self~rangeAt(name, argNodes[1], f, n), n)~c2x
      if argc = 3 then do
        z = self~toChar(self~scalar(self~ev(argNodes[3], f)))
        if z~length \= 1 then self~refuse("ARGUMENTS", "HEXIMAGE: the third argument is one character")
        o = h~left(min(8, h~length))
        do i = 9 to h~length by 8
          o = o || z || h~substr(i, min(8, h~length - i + 1))
        end
        h = o
      end
      return .PlVal~new(h, .PlType~char(h~length))
    end
    when name == "HEXDECODE" | name == "WSCOLLAPSE" | name == "WSREPLACE" then do
      self~needArgs(name, argNodes, 4, 4)
      room = self~intOf(self~ev(argNodes[2], f))
      n = self~intOf(self~ev(argNodes[4], f))
      raw = self~readRange(name, self~rangeAt(name, argNodes[3], f, n), n)
      text = self~dialect~fromStorage(raw)
      if name == "HEXDECODE" then do
        if text~length // 2 = 1 | \text~datatype("X") | text~pos(" ") > 0 then self~raiseError(9, "HEXDECODE: the source is no string of pairs of hexadecimal digits")
        out = text~x2c
      end
      else do
        /* tab, new line, line feed, vertical tab, form feed, and for WSCOLLAPSE carriage return, as the machine has them */
        ebcdic = (self~dialect~toStorage("A") \== "A")
        white = (ebcdic)~?("0515250B0C"x, "090A0B0C"x)
        if name == "WSCOLLAPSE" then white = white || "0D"x
        text = self~dialect~fromStorage(raw~translate(self~dialect~toStorage(" ")~copies(white~length), white))
        if name == "WSCOLLAPSE" then text = text~space
        out = self~dialect~toStorage(text)
      end
      target = self~scalar(self~ev(argNodes[1], f))
      if target~v~isA(.String) then return .PlVal~new(out~length, int31)
      if out~length > room then return .PlVal~new(-1, int31)
      self~writeRange(name, self~rangeAt(name, argNodes[1], f, out~length, .true), out)
      return .PlVal~new(out~length, int31)
    end
    when name~left(3) == "MEM" then do
      self~needArgs(name, argNodes, 3, (name == "MEMINDEX")~?(4, 3))
      n = self~intOf(self~ev(argNodes[2], f))
      text = self~dialect~fromStorage(self~readRange(name, self~rangeAt(name, argNodes[1], f, n), n))
      if argc = 4 then do
        m = self~intOf(self~ev(argNodes[4], f))
        x = self~dialect~fromStorage(self~readRange(name, self~rangeAt(name, argNodes[3], f, m), m))
      end
      else do
        x = self~scalar(self~ev(argNodes[3], f))
        if x~t~kind \== "CHAR" & x~t~kind \== "PIC" then self~refuse("ARGUMENTS", name": the third argument is a character string")
        x = self~toChar(x)
      end
      if n = 0 | x == "" then return .PlVal~new(0, int31)
      if name == "MEMINDEX" then r = text~pos(x)
      else do
        how = (name~pos("VERIFY") > 0)~?("N", "M")
        if name~right(1) == "R" then do
          r = text~reverse~verify(x, how)
          if r > 0 then r = n - r + 1
        end
        else r = text~verify(x, how)
      end
      return .PlVal~new(r, int31)
    end
    /* ---- numbers ---- */
    when name == "EXPONENT" | name == "SCALE" then do
      self~needArgs(name, argNodes, 1 + (name == "SCALE"), 1 + (name == "SCALE"))
      x = self~scalar(self~ev(argNodes[1], f))
      if x~t~kind \== "FLOAT" then self~refuse("ARGUMENTS", name "takes a FLOAT value, and is given" x~t~text)
      radix = (self~dialect~floatForm == "HEX")~?(16, 2)
      if name == "SCALE" then do
        n = self~intOf(self~ev(argNodes[2], f))
        r = (n < 0)~?(x~v / radix ** n~abs, x~v * radix ** n~abs)
        return self~fitType(r, x~t)
      end
      e = 0
      v = x~v~abs
      if v > 0 then do
        do while v >= 1
          v = v / radix
          e = e + 1
        end
        do while v * radix < 1
          v = v * radix
          e = e - 1
        end
      end
      return .PlVal~new(e, int31)
    end
    when name == "RANDOM" then do
      self~needArgs(name, argNodes, 0, 1)
      if argc = 1 then do
        n = self~intOf(self~ev(argNodes[1], f))
        if n <= 0 | n >= 2147483646 then self~raiseError(9, "RANDOM("n"): the seed lies between 0 and 2147483646" || (n = 0)~?(". TIME is zero in every run here, until --clock now, or e~clock, gives another", ""))
        self~randomSeed = n
      end
      self~randomSeed = 950706376 * self~randomSeed // 2147483647
      return self~fitType(self~randomSeed / 2147483647, .PlType~float("BIN", 53))
    end
    when name == "POPCNT" | name == "ICLZ" | name == "ISIGNED" then do
      self~needArgs(name, argNodes, 1, 1)
      x = self~arithOf(self~scalar(self~ev(argNodes[1], f)))
      uns = (x~t~unsigned == 1)
      if x~t~kind \== "FIXED" | x~t~base \== "BIN" | x~t~q \= 0 then do
        if name \== "ISIGNED" then self~refuse("ARGUMENTS", name "takes a whole FIXED BINARY value, and is given" x~t~text)
        b = self~toBase(x, "BIN")
        x = .PlVal~new(b[1]~trunc, .PlType~fixed("BIN", b[2], 0))
      end
      if name == "ISIGNED" then do
        if \uns then return x
        p = x~t~p
        if p = 8 | p = 16 | p = 32 | p = 64 then p = p - 1
        width = self~dialect~fixedBinBits(x~t~p - 1)
        v = x~v
        if v >= 2 ** (width - 1) then v = v - 2 ** width
        return .PlVal~new(v, .PlType~fixed("BIN", p, 0))
      end
      width = self~dialect~fixedBinBits(x~t~p - uns)
      if name == "ICLZ" then width = max(32, width)
      v = x~v
      if v < 0 then v = v + 2 ** width
      bits = v~d2x(width / 4)~x2b
      if name == "ICLZ" then do
        r = bits~pos("1") - 1
        if r < 0 then r = width
        return .PlVal~new(r, int31)
      end
      r = 0
      do i = 1 to width by 8
        r = r * 256 + bits~substr(i, 8)~countStr("1")
      end
      return .PlVal~new(r, x~t)
    end
    /* ---- conditions ---- */
    when name~left(2) == "ON" then do
      self~needArgs(name, argNodes, 0, 0)
      info = self~condInfo
      if "ONTEXT ONACTUAL ONEXPECTED ONOPERATOR"~wordPos(name) > 0 then do
        s = ""
        if info \== .nil then if info[name] \== .nil then s = info[name]
        return .PlVal~new(s, .PlType~char(s~length))
      end
      if name == "ONPACKAGE" then return .PlVal~new("", .PlType~char(0))
      if name == "ONOFFSET" then self~refuse("UNSUPPORTED", "ONOFFSET: the distance in compiled code from the start of a procedure. There is no compiled code; ONLINE gives the line")
      if name == "ONPROCEDURE" | name == "ONPROC" then do
        s = ""
        if info \== .nil then if info~onloc \== .nil then s = info~onloc
        return .PlVal~new(s, .PlType~char(s~length))
      end
      r = 0
      if info \== .nil then do
        if name == "ONLINE" then r = info~line
        if name == "ONSUBCODE" then if info["ONSUBCODE"] \== .nil then r = info["ONSUBCODE"]
        if name == "ONCONDID" then do
          parse value info~name with base ":" .
          r = max(0, "AREA ATTENTION CONDITION CONVERSION ENDFILE ENDPAGE ERROR FINISH FIXEDOVERFLOW INVALIDOP KEY NAME OVERFLOW RECORD SIZE STORAGE STRINGRANGE STRINGSIZE SUBSCRIPTRANGE TRANSMIT UNDEFINEDFILE UNDERFLOW ZERODIVIDE"~wordPos(base))
        end
      end
      return .PlVal~new(r, int31)
    end
    when name == "VALIDVALUE" then do
      self~needArgs(name, argNodes, 1, 2)
      if argNodes[1]~kind \== "REF" then self~refuse("ARGUMENTS", "VALIDVALUE needs a variable with VALUELIST or VALUERANGE")
      d = self~declOf(argNodes[1], f)
      if d == .nil then self~refuse("ARGUMENTS", "VALIDVALUE needs a variable with VALUELIST or VALUERANGE")
      if d~valueFrom \== .nil then do
        d = self~declOf(d~valueFrom, f)
        if d == .nil then self~refuse("ARGUMENTS", "VALIDVALUE: VALUELISTFROM names no variable that is declared here")
      end
      if d["VALUELIST"] == .nil & d["VALUERANGE"] == .nil then self~refuse("ARGUMENTS", "VALIDVALUE:" d~name "has neither VALUELIST nor VALUERANGE")
      x = self~scalar(self~ev(argNodes[argc], f))
      ok = .false
      if d["VALUERANGE"] \== .nil then do
        ok = self~compare(">=", x, self~scalar(self~ev(d["VALUERANGE"][1], f)))
        if ok then ok = self~compare("<=", x, self~scalar(self~ev(d["VALUERANGE"][2], f)))
      end
      else do e over d["VALUELIST"]
        if self~compare("=", x, self~scalar(self~ev(e, f))) then ok = .true
      end
      return .PlVal~new((ok)~?("1", "0"), .PlType~bit(1))
    end
    /* ---- dates ---- */
    when name == "MICROSECS" then do
      a = .array~new
      do an over (argc = 0)~?(.array~new, argNodes)
        a~append(an)
      end
      v = self~builtin("SECS", a, f, node)
      return .PlVal~new((v~v * 1000000)~format(, 0), long)
    end
    when name == "MICROSECSTODATE" then do
      self~needArgs(name, argNodes, 1, 3)
      n = self~intOf(self~ev(argNodes[1], f))
      pattern = "YYYY-MM-DD-HH.MI.SS.999999"
      if argc > 1 then pattern = self~toChar(self~scalar(self~ev(argNodes[2], f)))
      w = .nil
      if argc = 3 then w = self~intOf(self~ev(argNodes[3], f))
      days = n % 86400000000
      self~yyStart = self~windowStart(w)
      s = self~writeDate(days, pattern, (n - days * 86400000000) / 1000000)
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "MICROSECSTODAYS" then do
      self~needArgs(name, argNodes, 1, 1)
      return .PlVal~new(self~intOf(self~ev(argNodes[1], f)) % 86400000000, int31)
    end
    when name == "DAYSTOMICROSECS" then do
      self~needArgs(name, argNodes, 1, 1)
      return .PlVal~new(self~intOf(self~ev(argNodes[1], f)) * 86400000000, long)
    end
    when name == "JULIANTOSMF" then do
      self~needArgs(name, argNodes, 1, 1)
      d = self~toChar(self~scalar(self~ev(argNodes[1], f)))
      if d~length \= 7 | d~verify("0123456789") > 0 | d < 1900001 | d > 2899366 then self~refuse("ARGUMENTS", "JULIANTOSMF takes a date of the form YYYYDDD, and is given '"d"'")
      /* X'0cyydddF': c is 0 for 19, 1 for 20 */
      s = self~dialect~fromStorage(("0" || (d~left(2) - 19) || d~substr(3) || "F")~x2c)
      return .PlVal~new(s, .PlType~char(4))
    end
    when name == "SMFTOJULIAN" then do
      self~needArgs(name, argNodes, 1, 1)
      h = self~dialect~toStorage(self~toChar(self~scalar(self~ev(argNodes[1], f))))~c2x
      if h~length \= 8 | h~left(1) \== "0" | h~left(7)~verify("0123456789") > 0 then self~refuse("ARGUMENTS", "SMFTOJULIAN takes X'0cyydddF', and is given X'"h"'")
      s = (19 + h~substr(2, 1)) || h~substr(3, 5)
      return .PlVal~new(s, .PlType~char(7))
    end
    when name~left(3) == "UTC" then do
      self~needArgs(name, argNodes, 0, 0)
      if name == "UTCDATETIME" then return .PlVal~new(self~clock, .PlType~char(17))
      v = self~builtin("SECS", .array~new, f, node)
      if name == "UTCSECS" then return v
      return .PlVal~new((v~v * 1000000)~format(, 0), long)
    end
    /* ---- strings ---- */
    when name == "SCRUBOUT" then do
      self~needArgs(name, argNodes, 2, 3)
      x = self~toChar(self~scalar(self~ev(argNodes[1], f)))
      bad = self~toChar(self~scalar(self~ev(argNodes[2], f)))
      n = 1
      if argc = 3 then n = self~intOf(self~ev(argNodes[3], f))
      if n < 1 | n > x~length + 1 then do
        if self~isEnabled("STRINGRANGE") then self~raiseCond("STRINGRANGE", 350, "SCRUBOUT begins at" n "in a string of" x~length)
        return .PlVal~new("", .PlType~char(0))
      end
      s = x~left(n - 1)
      do i = n to x~length
        c = x~subchar(i)
        if bad~pos(c) = 0 then s = s || c
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    when name == "REPLACEBY2" then do
      self~needArgs(name, argNodes, 3, 3)
      x = self~toChar(self~scalar(self~ev(argNodes[1], f)))
      y = self~toChar(self~scalar(self~ev(argNodes[2], f)))
      z = self~toChar(self~scalar(self~ev(argNodes[3], f)))
      if y~length \= 2 * z~length then self~refuse("ARGUMENTS", "REPLACEBY2: the second string is twice as long as the third, and they have" y~length "and" z~length "characters")
      s = ""
      do c over x~makeArray("")
        k = z~pos(c)
        if k > 0 then s = s || y~substr(2 * k - 1, 2)
        else s = s || c
      end
      return .PlVal~new(s, .PlType~char(s~length))
    end
    otherwise self~refuse("UNSUPPORTED", "the built-in function" name "is not supported")
  end

/* the declaration behind a reference, .nil when there is none */
::method declOf
  use arg ref, f
  names = .array~new
  name = ref~parts[1]~name
  d = .nil
  g = f
  do while g \== .nil & d == .nil
    if g~block~declMap \== .nil then d = g~block~declMap[name]
    if d == .nil then do
      mi = g~block~memberIndex
      if mi \== .nil then if mi[name] \== .nil then do
        path = mi[name][1]
        d = g~block~declMap[path[1]]
        do i = 2 to path~items
          names~append(path[i])
        end
      end
    end
    g = g~parent
  end
  if d == .nil then return .nil
  do i = 2 to ref~parts~items
    names~append(ref~parts[i]~name)
  end
  do nm over names
    if d~kids == .nil then return .nil
    next = .nil
    do k over d~kids
      if k~name == nm then next = k
    end
    if next == .nil then return .nil
    d = next
  end
  return d

/* a place in storage that no variable begins at, or that arithmetic led to */
::class PlPlace public
::attribute top get
::attribute off get
::method init
  expose top off
  use arg top, off
::method name
  expose top off
  return top~name || (off < 0)~?("", "+") || off
::method freed
  expose top
  return top~freed
::method origin
  return .nil
::method areaData
  return .nil
::method home
  return .nil
