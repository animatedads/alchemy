/* real_dotnet.rex - the CIL chip and its assembler against the real thing: ilasm and the runtime of .NET.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 *   rexx tests/witness/real_dotnet.rex DOTNET_ROOT [WORK_FOLDER [RANDOM_COUNT [SEED [MAJOR]]]]
 *   One SEED gives one run (from 0.1-dev9).  MAJOR: the runtime of the root to compare with, 8 to 11.
 *
 * DOTNET_ROOT is a folder with the programs dotnet and ilasm and the shared framework (how to make one from NuGet: README.md).
 * Without it this test is skipped and says so.
 *
 *   A  every line of tests/answers.txt: the chip, the runtime and the number in the file agree
 *   B  every line of tests/exceptions.txt: the runtime ends with the same exception as the chip names
 *   C  RANDOM_COUNT operations on random numbers, int32 and int64: the chip and the runtime print the same
 *   F  RANDOM_COUNT operations on random float32 and float64 given as bit patterns (dev7): the same
 *   G  the functions of Math and MathF without an exact result (dev9): 3120 special cases to the bit, and RANDOM_COUNT
 *      calls where the runtime may give the float beside the correctly rounded one; how often it does is counted
 *   H  RANDOM_COUNT operations on random decimals (dev10): the same text, or the same exception
 *   I  RANDOM_COUNT operations on random dates and time spans (dev11): the same text, number or exception
 *   J  RANDOM_COUNT operations on random strings (dev12): the same text, number or exception
 *   K  the facts of 45 types, and RANDOM_COUNT operations on 11 enums (dev13): Parse, TryParse, the formats, HasFlag,
 *      CompareTo, Equals, GetHashCode, IsDefined, GetName.  Needs a C# compiler: CIL_WITNESS_CSC and CIL_WITNESS_REF
 *   L  delegates (dev15): two fixed C# programs, and RANDOM_COUNT operations on lists of methods.  Needs a C# compiler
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
.local~witnessState=seed*2654435761+12345       /* dev9: a generator of its own (routine pick), so that a seed gives the same run again */
src=.array~of(".assembly extern mscorlib {}",".assembly rnd {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 4")
shown=.array~new
do k=1 to count
  wide=(pick(0,1)=1)
  x=number(wide); y=number(wide)
  ops="add sub mul div rem div.un rem.un and or xor shl shr shr.un neg not ceq cgt cgt.un clt clt.un conv.i1 conv.u1 conv.i2 conv.u2 conv.i4 conv.u4 conv.i8 conv.u8 conv.i conv.u add.pair"
  op=ops~word(pick(1,ops~words))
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
      amount=pick(0,bits)
      if pick(1,4)=1 then amount=pick(-200,200)      /* beyond the width too (dev8): the runtime takes it modulo the width */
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
  n=8; if pick(1,3)=1 then n=4
  x=floatBits(n); y=floatBits(n)
  load="ldc.r"n; print="float64"; if n=4 then print="float32"
  ops="add sub mul div rem neg ceq cgt cgt.un clt clt.un conv.r4 conv.r8 conv.i4 conv.i8 conv.ovf.i4 show mixed cast cast cast"
  op=ops~word(pick(1,ops~words))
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
      if \fits then do; x=cilFloatFromInteger(pick(-100000,100000),n); x=.CilFloat~binary("DIV",x,cilFloatFromInteger(pick(1,64),n),n); end
      lines=.array~of(load floatOperand(x,n),op)
      print="int32"; if op=="conv.i8" then print="int64"
    end
    when op=="cast" then do                     /* any float to any integer (dev8): what does not fit is the runtime's own */
      to="i1 u1 i2 u2 i4 u4 i8 u8 i u"~word(pick(1,10))
      if pick(1,2)=1 then do                  /* near an end of the type, where the rules part */
        edges="127 128 255 256 32767 32768 65535 65536 2147483647 2147483648 4294967295 4294967296 9223372036854775807 9223372036854775808 18446744073709551615 18446744073709551616"
        e=edges~word(pick(1,edges~words)); if pick(0,1)=1 then e=-e
        x=.CilFloat~binary("ADD",cilFloatFromInteger(e,n),cilFloatFromRatio(pick(0,1)=1,pick(0,3),2,n),n)
      end
      lines=.array~of(load floatOperand(x,n),"conv."to)
      print="int32"; if wordpos(to,"i8 u8")>0 then print="int64"
      if to=="i" | to=="u" then do; lines~append("conv.i8"); print="int64"; end
    end
    when op=="mixed" then do                    /* a float32 meets a float64 */
      lines=.array~of("ldc.r4" floatOperand(floatBits(4),4),"ldc.r8" floatOperand(floatBits(8),8),"add add sub mul div"~word(pick(1,5))); print="float64"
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

/* ---- G: the functions of Math and MathF that have no exact result (dev9).  The chip gives the correctly rounded
   result; the runtime gives what the C library of this machine gives.  The special cases (a NaN, an infinity or a zero
   in or out) are laid down and have to be the same to the bit.  Everything else is counted: the same, one float
   beside, further.  A result further than mathFar floats away is a difference. ---- */
names=.CilMath~names; list=.array~new
edge8=.array~of(0,2**63,2047*2**52,2**63+2047*2**52,2047*2**52+2**51+1,1023*2**52,2**63+1023*2**52,1024*2**52,2**63+1024*2**52,1022*2**52,1,2**63+1,2047*2**52-1,cilFloatFromInteger(801,8),cilFloatFromInteger(-801,8),cilFloatFromInteger(26,8),cilFloatFromInteger(710,8),cilFloatFromInteger(-746,8),cilFloatFromInteger(3,8),cilFloatFromInteger(-3,8),cilFloatFromRatio(.false,5,2,8),cilFloatFromRatio(.true,5,2,8),cilFloatFromRatio(.false,1,3,8),cilFloatFromInteger(10**300,8))
do name over names~makearray(" ")
  do n=4 to 8 by 4
    do a over edge8
      if n=4 then a=.CilFloat~convert(a,8,4)
      if name\=="Pow" & name\=="Atan2" then list~append(.array~of(name,n,a,.nil,1))
      else do b over edge8
        if n=4 then b=.CilFloat~convert(b,8,4)
        list~append(.array~of(name,n,a,b,1))
      end
    end
  end
end
fixed=list~items
do count
  name=names~word(pick(1,names~words)); n=8; if pick(1,3)=1 then n=4
  b=.nil
  if name=="Pow" | name=="Atan2" then b=mathArgument(name,n,2)
  list~append(.array~of(name,n,mathArgument(name,n,1),b,0))
end
src=.array~of(".assembly extern mscorlib {}",".assembly extern System.Runtime {}",".assembly mathw {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 4")
do c over list
  t="float64"; owner="System.Math"; bitsOf="int64 [System.Runtime]System.BitConverter::DoubleToInt64Bits(float64)"; p="int64"
  if c[2]=4 then do; t="float32"; owner="System.MathF"; bitsOf="int32 [System.Runtime]System.BitConverter::SingleToInt32Bits(float32)"; p="int32"; end
  src~append("  ldc.r"c[2] floatOperand(c[3],c[2]))
  if c[4]==.nil then src~append("  call" t "[System.Runtime]"owner"::"c[1]"("t")")
  else do; src~append("  ldc.r"c[2] floatOperand(c[4],c[2])); src~append("  call" t "[System.Runtime]"owner"::"c[1]"("t"," t")"); end
  src~append("  call" bitsOf); src~append("  call void [mscorlib]System.Console::WriteLine("p")")
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(list~items*10)
mine=m~environment~output~makearray
real=runReal(root,work,"mathw",src)~makearray
g=0
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the functions of Math:" how m~fault; g=g+1; end
tally=.directory~new; mathFar=4
record=value("CIL_WITNESS_RECORD",,"ENVIRONMENT"); kept=.array~new      /* names a file: the special cases as the runtime gave them are written there (tests/math_laid.txt was made so) */
if mine~items\=list~items | real~items\=list~items then do; g=g+1; say "DIFFERENT: G:" list~items "lines are wanted, the chip printed" mine~items", the runtime" real~items; end
else do k=1 to list~items
  c=list[k]; n=c[2]; a=mine[k]; r=real[k]
  if a<0 then a=a+256**n
  if r<0 then r=r+256**n
  x=cilFloatParts(a,n); y=cilFloatParts(r,n)
  key=c[1] n
  if \tally~hasIndex(key) then tally[key]=.array~of(0,0,0,0)
  t=tally[key]; t[1]=t[1]+1
  if c[5]=1 then if a==r | x[1]\=="F" | y[1]\=="F" then do
    second="-"; if c[4]\==.nil then second=c[4]~d2x(2*n)
    kept~append(c[1]"|"n"|"c[3]~d2x(2*n)"|"second"|"r~d2x(2*n))
  end
  if a==r then iterate
  text=c[1]"("c[3]~d2x(2*n); if c[4]\==.nil then text=text","c[4]~d2x(2*n)
  text=text") float"||(8*n)": the chip" a~d2x(2*n)", the runtime" r~d2x(2*n)
  laid=(x[1]\=="F" | y[1]\=="F")                /* a NaN, an infinity or a zero on one side */
  if x[1]=="N" & y[1]=="N" then do; t[4]=t[4]+1; if t[4]<=3 then say "another NaN:" text; iterate; end
  if laid then do; g=g+1; if g<=30 then say "DIFFERENT:" text; iterate; end
  d=abs(a-r)
  if x[2]\==y[2] | d>mathFar then do; g=g+1; if g<=30 then say "DIFFERENT (" d "floats apart):" text; iterate; end
  if d=1 then t[2]=t[2]+1; else t[3]=t[3]+1
end
bad=bad+g
if record\=="" then do
  s=.stream~new(record); s~open("write replace"); s~arrayout(kept); s~close
  say "G" kept~items "special cases as the runtime gave them are written to" record
end
one=0; more=0; all=0; line=""
do key over tally~allIndexes~sort
  t=tally[key]; all=all+t[1]; one=one+t[2]; more=more+t[3]
  if t[2]+t[3]+t[4]>0 then line=line key~word(1)"/"||(8*key~word(2))":"t[2]"+"t[3]"of"t[1]
end
say "G" list~items "calls of Math and MathF ("fixed "special cases," count "random, seed" seed"): the chip (correctly rounded) and the runtime;" g "difference(s) that are not permitted"
say "G permitted variation of this runtime on this machine: the float beside in" one "of" all "calls, 2 to" mathFar "floats away in" more
if line\=="" then say "G by function (name/bits: beside + further of calls):"line

/* ---- H: System.Decimal (dev10): random operations on decimals given by their 96 bits, sign and scale.  The text of
   the result has every digit of its scale, so one line checks the value and the scale at once.  An operation that
   throws prints the name of what it threw. ---- */
D="valuetype [mscorlib]System.Decimal"; DC="[mscorlib]System.Decimal::"
src=.array~of(".assembly extern mscorlib {}",".assembly rndd {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 12","  .locals init ("D" d)")
shown=.array~new
ops="add add sub mul mul div div div rem lt eq round floor trunc neg show toR8 toR8 toR4 toI4 toI8 fromR8 fromR8 fromR4"
do k=1 to count
  op=ops~word(pick(1,ops~words)); lines=.array~new; print="string"
  a=decimalBits(); b=decimalBits()
  if pick(1,5)=1 then b=a
  select
    when wordpos(op,"add sub mul div rem")>0 then do
      lines~appendAll(decimalLoad(a)); lines~appendAll(decimalLoad(b))
      lines~append("call" D DC||"op_"word("Addition Subtraction Multiply Division Modulus",wordpos(op,"add sub mul div rem"))"("D"," D")")
    end
    when op=="lt" | op=="eq" then do
      lines~appendAll(decimalLoad(a)); lines~appendAll(decimalLoad(b)); print="bool"
      lines~append("call bool" DC||word("op_LessThan op_Equality",wordpos(op,"lt eq"))"("D"," D")")
    end
    when op=="round" then do; lines~appendAll(decimalLoad(a)); lines~append("ldc.i4.s" pick(0,8)); lines~append("call" D "[mscorlib]System.Math::Round("D", int32)"); end
    when op=="floor" then do; lines~appendAll(decimalLoad(a)); lines~append("call" D "[mscorlib]System.Math::Floor("D")"); end
    when op=="trunc" then do; lines~appendAll(decimalLoad(a)); lines~append("call" D "[mscorlib]System.Math::Truncate("D")"); end
    when op=="neg" then do; lines~appendAll(decimalLoad(a)); lines~append("call" D DC"op_UnaryNegation("D")"); end
    when op=="show" then lines~appendAll(decimalLoad(a))
    when op=="toR8" then do; lines~appendAll(decimalLoad(a)); lines~append("call float64" DC"op_Explicit("D")"); lines~append("call int64 [mscorlib]System.BitConverter::DoubleToInt64Bits(float64)"); print="int64"; end
    when op=="toR4" then do; lines~appendAll(decimalLoad(a)); lines~append("call float32" DC"op_Explicit("D")"); lines~append("call int32 [mscorlib]System.BitConverter::SingleToInt32Bits(float32)"); print="int32"; end
    when op=="toI4" then do; lines~appendAll(decimalLoad(a)); lines~append("call int32" DC"op_Explicit("D")"); print="int32"; end
    when op=="toI8" then do; lines~appendAll(decimalLoad(a)); lines~append("call int64" DC"op_Explicit("D")"); print="int64"; end
    when op=="fromR8" then do
      x=floatBits(8); if pick(1,3)>1 then x=mathFloat(8,-100,97)
      lines~append("ldc.r8" floatOperand(x,8)); lines~append("call" D DC"op_Explicit(float64)")
    end
    otherwise
      x=floatBits(4); if pick(1,3)>1 then x=mathFloat(4,-100,97)
      lines~append("ldc.r4" floatOperand(x,4)); lines~append("call" D DC"op_Explicit(float32)")
  end
  if print=="string" then do; lines~append("stloc.0"); lines~append("ldloca.s d"); lines~append("call instance string" DC"ToString()"); end
  src~append("  .try"); src~append("  {")
  do l over lines; src~append("    "l); end
  src~append("    call void [mscorlib]System.Console::WriteLine("print")"); src~append("    leave H"k); src~append("  }")
  src~append("  catch [mscorlib]System.OverflowException"); src~append("  {"); src~append("    pop"); src~append('    ldstr "OverflowException"'); src~append("    call void [mscorlib]System.Console::WriteLine(string)"); src~append("    leave H"k); src~append("  }")
  src~append("  catch [mscorlib]System.DivideByZeroException"); src~append("  {"); src~append("    pop"); src~append('    ldstr "DivideByZeroException"'); src~append("    call void [mscorlib]System.Console::WriteLine(string)"); src~append("    leave H"k); src~append("  }")
  src~append("H"k":")
  what=op .CilDecimal~text(.array~of(a[2],a[1],a[3]))
  if wordpos(op,"add sub mul div rem lt eq")>0 then what=what "and" .CilDecimal~text(.array~of(b[2],b[1],b[3]))
  if op~left(4)=="from" then what=op "the float" x~d2x
  shown~append(.array~of("",what,what))
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(count*40)
mine=m~environment~output
real=runReal(root,work,"rndd",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random decimal operations:" how m~fault; bad=bad+1; end
r=compareLines("H random decimals",real,mine,real,shown)
bad=bad+r
say "H" count "random operations on decimals (seed" seed"): the chip and the runtime;" r "difference(s)"

/* ---- I: System.DateTime and System.TimeSpan (dev11): random dates given by their ticks.  A double added to a date, a
   TimeSpan made of a double and the Total... of a TimeSpan go through float64 on the runtime; the text with all seven
   digits of the second, or the bits of the result, show the last tick. ---- */
T="valuetype [mscorlib]System.DateTime"; TC="[mscorlib]System.DateTime::"; S="valuetype [mscorlib]System.TimeSpan"; SC="[mscorlib]System.TimeSpan::"
src=.array~of(".assembly extern mscorlib {}",".assembly rndt {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 8","  .locals init ("T" d," S" s)")
shown=.array~new
ops="add add add add months years format format day sub from from from total total"
units="Days Hours Minutes Seconds Milliseconds"
formats="o|yyyy-MM-dd HH:mm:ss.fffffff|dddd, d MMMM yyyy|ddd dd MMM yy hh:mm:ss tt|G|D|R|M/d/yyyy H:m:s|s|u|F|yyyyy-MM-dd'T'HH\\hmm"
do k=1 to count
  op=ops~word(pick(1,ops~words)); lines=.array~new; print="string"; tk=dateTicks(); what=op .CilDate~text(tk,0,"o")
  date=.array~of("ldc.i8" tk,"newobj instance void" TC".ctor(int64)","stloc.0","ldloca.s d")
  text=.array~of("stloc.0","ldloca.s d",'ldstr "o"',"call instance string" TC"ToString(string)")
  select
    when op=="add" then do
      u=units~word(pick(1,5)); x=mathFloat(8,-30,word("3 12 20 40",pick(1,4))); if pick(1,6)=1 then x=floatBits(8)
      lines~appendAll(date); lines~append("ldc.r8" floatOperand(x,8)); lines~append("call instance" T TC"Add"u"(float64)"); lines~appendAll(text)
      what=what "Add"u "the float" x~d2x
    end
    when op=="months" | op=="years" then do
      n=pick(-3000,3000); if op=="years" then n=pick(-300,300)
      lines~appendAll(date); lines~append("ldc.i4" n); lines~append("call instance" T TC"Add"word("Months Years",wordpos(op,"months years"))"(int32)"); lines~appendAll(text)
      what=what op n
    end
    when op=="format" then do
      f=formats~makearray("|")[pick(1,12)]
      lines~appendAll(date); lines~append('ldstr "'f~changeStr("\","\\")'"'); lines~append("call instance string" TC"ToString(string)")
      what=what "as" f
    end
    when op=="day" then do
      lines~appendAll(date); lines~append("call instance int32" TC"get_DayOfYear()"); lines~append("ldc.i4 10"); lines~append("mul")
      lines~append("ldloca.s d"); lines~append("call instance valuetype [mscorlib]System.DayOfWeek" TC"get_DayOfWeek()"); lines~append("add"); print="int32"
    end
    when op=="sub" then do
      tk2=dateTicks()
      lines~append("ldc.i8" tk); lines~append("newobj instance void" TC".ctor(int64)"); lines~append("ldc.i8" tk2); lines~append("newobj instance void" TC".ctor(int64)")
      lines~append("call" S TC"op_Subtraction("T"," T")"); lines~append("stloc.1"); lines~append("ldloca.s s"); lines~append("call instance string" SC"ToString()")
      what=what "less" .CilDate~text(tk2,0,"o")
    end
    when op=="from" then do
      u=units~word(pick(1,5)); x=mathFloat(8,-30,word("3 12 20 45",pick(1,4))); if pick(1,6)=1 then x=floatBits(8)
      lines~append("ldc.r8" floatOperand(x,8)); lines~append("call" S SC"From"u"(float64)"); lines~append("stloc.1"); lines~append("ldloca.s s"); lines~append("call instance string" SC"ToString()")
      what="From"u "the float" x~d2x
    end
    otherwise
      u=units~word(pick(1,5)); n=pick(-999999999,999999999)*10**pick(0,9)+pick(0,9999999); if pick(1,4)=1 then n=pick(-100,100)
      lines~append("ldc.i8" n); lines~append("newobj instance void" SC".ctor(int64)"); lines~append("stloc.1"); lines~append("ldloca.s s"); lines~append("call instance float64" SC"get_Total"u"()")
      lines~append("call int64 [mscorlib]System.BitConverter::DoubleToInt64Bits(float64)"); print="int64"
      what="Total"u "of" n "ticks"
  end
  src~append("  .try"); src~append("  {")
  do l over lines; src~append("    "l); end
  src~append("    call void [mscorlib]System.Console::WriteLine("print")"); src~append("    leave I"k); src~append("  }")
  do e over .array~of("OverflowException","ArgumentException")
    src~append("  catch [mscorlib]System."e); src~append("  {"); src~append("    pop"); src~append('    ldstr "'e'"'); src~append("    call void [mscorlib]System.Console::WriteLine(string)"); src~append("    leave I"k); src~append("  }")
  end
  src~append("I"k":")
  shown~append(.array~of("",what,what))
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(count*40)
mine=m~environment~output
real=runReal(root,work,"rndt",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random date operations:" how m~fault; bad=bad+1; end
r=compareLines("I random dates",real,mine,real,shown)
bad=bad+r
say "I" count "random operations on dates and time spans (seed" seed"): the chip and the runtime;" r "difference(s)"

/* ---- J: System.String (dev12): random operations on short random texts of a small alphabet, so that needles are
   found often, at the ends and next to each other; indexes inside, at the end and outside. ---- */
STR="[mscorlib]System.String::"
src=.array~of(".assembly extern mscorlib {}",".assembly rnds {}",".method static void Main() cil managed","{","  .entrypoint","  .maxstack 8")
shown=.array~new
ops="sub1 sub2 sub2 idxs idxc idxfrom last lastc contains starts ends replace replace replacec trim trimc padl padr insert remove1 remove2 split split splitn cmp upper"
do k=1 to count
  op=ops~word(pick(1,ops~words)); lines=.array~new; print="string"
  one=randomText(pick(0,9)); two=randomText(pick(0,2)); three=randomText(pick(0,2)); ch=c2d("ab,. -B"~substr(pick(1,7),1)); n1=pick(-1,10); n2=pick(-1,6)
  what=op '"'one'"'; lines~append('ldstr "'one'"')
  select
    when op=="sub1" then do; lines~append("ldc.i4" n1); lines~append("callvirt instance string" STR"Substring(int32)"); what=what n1; end
    when op=="sub2" then do; lines~append("ldc.i4" n1); lines~append("ldc.i4" n2); lines~append("callvirt instance string" STR"Substring(int32, int32)"); what=what n1 n2; end
    when op=="idxs" | op=="last" then do; lines~append('ldstr "'two'"'); lines~append("callvirt instance int32" STR||word("IndexOf LastIndexOf",wordpos(op,"idxs last"))"(string)"); print="int32"; what=what '"'two'"'; if op=="last" & two=="" then lines[lines~items-1]='ldstr "a"'; end
    when op=="idxc" | op=="lastc" then do; lines~append("ldc.i4" ch); lines~append("callvirt instance int32" STR||word("IndexOf LastIndexOf",wordpos(op,"idxc lastc"))"(char)"); print="int32"; what=what d2c(ch); end
    when op=="idxfrom" then do; lines~append('ldstr "'two'"'); lines~append("ldc.i4" n1); lines~append("callvirt instance int32" STR"IndexOf(string, int32)"); print="int32"; what=what '"'two'"' n1; end
    when op=="contains" | op=="starts" | op=="ends" then do; lines~append('ldstr "'two'"'); lines~append("callvirt instance bool" STR||word("Contains StartsWith EndsWith",wordpos(op,"contains starts ends"))"(string)"); print="bool"; what=what '"'two'"'; end
    when op=="replace" then do; lines~append('ldstr "'two'"'); lines~append('ldstr "'three'"'); lines~append("callvirt instance string" STR"Replace(string, string)"); what=what '"'two'" "'three'"'; end
    when op=="replacec" then do; lines~append("ldc.i4" ch); lines~append("ldc.i4.s 95"); lines~append("callvirt instance string" STR"Replace(char, char)"); what=what d2c(ch); end
    when op=="trim" then lines~append("callvirt instance string" STR"Trim()")
    when op=="trimc" then do; lines~append("ldc.i4" ch); lines~append("callvirt instance string" STR"Trim(char)"); what=what d2c(ch); end
    when op=="padl" | op=="padr" then do; lines~append("ldc.i4" n1); lines~append("ldc.i4" ch); lines~append("callvirt instance string" STR||word("PadLeft PadRight",wordpos(op,"padl padr"))"(int32, char)"); what=what n1 d2c(ch); end
    when op=="insert" then do; lines~append("ldc.i4" n1); lines~append('ldstr "'two'"'); lines~append("callvirt instance string" STR"Insert(int32, string)"); what=what n1 '"'two'"'; end
    when op=="remove1" then do; lines~append("ldc.i4" n1); lines~append("callvirt instance string" STR"Remove(int32)"); what=what n1; end
    when op=="remove2" then do; lines~append("ldc.i4" n1); lines~append("ldc.i4" n2); lines~append("callvirt instance string" STR"Remove(int32, int32)"); what=what n1 n2; end
    when op=="split" | op=="splitn" then do
      options=pick(0,3); lines~append("ldc.i4" ch)
      if op=="splitn" then do; lines~append("ldc.i4" n2); what=what "at most" n2; end
      lines~append("ldc.i4" options)
      if op=="splitn" then lines~append("callvirt instance string[]" STR"Split(char, int32, valuetype [mscorlib]System.StringSplitOptions)")
      else lines~append("callvirt instance string[]" STR"Split(char, valuetype [mscorlib]System.StringSplitOptions)")
      lines~insert('ldstr "|"',.nil); lines~append("call string" STR"Join(string, string[])")
      what=what "split at" d2c(ch) "options" options
    end
    when op=="cmp" then do; lines~append('ldstr "'two||randomText(pick(0,3))'"'); lines~append("call int32" STR"CompareOrdinal(string, string)"); print="int32"; what=what "against" lines[2]; end
    otherwise lines~append("callvirt instance string" STR"ToUpper()")
  end
  src~append("  .try"); src~append("  {")
  do l over lines; src~append("    "l); end
  if print=="string" then do; src~append('    ldstr "]"'); src~append("    call string" STR"Concat(string, string)"); end
  src~append("    call void [mscorlib]System.Console::WriteLine("print")"); src~append("    leave J"k); src~append("  }")
  src~append("  catch [mscorlib]System.ArgumentException"); src~append("  {"); src~append("    pop"); src~append('    ldstr "ArgumentException"'); src~append("    call void [mscorlib]System.Console::WriteLine(string)"); src~append("    leave J"k); src~append("  }")
  src~append("J"k":")
  shown~append(.array~of("",what,what))
end
src~append("  ret"); src~append("}")
m=.DotNetMachines~build(src); how=m~sprint(count*40)
mine=m~environment~output
real=runReal(root,work,"rnds",src)
if how\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random string operations:" how m~fault; bad=bad+1; end
r=compareLines("J random strings",real,mine,real,shown)
bad=bad+r
say "J" count "random operations on strings (seed" seed"): the chip and the runtime;" r "difference(s)"

/* ---- K: System.Enum and System.Type (dev13).  A source of ilasm cannot be used here: this flavour reads an enum from a
   compiled assembly only.  So this part writes a C# program and needs a C# compiler: the environment variable
   CIL_WITNESS_CSC names csc.dll, CIL_WITNESS_REF the folder of the reference assemblies (README.md says where both come
   from).  Without them the part is skipped and says so.  11 enums of all 8 integer types, with flags, with names that
   share a value, with names that differ in case; random texts for Parse and TryParse made of names, numbers at the
   edges of the type, commas, white space of several kinds and junk; random values for the formats, HasFlag, CompareTo,
   Equals, GetHashCode, IsDefined and GetName.  dev14: random pairs of types for IsAssignableFrom and IsSubclassOf,
   random objects for IsInstanceOfType, and foreach over Enum.GetValues(type). ---- */
csc=value("CIL_WITNESS_CSC",,"ENVIRONMENT"); ref=value("CIL_WITNESS_REF",,"ENVIRONMENT")
if csc=="" | ref=="" then say "K SKIPPED: set CIL_WITNESS_CSC to csc.dll and CIL_WITNESS_REF to the folder of the reference assemblies"
else do
  enums=.array~new                             /* name, the names of its values, the type, low, high, values worth trying */
  enums~append(.array~of("E","A B C Mid","int",-2147483648,2147483647,"1 2 4 3"))
  enums~append(.array~of("F","None A B C AB Neg","sbyte",-128,127,"0 1 2 4 3 -128"))
  enums~append(.array~of("Dup","Zero One Uno Two Dos","int",-2147483648,2147483647,"0 1 2"))
  enums~append(.array~of("Case","aa AA Aa b","int",-2147483648,2147483647,"1 2 3 8"))
  enums~append(.array~of("U8","X Y Hi All","byte",0,255,"1 2 128 255"))
  enums~append(.array~of("I16","Low M X","short",-32768,32767,"-32768 -1 1"))
  enums~append(.array~of("U16","X Y","ushort",0,65535,"1 40000"))
  enums~append(.array~of("U32","X Top","uint",0,4294967295,"1 4000000000"))
  enums~append(.array~of("I64","X Low Bit","long",-9223372036854775808,9223372036854775807,"1 -5000000000 4294967296"))
  enums~append(.array~of("U64","X Top","ulong",0,18446744073709551615,"1 18000000000000000000"))
  enums~append(.array~of("NoZero","P Q R","int",-2147483648,2147483647,"1 2 8"))
  cs=.array~new
  cs~append("// written by tests/witness/real_dotnet.rex, part K, seed" seed)
  cs~append("using System;")
  cs~append("using System.Collections.Generic;")
  cs~append("enum E { A = 1, B = 2, C = 4, Mid = 3 }")
  cs~append("[Flags] enum F : sbyte { None = 0, A = 1, B = 2, C = 4, AB = 3, Neg = -128 }")
  cs~append("enum Dup { Zero = 0, One = 1, Uno = 1, Two = 2, Dos = 2 }")
  cs~append("enum Case { aa = 1, AA = 2, Aa = 3, b = 8 }")
  cs~append("[Flags] enum U8 : byte { X = 1, Y = 2, Hi = 128, All = 255 }")
  cs~append("enum I16 : short { Low = -32768, M = -1, X = 1 }")
  cs~append("[Flags] enum U16 : ushort { X = 1, Y = 40000 }")
  cs~append("enum U32 : uint { X = 1, Top = 4000000000 }")
  cs~append("[Flags] enum I64 : long { X = 1, Low = -5000000000, Bit = 4294967296 }")
  cs~append("enum U64 : ulong { X = 1, Top = 18000000000000000000 }")
  cs~append("[Flags] enum NoZero { P = 1, Q = 2, R = 8 }")
  cs~append("namespace Far.Away { enum Inner { Z } interface IThing { } struct Pair : IThing { } class Outer { public class Nest { public enum Leaf { L } } } class Mine : ArgumentException { } }")
  cs~append("class K")
  cs~append("{")
  cs~append('  static string S(object o) { return o == null ? "null" : o.ToString(); }')
  cs~append('  static void W(string s) { Console.WriteLine(s.Replace("\n", "\\n").Replace("\r", "\\r").Replace("\0", "\\0")); }')
  cs~append('  static void Parse(Type t, string s, bool ic) { try { W(S(Enum.Parse(t, s, ic))); } catch (Exception e) { W(e.GetType().Name + ": " + e.Message); } }')
  cs~append('  static void Try(Type t, string s, bool ic) { object r; bool ok = Enum.TryParse(t, s, ic, out r); W(ok + " " + S(r)); }')
  cs~append('  static void Fmt(Type t, long v, string f) { try { W(((Enum)Enum.ToObject(t, v)).ToString(f) + "|" + Enum.ToObject(t, v)); } catch (Exception e) { W(e.GetType().Name + ": " + e.Message); } }')
  cs~append('  static void Flag(Type t, long a, Type t2, long b) { Enum x = (Enum)Enum.ToObject(t, a); object y = Enum.ToObject(t2, b); string p, q; try { p = "" + x.HasFlag((Enum)y); } catch (Exception e) { p = e.Message; } try { q = "" + x.CompareTo(y); } catch (Exception e) { q = e.Message; } W(p + " | " + q + " | " + x.Equals(y)); }')
  cs~append('  static void Hash(Type t, long a) { W("" + Enum.ToObject(t, a).GetHashCode()); }')
  cs~append('  static void Def(Type t, object v) { string p, q; try { p = "" + Enum.IsDefined(t, v); } catch (Exception e) { p = e.GetType().Name + ": " + e.Message; } try { q = S(Enum.GetName(t, v)); } catch (Exception e) { q = e.GetType().Name; } W(p + " | " + q); }')
  cs~append('  static void T(Type t) { Type b = t.BaseType; W(t.Name + "|" + t.FullName + "|" + S(t.Namespace) + "|" + t + "|" + t.IsEnum + " " + t.IsValueType + " " + t.IsClass + " " + t.IsArray + " " + t.IsInterface + " " + t.IsPrimitive + "|" + S(b) + "|" + S(t.GetElementType())); }')
  cs~append('  static void N(Type t) { W(string.Join(",", Enum.GetNames(t)) + " " + Enum.GetUnderlyingType(t) + " " + Enum.GetValues(t).GetType()); }')
  cs~append('  static void Rel(Type a, Type b) { W(a.IsAssignableFrom(b) + " " + a.IsSubclassOf(b)); }')
  cs~append('  static void Inst(Type t, object o) { W("" + t.IsInstanceOfType(o)); }')
  cs~append('  static void Walk(Type t) { string s = ""; foreach (object o in Enum.GetValues(t)) s += o + " " + o.GetType().Name + " " + o.GetHashCode() + ";"; W(s); }')
  cs~append("  static void Main()")
  cs~append("  {")
  shown=.array~new
  /* the types of the pairs (dev14): an array only once on a side, because one array type against another is refused */
  related="object ValueType Enum Array int uint long string bool double decimal DateTime E F Dup DayOfWeek Far.Away.Inner Far.Away.IThing Far.Away.Pair Far.Away.Outer Far.Away.Mine K Exception ArgumentException ArgumentNullException SystemException InvalidOperationException List<int> List<string> Dictionary<string,long> int[] string[] E[]"
  things=.array~of("1","1U","1L",'"s"',"true","1.5","1.5m","E.A","F.AB","Dup.Uno","DayOfWeek.Friday","new Far.Away.Pair()","new Far.Away.Mine()","new Far.Away.Outer()","new K()","new object()","new ArgumentNullException()","new Exception()","new InvalidOperationException()","new int[1]","new E[1]","new List<int>()","typeof(int)","null","(short)1","(byte)1","'c'")
  facts="int string object double bool char long byte sbyte short ushort uint ulong float decimal DateTime TimeSpan DayOfWeek int[] string[] E E[] F U64 Far.Away.Inner Far.Away.Inner[] Far.Away.IThing Far.Away.Pair Far.Away.Outer Far.Away.Outer.Nest Far.Away.Outer.Nest.Leaf Far.Away.Mine K Exception ArgumentNullException InvalidOperationException Enum ValueType Array Type List<int> List<string> Dictionary<string,long> Dictionary<string,decimal>"
  do f over facts~makearray(" ")
    cs~append("    T(typeof("f"));"); shown~append(.array~of("","the facts of" f,"the facts of" f))
  end
  do e over enums
    cs~append("    N(typeof("e[1]"));"); shown~append(.array~of("","the names of" e[1],"the names of" e[1]))
  end
  cs~append('    Console.WriteLine(typeof(List<int>).FullName + " " + typeof(Dictionary<string,DayOfWeek>).FullName + " " + new List<long>().GetType().FullName + " " + typeof(List<E>) + " " + typeof(List<E>).Name + " " + typeof(Dictionary<Far.Away.Inner,List<string>>));'); shown~append(.array~of("","the full names of generic types","the full names of generic types"))
  white=.array~of(" ","\t","\u00A0","\u2003","\n","  ","\u3000","\r")
  ops="parse parse parse try try fmt fmt flag flag hash def def rel rel rel inst inst walk"
  do k=1 to count
    op=ops~word(pick(1,ops~words))
    e=enums[pick(1,enums~items)]; names=e[2]; edges=e[6]
    select
      when op=="parse" | op=="try" then do
        ic=pick(0,2)=0
        n=pick(1,3); if pick(1,6)=1 then n=1
        text=""
        do p=1 to n
          r=pick(1,100)
          select
            when r<=55 then do
              piece=names~word(pick(1,names~words))
              if pick(1,5)=1 then do; at=pick(1,piece~length); c=piece~subchar(at); if c~upper==c then c=c~lower; else c=c~upper; piece=piece~left(at-1)||c||piece~substr(at+1); end
            end
            when r<=65 then do; other=enums[pick(1,enums~items)][2]; piece=other~word(pick(1,other~words)); end
            when r<=85 then do
              numbers=edges e[4] e[4]-1 e[5] e[5]+1 "0 -1 1 7 99999999999999999999999999"
              piece=numbers~word(pick(1,numbers~words))
              if pick(1,6)=1 then if piece>=0 then piece="+"piece
              if pick(1,8)=1 then if piece>=0 & piece~left(1)\=="+" then piece="00"piece
            end
            otherwise
              junk=.array~of("x","0x1","1.5","-","+","","A B","1e3","A;B","\0")
              if \ic then junk~append("\uFF11")
              piece=junk[pick(1,junk~items)]
          end
          if pick(1,5)=1 then piece=white[pick(1,white~items)]||piece
          if pick(1,5)=1 then piece=piece||white[pick(1,white~items)]
          if pick(1,40)=1 then piece=piece"\0"
          if p>1 then text=text||word(", , , ,, ; |",pick(1,6))~translate(" ","|")
          text=text||piece
        end
        if op=="parse" then cs~append("    Parse(typeof("e[1]"), """text""", "word("false true",ic+1)");")
        else cs~append("    Try(typeof("e[1]"), """text""", "word("false true",ic+1)");")
        what=op e[1] '"'text'"'; if ic then what=what "without regard to case"
      end
      when op=="fmt" | op=="flag" | op=="hash" then do
        edges=e[6]
        values=edges edges~word(pick(1,edges~words))+edges~word(pick(1,edges~words)) "0 -1" e[4] e[5] pick(0,9) pick(-300,70000)
        v=long(values~word(pick(1,values~words)))
        select
          when op=="fmt" then do
            f=word('"G" "g" "F" "f" "D" "d" "X" "x" "" null "Q" "GG" "N"',pick(1,13)); if pick(1,3)>1 then f=word('"G" "F" "D" "X"',pick(1,4))
            if f=="null" then f="(string)null"
            cs~append("    Fmt(typeof("e[1]"), "v"L, "f");"); what="the format" f "of" v "as" e[1]
          end
          when op=="flag" then do
            e2=e; if pick(1,6)=1 then e2=enums[pick(1,enums~items)]
            edges2=e2[6]; values2=edges2 edges2~word(pick(1,edges2~words))+edges2~word(pick(1,edges2~words)) "0 -1" v
            v2=long(values2~word(pick(1,values2~words)))
            cs~append("    Flag(typeof("e[1]"), "v"L, typeof("e2[1]"), "v2"L);"); what="HasFlag, CompareTo, Equals of" v "as" e[1] "with" v2 "as" e2[1]
          end
          otherwise cs~append("    Hash(typeof("e[1]"), "v"L);"); what="GetHashCode of" v "as" e[1]
        end
      end
      when op=="rel" then do
        list=related~makearray(" ")
        t1=list[pick(1,list~items)]; t2=list[pick(1,list~items)]
        if pick(1,5)=1 then t2=t1
        if right(t1,2)=="[]" & right(t2,2)=="[]" & t1\==t2 then t2="object"
        cs~append("    Rel(typeof("t1"), typeof("t2"));"); what="IsAssignableFrom and IsSubclassOf of" t1 "with" t2
      end
      when op=="inst" then do
        list=related~makearray(" ")
        t1=list[pick(1,list~items)]; thing=things[pick(1,things~items)]
        if right(t1,2)=="[]" then if pos("new int[",thing)>0 | pos("new E[",thing)>0 then t1="object"
        cs~append("    Inst(typeof("t1"), "thing");"); what="IsInstanceOfType of" thing "for" t1
      end
      when op=="walk" then do
        cs~append("    Walk(typeof("e[1]"));"); what="foreach over the values of" e[1]
      end
      otherwise                                /* IsDefined and GetName of a value of some kind */
        small=word(edges "0 1 2 3 -1 5 97 127",pick(1,edges~words+8))
        kinds=.array~new
        if small>=-128 & small<=127 then kinds~append("(sbyte)"small)
        if small>=0 & small<=255 then kinds~append("(byte)"small)
        if small>=-32768 & small<=32767 then kinds~append("(short)"small)
        if small>=0 & small<=65535 then do; kinds~append("(ushort)"small); kinds~append("(char)"small); end
        if small>=-2147483648 & small<=2147483647 then kinds~append(small)
        if small>=0 & small<=4294967295 then kinds~append(small"U")
        if small>=-9223372036854775808 & small<=9223372036854775807 then kinds~append(small"L")
        if small>=0 then kinds~append(small"UL")
        kinds~append('"'names~word(pick(1,names~words))'"'); kinds~append('"nothing"'); kinds~append("1.5"); kinds~append("true"); kinds~append("1.5m"); kinds~append("1.5f"); kinds~append("new int[1]"); kinds~append("typeof(E)"); kinds~append("DayOfWeek.Monday")
        other=enums[pick(1,enums~items)]
        kinds~append("Enum.ToObject(typeof("other[1]"), "long(small)"L)"); kinds~append("Enum.ToObject(typeof("e[1]"), "long(small)"L)"); kinds~append("Enum.ToObject(typeof("e[1]"), "long(small)"L)")
        chosen=kinds[pick(1,kinds~items)]       /* not a variable x: a literal with x behind it is a hexadecimal string */
        cs~append("    Def(typeof("e[1]"), "chosen");"); what="IsDefined and GetName of" chosen "for" e[1]
    end
    shown~append(.array~of("",what,what))
  end
  cs~append("  }"); cs~append("}")
  s=.stream~new(work"/rndk.cs"); s~open("write replace"); s~arrayout(cs); s~close
  s=.stream~new(work"/rndk.runtimeconfig.json"); s~open("write replace")
  if major=8 then s~lineout('{"runtimeOptions":{"tfm":"net8.0","rollForward":"LatestMajor","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
  else s~lineout('{"runtimeOptions":{"tfm":"net'major'.0","framework":{"name":"Microsoft.NETCore.App","version":"'major'.0.0"}}}')
  s~close
  address system 'cd "'work'" && DOTNET_ROOT="'root'" DOTNET_ROLL_FORWARD=LatestMajor "'root'/dotnet" "'csc'" -nologo -noconfig -nostdlib -nowarn:CS1701,CS0649 -optimize+ $(for f in "'ref'"/*.dll; do printf -- "-r:%s " "$f"; done) -out:rndk.dll rndk.cs > rndk.log 2>&1'
  if \SysFileExists(work"/rndk.dll") then do; say "BROKEN: the C# compiler did not take" work"/rndk.cs:" fileText(work"/rndk.log")~left(600); exit 2; end
  address system 'cd "'work'" && DOTNET_ROOT="'root'" "'root'/dotnet" rndk.dll > rndk.out 2> rndk.err'
  real=fileText(work"/rndk.out")
  r=.DotNetMachines~runProgram(fileText(work"/rndk.dll"),,,count*4000+400000,,major)
  if r["status"]\=="RETURNED" then do; say "DIFFERENT: the chip did not finish the random enum operations:" r["status"] r["fault"]; bad=bad+1; end
  d=compareLines("K random enums",real,r["output"],real,shown)
  bad=bad+d
  say "K" shown~items-count "facts of types and enums and" count "random operations on enums (seed" seed"): the chip and the runtime;" d "difference(s)"
end

/* ---- L: delegates (dev15): a C# program too.  The two fixed programs tests/assemblies/csharp22.cs and csharp23.cs are
   compiled again here, and one program of COUNT random operations: Combine, Remove, ==, Equals on eight variables that
   hold lists of six methods (two static, two of one object, two of another), and each new list is called. ---- */
if csc=="" | ref=="" then say "L SKIPPED: set CIL_WITNESS_CSC to csc.dll and CIL_WITNESS_REF to the folder of the reference assemblies"
else do
  cs=.array~new
  cs~append("// written by tests/witness/real_dotnet.rex, part L, seed" seed)
  cs~append("using System;")
  cs~append("delegate void Act(int n);")
  cs~append("class T { string name; public T(string s) { name = s; } public void P(int n) { Console.Write(name + 'p' + n + ' '); } public void Q(int n) { Console.Write(name + 'q' + n + ' '); } }")
  cs~append("class Program {")
  cs~append("  static void S(int n) { Console.Write(""s"" + n + "" ""); }")
  cs~append("  static void R(int n) { Console.Write(""r"" + n + "" ""); }")
  cs~append("  static Act[] d = new Act[8];")
  cs~append("  static int[] n = new int[8];")
  cs~append("  static void Cut(int i) { if (n[i] > 12) { n[i] = 1; d[i] = new Act(S); } }")
  cs~append("  static void Show(int k, int i) { Console.Write(k + "" d"" + i + "": ""); if (d[i] == null) Console.Write(""null""); else d[i](k); Console.WriteLine(); }")
  cs~append("  static void Main() {")
  cs~append("    T t = new T(""t""), u = new T(""u"");")
  made=.array~of("S","R","t.P","t.Q","u.P","u.Q")
  do k=1 to 8; cs~append("    n["k-1"] = 1; d["k-1"] = new Act("made[pick(1,6)]");"); end
  method=0; inMethod=0
  do k=1 to count
    i=pick(0,7); j=pick(0,7); h=pick(0,7)
    /* n[] holds an upper bound of the length of each list: a list that is combined with itself again and again doubles,
       so a list that may have grown long is cut back */
    f=made[pick(1,6)]; m=pick(0,7)
    select case pick(1,12)
      when 1,2,3 then line="n["i"] = n["j"] + n["h"]; d["i"] = (Act)Delegate.Combine(d["j"], d["h"]); Cut("i"); Show("k"," i");"
      when 4,5,6,7 then line="n["i"] = n["j"]; d["i"] = (Act)Delegate.Remove(d["j"], d["h"]); Show("k"," i");"
      when 8 then line="n["i"]++; d["i"] += new Act("f"); Cut("i"); Show("k"," i");"
      when 9 then line="d["i"] -= new Act("f"); Show("k"," i");"
      when 10 then line="n["i"] = 1; d["i"] = new Act("f"); Show("k"," i");"
      when 11 then line="Console.WriteLine("""k" eq "" + (d["i"] == d["j"]) + "" "" + (d["i"] != d["h"]) + "" "" + Object.Equals(d["j"], d["h"]));"
      otherwise line="n["i"] = 0; d["i"] = null; Show("k"," i");"
    end
    cs~append("    "line)
    if pick(1,3)=1 then cs~append("    n["i"] = n["m"]; d["i"] = d["m"]; n["m"] = 1; d["m"] = new Act("f");")
  end
  cs~append("  } }")
  programs=.array~of(.array~of("dg_random",cs))
  do n over .array~of("csharp22","csharp23")
    s=.stream~new(here"../assemblies/"n".cs"); s~open("read"); programs~append(.array~of(n,s~arrayin)); s~close
  end
  g=0; lines=0
  do p over programs
    name=p[1]
    s=.stream~new(work"/"name".cs"); s~open("write replace"); s~arrayout(p[2]); s~close
    s=.stream~new(work"/"name".runtimeconfig.json"); s~open("write replace")
    if major=8 then s~lineout('{"runtimeOptions":{"tfm":"net8.0","rollForward":"LatestMajor","framework":{"name":"Microsoft.NETCore.App","version":"8.0.0"}}}')
    else s~lineout('{"runtimeOptions":{"tfm":"net'major'.0","framework":{"name":"Microsoft.NETCore.App","version":"'major'.0.0"}}}')
    s~close
    refs=""
    call SysFileTree ref"/*.dll","DLL","FO"
    do r=1 to dll.0; refs=refs '-r:"'dll.r'"'; end
    address system 'cd "'work'" && DOTNET_ROOT="'root'" "'root'/dotnet" "'csc'" -nologo -noconfig -nostdlib -optimize+' refs '-out:'name'.dll' name'.cs > 'name'.log 2>&1'
    if \SysFileExists(work"/"name".dll") then do; say "BROKEN: the C# compiler did not take" work"/"name".cs:" fileText(work"/"name".log")~left(600); exit 2; end
    address system 'cd "'work'" && DOTNET_ROOT="'root'" "'root'/dotnet" 'name'.dll > 'name'.out 2> 'name'.err < /dev/null'
    real=fileText(work"/"name".out")
    if real=="" then do; say "BROKEN: the runtime printed nothing for" name; exit 2; end
    r=.DotNetMachines~runProgram(fileText(work"/"name".dll"),,,100000000,,major)
    if r["status"]\=="RETURNED" then do; say "DIFFERENT:" name "did not finish on the chip:" r["status"] r["fault"]; g=g+1; end
    if r["output"]\==real then do
      mine=r["output"]~makearray; theirs=real~makearray
      do k=1 to max(mine~items,theirs~items)
        if mine[k]\==theirs[k] then do; say "DIFFERENT:" name "line" k": chip <"mine[k]"> runtime <"theirs[k]">"; leave; end
      end
      g=g+1
    end
    lines=lines+real~makearray~items
  end
  bad=bad+g
  say "L" count "random operations on delegates (seed" seed") and two programs," lines "lines: the chip and the runtime;" g "difference(s)"
end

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
::requires "CilMath.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::options digits 45
/* An argument for a function of Math: in the range where the function says something, often near an edge. */
::routine mathArgument
  use arg name,n,which
  f=52; bias=1023; if n=4 then do; f=23; bias=127; end
  big=bias-23
  one=bias*2**f
  pick=pick(1,10)
  select
    when wordpos(name,"Sin Cos Tan")>0 then do; lo=word("-8 -30" (-big) "60",pick(1,4)); hi=word("8 30" big big,pick(1,4)); if hi<lo then hi=lo+5; end
    when wordpos(name,"Asin Acos Atanh")>0 then do
      if pick<=2 then return pick(0,1)*2**(8*n-1)+one-pick(1,50)
      lo=word("-1 -10 -60",pick(1,3)); hi=-1
    end
    when wordpos(name,"Log Log2 Log10")>0 then do
      if pick<=2 then return one+pick(-60,60)
      if pick=3 then if name=="Log2" then return cilFloatFromRatio(.false,2**pick(0,100),2**pick(0,100),n); else return cilFloatFromInteger(10**pick(0,10),n)
      lo=word("-3" (-big) "0",pick(1,3)); hi=word("3" big "0",pick(1,3)); if hi<lo then hi=lo
      return mathFloat(n,lo,hi)//2**(8*n-1)
    end
    when name=="Acosh" then do
      if pick<=2 then return one+pick(1,60)
      return mathFloat(n,0,word("3" big,pick(1,2)))//2**(8*n-1)
    end
    when wordpos(name,"Exp Sinh Cosh")>0 then do; lo=word("-4 -40 5",pick(1,3)); hi=word("4 9 9",pick(1,3)); if hi<lo then hi=lo+4; end
    when name=="Pow" then do
      if which=1 then select
        when pick<=3 then return mathFloat(n,-3,3)//2**(8*n-1)
        when pick<=5 then return cilFloatFromRatio(pick(0,1)=1,pick(0,3000),word("1 2 4 16 64",pick(1,5)),n)
        when pick=6 then return cilFloatFromRatio(.false,pick(1,8192)**2,4**pick(0,6),n)
        when pick=7 then do; bits=27; if n=4 then bits=13; return cilFloatFromRatio(.false,2**(bits-1)+2*pick(0,2**(bits-2)-1)+1,2**pick(0,40),n); end
        when pick=8 then return one+pick(-1000,1000)
        otherwise return mathFloat(n,-big,big)//2**(8*n-1)
      end
      select
        when pick<=3 then return mathFloat(n,-4,6)
        when pick<=6 then return cilFloatFromRatio(pick(0,1)=1,pick(0,24),word("1 1 2 4",pick(1,4)),n)
        when pick=7 then return cilFloatFromInteger(2,n)
        when pick=8 then return mathFloat(n,10,50)
        otherwise return mathFloat(n,-8,3)
      end
    end
    otherwise
      if name=="Cbrt" then if pick<=2 then return cilFloatFromRatio(pick(0,1)=1,pick(0,200)**3,8**pick(0,3),n)
      lo=word("-4 -40" (-big),pick(1,3)); hi=word("4 6" big,pick(1,3)); if hi<lo then hi=lo+4
  end
  return mathFloat(n,lo,hi)
::routine mathFloat                          /* a float with a binary exponent from lo to hi, any sign, often with few bits */
  use arg n,lo,hi
  f=52; bias=1023; if n=4 then do; f=23; bias=127; end
  e=pick(lo,hi)+bias; e=max(0,min(e,2*bias))
  m=(pick(0,2**26-1)*2**26+pick(0,2**26-1))//2**f
  if pick(1,4)=1 then do; k=2**pick(1,f); m=m-m//k; end
  return pick(0,1)*2**(8*n-1)+e*2**f+m
/* A whole number from low to high.  Until 0.1-dev8 this was RANDOM of ooRexx with a seed, and a seed did not give the
   same run again: every routine of ooRexx starts a generator of its own.  This one keeps its state in .local. */
::routine pick
  use arg low,high
  x=(.local~witnessState*6364136223846793005+1442695040888963407)//18446744073709551616
  .local~witnessState=x
  return low+(x%4294967296)//(high-low+1)
/* A decimal for part H -> array(coefficient, negative, scale): often small, often at an edge. */
::routine decimalBits
  most=79228162514264337593543950335
  select case pick(1,10)
    when 1 then c=pick(0,1000)
    when 2 then c=pick(0,999999999)*pick(0,999999999)
    when 3 then c=(pick(0,2**30)*2**66+pick(0,2**30)*2**33+pick(0,2**30)*8+pick(0,7))//(most+1)
    when 4 then c=most-pick(0,20)
    when 5 then c=0
    when 6 then c=10**pick(0,28)
    when 7 then c=pick(1,9)
    when 8 then c=pick(0,2**30)*10+5
    when 9 then c=most%pick(1,1000)
    otherwise c=pick(1,100000)*10**pick(0,20)
  end
  scale=pick(0,28)
  if pick(1,3)=1 then scale=pick(0,4)
  return .array~of(c,pick(0,3)=0,scale)
::routine decimalLoad                        /* the instructions that make it: new decimal(lo, mid, hi, negative, scale) */
  use arg d
  a=.array~new
  do k=0 to 2
    w=(d[1]%2**(32*k))//2**32
    if w>=2**31 then w=w-2**32
    a~append("ldc.i4" w)
  end
  a~append("ldc.i4."d[2]); a~append("ldc.i4.s" d[3])
  a~append("newobj instance void [mscorlib]System.Decimal::.ctor(int32, int32, int32, bool, uint8)")
  return a
/* Ticks of a date for part I: often in this century, sometimes anywhere, sometimes at an end. */
::routine dateTicks
  last=3155378975999999999
  select case pick(1,8)
    when 1 then return pick(0,1000000)*pick(0,1000000)
    when 2 then return last-pick(0,1000000)*pick(0,100000)
    when 3 then return (pick(0,2**30)*2**32+pick(0,2**30)*4)//(last+1)
    when 4 then return (pick(693595,767010))*864000000000
    otherwise return pick(693595,767010)*864000000000+pick(0,86399)*10000000+pick(0,9999999)*pick(0,1)
  end
::routine long                               /* a whole number as the int64 with the same 64 bits: what a C# literal with L can say */
  use arg v
  numeric digits 30
  v=v//18446744073709551616; if v<0 then v=v+18446744073709551616
  if v>=9223372036854775808 then v=v-18446744073709551616
  return v
::routine randomText                         /* of a small alphabet, so that a needle is found often */
  use arg length
  out=""
  do length; out=out||"ab,. -B"~substr(pick(1,7),1); end
  return out
::routine floatOperand                       /* the bits as ilasm reads them: (18 2D 44 54 FB 21 09 40), the lowest byte first */
  use arg v,n
  h=v~d2x(2*n); t=""
  do k=n to 1 by -1; t=t h~substr(2*k-1,2); end
  return "("t~strip")"
::routine floatBits                          /* a float of n bytes that is often a special one, or near another */
  use arg n
  f=52; top=2047; if n=4 then do; f=23; top=255; end
  sign=pick(0,1)*2**(8*n-1)
  select case pick(1,9)
    when 1 then return sign                                        /* a zero */
    when 2 then return sign+top*2**f                               /* an infinity */
    when 3 then return sign+top*2**f+2**(f-1)+pick(0,1000)       /* a NaN */
    when 4 then return sign+pick(1,1000)                         /* a denormal */
    when 5 then return cilFloatFromInteger(pick(-1000,1000),n)
    when 6 then return .CilFloat~binary("DIV",cilFloatFromInteger(pick(-100000,100000),n),cilFloatFromInteger(10**pick(0,6),n),n)
    when 7 then return sign+pick(top%2-60,top%2+60)*2**f+pick(0,2**20-1)*2**(f-20)       /* near 1, few bits */
    otherwise
      v=0
      do f%16+1; v=v*65536+pick(0,65535); end
      return sign+pick(0,top)*2**f+v//2**f                       /* any bits at all */
  end
::routine number                             /* a number that is often near an edge */
  use arg wide
  bits=32; if wide then bits=64
  edge=2**(bits-1)
  select case pick(1,8)
    when 1 then return pick(-3,3)
    when 2 then return edge-1-pick(0,2)
    when 3 then return -edge+pick(0,2)
    when 4 then return pick(-100000,100000)
    otherwise
      v=pick(0,999999999)*pick(0,999999999)*pick(1,999999999)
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
      if wordpos(i~operandKind,"method field type string token")>0 then do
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
