/* test_cil.rex - what the .NET flavour must run, refuse and take back.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * A program is written on one line, " / " between its lines.  body() puts instructions in a method Main that returns int32. */
signal on syntax name broken
.local~passed=0; .local~failed=0
nl="0A"x

/* ---- the published set ---- */
set=.DotNetMachines~publishedSet
call ok "219 instructions are published", set~instructions~items=219
one=0; two=0
do p over set~instructions
  parse value p~forms[1]~encoding with code ":" .
  if code~words=1 then one=one+1; else two=two+1
end
call ok "191 with one byte, 28 behind FE ("one","two")", one=191 & two=28
/* every instruction: what the assembler writes, the chip reads again as the same instruction */
cpu=.DotNetMachines~newCpu; wrong=""
asm=.DotNetMachines~newAssembler(cpu); n=0
do p over set~instructions
  k=p~forms[1]~operandText
  select
    when k=="" then o=""
    when k~left(6)=="target" then o="3"
    when k=="switch" then o="(1, 2, 3)"
    when k~pos("float32")>0 then o="(00 00 80 3F)"
    when k~pos("float64")>0 then o="(18 2D 44 54 FB 21 09 40)"
    when k~pos(":")>0 then o="5"
    when k=="string" then o='"text"'
    when k=="method" then o="void [mscorlib]System.Console::WriteLine()"
    when k=="type" then o="int32"
    when k=="field" then o="int32 Program::count"
    otherwise o="-"
  end
  if o=="-" then iterate                        /* calli and ldtoken: the assembler does not write their operand yet */
  n=n+1
  signal on syntax name notAssembled
  prog=asm~assemble(.array~of(".class Program {",".field int32 count",".method static void Main() cil managed {",".entrypoint",p~mnemonic o,"}","}"))
  signal on syntax name broken
  bytes=prog~segments[1]~data
  mem2=.PagedMemory~new; c2=.DotNetMachines~newCpu; x=.AsmMachine~new(c2,mem2,.DotNetMachines~newEnvironment(c2))
  mem2~map(8192,bytes~length,"rx","code"); mem2~poke(8192,bytes)
  i=c2~decode(8192)
  if i~mnemonic\==p~mnemonic | i~length\=bytes~length then wrong=wrong p~mnemonic
end
call ok "every instruction is written and read again as itself ("n" of 219)" wrong, wrong=="" & n=217

/* ---- answers ---- */
here=.context~package~name; here=here~left(here~lastPos("/"))
do c over cases(here"answers.txt")
  call gives c[3],c[1],c[2]
end
/* through a managed pointer */
call gives "unaligned. 1 / volatile. / ldloca.s 0 / pop / ldc.i4.1 / ret",0,"int32 a",,"BAD_PREFIX"
/* arrays */

/* ---- programs with more than one method ---- */
fact=".class Program { / .method static int64 Fact(int32 n) cil managed { / .maxstack 3 / ldarg.0 / ldc.i4.1 / bgt.s more / ldc.i4.1 / conv.i8 / ret / more: ldarg.0 / conv.i8 / ldarg.0 / ldc.i4.1 / sub / call int64 Program::Fact(int32) / mul / ret / } / .method static int32 Main() cil managed { / .entrypoint / ldc.i4.s 20 / call int64 Program::Fact(int32) / call void [mscorlib]System.Console::WriteLine(int64) / ldc.i4.0 / ret / } / }"
m=built(fact); call ok "20! through a method that calls itself" m~environment~output, m~run=="RETURNED" & m~environment~output=="2432902008176640000"nl
byref=".method static void Twice(int32& p) cil managed { / ldarg.0 / ldarg.0 / ldind.i4 / ldc.i4.2 / mul / stind.i4 / ret / } / .method static int32 Main() cil managed { / .entrypoint / .locals init (int32 a) / ldc.i4.s 21 / stloc.0 / ldloca.s a / call void Twice(int32&) / ldloc.0 / ret / }"
m=built(byref); call ok "a method changes a local variable of its caller through a pointer", m~run=="RETURNED" & m~cpu~resultValue=42
dangle=".method static int32& Bad() cil managed { / .locals init (int32 a) / ldloca.s a / ret / } / .method static int32 Main() cil managed { / .entrypoint / call int32& Bad() / ldind.i4 / ret / }"
m=built(dangle); m~run; call ok "a pointer to a local variable of a method that has returned is refused" m~fault, m~status=="REFUSED" & m~fault~code=="DANGLING_POINTER"
deep=".method static int32 Down(int32 n) cil managed { / ldarg.0 / brtrue.s more / ldc.i4.7 / ret / more: ldarg.0 / ldc.i4.1 / sub / TAIL call int32 Down(int32) / ret / } / .method static int32 Main() cil managed { / .entrypoint / ldc.i4 200 / call int32 Down(int32) / ret / }"
m=built(deep~changestr("TAIL ","")); m~cpu~frameLimit=50; m~run
call ok "more methods running than the limit is System.StackOverflowException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.StackOverflowException")>0
m=built(deep~changestr("TAIL","tail. /")); m~cpu~frameLimit=50
call ok "with tail. the frame of the caller goes first: 200 calls with a limit of 50", m~run=="RETURNED" & m~cpu~resultValue=7 & m~cpu~frames~items=0
m=built(".method static int32 Main() cil managed { / .entrypoint / ldc.i4.1 / tail. / call int32 Main() / ldc.i4.1 / add / ret / }"); m~run
call ok "tail. call that is not followed by ret is refused" m~fault, m~status=="REFUSED" & m~fault~code=="BAD_PREFIX"

/* ---- classes and objects (dev4) ---- */
cls=".class A { / .field int32 n / .field static int32 made / .method instance void .ctor(int32 n) cil managed { / ldarg.0 / call instance void [mscorlib]System.Object::.ctor() / ldarg.0 / ldarg.1 / stfld int32 A::n / ldsfld int32 A::made / ldc.i4.1 / add / stsfld int32 A::made / ret / } / .method virtual newslot instance int32 F() cil managed { / ldarg.0 / ldfld int32 A::n / ret / } / .method virtual newslot instance int32 G() cil managed { / ldc.i4.1 / ret / } / } / .class B extends A { / .method instance void .ctor(int32 n) cil managed { / ldarg.0 / ldarg.1 / call instance void A::.ctor(int32) / ret / } / .method virtual instance int32 F() cil managed { / ldarg.0 / ldfld int32 A::n / ldc.i4.s 100 / add / ret / } / .method virtual newslot instance int32 G() cil managed { / ldc.i4.2 / ret / } / } / .method static int32 Main() cil managed { / .entrypoint / .locals init (class A a) / BODY / }"
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void B::.ctor(int32) / stloc.0 / ldloc.0 / callvirt instance int32 A::F() / ret")); m~run
call ok "callvirt takes the method of the class of the object: B::F through A::F" m~fault, m~status=="RETURNED" & m~cpu~resultValue=107
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void B::.ctor(int32) / call instance int32 A::F() / ret")); m~run
call ok "call takes the method that is named: A::F on a B", m~status=="RETURNED" & m~cpu~resultValue=7
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void B::.ctor(int32) / callvirt instance int32 A::G() / ret")); m~run
call ok "a method that says newslot does not take the place of the one above it: A::G on a B is 1", m~status=="RETURNED" & m~cpu~resultValue=1
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void B::.ctor(int32) / pop / ldc.i4.8 / newobj instance void A::.ctor(int32) / pop / ldsfld int32 A::made / ret")); m~run
call ok "a static field counts the objects of the class and of the class below it", m~status=="RETURNED" & m~cpu~resultValue=2
m=built(cls~changestr("BODY","ldloc.0 / ldfld int32 A::n / ret")); m~run
call ok "a field of null is System.NullReferenceException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.NullReferenceException")>0
m=built(cls~changestr("BODY","ldloc.0 / callvirt instance int32 A::F() / ret")); m~run
call ok "callvirt on null is System.NullReferenceException", m~status=="REFUSED" & m~fault~message~pos("System.NullReferenceException")>0
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void A::.ctor(int32) / castclass B / pop / ldc.i4.0 / ret")); m~run
call ok "castclass of an A to B is System.InvalidCastException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.InvalidCastException")>0
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void B::.ctor(int32) / isinst A / ldnull / cgt.un / ldc.i4.7 / newobj instance void A::.ctor(int32) / isinst B / ldnull / cgt.un / ldc.i4.s 10 / mul / add / ret")); m~run
call ok "isinst: a B is an A, an A is no B", m~status=="RETURNED" & m~cpu~resultValue=1
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void A::.ctor(int32) / stloc.0 / ldloc.0 / ldflda int32 A::n / ldc.i4.s 55 / stind.i4 / ldloc.0 / ldfld int32 A::n / ret")); m~run
call ok "a pointer to a field: a store through it is a store in the object", m~status=="RETURNED" & m~cpu~resultValue=55
m=built(cls~changestr("BODY","ldc.i4.7 / newobj instance void A::.ctor(int32) / stloc.0 / ldloc.0 / ldc.i4.s 99 / stfld int32 A::n / ldloc.0 / ldfld int32 A::n / ret"))
do 12; m~step; end; call ok "newobj ran the constructor: the object has its field", m~cpu~heap~count=1 & m~cpu~heap~field(1,"A::n","int32")~v=7 & m~cpu~heap~static("A::made","int32")~v=1
do 4; m~step; end; call ok "stfld changes it", m~cpu~heap~field(1,"A::n","int32")~v=99
m~back; call ok "and a step back gives the old value", m~cpu~heap~field(1,"A::n","int32")~v=7
m~goTo(0); call ok "back to the start: no object, the static field is zero again", m~cpu~heap~count=0 & m~cpu~heap~static("A::made","int32")~v=0 & m~cpu~frames~items=1
m~run; call ok "and the run from there is the same", m~status=="RETURNED" & m~cpu~resultValue=99
ini='.class C { / .field static int32 v / .method static void .cctor() cil managed { / ldc.i4.s 41 / stsfld int32 C::v / ldstr "init " / call void [mscorlib]System.Console::Write(string) / ret / } / .method static int32 Get() cil managed { / ldsfld int32 C::v / ldc.i4.1 / add / ret / } / } / .method static int32 Main() cil managed { / .entrypoint / ldstr "main " / call void [mscorlib]System.Console::Write(string) / call int32 C::Get() / call int32 C::Get() / pop / ret / }'
m=built(ini); m~run
call ok "the initializer of a class runs once, before its first use and not before:" m~environment~output, m~status=="RETURNED" & m~cpu~resultValue=42 & m~environment~output=="main init "
ts='.class T { / .method instance void .ctor() cil managed { / ldarg.0 / call instance void [mscorlib]System.Object::.ctor() / ret / } / .method virtual instance string ToString() cil managed { / ldstr "I am T" / ret / } / } / .class U { / .method instance void .ctor() cil managed { / ldarg.0 / call instance void [mscorlib]System.Object::.ctor() / ret / } / } / .method static int32 Main() cil managed { / .entrypoint / ldstr "<" / newobj instance void T::.ctor() / ldstr ">" / call string [mscorlib]System.String::Concat(object, object, object) / call void [mscorlib]System.Console::WriteLine(string) / newobj instance void U::.ctor() / call void [mscorlib]System.Console::WriteLine(object) / ldc.i4.s 12 / box int32 / callvirt instance string [mscorlib]System.Object::ToString() / call void [mscorlib]System.Console::WriteLine(string) / ldc.i4.0 / ret / }'
m=built(ts); m~run
call ok "an object of the program is asked for its ToString where the surroundings make a text of it:" m~environment~output~changestr(nl,"|"), m~status=="RETURNED" & m~environment~output=="<I am T>"nl"U"nl"12"nl
m=built(ts); snaps=.array~new
do 14; snaps~append(snapshot(m)); m~step; end
same=.true
do k=14 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "the call that waited for ToString, taken back step by step: every state is what it was", same & m~cpu~at("PENDING")==.nil

/* ---- exceptions (dev5) ---- */
ex='.method static int32 Risky(int32 d) cil managed { / .locals init (int32 r) / .try / { / .try / { / ldc.i4.s 100 / ldarg.0 / div / stloc.0 / leave.s done / } / catch [mscorlib]System.DivideByZeroException / { / pop / ldc.i4.m1 / stloc.0 / leave.s done / } / } / finally / { / ldstr "f" / call void [mscorlib]System.Console::Write(string) / endfinally / } / done: ldloc.0 / ret / } / .method static int32 Main() cil managed { / .entrypoint / BODY / }'
m=built(ex~changestr("BODY","ldc.i4.5 / call int32 Risky(int32) / ret")); m~run
call ok "no exception: the try block is left by leave, and the finally block runs on the way", m~status=="RETURNED" & m~cpu~resultValue=20 & m~environment~output=="f"
m=built(ex~changestr("BODY","ldc.i4.0 / call int32 Risky(int32) / ret")); m~run
call ok "division by zero: the catch takes it, then the finally block runs" m~fault, m~status=="RETURNED" & m~cpu~resultValue=-1 & m~environment~output=="f"
call ok "nothing is left over when the handler is done", m~cpu~at("HANDLING")==.nil & m~cpu~at("FIN")==.nil & m~cpu~at("UNWIND")==.nil & m~cpu~heap~count=2
m=built(ex~changestr("BODY","ldc.i4.0 / call int32 Risky(int32) / ret")); snaps=.array~new
do while m~status=="READY"; snaps~append(snapshot(m) (m~cpu~at("HANDLING")==.nil) (m~cpu~at("FIN")==.nil)); m~step; end
n=snaps~items; same=.true
do k=n to 1 by -1; m~back; if snapshot(m) (m~cpu~at("HANDLING")==.nil) (m~cpu~at("FIN")==.nil)\==snaps[k] then same=.false; end
call ok "the throw, the catch and the finally block taken back step by step ("n" steps): every state is what it was", same & m~steps=0 & m~cpu~heap~count=0
do 5; m~step; end
call ok "the step that throws lands in the handler with the exception on the stack", m~cpu~at("SP")=1 & m~cpu~heap~describe(m~cpu~stackValues[1]~v)=="an object of System.DivideByZeroException" & m~cpu~at("HANDLING")~items=1
m~back; call ok "one step back: the division has not happened, no exception exists", m~cpu~at("SP")=2 & m~cpu~heap~count=0 & m~cpu~at("HANDLING")==.nil
up='.method static void Low() cil managed { / .try / { / ldstr "low" / newobj instance void [mscorlib]System.InvalidOperationException::.ctor(string) / throw / } / finally / { / ldstr "1" / call void [mscorlib]System.Console::Write(string) / endfinally / } / } / .method static void Mid() cil managed { / .try / { / call void Low() / leave.s e / } / fault / { / ldstr "2" / call void [mscorlib]System.Console::Write(string) / endfinally / } / e: ret / } / .method static int32 Main() cil managed { / .entrypoint / .try / { / call void Mid() / leave.s e / } / catch CATCH / { / callvirt instance string [mscorlib]System.Exception::get_Message() / call void [mscorlib]System.Console::Write(string) / leave.s e / } / e: ldc.i4.7 / ret / }'
m=built(up~changestr("CATCH","[mscorlib]System.Exception")); m~run
call ok "an exception goes up through two methods: their finally and fault blocks run, the innermost first, then the handler:" m~environment~output, m~status=="RETURNED" & m~environment~output=="12low" & m~cpu~frames~items=0
m=built(up~changestr("CATCH","[mscorlib]System.ArgumentException")); m~run
call ok "a handler for another class does not take it: it is unhandled, and no finally block has run" m~fault, m~status=="REFUSED" & m~fault~code=="UNHANDLED_EXCEPTION" & m~fault~message~pos("System.InvalidOperationException: low")>0 & m~environment~output==""
m=built(up~changestr("CATCH","[mscorlib]System.SystemException")); m~run
call ok "a handler for a class it comes from takes it", m~status=="RETURNED" & m~environment~output=="12low"

/* ---- the surroundings ---- */
m=built(main('ldstr "a\tb" / call void [mscorlib]System.Console::Write(string) / ldc.i4 -5 / call void [System.Console]System.Console::WriteLine(int32) / ldc.i4 -5 / call void [mscorlib]System.Console::WriteLine(uint32) / ldc.i4.1 / call void [mscorlib]System.Console::WriteLine(bool) / ldc.i4 0x20AC / call void [mscorlib]System.Console::WriteLine(char) / call void [mscorlib]System.Console::WriteLine() / ldc.i4.0 / ret'))
call ok "the console writes text, numbers, bool and char", m~run=="RETURNED" & m~environment~output=="a"||"09"x||"b-5"nl"4294967291"nl"True"nl||"E282AC"x||nl||nl
m=built(main('call string [mscorlib]System.Console::ReadLine() / call int32 [mscorlib]System.Int32::Parse(string) / call string [mscorlib]System.Console::ReadLine() / callvirt instance int32 [mscorlib]System.String::get_Length() / add / ret'),"40"nl"h"||"C3A9"x||nl)
call ok "ReadLine, Int32.Parse and the Length of a text in UTF-16 units", m~run=="RETURNED" & m~cpu~resultValue=42
m=built(main('ldstr "ab" / ldstr "cd" / call string [mscorlib]System.String::Concat(string, string) / call void [mscorlib]System.Console::WriteLine(string) / ldc.i4.0 / ret'))
call ok "String.Concat", m~run=="RETURNED" & m~environment~output=="abcd"nl
m=built(main('ldnull / callvirt instance int32 [mscorlib]System.String::get_Length() / ret')); m~run
call ok "callvirt on null is System.NullReferenceException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.NullReferenceException")>0
m=built(main('ldc.i4.3 / call void [mscorlib]System.Environment::Exit(int32) / ldc.i4.0 / ret'))
call ok "Environment.Exit ends the process", m~run=="EXITED" & m~environment~exitCode=3
m=built(main('ldc.r8 2.0 / ldc.r8 0.5 / call float64 [mscorlib]System.Math::IEEERemainder(float64, float64) / pop / ldc.i4.0 / ret')); m~run
call ok "a method of the base library that is not there is refused by its name" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~message~pos("System.Math::IEEERemainder(float64,float64)")>0 & m~fault~hint~pos("Sqrt")>0
m=built(main('ldstr "x" / call string [mscorlib]System.String::Intern(string) / pop / ldc.i4.0 / ret')); m~run
call ok "and so is one that nothing here knows" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~message~pos("System.String::Intern(string)")>0

/* ---- refused while it runs ---- */
do c over cases(here"exceptions.txt")
  call stops c[3],"UNHANDLED_EXCEPTION",c[1],c[2]
end
/* a shift by the width or more: the standard leaves it open, the runtime takes the amount modulo the width (dev8; the lines are in answers.txt too) */
call gives "ldc.i4.1 / ldc.i4.s 32 / shl / ret",1
call gives "ldc.i4.1 / ldc.i4.m1 / shr / ret",0
call gives "ldc.i4.8 / ldc.i4.s 33 / shr / ret",4
call stops "add / ret","STACK_UNDERFLOW"
call stops "ldc.i4.1 / ldc.i4.1 / ldc.i4.1 / pop / pop / ret","STACK_OVERFLOW",".maxstack 2",,2
call stops "ldc.i4.1 / ldc.i4.2 / ret","BAD_RETURN"
call stops "ldloc.0 / ret","UNINITIALISED","never given a value","int32 a",,.false
call stops "ldloc.1 / ret","BAD_VARIABLE_NUMBER",,"int32 a"
call stops "ldc.i4.1 / conv.i8 / ldc.i4.1 / add / ret","BAD_STACK_TYPES","int64 meets only int64"
call stops "ldnull / ldc.i4.1 / add / ret","BAD_STACK_TYPES"
call stops "ldnull / stloc.0 / ldc.i4.0 / ret","BAD_STACK_TYPES","local variable 0 (a)","int32 a"
call stops "ldc.i8 5 / stloc.0 / ldc.i4.0 / ret","BAD_STACK_TYPES",,"int32 a"
call stops "ldc.i4.1 / ldc.i4.1 / br.s 1 / ldc.i4 7 / ret","BAD_BRANCH","middle of an instruction"
call stops "ldc.i4.1 / br 4000 / ret","BAD_BRANCH","would leave"
call stops "ldc.r8 1.5 / ldc.i4.1 / add / pop / ldc.i4.0 / ret","BAD_STACK_TYPES","a float meets only a float"
call stops "ldc.r8 1.5 / brtrue.s x / x: ldc.i4.0 / ret","BAD_STACK_TYPES","tests a float"
call stops "ldc.r8 1.5 / ldc.r8 2.5 / and / pop / ldc.i4.0 / ret","BAD_STACK_TYPES","is for integers"
/* a cast of a float that does not fit: what the .NET runtime it is run as gives (dev8).  Source is run as .NET 8. */
call gives "ldc.r8 3e9 / conv.i4 / ret",-2147483648
call gives "ldc.r8 -1.0 / conv.u4 / ret",-1
call gives "ldc.r8 0.0 / ldc.r8 0.0 / div / conv.i4 / ret",-2147483648
do pair over .array~of(.array~of(8,-2147483648,44,"net8-x64"),.array~of(9,2147483647,44,"net9"),.array~of(10,2147483647,44,"net10"),.array~of(11,2147483647,255,"net11"))
  m=built(main("ldc.r8 3e9 / conv.i4 / ret")); m~program~runtime=pair[1]; m~run; big=m~cpu~resultValue
  m=built(main("ldc.r8 300.7 / conv.u1 / ret")); m~program~runtime=pair[1]; m~run; small=m~cpu~resultValue
  m=built(main("ldc.r8 0.0 / ldc.r8 0.0 / div / conv.u8 / conv.i4 / ret")); m~program~runtime=pair[1]; m~run
  call ok "run as .NET" pair[1] "("m~program~personality"): (int)3e9 is" big", (byte)300.7 is" small", (ulong)NaN is" m~cpu~resultValue, big=pair[2] & small=pair[3] & m~cpu~resultValue=0 & m~program~personality==pair[4]
end
.DotNetMachines~runtime=11
m=built(main("ldc.r8 3e9 / conv.i4 / ret")); m~run
.DotNetMachines~runtime=.nil
m2=built(main("ldc.r8 3e9 / conv.i4 / ret")); m2~run
call ok ".DotNetMachines~runtime = 11 runs every program as .NET 11; put back to .nil, source is .NET 8 again", m~cpu~resultValue=2147483647 & m2~cpu~resultValue=-2147483648
call stops "ldc.r8 3e9 / conv.ovf.i4 / ret","UNHANDLED_EXCEPTION","System.OverflowException"
call stops "ldnull / throw","UNHANDLED_EXCEPTION","System.NullReferenceException"
call stops "ldc.i4.1 / box int32 / throw","NOT_MODELLED","no System.Exception"
call stops "rethrow","BAD_RETHROW"
call stops "endfinally","BAD_ENDFINALLY"
call stops "ldc.i4.0 / endfilter","BAD_ENDFILTER"
call stops "newobj instance void [mscorlib]System.Random::.ctor() / pop / ldc.i4.0 / ret","NOT_MODELLED","System.Random::.ctor()"
call stops "ldc.i4.1 / box float64 / pop / ldc.i4.0 / ret","BAD_STACK_TYPES","boxes int32 as float64"
call gives "ldc.i4.7 / box int32 / unbox int32 / ldind.i4 / ret",7
call stops "volatile. / ldc.i4.1 / ret","BAD_PREFIX","volatile."
call stops "volatile. / volatile. / ldc.i4.1 / ret","BAD_PREFIX","twice"
call stops "ldloca.s 0 / ldind.i2 / ret","BAD_POINTER_TYPE",,"int32 a"
call stops "ldloca.s 0 / ldind.i / ret","BAD_POINTER_TYPE",,"int64 a"
call stops "ldc.i4.1 / ldind.i4 / ret","BAD_STACK_TYPES"
call stops "ldc.i4.1 / conv.i / ldind.i4 / ret","NOT_MODELLED","unmanaged pointer"
call stops "ldc.i4.3 / newarr int32 / ldc.i4.0 / ldelem.i2 / ret","BAD_ARRAY_TYPE"
call stops "ldc.i4.3 / newarr int32 / ldc.i4.0 / ldnull / stelem.i4 / ldc.i4.0 / ret","BAD_STACK_TYPES"
call stops 'ldstr "x" / ldc.i4.0 / ldelem.i4 / ret',"BAD_STACK_TYPES","needs an array"
call stops "ldc.i4.3 / newarr float64 / ldc.i4.0 / ldelem.r4 / pop / ldc.i4.0 / ret","BAD_ARRAY_TYPE","an array of float64"
call stops "again: br.s again","ENDLESS_LOOP"
call stops "ldc.i4.1","FELL_OFF_METHOD"
m=built(".method static int32 A() cil managed { / .entrypoint / ldc.i4.1 / } / .method static int32 B() cil managed { / ldc.i4.2 / ret / }"); m~run
call ok "a method without ret does not run on into the method behind it" m~fault, m~status=="REFUSED" & m~fault~code=="FELL_OFF_METHOD"
m=built(main("ldc.i4.1 / ldc.i4.0 / div / ret")); m~run
call ok "a refusal names the line, the method and the place:" m~fault~line m~where(m~fault~address), m~fault~line=7 & m~fault~source=="div" & m~where(m~fault~address)~pos("Main+2")>0

/* ---- refused on paper ---- */
call no main("ldc.i4.1 / addd / ret"),"UNKNOWN_INSTRUCTION",6,"add"
call no main("br.s nowhere / ret"),"UNKNOWN_LABEL",5
call no main("ldloc x / ret"),"UNKNOWN_VARIABLE",5
call no main("ldc.i4.s 200 / ret"),"OPERAND_RANGE",5
call no main("ldc.i4 / ret"),"BAD_OPERAND",5
call no main("ret 5"),"BAD_OPERAND",5
call no main("ldc.r8 3 / pop / ldc.i4.0 / ret"),"BAD_OPERAND",5,"a point or an exponent"
call no main("ldc.r4 abc / pop / ldc.i4.0 / ret"),"BAD_OPERAND",5,"bytes"
call no main("call int32 Other(int32) / ret"),"UNKNOWN_METHOD",5
call no main('ldstr "open / ret'),"BAD_OPERAND",5
call no main(".try / { / ret"),"BAD_SOURCE",0
call no main("catch [mscorlib]System.Exception / { / pop / leave.s e / } / e: ldc.i4.0 / ret"),"BAD_SOURCE",9,"no .try block"
call no main(".try a to b catch [mscorlib]System.Exception handler c to d / ret"),"NOT_MODELLED",5,"labels"
call no main("filter / ret"),"NOT_MODELLED",5
call no ".method static void Main() cil managed { / ret / }","NO_ENTRY_POINT",0
call no ".method static void A() cil managed { / .entrypoint / ret / } / .method static void A() cil managed { / ret / }","DUPLICATE_METHOD",5
call no ".method static void A() cil managed { / .entrypoint / ret","BAD_SOURCE",0
far="br.s far"; do 130; far=far "/ nop"; end
call no main(far "/ far: ldc.i4.0 / ret"),"BRANCH_TOO_FAR",5,"Use br"
call no main("x: nop / x: ldc.i4.0 / ret"),"DUPLICATE_LABEL",6

/* ---- the source as ilasm writes it ---- */
il=.array~of(".assembly extern mscorlib","{","  .publickeytoken = (B7 7A 5C 56 19 34 E0 89 )","  .ver 4:0:0:0","}",".assembly demo","{","  .hash algorithm 0x00008004","  .ver 0:0:0:0","}",".module demo.exe","// MVID: {00000000-0000-0000-0000-000000000000}",".imagebase 0x00400000",".namespace Demo","{","  .class private auto ansi beforefieldinit Program","         extends [mscorlib]System.Object","  {","    .method private hidebysig static int32  Add(int32 a,","                                              int32 b) cil managed","    {","      // Code size       4 (0x4)","      .maxstack  8","      IL_0000:  ldarg.0","      IL_0001:  ldarg.1","      IL_0002:  add","      IL_0003:  ret","    } // end of method Program::Add","    .method private hidebysig static void  Main(string[] args) cil managed","    {","      .entrypoint","      .maxstack  2","      .locals init ([0] int32 V_0,","               [1] int32 total)","      IL_0000:  ldc.i4.s   40","      IL_0002:  ldc.i4.2","      IL_0003:  call       int32 Demo.Program::Add(int32,","                                                    int32)","      IL_0008:  stloc.1","      IL_0009:  ldloc      total","      IL_000d:  call       void [mscorlib]System.Console::WriteLine(int32)","      IL_0012:  ret","    } /* end of","         method Program::Main */","  } // end of class Demo.Program","}")
m=.DotNetMachines~build(il)
call ok "source in the layout of ildasm: blocks, a namespace, statements over several lines, comments" m~environment~output, m~run=="RETURNED" & m~environment~output=="42"nl
call ok "a place is named by its method", m~where(m~program~entry+3)~pos("Demo.Program::Main+3")>0
i=m~cpu~instructionAt(m~program~entry+3)
call ok "an instruction is shown as ilasm writes it:" i~text, i~text=="call Demo.Program::Add(int32,int32)"

/* ---- taken back ---- */
m=built(fact); snaps=.array~new
do 60; snaps~append(snapshot(m)); m~step; end
same=.true
do k=60 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "60 steps into a method that calls itself, and back: every state is what it was", same & m~steps=0
do 60; m~forward; end
m~run
call ok "forward again from the tape, and on to the end", m~status=="RETURNED" & m~environment~output=="2432902008176640000"nl
m=built(main('ldstr "one" / call void [mscorlib]System.Console::WriteLine(string) / ldstr "two" / call void [mscorlib]System.Console::WriteLine(string) / ldc.i4.0 / ret'))
m~step; call ok "ldstr makes an object", m~cpu~heap~count=1 & m~cpu~heap~describe(1)=='"one"'
m~step; call ok "the call writes it", m~environment~output=="one"nl
m~back; m~back
call ok "back over the call and over ldstr: nothing was written and no object exists", m~environment~output=="" & m~cpu~heap~count=0 & m~cpu~at("SP")=0
m~run; call ok "and the run is the same after it", m~environment~output=="one"nl"two"nl & m~cpu~heap~count=2
m=built(main("ldc.i4.3 / newarr int32 / stloc.0 / ldloc.0 / ldc.i4.1 / ldc.i4.s 9 / stelem.i4 / ldloc.0 / ldc.i4.1 / ldelem.i4 / ret","int32[] a"))
do 7; m~step; end
call ok "an element of an array is stored", m~cpu~heap~element(1,1)~v=9
m~back; call ok "and taken back", m~cpu~heap~element(1,1)~v=0
m=built(main("ldloca.s 0 / volatile. / ldind.i4 / ret","int32 a"))
m~step; m~step; call ok "a prefix waits for its instruction", m~cpu~at("PREFIX")=="volatile."
m~step; call ok "and is gone when the instruction has run", m~cpu~at("PREFIX")==.nil
m~back; call ok "a step back makes it wait again", m~cpu~at("PREFIX")=="volatile."
m~back; call ok "and a second step back takes the prefix itself away", m~cpu~at("PREFIX")==.nil & m~cpu~at("SP")=1
m=built(main("ldc.i4.1 / ldc.i4.0 / div / ret")); m~run; before=snapshot(m)
call ok "an instruction that is refused has changed nothing", m~cpu~at("SP")=2 & m~steps=2
m=built(byref); m~run(10)
call ok "a store through a pointer is on the tape as a change of the caller's local variable", m~cpu~at("L.1.0")~v=42
m~back; call ok "and goes back", m~cpu~at("L.1.0")~v=21
m=built(fact); r1=m~sprint; o1=m~environment~output
call ok "a sprint without the tape gives the same output as the steps", r1=="RETURNED" & o1=="2432902008176640000"nl

/* ---- structs (dev6) ---- */
here=.context~package~name; here=here~left(here~lastPos("/"))
m=.DotNetMachines~load(here"../examples/points.il"); m~run(100000)
s=.stream~new(here"points.expected"); want=s~charin(1,s~chars); s~close
call ok "points.il: structs by value, by pointer, in arrays, in a struct, in a box, by an interface: what the .NET runtime printed for the file ilasm made of it" m~fault, m~status=="RETURNED" & m~environment~output==want & want~length>50
P=".class Point extends [mscorlib]System.ValueType { / .field public int32 X / .field public int32 Y / .method public instance void Set(int32 v) cil managed { / ldarg.0 / ldarg.1 / stfld int32 Point::X / ret / } / } / .class Pair extends [mscorlib]System.ValueType { / .field public valuetype Point A / .field public int64 N / } /"
call givesWith P,"ldloca.s 0 / ldc.i4.7 / stfld int32 Point::X / ldloc.0 / stloc.1 / ldloca.s 1 / ldc.i4.1 / stfld int32 Point::X / ldloc.0 / ldfld int32 Point::X / ldc.i4.s 10 / mul / ldloc.1 / ldfld int32 Point::X / add / ret",71,"valuetype Point a, valuetype Point b"
call givesWith P,"ldloc.0 / ldfld int32 Point::Y / ret",0,"valuetype Point a"
call givesWith P,"ldloca.s 0 / ldflda valuetype Point Pair::A / ldflda int32 Point::Y / ldc.i4.5 / stind.i4 / ldloca.s 0 / ldflda valuetype Point Pair::A / ldc.i4.3 / call instance void Point::Set(int32) / ldloc.0 / ldfld valuetype Point Pair::A / stloc.1 / ldloca.s 1 / ldfld int32 Point::X / ldloc.1 / ldfld int32 Point::Y / add / ret",8,"valuetype Pair p, valuetype Point q"
call givesWith P,"ldloca.s 0 / ldc.i4.4 / stfld int32 Point::X / ldloca.s 0 / initobj Point / ldloc.0 / ldfld int32 Point::X / ret",0,"valuetype Point a"
call givesWith P,"ldc.i4.2 / newarr Point / stloc.1 / ldloc.1 / ldc.i4.1 / ldelema Point / ldc.i4.6 / stfld int32 Point::X / ldloc.1 / ldc.i4.1 / ldelem Point / stloc.0 / ldloc.1 / ldc.i4.1 / ldelema Point / ldc.i4.0 / stfld int32 Point::X / ldloc.0 / ldfld int32 Point::X / ret",6,"valuetype Point a, valuetype Point[] many"
call givesWith P,"ldloca.s 0 / ldc.i4.8 / stfld int32 Point::X / ldloc.0 / box Point / stloc.1 / ldloca.s 0 / ldc.i4.1 / stfld int32 Point::X / ldloc.1 / unbox.any Point / stloc.0 / ldloc.0 / ldfld int32 Point::X / ret",8,"valuetype Point a, object o"
Q=".class Q extends [mscorlib]System.ValueType { / .field public int32 X / .field public int32 Y / .method public specialname rtspecialname instance void .ctor(int32 x, int32 y) cil managed { / ldarg.0 / ldarg.1 / stfld int32 Q::X / ldarg.0 / ldarg.2 / stfld int32 Q::Y / ret / } / .method public specialname rtspecialname instance void .ctor(int32 x) cil managed { / ldarg.0 / ldarg.1 / stfld int32 Q::X / ret / } / } /"
call givesWith Q,"ldc.i4.1 / ldc.i4.2 / newobj instance void Q::.ctor(int32, int32) / stloc.0 / ldc.i4.5 / newobj instance void Q::.ctor(int32) / stloc.1 / ldloc.1 / ldfld int32 Q::Y / ldc.i4.s 10 / mul / ldloc.1 / ldfld int32 Q::X / add / ldloc.0 / ldfld int32 Q::Y / ldc.i4.s 100 / mul / add / ret",205,"valuetype Q a, valuetype Q b"
call stopsWith P,"ldloc.0 / stloc.1 / ldc.i4.0 / ret","BAD_STACK_TYPES","valuetype Pair","valuetype Point a, valuetype Pair b"
call stopsWith P,"ldloc.0 / box Point / unbox.any Pair / pop / ldc.i4.0 / ret","UNHANDLED_EXCEPTION","Unable to cast object of type 'Point' to type 'Pair'","valuetype Point a"
call stopsWith P,"ldnull / unbox.any Point / pop / ldc.i4.0 / ret","UNHANDLED_EXCEPTION","NullReferenceException"
m=built(P main("ldloca.s 0 / ldflda valuetype Point Pair::A / ldc.i4.3 / stfld int32 Point::X / ldloca.s 0 / ldflda valuetype Point Pair::A / ldc.i4.4 / stfld int32 Point::Y / ldc.i4.0 / ret","valuetype Pair p"))
do 4; m~step; end
one=m~cpu~at("L.1.0")
do 4; m~step; end
two=m~cpu~at("L.1.0")
call ok "a store in a field of a struct in a struct stores a new value of the outer struct:" two~string, one~v~field("Pair::A")~v~field("Point::X")~v=3 & two~v~field("Pair::A")~v~field("Point::Y")~v=4 & one~v~field("Pair::A")~v~field("Point::Y")==.nil
m~back; call ok "a step back gives the struct it was before", m~cpu~at("L.1.0")==one
do 7; m~back; end
call ok "and back to the start: the local variable is the zero of its type", m~steps=0 & m~cpu~at("L.1.0")~v~fields~items=0
a=.CilStruct~new("Point"); b=a~with("X",.CilValue~new("I4",1))
call ok "a CilStruct never changes: with() gives another", a~fields~items=0 & b~field("X")~v=1 & a~field("X")==.nil & b~typeName=="Point"
call no ".class Colour extends [mscorlib]System.Enum { / .field public specialname rtspecialname int32 value__ / } /" main("ldc.i4.0 / ret"),"NOT_MODELLED",1,"enum"
c=.CilCollections~new(.nil)~typeArguments("System.Collections.Generic.Dictionary`2<string,class System.Collections.Generic.List`1<int32>>")
call ok "the type arguments of a generic name, at the outer level:" c~toString("L"," | "), c~items=2 & c[1]=="string" & c[2]=="class System.Collections.Generic.List`1<int32>"

/* ---- floating point (dev7) ---- */
m=.DotNetMachines~load(here"../examples/circle.il"); m~run(100000)
s=.stream~new(here"circle.expected"); want=s~charin(1,s~chars); s~close
call ok "circle.il: float64 and float32, a square root, a NaN, a format: what the .NET runtime printed for the file ilasm made of it" m~fault, m~status=="RETURNED" & m~environment~output==want & want~length>50
call ok "the nearest float to a text, and the shortest text of a float", cilFloatParse("0.1",8)~d2x=="3FB999999999999A" & cilFloatText(cilFloatParse("0.1",8),8)=="0.1" & cilFloatParse("0.1",4)~d2x=="3DCCCCCD" & cilFloatText(4591870180066957722,8)=="0.1"
call ok "the smallest and the largest float64, and what lies beyond them", cilFloatText(1,8)=="5E-324" & cilFloatText(cilFloatParse("1.7976931348623157e308",8),8)=="1.7976931348623157E+308" & cilFloatParse("1e400",8)=.CilFloat~infinity(8) & cilFloatParse("1e-400",8)=0 & cilFloatParse("-1e-400",8)=2**63
call ok "a tie goes to the even float: 9007199254740993 is 9007199254740992, and ...995 is ...996", cilFloatFromInteger(9007199254740993,8)=cilFloatFromInteger(9007199254740992,8) & cilFloatFromInteger(9007199254740995,8)=cilFloatFromInteger(9007199254740996,8)
call ok "of two shortest texts that are as near, the runtime writes the one with the even last digit: 460384.875 as float32, 2**50+0.25 and +0.75 as float64", cilFloatText(cilFloatParse("460384.875",4),4)=="460384.88" & cilFloatText(cilFloatParse("460384.125",4),4)=="460384.12" & cilFloatText(cilFloatParse("1125899906842624.25",8),8)=="1125899906842624.2" & cilFloatText(cilFloatParse("1125899906842624.75",8),8)=="1125899906842624.8"
m=built(main("ldc.r4 (9D 0A AC FF) / pop / ldc.i4.0 / ret"))
call ok "ldc.r4 with the bytes of a signalling NaN is written as ilasm writes it, quiet", m~memory~read(m~program~entryMethod~address,5)~c2x=="229D0AECFF"
call ok "texts that are no number", cilFloatParse("",8)=="" & cilFloatParse("1e",8)=="" & cilFloatParse("1e+-3",8)=="" & cilFloatParse("1.2.3",8)=="" & cilFloatParse(".",8)=="" & cilFloatParse("0x10",8)=="" & cilFloatParse("1,000",8)=="NM"
call ok "the F format rounds the exact value, a tie to the even digit", cilFloatFixed(cilFloatParse("0.125",8),8,2)=="0.12" & cilFloatFixed(cilFloatParse("0.375",8),8,2)=="0.38" & cilFloatFixed(cilFloatParse("2.5",8),8,0)=="2" & cilFloatFixed(cilFloatParse("1.005",8),8,2)=="1.00" & cilFloatFixed(cilFloatParse("-0.001",8),8,2)=="-0.00"
m=built(main("ldc.r8 0.1 / stloc.0 / ldloc.0 / ldc.r8 0.2 / add / stloc.0 / ldc.i4.0 / ret","float64 d"))
do 2; m~step; end
one=m~cpu~at("L.1.0")
do 4; m~step; end
two=m~cpu~at("L.1.0")
m~back; m~back
call ok "a float in a local variable goes back on the tape:" one~string "->" two~string "->" m~cpu~at("L.1.0")~string, one~kind=="R8" & cilFloatText(two~v,8)=="0.30000000000000004" & m~cpu~at("L.1.0")==one
call ok "a float on the stack is float32 or float64, and says so", .CilValue~new("R4",1065353216)~string=="float32 1" & .CilValue~new("R8",0)~kindName=="float64" & .CilValue~new("R4",0)~isFloat & \.CilValue~new("I4",0)~isFloat

/* ---- every class can say its version ---- */
missing=""
do pk over .context~package~importedPackages
  missing=missing||without(pk)
end
call ok "every class answers module_version and module_lastChanged" missing, missing==""

/* ---- dev9: the functions of Math that have no exact result: the correctly rounded one (CilMath.cls).
   tests/test_math.rex compares 3000 of them with mpmath and 3068 special cases with the .NET runtimes. ---- */
f8="call int64 [mscorlib]System.BitConverter::DoubleToInt64Bits(float64)"
m=built(main("ldc.r8 27.0 / call float64 [mscorlib]System.Math::Cbrt(float64) / ldc.r8 3.0 / ceq / ret")); m~run
call ok "Math.Cbrt(27) is 3 (the .NET runtime on Linux x64 gives the float above it: permitted variation)", m~cpu~resultValue=1
m=built(main("ldc.r8 1e22 / call float64 [mscorlib]System.Math::Sin(float64) /" f8 "/ ldc.i8 -4617520874450586729 / ceq / ret")); m~run
call ok "Math.Sin(1e22): pi is taken with as many digits as the argument needs", m~cpu~resultValue=1
m=built(main("ldc.r4 2.0 / ldc.r4 0.5 / call float32 [mscorlib]System.MathF::Pow(float32, float32) / call int32 [mscorlib]System.BitConverter::SingleToInt32Bits(float32) / ret")); m~run
call ok "MathF.Pow(2, 0.5) is rounded once, to a float32:" m~cpu~resultValue~d2x, m~cpu~resultValue=="3FB504F3"~x2d
m=built(main("ldc.r8 8.0 / ldc.r8 2.0 / call float64 [mscorlib]System.Math::Log(float64, float64) / ldc.r8 3.0 / ceq / ldc.r8 5.0 / ldc.r8 1.0 / call float64 [mscorlib]System.Math::Log(float64, float64) / dup / ceq / ldc.i4.2 / mul / add / ret")); m~run
call ok "Math.Log(8, 2) is 3 and Math.Log(5, 1) is NaN: the lines of the runtime itself", m~cpu~resultValue=1
m=built(main("ldc.i8 4614256656552045848 / call float64 [mscorlib]System.BitConverter::Int64BitsToDouble(int64) / ldc.r8 3.141592653589793 / ceq / ret")); m~run
call ok "BitConverter.Int64BitsToDouble", m~cpu~resultValue=1
do pair over .array~of(.array~of(8,"7FC00000"),.array~of(9,"7FC00000"),.array~of(10,"FFC00000"),.array~of(11,"FFC00000"))
  m=built(main("ldc.r4 -1.0 / call float32 [mscorlib]System.MathF::Log(float32) / call int32 [mscorlib]System.BitConverter::SingleToInt32Bits(float32) / ret")); m~program~runtime=pair[1]; m~run
  v=m~cpu~resultValue; if v<0 then v=v+2**32
  call ok "run as .NET" pair[1]": MathF.Log(-1) is the NaN" v~d2x "(personality: 10 and 11 set the sign bit)", v~d2x==pair[2]
end
call ok "Pow of a whole power is worked out with whole numbers: a result half-way between two floats goes to the even one", .CilMath~evaluate("Pow","41A0000002000000"~x2d,"4000000000000000"~x2d,8)~d2x=="4350000004000000" & .CilMath~evaluate("Pow","4008000000000000"~x2d,"4008000000000000"~x2d,8)~d2x=="403B000000000000"
call ok "Pow of a square to 1.5 is a whole power of its root: 262143**3 is half-way between two floats, and goes to the even one", .CilMath~evaluate("Pow","422FFFF000020000"~x2d,"3FF8000000000000"~x2d,8)~d2x=="434FFFE800060000"
before=.CilMath~retries
call ok "Atan2 of the smallest float and 2 is half-way to zero but for 1 part in 10**648: more digits are taken until it is decided", .CilMath~evaluate("Atan2",1,"4000000000000000"~x2d,8)=0 & .CilMath~retries>before
m=built(main("ldc.r8 (00 00 00 00 00 00 F8 7F) / call int32 [mscorlib]System.Math::Sign(float64) / ret")); m~run
call ok "Math.Sign(NaN) throws System.ArithmeticException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.ArithmeticException")>0
m=built(main("ldc.r8 2.0 / call float64 [mscorlib]System.Math::Exp(float64) / pop / ldc.i4.0 / ret")); m~run; n=m~steps
do n; m~back; end
call ok "a function of Math is one step of" n", and goes back like any other", m~steps=0 & n=5
/* ---- dev10: System.Decimal.  tests/assemblies/csharp14.cs has 81 lines of it; part H of the witness has random ones. ---- */
d=.CilDecimal

call ok "a decimal keeps its scale: 1.10 + 1.1 is 2.20, 1.00 * 1.00 is 1.0000", d~text(d~add(d~parse("1.10"),d~parse("1.1")))=="2.20" & d~text(d~multiply(d~parse("1.00"),d~parse("1.00")))=="1.0000"
call ok "division: 6.0 / 2 is 3.0, 1 / 8 is 0.125, 1 / 3 has 28 digits, 2 / 3 ends with 7", d~text(d~divide(d~parse("6.0"),d~parse("2")))=="3.0" & d~text(d~divide(d~parse("1"),d~parse("8")))=="0.125" & d~text(d~divide(d~parse("1"),d~parse("3")))=="0."copies("3",28) & d~text(d~divide(d~parse("2"),d~parse("3")))=="0."copies("6",27)"7"
call ok "what does not fit is rounded to even once: the largest decimal less 0.5 ends with 4, less 0.4 with 5; plus 1 does not fit", d~text(d~add(d~of(d~largest),d~parse("0.5"),.true))=="79228162514264337593543950334" & d~text(d~add(d~of(d~largest),d~parse("0.4"),.true))=="79228162514264337593543950335" & d~add(d~of(d~largest),d~of(1))==.nil
call ok "a product of zero: 0.0 * 0.00 is 0.000, and 0.000 * 12345678901 is 0 (the two ways of the runtime)", d~text(d~multiply(d~parse("0.0"),d~parse("0.00")))=="0.000" & d~text(d~multiply(d~parse("0.000"),d~parse("12345678901")))=="0"
call ok "the remainder: 7.5 % 2 is 1.5, -7.5 % 2 is -1.5, a smaller dividend comes back as it is", d~text(d~remainder(d~parse("7.5"),d~parse("2")))=="1.5" & d~text(d~remainder(d~parse("-7.5"),d~parse("2")))=="-1.5" & d~text(d~remainder(d~parse("0.0000000875"),d~parse("0.00000082802")))=="0.0000000875"
call ok "Round goes to even and the F format away from zero: 2.345 is 2.34 and 2.35", d~text(d~round(d~parse("2.345"),2,"EVEN"))=="2.34" & d~fixed(d~parse("2.345"),2,.false)=="2.35" & d~fixed(d~parse("1234567.891"),2,.true)=="1,234,567.89" & d~fixed(d~parse("-0.004"),2,.false)=="0.00"
tenth="3FB999999999999A"~x2d
call ok "(decimal)0.1 is 0.1 on .NET 8 to 10 and the exact value of the float on .NET 11", d~text(d~fromFloat(tenth,8,8))=="0.1" & d~text(d~fromFloat(tenth,8,10))=="0.1" & d~text(d~fromFloat(tenth,8,11))=="0.1000000000000000055511151231"
third=d~divide(d~of(1),d~of(3))
call ok "(double)(1m/3) is 3FD5555555555556 on .NET 8 to 10 (three roundings) and 3FD5555555555555 on .NET 11 (one)", d~toFloat(third,8)~d2x=="3FD5555555555556" & d~toFloat(third,11)~d2x=="3FD5555555555555"
m=built(main("ldc.i4 150 / ldc.i4.0 / ldc.i4.0 / ldc.i4.1 / ldc.i4.2 / newobj instance void [mscorlib]System.Decimal::.ctor(int32, int32, int32, bool, uint8) / call int32 [mscorlib]System.Decimal::op_Explicit(valuetype [mscorlib]System.Decimal) / ret")); m~run; n=m~steps
do n; m~back; end
call ok "a decimal is made, cut to an int (-1.50 gives -1) and the steps go back", m~steps=0 & n=8
m~run
call ok "and forward again to the same result", m~cpu~resultValue=-1
m=built(main("ldc.i4.1 / newobj instance void [mscorlib]System.Decimal::.ctor(int32) / ldc.i4.0 / newobj instance void [mscorlib]System.Decimal::.ctor(int32) / call valuetype [mscorlib]System.Decimal [mscorlib]System.Decimal::op_Modulus(valuetype [mscorlib]System.Decimal, valuetype [mscorlib]System.Decimal) / pop / ldc.i4.0 / ret")); m~run
call ok "a decimal % 0 throws System.DivideByZeroException" m~fault, m~status=="REFUSED" & m~fault~message~pos("System.DivideByZeroException")>0
m=built(main("ldc.i8 1 / call valuetype [mscorlib]System.Decimal [mscorlib]System.Decimal::FromOACurrency(int64) / pop / ldc.i4.1 / ret")); m~run
call ok "what is not written yet of Decimal is refused by its name" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~message~pos("FromOACurrency")>0
/* ---- dev11: System.DateTime, System.TimeSpan and the clock of the machine.  csharp15.cs has 92 lines; part I of the witness random ones. ---- */
c=.CilDate
at=c~ticks(2026,12,31,6,45,7)
call ok "a date is its ticks: 31 December 2026 06:45:07 is 639342963070000000, a Thursday, day 365", at=639342963070000000 & c~parts(at)[8]=4 & c~parts(at)[9]=365 & c~parts(at)[1]=2026 & c~parts(at)[2]=12 & c~parts(at)[3]=31
call ok "the calendar: 2000 and 2024 are leap years and 1900 is not; day 0 is a Monday; the last day is 31 December 9999", c~leap(2000) & c~leap(2024) & \c~leap(1900) & c~parts(0)[8]=1 & c~text(c~last,0,"yyyy-MM-dd HH:mm:ss.fffffff")=="9999-12-31 23:59:59.9999999" & c~ticks(2026,2,29)=="" & c~ticks(2026,1,1,24)=="TIME"
call ok "a month added stops at the end of the month: 31 January + 1 is 28 February, 29 February 2024 + 12 is 28 February 2025", c~text(c~addMonths(c~ticks(2026,1,31),1),0,"d")=="02/28/2026" & c~text(c~addMonths(c~ticks(2024,2,29),12),0,"d")=="02/28/2025" & c~text(c~addMonths(at,-25),0,"d")=="11/30/2024"
call ok "the texts: no format, o, D, R and a custom one", c~text(at,0)=="12/31/2026 06:45:07" & c~text(at,1,"o")=="2026-12-31T06:45:07.0000000Z" & c~text(at,0,"D")=="Thursday, 31 December 2026" & c~text(at,0,"R")=="Thu, 31 Dec 2026 06:45:07 GMT" & c~text(at,0,"ddd d MMMM yyyy 'at' HH\hmm tt")=="Thu 31 December 2026 at 06h45 AM" & c~text(at,0,"zzz")=="+00:00" & c~text(at,0,"q")==.nil
call ok "the text of a TimeSpan: days, a sign and seven digits only when they are there", c~spanText(937840050000)=="1.02:03:04.0050000" & c~spanText(-45000000000)=="-01:15:00" & c~spanText(1)=="00:00:00.0000001" & c~spanText(0)=="00:00:00"
call ok "Parse reads six forms, says no to 30 February, and reads a month by name (dev27)", c~parse("2026-12-31T14:30:05.25")=c~ticks(2026,12,31,14,30,5)+2500000 & c~parse("12/31/2026 6:45:07")=at & c~parse("2026-02-30")=="" & c~parse("nonsense")=="" & c~parse("31 December 2026")=at-24307*10000000
clockProgram=main("call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_UtcNow() / call void [mscorlib]System.Console::WriteLine(valuetype [mscorlib]System.DateTime) / call valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::get_Now() / call void [mscorlib]System.Console::WriteLine(valuetype [mscorlib]System.DateTime) / ldc.i4.0 / ret")
m=built(clockProgram); m~environment~clock="2026-12-31T23:59:59.999"; m~run
call ok "the clock of the machine is set by the host and moves on a millisecond with every reading:" m~environment~output~translate(" ","0A"x), m~environment~output=="12/31/2026 23:59:59"||"0A"x||"01/01/2027 00:00:00"||"0A"x & m~environment~clock=c~ticks(2027,1,1)+10000
do 4; m~back; end
call ok "four steps back, behind the second reading, and the clock is where it was after the first", m~environment~clock=c~ticks(2027,1,1)
m~run
call ok "and forward again the same text is written: a run can be repeated", m~environment~output=="12/31/2026 23:59:59"||"0A"x||"01/01/2027 00:00:00"||"0A"x
.DotNetMachines~clock="2000-01-01T12:00:00"; m=built(clockProgram); .DotNetMachines~clock=.nil; m~run
call ok "the class setting gives every machine made after it that clock", m~environment~output~left(19)=="01/01/2000 12:00:00"
m=built(clockProgram); m~run
call ok "without a set clock the clock of this computer is read, once: the year is" m~environment~output~substr(7,4), m~environment~output~substr(7,4)==date("S")~left(4)
m=built(main("ldc.i8 639342963070000000 / newobj instance void [mscorlib]System.DateTime::.ctor(int64) / stloc.0 / ldloca.s 0 / ldc.r8 0.0006 / call instance valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::AddSeconds(float64) / stloc.0 / ldloca.s 0 / call instance int64 [mscorlib]System.DateTime::get_Ticks() / ldc.i8 639342963070000000 / sub / conv.i4 / ret","valuetype [mscorlib]System.DateTime d")); m~run
call ok "AddSeconds(0.0006) adds 5999 ticks, as the runtime does (float64, then cut)" m~fault, m~cpu~resultValue=5999
nanDays=main("ldc.i8 639342963070000000 / newobj instance void [mscorlib]System.DateTime::.ctor(int64) / stloc.0 / ldloca.s 0 / ldc.r8 (00 00 00 00 00 00 F8 7F) / call instance valuetype [mscorlib]System.DateTime [mscorlib]System.DateTime::AddDays(float64) / stloc.0 / ldloca.s 0 / call instance int32 [mscorlib]System.DateTime::get_Day() / ret","valuetype [mscorlib]System.DateTime d")
m=built(nanDays); m~run; first=(m~status=="REFUSED"); if first then first=(m~fault~message~pos("System.ArgumentOutOfRangeException")>0)
t=""
do as over .array~of(9,10,11); m=built(nanDays); m~program~runtime=as; m~run; t=t m~cpu~resultValue; end
call ok "AddDays(NaN) is a personality: .NET 8 throws ArgumentOutOfRangeException, .NET 9, 10 and 11 give the date back (the rule of the casts)", first & t=" 31 31 31"
/* ---- dev12: System.String, System.Char, StringBuilder.  csharp16.cs has 48 lines; part J of the witness random ones. ---- */
s=.CilStrings
call ok "a text is worked on as UTF-16 code units and comes back as it was: a letter with a mark, the euro, a face beyond U+FFFF", s~narrow(s~wide("Zoë €5 😀!"))=="Zoë €5 😀!" & s~wide("Zoë €5 😀!")~length=20 & s~wide("😀")~c2x=="D83DDE00"
call ok "a search finds only what begins at a code unit, from the front and from the end", s~find("006161006161"x,"0061"x)=0 & s~findLast("006161006161"x,"0061"x)=0 & s~findLast("61006100"x,"0061"x)=-1 & s~findLast("0061006100610061"x,"00610061"x)=2
m=built(main('ldstr "Zoë €5" / ldc.i4.4 / callvirt instance string [mscorlib]System.String::Substring(int32) / callvirt instance int32 [mscorlib]System.String::get_Length() / ret')); m~run
call ok "Substring counts code units, not bytes" m~fault, m~cpu~resultValue=2
sbProgram=main('newobj instance void [mscorlib]System.Text.StringBuilder::.ctor() / stloc.0 / ldloc.0 / ldstr "ab" / callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(string) / ldc.i4.7 / callvirt instance class [mscorlib]System.Text.StringBuilder [mscorlib]System.Text.StringBuilder::Append(int32) / pop / ldloc.0 / callvirt instance int32 [mscorlib]System.Text.StringBuilder::get_Length() / ret',"class [mscorlib]System.Text.StringBuilder b")
m=built(sbProgram); m~run; n=m~steps
do 5; m~back; end
call ok "a StringBuilder is state: after ab and 7 its length is 3; five steps back the 7 is gone again" m~fault, m~cpu~heap~at("SB.1")=="ab" & n=11
m~run
call ok "and forward again it is ab7", m~cpu~heap~at("SB.1")=="ab7" & m~cpu~resultValue=3
m=built(main('ldstr "été" / callvirt instance string [mscorlib]System.String::ToUpper() / ldstr "ÉTÉ" / call int32 [mscorlib]System.String::CompareOrdinal(string, string) / ret')); m~run
call ok "upper case of letters beyond ASCII (refused until 0.1-dev36)" m~fault, m~status=="RETURNED" & m~cpu~resultValue=0
m=built(main('ldstr "pear" / ldstr "Peach" / call int32 [mscorlib]System.String::Compare(string, string) / ret')); m~run
call ok "the order of texts by the culture: pear is behind Peach, whatever the capital" m~fault, m~status=="RETURNED" & m~cpu~resultValue=1
m=built(main('ldstr "pear" / ldstr "pêche" / call int32 [mscorlib]System.String::Compare(string, string) / ret')); m~run
call ok "of texts with a letter beyond ASCII it is refused by name" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~hint~pos("CompareOrdinal")>0
t="" ; do pair over .array~of("a-b a_b","a1 aa","ab AB","AB abc","co-op coop","x.y xy"); parse var pair a b; t=t cilTextOrder(a,b) cilTextOrder(b,a); end
call ok "marks before digits before letters, a small letter before its capital:" t, t==" 1 -1 -1 1 -1 1 -1 1 -1 1 -1 1"
t=""
do as over .array~of(8,9,10,11); m=built(main('ldstr "abcd" / ldstr "abc" / call int32 [mscorlib]System.String::CompareOrdinal(string, string) / ret')); m~program~runtime=as; m~run; t=t m~cpu~resultValue; end
call ok 'CompareOrdinal("abcd", "abc") is a personality: 100 on .NET 8, 9 and 10 (two code units at a time, one past the end), 1 on .NET 11:' t, t=" 100 100 100 1"
/* ---- dev13: System.Type and System.Enum.  csharp17.cs, csharp18.cs and csharp19.cs have 283 lines of it (tests/test_image.rex);
   part K of the witness has random ones.  An enum is read from a compiled assembly only, so what is here is about types. ---- */
typeOf="call class [mscorlib]System.Type [mscorlib]System.Type::GetTypeFromHandle(valuetype [mscorlib]System.RuntimeTypeHandle)"
m=built(main("ldtoken int32 /" typeOf "/ pop / ldtoken [mscorlib]System.Int32 /" typeOf "/ pop / ldc.i4.0 / ret")); m~run; n=m~steps
call ok "a type has one type object, however often and however it is asked for; it is state of the heap" m~fault, m~cpu~heap~count=1 & m~cpu~heap~at("TYPE.int32")=1 & m~cpu~heap~describe(1)=="the type object of int32" & n=8
do 7; m~back; end
call ok "seven steps back the type object is not made yet", m~cpu~heap~count=0 & m~cpu~heap~at("TYPE.int32")==.nil
m~run
call ok "and forward again it is there, with the same number", m~cpu~heap~at("TYPE.int32")=1 & m~status=="RETURNED"
t=""
do as over .array~of(8,9,10,11); m=built(main("ldtoken class [mscorlib]System.Collections.Generic.List`1<int32> /" typeOf "/ callvirt instance string [mscorlib]System.Type::get_FullName() / callvirt instance int32 [mscorlib]System.String::get_Length() / ret")); m~program~runtime=as; m~run; t=t m~cpu~resultValue; end
call ok "the FullName of List<int> is a personality: it names the version of the runtime, so it is one character longer on .NET 10 and 11:" t, t=" 140 140 141 141"
m=built(main("ldtoken [mscorlib]System.Half /" typeOf "/ callvirt instance string [mscorlib]System.Reflection.MemberInfo::get_Name() / callvirt instance int32 [mscorlib]System.String::get_Length() / ret")); m~run
call ok "a type of another assembly that is not known here has its names" m~fault, m~cpu~resultValue=4
m=built(main("ldtoken [mscorlib]System.Half /" typeOf "/ callvirt instance bool [mscorlib]System.Type::get_IsValueType() / ret")); m~run
call ok "but whether it is a value type is refused by name, not guessed" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~message~pos("System.Half")>0
m=built(main("ldtoken [mscorlib]System.Int32 /" typeOf "/ dup / callvirt instance bool [mscorlib]System.Type::IsAssignableTo(class [mscorlib]System.Type) / ret")); m~run
call ok "a method of System.Type that is not modelled is refused by name" m~fault, m~status=="REFUSED" & m~fault~code=="NOT_MODELLED" & m~fault~message~pos("IsAssignableTo")>0
m=built(main("ldc.i4.0 / ret")); ty=.CilTypes~new(m~environment)
call ok "white space is what System.Char.IsWhiteSpace says: a tab, a no-break space and an em space are; U+001F and the zero-width space are not", ty~trimStart("09C2A0E2808320"x||"A")=="A" & ty~trimEnd("A"||"E3808020C285"x)=="A" & ty~trimStart("1F"x||"A")=="1F"x||"A" & ty~trimEnd("A"||"E2808B"x)=="A"||"E2808B"x
call ok "without regard to case: ASCII letters are decided; so are the others, and the long s is no S (not known until 0.1-dev36); a text of another length is not the name", ty~sameFolded("bee","BEE")=1 & ty~sameFolded("bee","bed")=0 & ty~sameFolded("C5BF"x,"S")=0 & ty~sameFolded("C3A9"x,"C389"x)=1 & ty~sameFolded("C389C389"x,"A")=0 & ty~sameFolded("C389"x,"C389"x)=1
call ok "the arguments of a generic type are split at the commas that are not inside another generic", ty~arguments("string,class L`1<int32,int64>,int32")~items=3 & ty~canonical("class System.Int32[]")=="int32[]" & ty~canonical("class System.DateTime")=="valuetype System.DateTime"
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

notAssembled:
  co=condition("O"); f=faultFrom(co)
  say "FAILED: the assembler does not write" p~mnemonic o":" f~string
  exit 2
broken:
  co=condition("O"); f=faultFrom(co)
  say "BROKEN" f~string f~hint "line" sigl
  exit 2

::requires "DotNetMachines.cls"
::options digits 45
::routine without
  use arg pk
  t=""
  if pk~name~pos("oorexx_asm_machine_dotnet")=0 then return ""      /* the classes of this package; oorexx_asm_machine tests its own */
  do c over pk~classes~allItems
    if \c~hasMethod("MODULE_VERSION") | \c~hasMethod("MODULE_LASTCHANGED") then t=t c~id
  end
  do q over pk~importedPackages; t=t||without(q); end
  return t
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine cases                              /* a file of cases -> array of (first column, locals, instructions) */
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
::routine main                               /* instructions -> the source of a program whose Main returns int32 */
  use arg body,locals="",maxstack=8,init=.true
  t=".method static int32 Main() cil managed { / .entrypoint / .maxstack" maxstack
  if locals\=="" then do
    if init then t=t "/ .locals init ("locals")"
    else t=t "/ .locals ("locals")"
  end
  else t=t "/ //"
  return t "/" body "/ }"
::routine built
  use arg t,input=""
  return .DotNetMachines~build(linesOf(t),input)
::routine gives
  use arg body,want,locals="",maxstack=8,code=""
  signal on syntax
  m=built(main(body,locals,maxstack))
  how=m~run
  if code\=="" then do
    call ok body "is refused with" code": got" how m~fault, how=="REFUSED" & m~fault~code==code
    return
  end
  got=m~cpu~resultValue
  if how\=="RETURNED" then got=how m~fault
  call ok body "gives" want", got" got, how=="RETURNED" & got==want
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok body "gives" want", got" f~string, .false
  return
::routine givesWith                          /* classes before Main */
  use arg classes,body,want,locals=""
  signal on syntax
  m=built(classes main(body,locals))
  how=m~run
  got=m~cpu~resultValue
  if how\=="RETURNED" then got=how m~fault
  call ok body "gives" want", got" got, how=="RETURNED" & got==want
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok body "gives" want", got" f~string, .false
  return
::routine stopsWith
  use arg classes,body,code,word="",locals=""
  signal on syntax
  m=built(classes main(body,locals))
  how=m~run
  text=""; got=how
  if m~fault\==.nil then do; text=m~fault~message m~fault~hint; got=m~fault~string; end
  call ok body "is refused with" code word": got" got, how=="REFUSED" & m~fault~code==code & (word=="" | text~pos(word)>0)
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok body "is refused with" code", but the assembler said" f~string, .false
  return
::routine stops
  use arg body,code,word="",locals="",maxstack=8,init=.true,why=""
  signal on syntax
  m=built(main(body,locals,maxstack,init))
  how=m~run
  text=""; got=how
  if m~fault\==.nil then do; text=m~fault~message m~fault~hint; got=m~fault~string; end
  call ok body "is refused with" code word why": got" got, how=="REFUSED" & m~fault~code==code & (word=="" | text~pos(word)>0)
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok body "is refused with" code", but the assembler said" f~string, .false
  return
::routine no
  use arg t,code,line,word=""
  signal on syntax
  m=built(t)
  call ok t "is refused on paper with" code": it was accepted", .false
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok t "is refused on paper with" code "line" line word": got" f~string "line" f~line f~hint, f~code==code & f~line=line & (word=="" | (f~message f~hint)~pos(word)>0)
  return
::routine snapshot                           /* everything a person can see of a machine, as one text */
  use arg m
  c=m~cpu; t=m~status c~at("PC") c~at("SP") "|"
  do v over c~stackValues; t=t v~string","; end
  t=t "|"
  do f over c~frames
    t=t f~method~name f~number f~returnPc":"
    do k=0 to f~method~argTypes~items-1; a=c~at("A."f~number"."k); if a==.nil then t=t "-"; else t=t a~string; end
    t=t";"
    do k=0 to f~method~localTypes~items-1; a=c~at("L."f~number"."k); if a==.nil then t=t "-"; else t=t a~string; end
  end
  return t "|" c~heap~count "|" m~environment~output "|" c~at("PREFIX")
