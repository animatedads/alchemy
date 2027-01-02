/* PlDds.cls - AS/400 data description specifications (DDS) of physical and       */
/* logical files, and the PL/I declarations that %INCLUDE makes of them.          */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                               */
/*                                                                                */
/*   %INCLUDE CUSTFILE(CUSTFMT, RECORD, PLANT_, COMMA);                           */
/*                                                                                */
/* The declarations follow IBM SC09-1156, AS/400 PL/I User's Guide and Reference, */
/* p. 8-73 to 8-82; the columns of a specification are those of IBM's DDS manual  */
/* for physical and logical files: 17 type of name, 19-28 name, 29 reference,     */
/* 30-34 length, 35 data type, 36-37 decimals, 38 usage, 45-80 keywords.          */
/*                                                                                */
/*   d = .PlDds~new(text, others)  others: a directory of more texts by name, for */
/*                                 PFILE and REF; d~problem is "" or what is wrong */
/*   d~declare(format, element, prefix, last)   the PL/I text                     */
/*   d~keyParts          array of (start, length, name, packed or zoned or binary) */
::options digits 20 novalue error

::class PlDds public
::method module_version
  return "0.117"
::method module_lastChanged
  return "2027-01-02"

::attribute problem get
::attribute formats get     -- in order: directories with name, fields, keys
::attribute unique get      -- .true: the file takes no two records with one key

::method init
  expose problem formats unique others fileWords depth
  use arg text, others = (.directory~new), depth = 0
  problem = ""
  formats = .array~new
  unique = .false
  fileWords = ""
  fmt = .nil
  item = .nil                                -- what the keywords of a line belong to
  n = 0
  if text~isA(.String) then text = text~makeArray("0A"x)
  do line over text
    n = n + 1
    line = line~changeStr("0D"x, "")
    if line~strip == "" then iterate
    if line~substr(7, 1) == "*" then iterate
    if line~substr(6, 1) \== "A" & line~substr(6, 1) \== " " then do
      self~wrong(n, "column 6 has" line~substr(6, 1)", and a specification has A there")
      return
    end
    line = line~upper                        -- the texts in quotes are not used
    kind = line~substr(17, 1)
    name = line~substr(19, 10)~strip
    words = line~substr(45, 36)~strip
    if name == "" & kind == " " then do
      /* more keywords for the line before */
      if item == .nil then fileWords = self~join(fileWords, words)
      else item~words = self~join(item~words, words)
      iterate
    end
    if name == "" then do
      self~wrong(n, "column 17 has" kind "and no name stands in columns 19 to 28")
      return
    end
    item = .directory~new
    item~name = name
    item~words = words
    item~line = n
    select
      when kind == "R" then do
        fmt = item
        fmt~fields = .array~new
        fmt~keys = .array~new
        formats~append(fmt)
      end
      when fmt == .nil then do
        self~wrong(n, name "stands before the first record format (R in column 17)")
        return
      end
      when kind == "K" then fmt~keys~append(item)
      when kind == " " then do
        item~ref = (line~substr(29, 1) == "R")
        item~len = line~substr(30, 5)~strip
        item~type = line~substr(35, 1)~strip
        item~dec = line~substr(36, 2)~strip
        item~usage = line~substr(38, 1)~strip
        if line~substr(39, 6)~strip \== "" then do
          self~wrong(n, name "has a place on a screen or a page (columns 39 to 44): only physical and logical files are read here")
          return
        end
        fmt~fields~append(item)
      end
      otherwise do
        self~wrong(n, "the type of name" kind "in column 17 is not read here: R, K and blank are")
        return
      end
    end
  end
  if formats~items = 0 then do
    self~wrong(n, "there is no record format (R in column 17)")
    return
  end
  unique = (fileWords~pos("UNIQUE") > 0)
  do fmt over formats
    self~settle(fmt, depth)
    if problem \== "" then return
  end

::method wrong private
  expose problem
  use arg n, what
  if problem == "" then problem = "DDS line" n":" what

/* a keyword may go on in the next line: + and - at the end say so */
::method join private
  use arg a, b
  if a~right(1) == "+" then return a~left(a~length - 1)~strip("T") || b
  if a~right(1) == "-" then return a~left(a~length - 1) || b
  return a b

/* the argument of a keyword, .nil when it is not there */
::method argOf private
  use arg words, key
  p = (" "words)~pos(" "key"(")
  if p = 0 then return .nil
  parse value words~substr(p + key~length + 1) with arg ")"
  return arg~strip~strip("B", "'")

/* the fields get their lengths, types and places */
::method settle private
  expose problem fileWords
  use arg fmt, depth
  /* a logical file: its fields are those of the physical file */
  pf = self~argOf(fmt~words, "PFILE")
  base = .nil
  if pf \== .nil then do
    base = self~other(pf, fmt~line, depth)
    if base == .nil then return
    if fmt~fields~items = 0 then do f over base~fields
      c = f~copy
      fmt~fields~append(c)
    end
  end
  at = 1
  do f over fmt~fields
    if f~plType \== .nil then do
      f~place = at
      at = at + f~bytes
      iterate
    end
    from = .nil
    fromName = f~name
    if base \== .nil then do
      from = base
      if self~argOf(f~words, "RENAME") \== .nil then fromName = self~argOf(f~words, "RENAME")
    end
    else if f~ref then do
      r = self~argOf(f~words, "REFFLD")
      rf = self~argOf(fileWords, "REF")
      if r \== .nil then do
        fromName = r~word(1)
        if r~words > 1 then rf = r~word(2)
      end
      if rf == .nil then do
        self~wrong(f~line, f~name "refers to another field (R in column 29), and neither REF nor REFFLD names its file")
        return
      end
      from = self~other(rf, f~line, depth)
      if from == .nil then return
    end
    if from \== .nil then do
      found = .nil
      do g over from~fields
        if g~name == fromName then found = g
      end
      if found == .nil then do
        self~wrong(f~line, f~name": the file it refers to has no field" fromName)
        return
      end
      if f~len == "" then f~len = found~len
      if f~type == "" then f~type = found~type
      if f~dec == "" then f~dec = found~dec
      if self~argOf(f~words, "ALIAS") == .nil & self~argOf(found~words, "ALIAS") \== .nil then f~words = f~words "ALIAS("self~argOf(found~words, "ALIAS")")"
    end
    self~typeOfField(f)
    if problem \== "" then return
    f~place = at
    at = at + f~bytes
  end
  fmt~bytes = at - 1
  do k over fmt~keys
    k~field = .nil
    do f over fmt~fields
      if f~name == k~name then k~field = f
    end
    if k~field == .nil then self~wrong(k~line, "the key" k~name "is no field of the format" fmt~name)
    do w over .array~of("DESCEND", "ABSVAL", "UNSIGNED", "DIGIT", "ZONE", "ALTSEQ", "NOALTSEQ", "SIGNED")
      if k~words~wordPos(w) > 0 then k~special = w
    end
  end

/* the first format of another file, out of the texts that were given */
::method other private
  expose others problem
  use arg name, line, depth
  if name~pos("/") > 0 then parse var name "/" name
  name = name~word(1)
  if depth > 8 then do
    self~wrong(line, "the files refer to one another in a circle")
    return .nil
  end
  t = others[name]
  if t == .nil then do
    self~wrong(line, "the DDS of" name "is needed too, and was not given")
    return .nil
  end
  d = self~class~new(t, others, depth + 1)
  if d~problem \== "" then do
    self~wrong(line, "in the DDS of" name":" d~problem)
    return .nil
  end
  return d~formats[1]

/* the PL/I type by the table on p. 8-77, and the bytes it takes */
::method typeOfField private
  use arg f
  if \f~len~dataType("W") then do
    self~wrong(f~line, f~name "has no length in columns 30 to 34")
    return
  end
  if f~words~wordPos("VARLEN") > 0 | self~argOf(f~words, "VARLEN") \== .nil then do
    self~wrong(f~line, f~name "is VARLEN, which this compiler does not know")
    return
  end
  n = f~len~trunc
  q = f~dec
  t = f~type
  if t == "" then t = (q == "")~?("A", "P")
  if q == "" then q = 0
  if \q~dataType("W") then do
    self~wrong(f~line, f~name "has" q "as decimals in columns 36 and 37")
    return
  end
  q = q~trunc
  f~numeric = .false
  if t \== "A" & t \== "H" & t \== "F" & (q > n | n > 31 | n < 1) then do
    self~wrong(f~line, f~name "has" n "digits and" q "decimals")
    return
  end
  select
    when t == "A" | t == "H" then do
      f~plType = "CHARACTER("n")"
      f~bytes = n
    end
    when t == "P" then do
      f~bytes = n % 2 + 1
      if n <= 15 then do
        f~plType = "DECIMAL FIXED("n","q")"
        f~numeric = .true
      end
      else f~plType = "CHARACTER("f~bytes")"
    end
    when t == "S" then do
      f~bytes = n
      if n <= 15 then do
        pic = "9"~copies(n - q) || (q > 0)~?("V", "") || "9"~copies(q)
        f~plType = "PICTURE '"pic~left(pic~length - 1)"R'"
        f~numeric = .true
      end
      else f~plType = "CHARACTER("n")"
    end
    when t == "B" then do
      if n > 9 then do
        self~wrong(f~line, f~name "is binary with" n "digits; 9 is the most")
        return
      end
      f~bytes = (n <= 4)~?(2, 4)
      if q = 0 then do
        f~plType = "BINARY FIXED(" || (n <= 4)~?(15, 31) || ") UNALIGNED"
        f~numeric = .true
      end
      else f~plType = "CHARACTER("f~bytes")"
    end
    when t == "F" then do
      long = (n > 7 | self~argOf(f~words, "FLTPCN") == "*DOUBLE")
      f~bytes = (long)~?(8, 4)
      f~plType = "DECIMAL FLOAT(" || (long)~?(16, 7) || ") UNALIGNED"
      f~numeric = .true
    end
    otherwise self~wrong(f~line, f~name "has the data type" t "in column 35: A, P, S, B, F and H are read here")
  end

/* a format by its name, .nil when there is none */
::method format
  expose formats
  use arg name
  do fmt over formats
    if fmt~name == name then return fmt
  end
  return .nil

/* the declarations, at level 15 as the compiler makes them; last is , or ;      */
/* the answer: (text, "") or ("", what is wrong)                                  */
::method declare
  use arg name, element, prefix = "", last = ";"
  fmt = self~format(name)
  if fmt == .nil then return .array~of("", "the file has no record format" name)
  if "INPUT OUTPUT RECORD KEY"~wordPos(element) = 0 then,
    return .array~of("", "the element type" element || (element == "INDICATORS")~?(" belongs to display, printer and communications files: only physical and logical files are read here", " is not INPUT, OUTPUT, KEY, INDICATORS or RECORD"))
  list = .array~new
  if element == "KEY" then do k over fmt~keys
    list~append(k~field)
  end
  else do f over fmt~fields
    if element == "INPUT" & f~usage == "O" then iterate
    if element == "OUTPUT" & f~usage == "I" then iterate
    list~append(f)
  end
  if list~items = 0 then return .array~of("  15 DUMMYDCL CHARACTER(0)"last, "")
  out = ""
  i = 0
  do f over list
    i = i + 1
    nm = self~argOf(f~words, "ALIAS")
    if nm == .nil then nm = f~name
    nm = prefix || nm
    if nm~length > 31 then return .array~of("", "the name" nm "has more than 31 characters (manual p. 8-75)")
    out = out || "  15" nm f~plType || (i = list~items)~?(last, ",") || "0A"x
  end
  return .array~of(out, "")

/* the parts of the key of the first format, in the order of the key */
::method keyParts
  expose formats
  a = .array~new
  do k over formats[1]~keys
    d = .directory~new
    d~name = k~name
    d~place = k~field~place
    d~length = k~field~bytes
    d~numeric = k~field~numeric
    d~special = k~special
    d~kind = k~field~plType~word(1)
    a~append(d)
  end
  return a

/* a logical file: the name of the physical file under it; .nil for a physical file */
::method basedOn
  expose formats
  pf = self~argOf(formats[1]~words, "PFILE")
  if pf == .nil then return .nil
  if pf~pos("/") > 0 then parse var pf "/" pf
  return pf~word(1)

/* .true when the records have the same fields at the same places as those of another file */
::method sameLayout
  expose formats
  use arg d
  a = formats[1]~fields
  b = d~formats[1]~fields
  if a~items \= b~items then return .false
  do i = 1 to a~items
    if a[i]~place \= b[i]~place | a[i]~plType \== b[i]~plType then return .false
  end
  return .true

::method recordBytes
  expose formats
  return formats[1]~bytes
