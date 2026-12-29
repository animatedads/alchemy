/* PlStreamIO.cls - PUT, GET, OPEN, CLOSE, READ and WRITE of the Rexxmas      */
/* PL/I interpreter. No file of the host is touched: SYSIN is the input text  */
/* given to run, every other input file is a dataset the host put into        */
/* engine~datasets, and what the program writes comes back in the result.     */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlStreamIO public mixinclass Object
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-28"

/* ----------------------------------------------------------------- files */
::method fileFor
  use arg name, d = .nil
  files = self~files
  fl = files[name]
  if fl == .nil then do
    fl = .PlFile~new(name)
    files[name] = fl
    if name == "SYSPRINT" then do
      fl~stream = self~sysprint
      fl~kind = "STREAM"
      fl~mode = "OUTPUT"
      fl~isOpen = 1
    end
    if name == "SYSIN" then do
      fl~stream = self~sysin
      fl~kind = "STREAM"
      fl~mode = "INPUT"
      fl~isOpen = 1
    end
  end
  if d \== .nil then if d~fileAttrs \== .nil then fl~attrs = d~fileAttrs
  return fl

::method getFile
  use arg ref, f
  name = ref~parts[1]~name
  thing = self~lookup(f, name)
  if thing == .nil then return self~fileFor(name)
  if thing~isA(.PlVar) then thing = self~load(thing)~v
  if \thing~isA(.PlFile) then self~refuse("TYPE", name "is used as a file and is not one")
  return thing

::method openFile
  use arg fl, mode, kind
  if fl~isOpen = 1 then return
  attrs = fl~attrs
  if attrs~wordPos("INPUT") > 0 then mode = "INPUT"
  if attrs~wordPos("OUTPUT") > 0 | attrs~wordPos("PRINT") > 0 then mode = "OUTPUT"
  if attrs~wordPos("UPDATE") > 0 then self~refuse("FILE", "file" fl~name "is UPDATE; only INPUT and OUTPUT files are supported")
  if attrs~wordPos("RECORD") > 0 then kind = "RECORD"
  if attrs~wordPos("STREAM") > 0 | attrs~wordPos("PRINT") > 0 then kind = "STREAM"
  fl~mode = mode
  fl~kind = kind
  if mode == "OUTPUT" then do
    if kind == "RECORD" then fl~records = .array~new
    else fl~stream = .PlOutStream~new(fl~name, attrs~wordPos("PRINT") > 0)
    fl~isOpen = 1
    return
  end
  ds = self~datasets[fl~title~upper]
  if ds == .nil then ds = self~datasets[fl~name]
  if ds == .nil then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("UNDEFINEDFILE:"fl~name, 82, "file" fl~name "cannot be opened: the host gave the interpreter no dataset named" fl~title, extra)
    return
  end
  if kind == "RECORD" then do
    if ds~isA(.String) then ds = ds~makeArray("0A"x)
    fl~records = ds
    fl~next = 1
  end
  else do
    if \ds~isA(.String) then ds = ds~makeString("L", "0A"x)
    fl~stream = .PlInStream~new(ds)
  end
  fl~isOpen = 1

::method xOPEN
  use arg s, f
  do o over s~files
    fl = self~getFile(o~file, f)
    if o~title \== .nil then fl~title = self~toChar(self~scalar(self~ev(o~title, f)))~strip
    if o~attrs \== "" then fl~attrs = (fl~attrs o~attrs)~strip
    if fl~isOpen = 1 then iterate
    mode = "INPUT"
    kind = "STREAM"
    if fl~attrs~wordPos("OUTPUT") > 0 then mode = "OUTPUT"
    self~openFile(fl, mode, kind)
    if fl~isOpen = 1 & fl~stream \== .nil then if fl~stream~isA(.PlOutStream) then do
      if o~linesize \== .nil then fl~stream~linesize = self~intOf(self~ev(o~linesize, f))
      if o~pagesize \== .nil then fl~stream~pagesize = self~intOf(self~ev(o~pagesize, f))
    end
  end
  return .nil

::method xCLOSE
  use arg s, f
  do o over s~files
    fl = self~getFile(o~file, f)
    if fl~name == "SYSPRINT" | fl~name == "SYSIN" then iterate
    if fl~mode == "INPUT" then fl~isOpen = 0
  end
  return .nil

::method endfile
  use arg name
  extra = .directory~new
  extra~onfile = name
  self~raiseCond("ENDFILE:"name, 70, "the end of file" name "is reached", extra)

::method xREAD
  use arg s, f
  fl = self~getFile(s~file, f)
  if fl~isOpen \= 1 then self~openFile(fl, "INPUT", "RECORD")
  if fl~isOpen \= 1 then return .nil
  if fl~kind \== "RECORD" | fl~mode \== "INPUT" then self~raiseError(1002, "READ on file" fl~name", which is open for" fl~kind fl~mode)
  if fl~next > fl~records~items then do
    self~endfile(fl~name)
    return .nil
  end
  rec = fl~records[fl~next]
  fl~next = fl~next + 1
  st = self~resolveRef(s~into, f)
  need = self~recordSize(st)
  if rec~length > need then do
    extra = .directory~new
    extra~onfile = fl~name
    self~raiseCond("RECORD:"fl~name, 21, "a record of" rec~length "bytes is read into" st~name", which holds" need, extra)
  end
  if rec~length < need then do
    self~note("RECORD_SHORT", "a record of" rec~length "bytes is read into" st~name", which holds" need": it is filled up with blanks, as a fixed-length dataset would have held them")
    rec = rec~left(need)
  end
  self~deserialize(st, rec, 1)
  return .nil

::method xWRITE
  use arg s, f
  fl = self~getFile(s~file, f)
  if fl~isOpen \= 1 then self~openFile(fl, "OUTPUT", "RECORD")
  if fl~kind \== "RECORD" | fl~mode \== "OUTPUT" then self~raiseError(1002, "WRITE on file" fl~name", which is open for" fl~kind fl~mode)
  fl~records~append(self~serialize(self~resolveRef(s~into, f)))
  return .nil

/* ------------------------------------------- records as bytes of storage */
::method recordSize
  use arg st
  if st~isA(.PlArray) then do
    if st~cells~items = 0 then return 0
    return st~cells~items * self~recordSize(st~cells[1])
  end
  if st~isA(.PlStruct) then do
    n = 0
    do k over st~names
      n = n + self~recordSize(st~kids[k])
    end
    return n
  end
  t = st~t
  select
    when t~kind == "CHAR" then return t~len + (t~varying = 1)~?(2, 0)
    when t~kind == "PIC" then return t~len
    when t~kind == "FIXED" & t~base == "DEC" then return t~p % 2 + 1
    when t~kind == "FIXED" then return self~dialect~fixedBinBits(t~p) / 8
    otherwise self~refuse("RECORD_LAYOUT", st~name "is" t~text": its bytes in a record are not modelled (CHARACTER, PICTURE, FIXED DECIMAL and FIXED BINARY are)")
  end

::method serialize
  use arg st
  if st~isA(.PlArray) then do
    out = ""
    do c over st~cells
      out = out || self~serialize(c)
    end
    return out
  end
  if st~isA(.PlStruct) then do
    out = ""
    do k over st~names
      out = out || self~serialize(st~kids[k])
    end
    return out
  end
  n = self~recordSize(st)
  val = self~load(st)
  t = st~t
  v = val~v
  select
    when t~kind == "CHAR" then do
      if t~varying = 1 then return self~binBytes(v~length, 2) || v~left(t~len)
      return v
    end
    when t~kind == "PIC" then return self~toChar(val)
    when t~base == "DEC" then do
      digs = (v~abs * 10 ** t~q)~trunc~right(2 * n - 1, "0")
      return (digs || (v < 0)~?("D", "C"))~x2c
    end
    otherwise return self~binBytes((v * 2 ** t~q)~trunc, n)
  end

::method binBytes
  use arg n, bytes
  b = n~d2c(bytes)
  if self~dialect~byteOrder == "LITTLE" then return b~reverse
  return b

::method deserialize
  use arg st, rec, pos
  if st~isA(.PlArray) then do
    do c over st~cells
      pos = self~deserialize(c, rec, pos)
    end
    return pos
  end
  if st~isA(.PlStruct) then do
    do k over st~names
      pos = self~deserialize(st~kids[k], rec, pos)
    end
    return pos
  end
  n = self~recordSize(st)
  raw = rec~substr(pos, n)
  t = st~t
  st~bad = .nil
  select
    when t~kind == "CHAR" then do
      if t~varying = 1 then do
        l = self~binValue(raw~left(2))
        if l < 0 | l > t~len then st~bad = raw~c2x
        else st~v = raw~substr(3, l)
      end
      else st~v = raw
    end
    when t~kind == "PIC" then do
      if t~pic~numeric then do
        v = t~pic~value(raw)
        if v == .nil then st~bad = raw~c2x
        else st~v = v
      end
      else do
        if t~pic~fits(raw) then st~v = raw
        else st~bad = raw~c2x
      end
    end
    when t~base == "DEC" then do
      hx = raw~c2x
      digs = hx~left(hx~length - 1)
      sign = hx~right(1)
      if digs~verify("0123456789") > 0 | "ABCDEF"~pos(sign) = 0 then st~bad = hx
      else do
        v = digs / (10 ** t~q)
        if sign == "D" | sign == "B" then v = -v
        st~v = v
      end
    end
    otherwise st~v = self~binValue(raw) / (2 ** t~q)
  end
  return pos + n

::method binValue
  use arg raw
  if self~dialect~byteOrder == "LITTLE" then raw = raw~reverse
  return raw~c2d(raw~length)

/* ---------------------------------------------------------- data lists */
/* every single variable inside a piece of storage, in order */
::method leaves
  use arg st, out
  if st~isA(.PlArray) then do c over st~cells
    self~leaves(c, out)
  end
  else if st~isA(.PlStruct) then do k over st~names
    self~leaves(st~kids[k], out)
  end
  else out~append(st)

::method namedLeaves
  use arg st, name, out
  if st~isA(.PlArray) then do
    nd = st~dims~items
    idx = .array~new
    do d over st~dims
      idx~append(d[1])
    end
    do c over st~cells
      self~namedLeaves(c, name"("idx~makeString("L", ",")")", out)
      j = nd
      do while j >= 1
        idx[j] = idx[j] + 1
        if idx[j] <= st~dims[j][2] then leave
        idx[j] = st~dims[j][1]
        j = j - 1
      end
    end
  end
  else if st~isA(.PlStruct) then do k over st~names
    self~namedLeaves(st~kids[k], name"."k, out)
  end
  else out~append(.array~of(name, st))

/* walk a data list; ctx says what to do with each item */
::method dataWalk
  use arg list, f, ctx
  do item over list
    if ctx~stop == 1 then return
    if item~kind == "DOLIST" then do
      do sp over item~specs
        st = self~resolveRef(item~var, f)
        self~store(st, self~ev(sp~fromE, f))
        toV = .nil
        byV = .nil
        if sp~toE \== .nil then toV = self~arithOf(self~scalar(self~ev(sp~toE, f)))
        if sp~byE \== .nil then byV = self~arithOf(self~scalar(self~ev(sp~byE, f)))
        else if toV \== .nil then byV = .PlVal~new(1, .PlType~fixed("DEC", 1, 0))
        do forever
          if toV \== .nil then do
            if byV~v >= 0 then do
              if self~compare(">", self~load(st), toV) then leave
            end
            else if self~compare("<", self~load(st), toV) then leave
          end
          if sp~whileE \== .nil then if \self~truth(self~ev(sp~whileE, f)) then leave
          self~dataWalk(item~list, f, ctx)
          if ctx~stop == 1 then return
          if sp~untilE \== .nil then if self~truth(self~ev(sp~untilE, f)) then leave
          if sp~repeatE \== .nil then self~store(st, self~ev(sp~repeatE, f))
          else if byV \== .nil then self~store(st, self~binop("+", self~load(st), byV))
          else leave
        end
      end
      iterate
    end
    if ctx~input == 1 then do
      if item~kind \== "REF" then self~refuse("GET", "GET needs variables to read into; an expression stands in its list")
      targets = .array~new
      self~leaves(self~resolveRef(item, f), targets)
      do t over targets
        self~getOne(t, f, ctx)
        if ctx~stop == 1 then return
      end
    end
    else if ctx~mode == "DATA" then do
      if item~kind \== "REF" then self~refuse("PUT", "PUT DATA needs names; an expression stands in its list")
      nm = ""
      do part over item~parts
        if nm \== "" then nm = nm"."
        nm = nm || part~name
        if part~args \== .nil then do
          subs = .array~new
          do a over part~args
            subs~append(self~intOf(self~ev(a, f)))
          end
          nm = nm"("subs~makeString("L", ",")")"
        end
      end
      pairs = .array~new
      self~namedLeaves(self~resolveRef(item, f), nm, pairs)
      do pr over pairs
        ctx~pending~append(pr)
      end
    end
    else do
      x = self~ev(item, f)
      if x~isA(.PlVal) then self~putOne(x, f, ctx)
      else do
        vals = .array~new
        self~leaves(x, vals)
        do v over vals
          self~putOne(self~load(v), f, ctx)
        end
      end
    end
  end

/* ---------------------------------------------------------------- PUT */
::method listText
  use arg val, quote
  k = val~t~kind
  select
    when k == "BIT" then return "'"val~v"'B"
    when k == "CHAR" | (k == "PIC" & \val~t~isArith) then do
      if quote then return "'"val~v~changeStr("'", "''")"'"
      return val~v
    end
    when k == "PTR" | k == "LABEL" | k == "ENTRY" | k == "FILE" then self~refuse("PUT", "a" val~t~text "value cannot be printed")
    otherwise return self~toChar(val)
  end

::method endpageCheck
  use arg out
  if out~endpage \= 1 then return
  out~endpage = 0
  key = "ENDPAGE:"out~name
  u = self~findUnit(self~cur, key)
  if u == .nil then do
    out~page
    return
  end
  if u~isA(.String) then do
    out~page
    return
  end
  extra = .directory~new
  extra~onfile = out~name
  self~raiseCond(key, 90, "the end of a page of" out~name "is reached", extra)

::method putOne
  use arg val, f, ctx
  out = ctx~out
  if ctx~mode == "LIST" then do
    out~tab
    txt = self~listText(val, out~isPrint \= 1)
    if out~col > 1 & out~col + txt~length - 1 > out~linesize then out~newline
    out~put(txt)
  end
  else do
    it = self~nextFormat(ctx, f)
    out~put(self~fmtOut(it, val, f))
  end
  self~endpageCheck(out)

::method xPUT
  use arg s, f
  if s~stringE \== .nil then do
    out = .PlOutStream~new("STRING", 0)
    out~linesize = 32767
  end
  else do
    if s~file == .nil then out = self~sysprint
    else do
      fl = self~getFile(s~file, f)
      if fl~isOpen \= 1 then self~openFile(fl, "OUTPUT", "STREAM")
      out = fl~stream
      if out == .nil then self~raiseError(1002, "PUT on file" fl~name", which is a" fl~kind "file")
      if \out~isA(.PlOutStream) then self~raiseError(1002, "PUT on file" fl~name", which is open for INPUT")
    end
  end
  if s~page == 1 then out~page
  if s~lineE \== .nil then do
    n = self~intOf(self~ev(s~lineE, f))
    if out~lineNo > n then out~page
    do while out~lineNo < n
      out~newline
    end
    self~endpageCheck(out)
  end
  if s~skipE \== .nil then do
    n = 1
    if s~skipE~isA(.Directory) then n = self~intOf(self~ev(s~skipE, f))
    out~skip(n)
    self~endpageCheck(out)
  end
  do sp over s~specs
    ctx = .directory~new
    ctx~out = out
    ctx~mode = s~mode
    ctx~input = 0
    if s~mode == "EDIT" then do
      ctx~flat = .array~new
      self~flatten(sp~fmt, f, ctx~flat)
      ctx~fi = 1
    end
    if s~mode == "DATA" then do
      ctx~pending = .array~new
      if sp~data~items = 0 then do
        g = f
        do while g~isOnUnit = 1 | g~block~kind == "BEGIN"
          g = g~parent
        end
        do name over g~vars~allIndexes~sort
          thing = g~vars[name]
          if thing~isA(.PlVar) | thing~isA(.PlArray) | thing~isA(.PlStruct) then self~namedLeaves(thing, name, ctx~pending)
        end
      end
      else self~dataWalk(sp~data, f, ctx)
      n = 0
      do pr over ctx~pending
        n = n + 1
        st = pr[2]
        if st~v == .nil | st~bad \== .nil | st~freed = 1 then txt = pr[1]"=?"
        else txt = pr[1]"="self~listText(self~load(st), .true)
        if n = ctx~pending~items then txt = txt";"
        out~tab
        if out~col > 1 & out~col + txt~length - 1 > out~linesize then out~newline
        out~put(txt)
        self~endpageCheck(out)
      end
    end
    else self~dataWalk(sp~data, f, ctx)
  end
  if s~stringE \== .nil then do
    if s~stringE~kind \== "REF" then self~refuse("PUT", "PUT STRING needs a variable to write into")
    self~store(self~resolveRef(s~stringE, f), .PlVal~new(out~text, .PlType~char(out~text~length)))
  end
  return .nil

/* --------------------------------------------------------- format lists */
::method flatten
  use arg list, f, flat
  do it over list
    if it~f == "GROUP" then do
      n = self~intOf(self~ev(it~n, f))
      do n
        if flat~items > 20000 then self~refuse("FORMAT", "the format list unrolls to more than 20000 items")
        self~flatten(it~list, f, flat)
      end
    end
    else do
      x = .directory~new
      x~f = it~f
      x~pic = it~pic
      if it~w \== .nil then x~w = self~intOf(self~ev(it~w, f))
      if it~d \== .nil then x~d = self~intOf(self~ev(it~d, f))
      flat~append(x)
    end
  end

/* the next data format item; control items on the way are carried out */
::method nextFormat
  use arg ctx, f
  flat = ctx~flat
  seen = 0
  do forever
    if ctx~fi > flat~items then ctx~fi = 1
    it = flat[ctx~fi]
    ctx~fi = ctx~fi + 1
    seen = seen + 1
    if seen > flat~items + 1 then self~refuse("FORMAT", "the format list has no item that holds data (A, B, E, F or P)")
    k = it~f
    if "A B E F P"~wordPos(k) > 0 then return it
    w = it~w
    if ctx~input = 1 then do
      in = ctx~in
      select
        when k == "X" then do
          if in~take(w) == .nil then nop
        end
        when k == "SKIP" then do
          if w == .nil then w = 1
          in~skipLines(w)
        end
        otherwise self~refuse("FORMAT", "the format item" k "is not supported for input")
      end
    end
    else do
      out = ctx~out
      select
        when k == "X" then out~put(" "~copies(w))
        when k == "SKIP" then do
          if w == .nil then w = 1
          out~skip(w)
        end
        when k == "COLUMN" then out~toCol(w)
        when k == "PAGE" then out~page
        when k == "LINE" then do
          if out~lineNo > w then out~page
          do while out~lineNo < w
            out~newline
          end
        end
        otherwise nop
      end
      self~endpageCheck(out)
    end
  end

::method fieldFit
  use arg txt, w, what
  if txt~length <= w then return txt~right(w)
  if self~isEnabled("SIZE") then self~raiseCond("SIZE", 341, what "needs" txt~length "characters and the field has" w)
  self~note("FIELD_TOO_SMALL", what "needs" txt~length "characters and the field has" w"; SIZE is not enabled, so the field is shown as asterisks (the real output is undefined)")
  return "*"~copies(w)

::method fmtOut
  use arg it, val, f
  k = it~f
  w = it~w
  select
    when k == "A" then do
      s = self~toChar(val)
      if w == .nil then return s
      return s~left(w)
    end
    when k == "B" then do
      s = self~toBit(val)
      if w == .nil then return s
      return s~left(w)
    end
    when k == "F" then do
      if w == .nil then self~refuse("FORMAT", "the F format item needs a width, as in F(8,2)")
      d = it~d
      if d == .nil then d = 0
      n = self~arithOf(val)~v
      s = n~format(, d)
      if s = 0 then s = s~strip("L", "-")
      return self~fieldFit(s, w, "F("w","d") of" self~plain(n))
    end
    when k == "E" then do
      if w == .nil | it~d == .nil then self~refuse("FORMAT", "the E format item needs a width and a number of decimal places, as in E(12,5)")
      n = self~arithOf(val)~v
      s = self~floatToChar(n, it~d + 1)~strip
      return self~fieldFit(s, w, "E("w","it~d") of" self~plain(n))
    end
    otherwise
      if it~ptype == .nil then do
        pic = .PlPic~new(it~pic)
        if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
        it~ptype = .PlType~picture(pic)
      end
      t = it~ptype
      return self~toChar(.PlVal~new(self~convert(val, t), t))
  end

/* ---------------------------------------------------------------- GET */
::method getOne
  use arg st, f, ctx
  in = ctx~in
  if ctx~mode == "LIST" then do
    item = in~listItem
    if item == .nil then do
      ctx~stop = 1
      self~endfile(ctx~fileName)
      return
    end
    if item[2] = 2 then return
    if item[2] = 3 then self~store(st, .PlVal~new(item[1], .PlType~bit(item[1]~length)))
    else self~store(st, .PlVal~new(item[1], .PlType~char(item[1]~length)))
    return
  end
  it = self~nextFormat(ctx, f)
  k = it~f
  w = it~w
  if k == "P" then do
    if it~ptype == .nil then do
      pic = .PlPic~new(it~pic)
      if pic~problem \== "" then self~refuse("PICTURE", pic~problem)
      it~ptype = .PlType~picture(pic)
    end
    w = it~ptype~len
  end
  if w == .nil then self~refuse("FORMAT", "the format item" k "needs a width for input")
  raw = in~take(w)
  if raw == .nil then do
    ctx~stop = 1
    self~endfile(ctx~fileName)
    return
  end
  select
    when k == "A" then self~store(st, .PlVal~new(raw, .PlType~char(w)))
    when k == "B" then do
      b = raw~strip
      self~store(st, .PlVal~new(self~toBit(.PlVal~new(b, .PlType~char(b~length))), .PlType~bit(b~length)))
    end
    when k == "P" then do
      pic = it~ptype~pic
      if pic~numeric then do
        v = pic~value(raw)
        do while v == .nil
          extra = .directory~new
          extra~onsource = raw
          extra~onchar = raw~left(1)
          r = self~raiseCond("CONVERSION", 621, "'"raw"' read by P'"pic~spec"' does not fit that picture", extra)
          raw = r~onsource~left(w)
          v = pic~value(raw)
        end
        self~store(st, .PlVal~new(v, .PlType~fixed("DEC", pic~p, pic~q)))
      end
      else self~store(st, .PlVal~new(raw, .PlType~char(w)))
    end
    otherwise
      n = self~charToNum(raw)
      if k == "F" & it~d \== .nil then if raw~pos(".") = 0 then n = n / (10 ** it~d)
      self~store(st, .PlVal~new(n, .PlType~float("DEC", 16)))
  end

::method xGET
  use arg s, f
  name = "SYSIN"
  if s~stringE \== .nil then do
    in = .PlInStream~new(self~toChar(self~scalar(self~ev(s~stringE, f))))
    name = "STRING"
  end
  else do
    if s~file == .nil then in = self~sysin
    else do
      fl = self~getFile(s~file, f)
      if fl~isOpen \= 1 then self~openFile(fl, "INPUT", "STREAM")
      if fl~isOpen \= 1 then return .nil
      in = fl~stream
      name = fl~name
      if in == .nil then self~raiseError(1002, "GET on file" fl~name", which is a" fl~kind "file")
      if \in~isA(.PlInStream) then self~raiseError(1002, "GET on file" fl~name", which is open for OUTPUT")
    end
  end
  if s~skipE \== .nil then do
    n = 1
    if s~skipE~isA(.Directory) then n = self~intOf(self~ev(s~skipE, f))
    in~skipLines(n)
  end
  if s~mode == "DATA" then self~refuse("GET", "GET DATA is not supported")
  do sp over s~specs
    ctx = .directory~new
    ctx~in = in
    ctx~mode = s~mode
    ctx~input = 1
    ctx~fileName = name
    if s~mode == "EDIT" then do
      ctx~flat = .array~new
      self~flatten(sp~fmt, f, ctx~flat)
      ctx~fi = 1
    end
    self~dataWalk(sp~data, f, ctx)
    if ctx~stop == 1 then leave
  end
  return .nil
