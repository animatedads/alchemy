/* GtJudge.cls - what g++ and clang++ say of many programs at once, what the interpreter says, and the verdicts.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * Programs are compiled together, each in a namespace, and then run one by one, each in its own process.
 *
 *   AGREE      the same output and value
 *   NAMED      undefined behaviour, and it was refused
 *   WRONG      another answer, and nobody is warned
 *   MISSED     undefined behaviour, and it was answered
 *   RECORD     run and recordSession do not say the same
 *   FALSE_UB   a right program refused as undefined
 *   NOT_THERE  a right program refused for another reason: a part of the language is missing
 *   BROKE      no answer, or an ooRexx error came through
 *   NO_JUDGE   the compilers do not agree or do not take it: the program is dropped                       */
::requires "GtPatterns.cls"
::class GtJudge public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::constant PACK 40
::constant SILENT 20                       /* seconds without a new answer: that program hangs */
::constant FLAGS "-std=c++20 -w -O0"
::constant CHECKS "-fsanitize=address,undefined -fno-sanitize-recover=all"     /* g++ only: clang++ often comes without them */
::method init
  expose dir home runner log
  use strict arg dir,home,runner,log
  .File~new(dir)~makeDirs
::method read private
  use strict arg f
  s=.stream~new(f)
  if s~open("read")\=="READY:" then return ""
  t=""; if s~chars>0 then t=s~charin(1,s~chars)
  s~close
  return t
::method write private
  use strict arg f,t
  s=.stream~new(f); s~open("write replace"); s~charout(t); s~close
/* programs, both compilers or g++ alone -> array of directories: kind OK UB NONE, output */
::method native
  expose dir log
  use strict arg programs,both=.true
  t=.GtProgram~includes
  do i=1 to programs~items; t=t||"0a"x||'#line 1 "p'i'.cpp"'||"0a"x"namespace p"i "{"||"0a"x||programs[i]~text("run")"}"||"0a"x; end
  t=t"int main(int c,char** v){ switch(atoi(v[1])){"
  do i=1 to programs~items; t=t"case" i": return p"i"::run();"; end
  self~write(dir"/pack.cpp",t"} return 99; }"||"0a"x)
  tools=.array~of("g++","clang++")
  if \both then tools=.array~of("g++")
  many=programs~items; results=.array~new(many)
  do cc over tools
    checks=""; if cc=="g++" then checks=self~CHECKS
    address system "cd" dir "&& rm -f o.* e.* s.* pack &&" cc self~FLAGS checks "pack.cpp -o pack 2>cc.err && for i in $(seq 1" many"); do ASAN_OPTIONS=detect_leaks=0 timeout 20 ./pack $i >o.$i 2>e.$i </dev/null; echo $? >s.$i; done"
    if rc\=0 then do
      if many=1 then do; log~say("not compiled by" cc":" programs[1]~name self~read(dir"/cc.err")~makearray("0a"x)~firstitem); return .array~of(self~answer("NONE","")); end
      half=many%2                               /* one that does not compile must not take the others with it */
      a=self~native(programs~section(1,half),both); a~appendAll(self~native(programs~section(half+1),both))
      return a
    end
    if cc=="g++" then folded=self~folded
    do i=1 to many
      status=self~read(dir"/s."i)~strip("t","0a"x); bad=self~read(dir"/e."i)
      kind="OK"
      if bad~pos("runtime error:")>0 | bad~pos("Sanitizer")>0 then kind="UB"
      else if status\=0 then kind="NONE"
      else if folded~hasIndex(i) then kind="NONE"
      r=self~answer(kind,self~read(dir"/o."i))
      if kind=="UB" then r["why"]=bad~substr(max(1,bad~pos("runtime error:")))~makearray("0a"x)~firstitem~left(100)
      if results[i]==.nil then results[i]=r
      else if results[i]["kind"]\==kind | (kind=="OK" & results[i]["output"]\==r["output"]) then
        if results[i]["kind"]\=="UB" & kind\=="UB" then results[i]=self~answer("NONE","")
        else results[i]["kind"]="UB"
    end
  end
  return results
/* An overflow between constants is undefined, and the compiler works it out before its own checks can see it.  It warns, also
   where the expression is never reached.  So such a program has no judge: it counts for nobody. */
::method folded private
  expose dir
  hits=.set~new
  address system "cd" dir "&& g++ -std=c++20 -fsyntax-only -Woverflow pack.cpp 2>fold.err"
  do l over self~read(dir"/fold.err")~makearray("0a"x)
    if l~pos("integer overflow in expression")=0 then iterate
    parse var l "p" i ".cpp:"
    if i~datatype("W") then hits~put(i)
  end
  return hits
::method answer private
  use strict arg kind,output
  r=.directory~new; r["kind"]=kind; r["output"]=output; r["why"]=""
  return r
/* the interpreter: run() and recordSession(), many programs in one process; a program that hangs is stopped */
::method interpreter
  expose dir home runner
  use strict arg programs
  many=programs~items; results=.array~new(many)
  do i=1 to many; self~write(dir"/i."i,.GtProgram~includes||programs[i]~text("main")); end
  next=1
  do while next<=many
    address system "cd" dir "&& REXX_PATH='"home"/src:'$REXX_PATH sh" self~watch "'"runner"' '"dir"'" next many
    got=next-1
    do l over self~read(dir"/r.txt")~makearray("0a"x)
      parse var l "R" i one "|" two
      if \i~datatype("W") then iterate
      r=.directory~new; r["run"]=self~said(one); r["record"]=self~said(two)
      results[i]=r; got=i
    end
    if got<many then do                         /* stopped inside the next one */
      got=got+1; r=.directory~new; r["run"]=.array~of("NONE","","no answer in time"); r["record"]=r["run"]; results[got]=r
    end
    next=got+1
  end
  return results
/* starts the runner and ends it when no answer came for SILENT seconds */
::method watch private
  expose dir
  t='rexx "$1" "$2" $3 $4 >r.txt 2>r.err </dev/null & p=$!; was=x; n=0'"0a"x||,
    'while kill -0 $p 2>/dev/null; do sleep .2; now=$(wc -c <r.txt); if [ "$now" = "$was" ]; then n=$((n+1)); else n=0; was=$now; fi'"0a"x||,
    '[ $n -ge' self~SILENT*5 '] && { kill -9 $p; break; }; done; wait $p 2>/dev/null; true'"0a"x
  self~write(dir"/watch.sh",t)
  return "watch.sh"
::method said private
  use strict arg t
  parse var t kind out message .
  return .array~of(kind,x2c(out~substr(2)),x2c(message~substr(2)))
::method verdict class
  use strict arg n,i
  a=i["run"]; b=i["record"]
  if n["kind"]=="NONE" then return "NO_JUDGE"
  if a[1]=="NONE" then return "BROKE"
  if n["kind"]=="UB" then do
    if a[1]=="RETURN" then return "MISSED"
    return "NAMED"
  end
  if a[1]=="RETURN" then do
    if a[2]\==n["output"] then return "WRONG"
    if b[1]\=="RETURN" | b[2]\==a[2] then return "RECORD"
    return "AGREE"
  end
  m=a[3]~lower
  do w over .array~of("ub refused","undefined behaviour","dangling","uninitialized","use after free","double free","double delete","unsequenced","out of bounds","null dereference","shift out of range")
    if m~pos(w)>0 then return "FALSE_UB"
  end
  do w over .array~of("does not understand","must be a","length must be","result is not a valid","incorrect call","nonnumeric","invalid whole number","must be exactly","object ","argument ")
    if m~pos(w)>0 then return "BROKE"
  end
  return "NOT_THERE"
::method judge                             /* programs -> array of directories: program verdict native interpreter */
  use strict arg programs,both=.true
  out=.array~new; at=1
  do while at<=programs~items
    part=programs~section(at,self~PACK); at=at+self~PACK
    n=self~native(part,both); i=self~interpreter(part)
    do k=1 to part~items
      r=.directory~new; r["program"]=part[k]; r["native"]=n[k]; r["interpreter"]=i[k]; r["verdict"]=self~class~verdict(n[k],i[k])
      out~append(r)
    end
  end
  return out
