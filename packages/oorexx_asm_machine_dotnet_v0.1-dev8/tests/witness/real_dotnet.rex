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
 *   F  RANDOM_COUNT operations on random float32 and float64 given as bit patterns (dev7): the same
 *   D  the bytes of every method as this assembler writes them are in the file that ilasm writes
 *      (the 4 bytes of a metadata token are not compared: the two number their strings differently)
 *   E  every file that ilasm wrote here is read by CilImage and run on the chip: it prints what the runtime printed
 */
parse arg root work count seed major .
/* major: the .NET runtime to compare with, 8 to 11, when the root has several (dev8).  The chip is run as the same. */
if major=="" then major=8
.DotNetMachines~runtime=major; .local~witnessMajor=major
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
      amount=random(0,bits)
      if random(1,4)=1 then amount=random(-200,200)      /* beyond the width too (dev8): the runtime takes it modulo the width */
      lines=.array~of(load x,"ldc.i4" amount,op)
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

/* ---- F: random operations on floats (dev7): the operands are bit patterns, so NaN, the infinities, the zeros and the
   denormals are among them; what is printed checks the arithmetic and the text of a float at once ---- */
src=.array~of(".assembly extern mscorlib {}",".assembly rndf {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 4")
shown=.array~new
do k=1 to count
  n=8; if random(1,3)=1 then n=4
  x=floatBits(n); y=floatBits(n)
  load="ldc.r"n; print="float64"; if n=4 then print="float32"
  ops="add sub mul div rem neg ceq cgt cgt.un clt clt.un conv.r4 conv.r8 conv.i4 conv.i8 conv.ovf.i4 show mixed cast cast cast"
  op=ops~word(random(1,ops~words))
  select
    when op=="neg" then lines=.array~of(load floatOperand(x,n),"neg")
    when op=="show" then lines=.array~of(load floatOperand(x,n))
    when op=="conv.r4" then do; lines=.array~of(load floatOperand(x,n),op); print="float32"; end
    when op=="conv.r8" then do; lines=.array~of(load floatOperand(x,n),op); print="float64"; end
    when op=="conv.i4" | op=="conv.i8" | op=="conv.ovf.i4" then do
      /* only a value that fits: beyond that the standard leaves the result open, and conv.ovf throws */
      w=cilFloatWhole(x,n); low=-2147483648; high=2147483647
      if op=="conv.i8" then do; low=-9223372036854775808; high=9223372036854775807; end
      fits=(w\=="")
      if fits then fits=(w>=low & w<=high)
      if \fits then do; x=cilFloatFromInteger(random(-100000,100000),n); x=.CilFloat~binary("DIV",x,cilFloatFromInteger(random(1,64),n),n); end
      lines=.array~of(load floatOperand(x,n),op)
      print="int32"; if op=="conv.i8" then print="int64"
    end
    when op=="cast" then do                     /* any float to any integer (dev8): what does not fit is the runtime's own */
      to="i1 u1 i2 u2 i4 u4 i8 u8 i u"~word(random(1,10))
      if random(1,2)=1 then do                  /* near an end of the type, where the rules part */
        edges="127 128 255 256 32767 32768 65535 65536 2147483647 2147483648 4294967295 4294967296 9223372036854775807 9223372036854775808 18446744073709551615 18446744073709551616"
        e=edges~word(random(1,edges~words)); if random(0,1)=1 then e=-e
        x=.CilFloat~binary("ADD",cilFloatFromInteger(e,n),cilFloatFromRatio(random(0,1)=1,random(0,3),2,n),n)
      end
      lines=.array~of(load floatOperand(x,n),"conv."to)
      print="int32"; if wordpos(to,"i8 u8")>0 then print="int64"
      if to=="i" | to=="u" then do; lines~append("conv.i8"); print="int64"; end
    end
    when op=="mixed" then do                    /* a float32 meets a float64 */
      lines=.array~of("ldc.r4" floatOperand(floatBits(4),4),"ldc.r8" floatOperand(floatBits(8),8),"add add sub mul div"~word(random(1,5))); print="float64"
    end
    otherwise
      lines=.array~of(load floatOperand(x,n),load floatOperand(y,n),op)
      if op~left(1)=="c" then print="int32"
  end
  do l over lines; src~append("  "l); end
  src~append("  call void [mscorlib]System.Console::WriteLine("print")")
  shown~append(.array~of("",lines~toString("L"," / "),lines~toString("L"," / ")))
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(count*10)
mine=m~environment~output
real=runReal(root,work,"rndf",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random float operations:" how m~fault; bad=bad+1; end
r=compareLines("F random floats",real,mine,real,shown)
bad=bad+r
say "F" count "random operations on float32 and float64 (seed" seed"): the chip and the runtime;" r "difference(s)"
bytesBad=bytesBad+bytesIn(m,work"/rndf.dll","rndf")

/* ---- D: the examples ---- */
do f over .array~of("hello","factorial","primes","guess","shapes","safe","points","circle")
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
do f over .array~of("answers","rnd","hello","factorial","primes","guess","shapes","safe","points","circle")
  m=.DotNetMachines~load(work"/"f".dll","62"nl); how=m~sprint(3000000)
  if how\=="RETURNED" | m~environment~output\==fileText(work"/"f".out") then do; e=e+1; say "DIFFERENT:" f".dll read as an assembly:" how m~fault; end
end
bad=bad+e
say "E 10 assemblies that ilasm wrote, read by CilImage and run;" e "difference(s)"
bad=bad+bytesBad
say "D the methods of 10 programs as this assembler writes them, in the files that ilasm writes;" bytesBad "not found"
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
::routine floatOperand                       /* the bits as ilasm reads them: (18 2D 44 54 FB 21 09 40), the lowest byte first */
  use arg v,n
  h=v~d2x(2*n); t=""
  do k=n to 1 by -1; t=t h~substr(2*k-1,2); end
  return "("t~strip")"
::routine floatBits                          /* a float of n bytes that is often a special one, or near another */
  use arg n
  f=52; top=2047; if n=4 then do; f=23; top=255; end
  sign=random(0,1)*2**(8*n-1)
  select case random(1,9)
    when 1 then return sign                                        /* a zero */
    when 2 then return sign+top*2**f                               /* an infinity */
    when 3 then return sign+top*2**f+2**(f-1)+random(0,1000)       /* a NaN */
    when 4 then return sign+random(1,1000)                         /* a denormal */
    when 5 then return cilFloatFromInteger(random(-1000,1000),n)
    when 6 then return .CilFloat~binary("DIV",cilFloatFromInteger(random(-100000,100000),n),cilFloatFromInteger(10**random(0,6),n),n)
    when 7 then return sign+random(top%2-60,top%2+60)*2**f+random(0,2**20-1)*2**(f-20)       /* near 1, few bits */
    otherwise
      v=0
      do f%16+1; v=v*65536+random(0,65535); end
      return sign+random(0,top)*2**f+v//2**f                       /* any bits at all */
  end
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
  mj=.local~witnessMajor
  if mj=8 then s~lineout('{"runtimeOptions":{"tfm":"net8.0","rollForward":"LatestMajor","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
  else s~lineout('{"runtimeOptions":{"tfm":"net'mj'.0","framework":{"name":"Microsoft.NETCore.App","version":"'mj'.0.0"}}}')
  s~close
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
