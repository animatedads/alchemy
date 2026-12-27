/* t02_random.rex -- random screens: drawn as a form, written, read, put on a
   form again and written; and each sent to the Terminal Machine's 5250.
   With a folder it leaves every DDS and its picture there, for
   tests/witness/dds_columns.py, which reads the columns by itself.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t02_random.rex COUNT SEED TERMINAL_MACHINE_SRC [FOLDER]        */
parse arg count seed tm folder .
if count == "" then count = 100
if seed == "" then seed = 1
call random 1, 9, seed
t = .Dspf5250Target~new; sf = .ScreenForm~new(t)
machine = .nil
if tm \== "" then machine = .context~package~loadPackage(tm"/DataStream5250.cls")
bad = 0; written = 0; refusedN = 0; wired = 0; fieldsN = 0
do i = 1 to count
  d = .OodDesign~new("SCR"i)
  sf~sizeForm(d, 24, 80)
  do k = 1 to random(3, 25)
    x = random(0, 300) ; y = random(0, 184)
    if random(1, 2) = 1 then do
      n = d~addControl("STATIC", x, y)
      txt = ""
      do random(1, 30); txt = txt || substr("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz 0123456789'()-+/&.,:", random(1, 74), 1); end
      if txt~strip == "" then txt = "X"
      d~setProp(n, "text", txt~strip~changeStr("&", "&&"))
    end
    else do
      n = d~addControl("EDIT", x, y)
      d~setGeometry(n, x, y, random(4, 160), 12)
      d~setProp(n, "opts", word("READONLY NUMBER UPPER PASSWORD", random(1, 4)))
    end
  end
  file = .ScreenFile~new("T"i)
  r = sf~toRecord(d, file)
  -- edit codes on some numbers, as a person would set them
  do f over r~fields
    if \f~isConstant then if f~decimals \== "" & random(1, 2) = 1 & f~digits > 4 then
      if t~setField(f, "EDTCDE("substr("1JKLNZ", random(1, 6), 1)")") \== "" then bad += 1
  end
  wrong = sf~report~items
  do p over t~problems(file); if p~severity == "ERROR" then wrong += 1; end
  if wrong > 0 then do                       -- (random screens overlap: the crowded ones thinned out)
    call thin t, file, r
    wrong = 0
    do p over t~problems(file); if p~severity == "ERROR" then wrong += 1; end
    if wrong > 0 then do; refusedN += 1; iterate; end
  end
  a = t~write(file); written += 1; fieldsN += r~fields~items
  f2 = t~read("T"i, a)
  d2 = .OodDesign~new("SCR"i)
  sf~toForm(f2, f2~records[1], d2)
  sf~toRecord(d2, f2)
  b = t~write(f2)
  if a~copy~sort~makeString \== b~copy~sort~makeString then do; bad += 1; say "  screen" i "changed on its way over the form"; end
  if machine \== .nil then do
    why = screenWireCheck(machine, t, f2, f2~records[1])
    if why == "" then wired += 1
    else do; bad += 1; say "  screen" i":" why; end
  end
  if folder \== "" then do
    call put folder"/T"i".dspf", b
    call put folder"/T"i".txt", t~picture(f2, f2~records[1], .false)
  end
end
say "t02_random:" written "screens of" fieldsN "fields and texts written," wired "the same on the 5250," refusedN "too crowded," bad "wrong"
exit bad

::routine thin                             -- what is in an error is taken away, one at a time
  use arg t, file, r
  do forever
    hit = .nil
    do p over t~problems(file)
      if p~severity \== "ERROR" then iterate
      do f over r~fields; if f~label == p~where then hit = f; end
      leave
    end
    if hit == .nil then return
    r~fields~removeItem(hit)
  end
::routine put
  use arg name, lines
  s = .stream~new(name); s~open("write replace"); do l over lines; s~lineOut(l); end; s~close
::requires "ScreensPlugin.cls"
::requires "Dspf5250Target.cls"
::requires "OodDesigner.cls"
