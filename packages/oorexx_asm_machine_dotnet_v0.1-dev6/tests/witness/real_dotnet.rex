/* real_dotnet.rex - the CIL chip and its assembler against the real thing: ilasm and the runtime of .NET.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 *   rexx tests/witness/real_dotnet.rex DOTNET_ROOT [WORK_FOLDER [RANDOM_COUNT [SEED]]]
 *
 * DOTNET_ROOT is a folder with the programs dotnet and ilasm and the shared framework (how to make one from NuGet: README.md).
 * Without it this test is skipped and says so.
 *
 *   A  every line of tests/answers.txt: the chip, the runtime and the number in the file agree
 *   B  every line of tests/exceptions.txt: the runtime ends with the same exception as the chip names
 *   C  RANDOM_COUNT operations on random numbers, int32 and int64: the chip and the runtime print the same
 *   D  the bytes of every method as this assembler writes them are in the file that ilasm writes
 *      (the 4 bytes of a metadata token are not compared: the two number their strings differently)
 *   E  every file that ilasm wrote here is read by CilImage and run on the chip: it prints what the runtime printed
 */
parse arg root work count seed .
if root=="" then do; say "SKIPPED: give the folder of dotnet and ilasm"; exit 0; end
if \SysFileExists(root"/dotnet") | \SysFileExists(root"/ilasm") then do; say "SKIPPED:" root "has no dotnet and ilasm"; exit 0; end
if work=="" then work="/tmp/cil_witness_"time("S")
if count=="" then count=600
if seed=="" then seed=1
call SysMkDir work
here=.context~package~name; here=here~left(here~lastPos("/"))
nl="0A"x; bad=0
signal on syntax name broken

/* ---- A: answers ---- */
list=cases(here"../answers.txt")
src=.array~of(".assembly extern mscorlib {}",".assembly answers {}",".class public W extends [mscorlib]System.Object","{")
main=.array~new; want=""
do k=1 to list~items
  c=list[k]
  src~append("  .method static int32 C"k"() cil managed"); src~append("  {"); src~append("    .maxstack 8")
  if c[2]\=="" then src~append("    .locals init ("c[2]")")
  do l over linesOf(c[3]); src~append("    "l); end
  src~append("  }")
  main~append("    call int32 W::C"k"()"); main~append("    call void [mscorlib]System.Console::WriteLine(int32)")
  want=want||c[1]||nl
end
src~append("  .method static void Main() cil managed"); src~append("  {"); src~append("    .entrypoint"); src~append("    .maxstack 2")
src~appendAll(main); src~append("    ret"); src~append("  }"); src~append("}")
m=.DotNetMachines~build(src); how=m~run(2000000)
mine=m~environment~output
real=runReal(root,work,"answers",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the answers:" how m~fault; bad=bad+1; end
a=compareLines("A answers",want,mine,real,list)
bad=bad+a
say "A" list~items "programs: the file, the chip and the runtime;" a "difference(s)"
bytesBad=bytesIn(m,work"/answers.dll","answers")

/* ---- B: exceptions ---- */
list=cases(here"../exceptions.txt"); b=0
do k=1 to list~items
  c=list[k]
  src=.array~of(".assembly extern mscorlib {}",".assembly exc {}",".method static int32 Main() cil managed","{","  .entrypoint","  .maxstack 8")
  if c[2]\=="" then src~append("  .locals init ("c[2]")")
  do l over linesOf(c[3]); src~append("  "l); end
  src~append("}")
  m=.DotNetMachines~build(src); m~run
  mine="(none)"
  if m~fault\==.nil then do; parse value m~fault~message with . "throws " mine ":" .; end
  call runReal root,work,"exc"k,src
  err=fileText(work"/exc"k".err")
  parse var err "Unhandled exception. " real ":" .
  if real=="" then real="(none)"
  if mine\==c[1] | real\==c[1] then do; b=b+1; say "DIFFERENT:" c[3]": the file" c[1]", the chip" mine", the runtime" real; end
end
bad=bad+b
say "B" list~items "programs that end with an exception;" b "difference(s)"

/* ---- C: random operations ---- */
call random 1,2,seed
src=.array~of(".assembly extern mscorlib {}",".assembly rnd {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 4")
shown=.array~new
do k=1 to count
  wide=(random(0,1)=1)
  x=number(wide); y=number(wide)
  ops="add sub mul div rem div.un rem.un and or xor shl shr shr.un neg not ceq cgt cgt.un clt clt.un conv.i1 conv.u1 conv.i2 conv.u2 conv.i4 conv.u4 conv.i8 conv.u8 conv.i conv.u add.pair"
  op=ops~word(random(1,ops~words))
  load="ldc.i4"; if wide then load="ldc.i8"
  print="int32"; if wide then print="int64"
  select
    when op=="neg" | op=="not" then lines=.array~of(load x,op)
    when op~left(5)=="conv." then do
      lines=.array~of(load x,op)
      if op=="conv.i8" | op=="conv.u8" then print="int64"
      else if op=="conv.i" | op=="conv.u" then do; lines~append("conv.i8"); print="int64"; end
      else print="int32"
    end
    when op~left(2)=="sh" then do
      bits=31; if wide then bits=63
      lines=.array~of(load x,"ldc.i4" random(0,bits),op)
    end
    when op=="add.pair" then do                 /* int32 with native int (III.1.5) */
      lines=.array~of("ldc.i4" number(.false),"conv.i","ldc.i4" number(.false),"add","conv.i8"); print="int64"
    end
    otherwise
      if op~left(3)=="div" | op~left(3)=="rem" then do
        if y=0 then y=7
        if y=-1 then y=3                         /* the smallest number divided by -1 is an exception: see exceptions.txt */
      end
      lines=.array~of(load x,load y,op)
      if op~left(1)=="c" then print="int32"
  end
  do l over lines; src~append("  "l); end
  src~append("  call void [mscorlib]System.Console::WriteLine("print")")
  shown~append(.array~of("",lines~toString("L"," / "),lines~toString("L"," / ")))
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(count*10)
mine=m~environment~output
real=runReal(root,work,"rnd",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random operations:" how m~fault; bad=bad+1; end
r=compareLines("C random",real,mine,real,shown)
bad=bad+r
say "C" count "random operations (seed" seed"): the chip and the runtime;" r "difference(s)"
bytesBad=bytesBad+bytesIn(m,work"/rnd.dll","rnd")

/* ---- D: the examples ---- */
do f over .array~of("hello","factorial","primes","guess","shapes","safe","points")
  s=.stream~new(here"../../examples/"f".il"); src=s~arrayin; s~close
  m=.DotNetMachines~build(src)
  call runReal root,work,f,src,"62"nl
  bytesBad=bytesBad+bytesIn(m,work"/"f".dll",f)
  m=.DotNetMachines~build(src,"62"nl); m~run
  real=fileText(work"/"f".out")
  if m~environment~output\==real then do; bad=bad+1; say "DIFFERENT: the example" f "prints" m~environment~output~length "bytes on the chip and" real~length "on the runtime"; end
end
/* ---- E: the files of ilasm, read as compiled assemblies ---- */
e=0
do f over .array~of("answers","rnd","hello","factorial","primes","guess","shapes","safe","points")
  m=.DotNetMachines~load(work"/"f".dll","62"nl); how=m~sprint(3000000)
  if how\=="RETURNED" | m~environment~output\==fileText(work"/"f".out") then do; e=e+1; say "DIFFERENT:" f".dll read as an assembly:" how m~fault; end
end
bad=bad+e
say "E 9 assemblies that ilasm wrote, read by CilImage and run;" e "difference(s)"
bad=bad+bytesBad
say "D the methods of 9 programs as this assembler writes them, in the files that ilasm writes;" bytesBad "not found"
say "the runtime:" fileText(work"/version.txt")~strip~translate(" ",nl)
if bad=0 then say "0 unexplained differences from ilasm and the .NET runtime"
else say bad "DIFFERENCE(S) from ilasm and the .NET runtime"
exit bad>0

broken:
  co=condition("O"); f=faultFrom(co)
  say "BROKEN" f~string f~hint "line" sigl
  exit 2

::requires "DotNetMachines.cls"
::options digits 45
::routine number                             /* a number that is often near an edge */
  use arg wide
  bits=32; if wide then bits=64
  edge=2**(bits-1)
  select case random(1,8)
    when 1 then return random(-3,3)
    when 2 then return edge-1-random(0,2)
    when 3 then return -edge+random(0,2)
    when 4 then return random(-100000,100000)
    otherwise
      v=random(0,999999999)*random(0,999999999)*random(1,999999999)
      v=v//(2*edge)-edge
      return v
  end
::routine cases
  use arg path
  s=.stream~new(path); a=.array~new
  if s~open("read")\="READY:" then do; say "BROKEN: cannot read" path; exit 2; end
  do l over s~arrayin
    if l="" | l~left(1)=="#" then iterate
    parse var l one "|" two "|" three
    a~append(.array~of(one~strip,two~strip,three~strip))
  end
  s~close
  return a
::routine linesOf
  use arg t
  a=.array~new
  do while t\==""
    parse var t l " / " t
    a~append(l~strip)
  end
  return a
::routine fileText
  use arg path
  s=.stream~new(path)
  if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
/* The source goes through ilasm and runs on the runtime. -> what it printed */
::routine runReal
  use arg root,work,name,src,input=""
  s=.stream~new(work"/"name".il"); s~open("write replace"); s~arrayout(src); s~close
  s=.stream~new(work"/"name".runtimeconfig.json"); s~open("write replace")
  s~lineout('{"runtimeOptions":{"tfm":"net8.0","rollForward":"LatestMajor","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}'); s~close
  s=.stream~new(work"/"name".in"); s~open("write replace"); s~charout(input); s~close
  address system 'cd "'work'" && "'root'/ilasm" 'name'.il -output='name'.dll -dll -quiet > 'name'.log 2>&1'
  if \SysFileExists(work"/"name".dll") then do; say "BROKEN: ilasm did not take" work"/"name".il:" fileText(work"/"name".log"); exit 2; end
  address system 'cd "'work'" && DOTNET_ROOT="'root'" "'root'/dotnet" 'name'.dll < 'name'.in > 'name'.out 2> 'name'.err'
  if \SysFileExists(work"/version.txt") then address system 'DOTNET_ROOT="'root'" "'root'/dotnet" --list-runtimes > "'work'/version.txt" 2>&1'
  return fileText(work"/"name".out")
::routine compareLines                       /* -> how many lines differ */
  use arg what,want,mine,real,list
  w=want~makearray; a=mine~makearray; r=real~makearray; n=0
  do k=1 to list~items
    if w[k]==a[k] then if a[k]==r[k] then iterate
    n=n+1
    if n<=20 then say "DIFFERENT:" list[k][3]": the file" w[k]", the chip" a[k]", the runtime" r[k]
  end
  if a~items\=list~items | r~items\=list~items then do; n=n+1; say "DIFFERENT:" what":" list~items "lines are wanted, the chip printed" a~items", the runtime" r~items; end
  return n
/* Every method of the program: its bytes are in the file of ilasm, tokens aside. -> how many are not */
::routine bytesIn
  use arg m,path,name
  image=fileText(path); n=0
  do meth over m~program~methodList
    if meth~codeSize=0 then iterate              /* an abstract method has no bytes */
    parts=.array~new; one=""; a=meth~address
    do while a<meth~address+meth~codeSize
      i=m~cpu~instructionAt(a)
      if wordpos(i~operandKind,"method field type string")>0 then do
        parts~append(one||i~bytes~left(i~length-4)); one=""
      end
      else one=one||i~bytes
      a=a+i~length
    end
    parts~append(one)
    if \found(image,parts) then do; n=n+1; say "DIFFERENT: the bytes of" meth~signature "of" name "are not in" path; end
  end
  return n
::routine found                              /* the parts stand in the image one behind the other, 4 bytes between two */
  use arg image,parts
  p=0
  do forever
    p=image~pos(parts[1],p+1)
    if p=0 then return .false
    q=p+parts[1]~length; good=.true
    do k=2 to parts~items
      q=q+4
      if image~substr(q,parts[k]~length)\==parts[k] then do; good=.false; leave; end
      q=q+parts[k]~length
    end
    if good then return .true
  end
