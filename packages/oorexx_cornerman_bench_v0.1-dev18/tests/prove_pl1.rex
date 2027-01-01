/* prove_pl1.rex - the state that a PL/I step records is made only where something was written.  Here each step of every program
 * of the PL/I package also makes it whole, and the two must be the same. A member of a UNION
 * is asked twice: the interpreter can say ? the first time and its bytes the second.  5 minutes; not part of run_tests.sh.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 January 2027.        rexx tests/prove_pl1.rex FOLDER [PART] *            */
parse arg folder part
if folder~right(1)\=="/" then folder=folder"/"
nl="0a"x; e=.ProvingEngine~new; place=.BenchHerePlace~new("prove","TEST"); runs=0; wrong=0; steps=0; skipped=0
do name over .File~new(folder)~list~sort
  if name~right(4)\==".pli" then iterate
  if part\=="" then if name~pos(part)=0 then iterate
  source=whole(folder||name); input=""; files=""; flavours=.array~new; given=""; no=.false
  do l over source~makearray(nl)
    if l~pos("/*#")=0 then iterate
    parse var l "/*#" k ":" v "*/"; k=k~strip; v=v~strip
    if k=="flavour" then given=v
    if k=="input" then input=whole(folder||v)
    if k=="dd" | k=="include" then do; parse var v dd "=" path; path=path~strip; if path~right(4)==".hex" then no=.true; else files=files||"FILE" hex(dd~strip~upper) hex(whole(folder||path))||nl; end
  end
  if no then do; skipped=skipped+1; iterate; end
  p=.directory~of(.array~of("zos","zos"),.array~of("f","mvs"),.array~of("as400","ibmi"))[given]
  t="BENCH_RUN 1"nl"LIMIT 99999"nl"INPUT" hex(input)||nl||files
  if p\==.nil then t=t"PLATFORM" p||nl
  a=place~carry(e,t"SOURCE" hex(source)||nl,600); runs=runs+1
  if a[1]\=="OK" then do; wrong=wrong+1; say name given a[1] a[2]~left(300); iterate; end
  steps=steps+a[2]~countStr(nl"P ")
  if a[2]~pos(nl"PROVE ")>0 then do; wrong=wrong+1; parse value a[2] with (nl) "PROVE " at line .; say name given "step" at "line" line "is not what a whole state shows"; end
end
say runs "programs," steps "steps," skipped "left out," wrong "wrong"
exit wrong>0
::routine hex; return c2x(arg(1))
::routine whole
  f=.stream~new(arg(1)); if f~open("read")\=="READY:" then return ""; t=f~charIn(1,f~chars); f~close; return t
::class ProvingEngine subclass BenchPl1Engine
::method guestText
  t=self~guestText:super; mark="/*PROVE*/"
  if t~countStr(mark)\=1 then raise syntax 93.900 array("the mark" mark "is not in RunPl1.cls once")
  t=t~changeStr(mark,'if self~wholeSeen\==t[1]||t[2] then if self~wholeSeen\==self~seen~makeString("L","") then out~append("PROVE" rows line "0a"x)')    /* written, not raised: the engine would take an error for a fault of the program */
  return t||"0a"x||.resources~whole~makeString("L","0a"x)||"0a"x
::resource whole
::method wholeSeen private
  expose blocks
  list=.array~new; g=self~cur
  do while g\==.nil; if g~parent\==.nil then list~append(g); g=g~caller; end
  t=""
  do i=list~items to 1 by -1
    g=list[i]; name=g~procName
    if g~isOnUnit=1 then name=name"(ON)"
    do v over g~vars~allIndexes~sort
      st=g~vars[v]
      if \(st~isA(.PlVar) | st~isA(.PlArray) | st~isA(.PlStruct) | st~isA(.PlCtl)) then iterate
      value=self~describe(st); t=t benchText(name) (list~items+1-i) benchText(v) benchText(self~kindOf(st)) (value\=="?") benchText(value)
    end
  end
  do i=1 to blocks~items; st=blocks[i]
    if st~freed=1 then iterate
    value=self~describe(st); t=t "=storage 0 =heap"i benchText(self~kindOf(st)) (value\=="?") benchText(value)
  end
  return t
::END
::requires "BenchService.cls"
::requires "BenchSource.cls"
::requires "BenchHerePlace.cls"
::requires "BenchPl1.cls"
