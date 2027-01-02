/* PlBms.cls - a BMS map set, from its source: the macros DFHMSD, DFHMDI and     */
/* DFHMDF. It gives the symbolic map, which %INCLUDE of the map set brings into   */
/* a program, and the screen that SEND MAP makes of it.                           */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                               */
/*                                                                                */
/*   b = .PlBms~new(source)     b~problem is "" or says what is wrong             */
/*   b~plText                   the declarations MAPI and MAPO                    */
/*   b~maps[NAME]               a PlBmsMap: its fields, where each lies in the    */
/*                              bytes of the symbolic map, and on the screen      */
/*                                                                                */
/* From the CICS documentation: the operands, the suffixes of the subfields       */
/* (A C H U T V M P), EXTATT=YES as COLOR HILIGHT PS VALIDN and its union with    */
/* DSATTS, STORAGE=AUTO and the 12 bytes of TIOAPFX. From a page of Micro Focus:  */
/* the order C P H V U M T of the attribute bytes. The sizes agree with a sample  */
/* program of IBM that compares them with constants. From what I know and have    */
/* not read up: the names of the filling members, BASED(BMSMAPBR), the            */
/* structures of OCCURS, and how the screen is filled where data are missing.     */
::options digits 80 novalue error

::class PlBms public
::method module_version
  return "0.119"
::method module_lastChanged
  return "2027-01-02"
::attribute problem
::attribute name
::attribute maps      -- name: a PlBmsMap
::attribute order     -- the names of the maps as they come

/* .true for a text that holds the macro DFHMSD outside remarks */
::method isSource class
  use arg text
  if text~upper~pos("DFHMSD") = 0 then return .false
  do line over text~makeArray("0A"x)
    if line~left(1) == "*" then iterate
    u = line~upper
    if u~word(1) == "DFHMSD" & u~left(1) == " " then return .true
    if u~word(2) == "DFHMSD" & u~left(1) \== " " then return .true
  end
  return .false

::method init
  expose problem name maps order set fillers
  use arg text
  problem = ""
  name = ""
  maps = .directory~new
  order = .array~new
  set = .nil
  fillers = 0
  map = .nil
  do one over self~statements(text)
    if problem \== "" then return
    parse value one with n label op . "00"x rest
    label = label~strip
    op = op~strip
    if label == "-" then label = ""
    if "PRINT TITLE EJECT SPACE END COPY PUNCH CSECT"~wordPos(op) > 0 then iterate
    if "DFHMSD DFHMDI DFHMDF"~wordPos(op) = 0 then do
      problem = "line" n": '"op"' is no macro of BMS that is known here"
      return
    end
    w = self~operands(rest, n)
    if problem \== "" then return
    select case op
      when "DFHMSD" then do
        if self~of(w, "TYPE") == "FINAL" then leave
        if set \== .nil then do
          problem = "line" n": a second DFHMSD without TYPE=FINAL before it"
          return
        end
        set = w
        name = label
        lang = self~of(w, "LANG")
        if lang \== "" & lang \== "PLI" & lang \== "PL/I" & lang \== "PL1" then do
          problem = "line" n": the map set is for LANG="lang", and this is PL/I"
          return
        end
      end
      when "DFHMDI" then do
        if set == .nil then do
          problem = "line" n": DFHMDI without DFHMSD before it"
          return
        end
        if label == "" then do
          problem = "line" n": a DFHMDI needs a name"
          return
        end
        map = .PlBmsMap~new(label, set, w, self)
        if map~problem \== "" then problem = "line" n":" map~problem
        if maps~hasIndex(label) then problem = "line" n": the map" label "is there twice"
        maps[label] = map
        order~append(label)
      end
      otherwise do
        if map == .nil then do
          problem = "line" n": DFHMDF without DFHMDI before it"
          return
        end
        why = map~add(label, w, self)
        if why \== "" then problem = "line" n":" why
      end
    end
  end
  if problem == "" & order~items = 0 then problem = "no map (DFHMDI) is in it"

/* the statements: "line label macro" 00 operands. Assembler cards: a sign in column 72 goes on in column 16 */
::method statements
  expose problem
  use arg text
  out = .array~new
  open = ""
  n = 0
  from = 0
  do line over text~makeArray("0A"x)
    n = n + 1
    line = line~strip("T", "0D"x)
    if line~strip("T", "1A"x) == "" then iterate
    more = (line~length > 71 & line~subchar(72) \== " ")
    card = line~left(71)
    if open \== "" then do
      if card~left(15) \= "" then do
        problem = "line" n": a continued line begins in column 16"
        return out
      end
      self~joined(open, card~substr(16))
      if more then iterate
      out~append(self~statement(from, open~string))
      open = ""
      iterate
    end
    if line~left(1) == "*" | line~strip == "" then iterate
    if more then do
      open = .mutableBuffer~new(card)
      from = n
    end
    else out~append(self~statement(n, card))
  end
  if open \== "" then problem = "line" from": the last line is to be continued and nothing follows"
  return out

/* a quoted text is continued from column 71; operands that end in a comma go on without the blanks or a remark */
::method joined
  use arg open, more
  s = open~string
  if \self~inQuotes(s) then do
    s = self~withoutRemark(s)
    open~delete(1)
    open~append(s)
  end
  open~append(more)

::method inQuotes
  use arg s
  return s~countStr("'") // 2 = 1

/* the operands end at the first blank outside quotes */
::method withoutRemark
  use arg s
  at = 1
  /* label and macro come first */
  if s~left(1) \== " " then at = s~pos(" ")
  at = s~verify(" ", "N", at)
  if at = 0 then return s~strip("T")
  at = s~pos(" ", at)
  if at = 0 then return s
  at = s~verify(" ", "N", at)
  if at = 0 then return s~strip("T") || " "
  quoted = .false
  do i = at to s~length
    c = s~subchar(i)
    if c == "'" then quoted = \quoted
    if c == " " & \quoted then return s~left(i - 1)
  end
  return s

::method statement
  use arg n, s
  if \self~inQuotes(s) then s = self~withoutRemark(s)
  if s~left(1) == " " then parse var s op rest
  else parse var s label op rest
  if s~left(1) == " " then label = "-"
  return n label~upper op~upper || " " || "00"x || rest~strip

/* KEY=value, ... as a directory; a value in parentheses is a list with blanks between */
::method operands
  expose problem
  use arg text, n
  w = .directory~new
  i = 1
  do while i <= text~length
    eq = text~pos("=", i)
    if eq = 0 then do
      problem = "line" n": an operand as NAME=value is expected, and '"text~substr(i)"' is found"
      return w
    end
    key = text~substr(i, eq - i)~strip~upper
    i = eq + 1
    deep = 0
    quoted = .false
    from = i
    do while i <= text~length
      c = text~subchar(i)
      if c == "'" then quoted = \quoted
      else if \quoted then do
        if c == "(" then deep = deep + 1
        if c == ")" then deep = deep - 1
        if c == "," & deep = 0 then leave
      end
      i = i + 1
    end
    if quoted | deep \= 0 then do
      problem = "line" n":" key": a quote or a parenthesis is not closed"
      return w
    end
    w[key] = text~substr(from, i - from)~strip
    i = i + 1
  end
  return w

/* an operand in capitals, without parentheses, commas as blanks; "" when it is not there */
::method of
  use arg w, key
  v = w[key]
  if v == .nil then return ""
  if v~left(1) == "(" then v = v~substr(2, v~length - 2)
  return v~upper~translate(" ", ",")~space

/* 'IT''S && SO' */
::method quoted
  use arg v
  if v~left(1) \== "'" then return v
  return v~substr(2, v~length - 2)~changeStr("''", "'")~changeStr("&&", "&")

/* the types of attributes in the symbolic map, by their suffixes in the order they have there */
::method attributes
  use arg set, map
  list = self~of(map, "DSATTS")
  if list == "" then list = self~of(set, "DSATTS")
  ext = self~of(map, "EXTATT")
  if ext == "" then ext = self~of(set, "EXTATT")
  if ext == "YES" then list = list "COLOR HILIGHT PS VALIDN"
  out = ""
  do pair over .array~of("COLOR C", "PS P", "HILIGHT H", "VALIDN V", "OUTLINE U", "SOSI M", "TRANSP T")
    parse var pair word letter
    if list~wordPos(word) > 0 then out = out || letter
  end
  return out

::method filler
  expose fillers
  fillers = fillers + 1
  return "DFHMS" || fillers

/* the PL/I declarations of every map */
::method plText
  expose maps order set fillers
  fillers = 0
  out = .mutableBuffer~new
  mode = self~of(set, "MODE")
  if mode == "" then mode = "OUT"
  auto = (self~of(set, "STORAGE") == "AUTO")
  base = self~of(set, "BASE")
  if base == "" then base = "BMSMAPBR"
  do nm over order
    m = maps[nm]
    store = (auto)~?("AUTOMATIC", "BASED("base")")
    if mode \== "OUT" then do
      out~append(m~structure("I", store, self))
      store = "BASED(ADDR("nm"I))"
    end
    if mode \== "IN" then out~append(m~structure("O", store, self))
  end
  return out~string

/* ------------------------------------------------------------------ a map */
::class PlBmsMap public
::attribute problem
::attribute name
::attribute fields    -- every DFHMDF as a directory: NAME ROW COL LENGTH INITIAL ATTRB OCCURS PIC OFFSET
::attribute rows
::attribute cols
::attribute size      -- bytes of the symbolic map
::attribute attrs     -- the suffixes of its attribute bytes

::method init
  expose problem name fields rows cols size attrs prefix top left
  use arg name, set, w, bms
  problem = ""
  fields = .array~new
  parse value bms~of(w, "SIZE") with rows cols
  if rows == "" then do
    rows = 24
    cols = 80
  end
  if \rows~datatype("W") | \cols~datatype("W") then problem = "SIZE=(lines,columns) is expected"
  top = bms~of(w, "LINE")
  left = bms~of(w, "COLUMN")
  if top == "" then top = 1
  if left == "" then left = 1
  if \top~datatype("W") | \left~datatype("W") then do
    problem = "LINE and COLUMN are taken as numbers only; NEXT and SAME are not supported"
    top = 1
    left = 1
  end
  tioa = bms~of(w, "TIOAPFX")
  if tioa == "" then tioa = bms~of(set, "TIOAPFX")
  if tioa == "" & bms~of(set, "STORAGE") == "AUTO" then tioa = "YES"
  prefix = (tioa == "YES")~?(12, 0)
  size = prefix
  attrs = bms~attributes(set, w)

::method add
  expose fields cols size attrs top left rows
  use arg label, w, bms
  f = .directory~new
  f~name = label
  if bms~of(w, "GRPNAME") \== "" then return "GRPNAME is not supported"
  parse value bms~of(w, "POS") with r c
  if c == "" then do
    /* one number counts the places from 0 */
    if \r~datatype("W") then return "POS is missing"
    parse value (r % cols + 1) (r // cols + 1) with r c
  end
  if \r~datatype("W") | \c~datatype("W") then return "POS=(line,column) is expected"
  f~row = r + top - 1
  f~col = c + left - 1
  text = ""
  if w~hasIndex("INITIAL") then text = bms~quoted(w~initial)
  if w~hasIndex("XINIT") then text = bms~quoted(w~xinit)~x2c
  len = bms~of(w, "LENGTH")
  if len == "" then len = text~length
  if \len~datatype("W") then return "LENGTH is no number"
  f~length = len
  f~initial = text~left(len)
  f~attrb = bms~of(w, "ATTRB")
  if f~attrb == "" then f~attrb = "ASKIP NORM"
  f~color = bms~of(w, "COLOR")
  f~occurs = bms~of(w, "OCCURS")
  if f~occurs == "" then f~occurs = 0
  f~picI = ""
  f~picO = ""
  if w~hasIndex("PICIN") then f~picI = bms~quoted(w~picIn)
  if w~hasIndex("PICOUT") then f~picO = bms~quoted(w~picOut)
  do pic over .array~of(f~picI, f~picO)
    if pic == "" then iterate
    n = self~places(pic)
    if n \= len then return "the picture '"pic"' has" n "places and LENGTH is" len
  end
  f~justify = bms~of(w, "JUSTIFY")
  f~offset = 0
  if label \== "" then do
    do g over fields
      if g~name == label then return "the field" label "is there twice"
    end
    f~offset = size
    size = size + max(1, f~occurs) * (3 + attrs~length + len)
  end
  fields~append(f)
  return ""

/* DCL 1 MAPI ... or MAPO ...; */
::method structure
  expose name fields prefix attrs
  use arg side, store, bms
  out = .mutableBuffer~new(" DCL 1" name || side store "UNALIGNED")
  if prefix > 0 then out~append(", 2" bms~filler "CHARACTER(12)")
  do f over fields
    if f~name == "" then iterate
    v = 2
    if f~occurs > 0 then do
      out~append(", 2" (side == "I")~?(f~name || "D", bms~filler)"("f~occurs")")
      v = 3
    end
    nm = f~name
    pic = (side == "I")~?(f~picI, f~picO)
    data = (pic == "")~?("CHARACTER("f~length")", "PICTURE '"pic"'")
    if side == "I" then do
      out~append("," v nm"L FIXED BINARY(15)," v nm"F CHARACTER(1)")
      if attrs \== "" then out~append("," v bms~filler "CHARACTER("attrs~length")")
    end
    else do
      out~append("," v bms~filler "CHARACTER(2)," v nm"A CHARACTER(1)")
      do i = 1 to attrs~length
        out~append("," v nm || attrs~subchar(i) "CHARACTER(1)")
      end
    end
    out~append("," v nm || side data)
  end
  out~append(";" || "0A"x)
  return out~string

/* the characters that a picture stands for: (5)9 is five, V none */
::method places
  use arg pic
  n = 0
  times = 1
  i = 1
  do while i <= pic~length
    c = pic~subchar(i)~upper
    if c == "(" then do
      e = pic~pos(")", i)
      times = pic~substr(i + 1, e - i - 1)
      if \times~datatype("W") then return -1
      i = e
    end
    else do
      if c \== "V" then n = n + times
      times = 1
    end
    i = i + 1
  end
  return n

/* each named field, one entry for each of OCCURS: (name, field, offset, line and column of its attribute byte) */
::method fieldPlaces
  expose fields attrs cols
  out = .array~new
  do f over fields
    if f~name == "" then iterate
    step = 3 + attrs~length + f~length
    if f~occurs = 0 then out~append(.array~of(f~name, f, f~offset, f~row, f~col))
    else do i = 0 to f~occurs - 1
      /* the next one lies behind it: an attribute byte and the data */
      at = (f~row - 1) * cols + f~col - 1 + i * (f~length + 1)
      out~append(.array~of(f~name"("i + 1")", f, f~offset + i * step, at % cols + 1, at // cols + 1))
    end
  end
  return out

/* ------------------------------------------------------------- the screen */
/* What stands on it, kept from SEND to SEND. The data are in the code of    */
/* this machine; X'00' shows as a blank.                                     */
::class PlBmsScreen public
::method init
  expose rows cols cells
  use arg rows = 24, cols = 80
  self~clear

::method clear
  expose rows cols cells
  cells = .mutableBuffer~new(" "~copies(rows * cols))

::method fit
  expose rows cols
  use arg r, c
  if r = rows & c = cols then return
  rows = r
  cols = c
  self~clear

/* text from the place behind the attribute byte at this line and column */
::method put
  expose cells cols
  use arg r, c, text
  at = (r - 1) * cols + c
  if at < 1 | at > cells~length then return
  cells~replaceAt(" ", at, 1)
  text = text~left(max(0, min(text~length, cells~length - at)))
  if text~length > 0 then cells~replaceAt(text~translate(" ", xrange("00"x, "1F"x)), at + 1, text~length)

/* the lines that hold something, with their numbers */
::method shown
  expose cells rows cols
  out = .array~new
  do i = 1 to rows
    line = cells~string~substr((i - 1) * cols + 1, cols)~strip("T")
    if line \== "" then out~append(i~right(4) "|" || line)
  end
  return out
