/* test_image.rex - compiled assemblies: read, run, taken back, refused.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The files in tests/assemblies were written by ilasm and by the C# compiler, not by this package (see its README.md). */
signal on syntax name broken
.local~passed=0; .local~failed=0
nl="0A"x
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"; examples=here"../examples/"

/* ---- the same program from its source and from the file that ilasm made of it ---- */
do f over .array~of("hello","factorial","primes","guess","shapes","safe","points","circle")
  a=.DotNetMachines~load(examples||f".il","50"nl"75"nl"62"nl); a~run
  b=.DotNetMachines~load(dir||f".dll","50"nl"75"nl"62"nl); b~run
  call ok f": the assembly prints what the source prints, in as many steps" b~fault, b~status=="RETURNED" & a~environment~output==b~environment~output & a~steps=b~steps & a~environment~output\==""
  same=(a~program~methodList~items=b~program~methodList~items)
  if same then do k=1 to a~program~methodList~items
    x=a~program~methodList[k]; y=b~program~methodList[k]
    if x~signature\==y~signature | x~codeSize\=y~codeSize | x~maxStack\=y~maxStack | x~returnType\==y~returnType | (x~localTypes~items>0 & x~initLocals\==y~initLocals) | x~localTypes~toString("L",",")\==y~localTypes~toString("L",",") | x~argTypes~toString("L",",")\==y~argTypes~toString("L",",") then same=.false
  end
  call ok f": every method has the same signature, size, .maxstack and local variables as in the source", same      /* ilasm sets the flag for zeroed local variables also where a method has none */
end

/* ---- what the runtime printed ---- */
m=.DotNetMachines~load(dir"answers.dll"); m~run(100000)
want=""; n=0
do c over cases(here"answers.txt"); want=want||c[1]||nl; n=n+1; end
call ok "answers.dll:" n+1 "methods with tiny and fat headers give the" n "numbers of answers.txt", m~status=="RETURNED" & m~environment~output==want & m~program~methodList~items=n+1
m=.DotNetMachines~load(dir"rnd.dll"); m~sprint(100000)
call ok "rnd.dll: one method of 10 KB behind a fat header prints what the .NET runtime printed", m~status=="RETURNED" & m~environment~output==fileText(dir"rnd.expected") & m~program~entryMethod~codeSize>9000
m=.DotNetMachines~load(dir"csharp1.dll"); m~run(100000)
call ok "csharp1.dll: a program that the C# compiler wrote prints what the .NET runtime printed" m~fault, m~status=="RETURNED" & m~environment~output==fileText(dir"csharp1.expected")
call ok "its methods are named as the metadata names them", m~program~methodList[1]~signature=="Program::Gcd(int32,int32)" & m~program~methodList[1]~argNames~toString("L",",")=="a,b" & m~program~methodList~items=4
call ok "the constructor that the compiler adds is there, and takes the object", m~program~methodList[4]~signature=="Program::.ctor()" & m~program~methodList[4]~hasThis & m~program~methodList[4]~argTypes[1]=="class Program"

m=.DotNetMachines~load(dir"csharp2.dll","tom"nl); m~run(100000)
call ok "csharp2.dll: two classes, ref parameters, a switch, an array with first values, s[i], and Main returns 3" m~fault, m~status=="RETURNED" & m~environment~output==fileText(dir"csharp2.expected") & m~cpu~resultValue=3
data=0; do t over m~program~fieldData~allIndexes; data=data+m~program~fieldData[t]~length; end
call ok "the first values of its array are the bytes of a field: 6 numbers of int32", data=24

/* ---- classes (dev4) ---- */
m=.DotNetMachines~load(dir"csharp4.dll"); m~run(100000)
call ok "csharp4.dll: an interface, an abstract class, overrides, static fields, a class initializer, boxing, text joined with numbers" m~fault, m~status=="RETURNED" & m~environment~output==fileText(dir"csharp4.expected")
c=m~program~classes["Square"]
call ok "a class as the metadata has it: what it extends, its methods", c~parent=="Shape" & c~find("Area()")~virtual & m~program~classes["Shape"]~interfaces[1]=="IShape" & m~program~classes["IShape"]~isInterface
call ok "its fields, and which are static", m~program~classes["Shape"]~fields~items=2 & m~program~classes["Counter"]~fields[2]~type=="int64" & m~program~fieldInfo~allItems~items=6
call ok "two constructors that are the same share their bytes, and both are found", m~program~methods~allItems~items=19 & m~program~classes["Counter"]~find(".ctor()")~address=m~program~classes["Program"]~find(".ctor()")~address
m=.DotNetMachines~load(dir"csharp4.dll"); snaps=.array~new
do 300; snaps~append(snapshot(m)); m~step; end
same=.true
do k=300 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "300 steps through constructors and virtual calls of the C# compiler, and back: every state is what it was", same & m~steps=0 & m~cpu~heap~count=0

/* ---- exceptions (dev5) ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp5.dll"))
call ok "csharp5.dll: try, catch by class, a filter, finally, rethrow, 18 exceptions with the texts of the runtime; what it printed" r["fault"], r["output"]==fileText(dir"csharp5.expected")
call ok "it ends with an exception of its own class that no handler takes: the line the runtime writes:" r["stderr"], r["status"]=="REFUSED" & r["exception"]=="MyError" & r["stderr"]=="Unhandled exception. MyError: at the end"
m=.DotNetMachines~load(dir"csharp5.dll")
k=m~program~classes["Program"]~find("Kind(int32)")
kinds=""; do c over k~clauses; kinds=kinds c~kind; end
call ok "the exception clauses of a method, the innermost first:" kinds, kinds~strip=="catch catch finally catch catch" & k~clauses[1]~type=="class System.ArithmeticException"
call ok "a filter is read with the place of its test", m~program~entryMethod~clauses[2]~kind=="filter" | m~program~entryMethod~clauses[3]~kind=="filter"
m=.DotNetMachines~load(dir"csharp5.dll"); snaps=.array~new
do 400; snaps~append(snapshot(m)); m~step; end
same=.true
do k=400 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "400 steps through throws, handlers and finally blocks of the C# compiler, and back: every state is what it was", same & m~steps=0 & m~cpu~heap~count=0

/* ---- collections, structs and enums (dev6) ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp6.dll"))
call ok "csharp6.dll: List, Dictionary, foreach, a struct, an enum, a text with holes, String.Format: what the .NET runtime printed" r["fault"], r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp6.expected")
r=.DotNetMachines~runProgram(fileText(dir"csharp7.dll"))
call ok "csharp7.dll: structs in structs, in classes, in arrays, in boxes and in lists; enums of byte and long; which changes end a foreach; the slots of a dictionary after Remove: what the .NET runtime printed" r["fault"], r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp7.expected")
call ok "the texts of 12 exceptions of the collections are in what was compared", r["output"]~pos("The given key '5000000001' was not present in the dictionary.")>0 & r["output"]~pos("An item with the same key has already been added. Key: True")>0 & r["output"]~pos("Index must be within the bounds of the List. (Parameter 'index')")>0
m=.DotNetMachines~load(dir"csharp6.dll")
c=m~program~classes
call ok "a struct and an enum are read as value types, and the enum has the integer it is kept as", c["Point"]~isValueType & c["Colour"]~isValueType & c["Colour"]~enumType=="int32" & c["Point"]~enumType=="" & \c["Program"]~isValueType
call ok "a method of a struct takes a pointer to the value", c["Point"]~find("Sum()")~argTypes[1]=="valuetype Point&"
main=m~program~entryMethod; kinds=main~localTypes~toString("L","|")
call ok "local variables: a generic class with its arguments, an enumerator that is a struct, the enum as int32", kinds~pos("class System.Collections.Generic.List`1<int32>")>0 & kinds~pos("valuetype System.Collections.Generic.Dictionary`2/Enumerator<string,int32>")>0 & kinds~pos("valuetype Point")>0 & kinds~pos("Colour")=0
m=.DotNetMachines~load(dir"csharp7.dll")
call ok "an enum of byte and one of long", m~program~classes["Suit"]~enumType=="uint8" & m~program~classes["Big"]~enumType=="int64"
m=.DotNetMachines~load(dir"csharp6.dll"); snaps=.array~new
do 700; snaps~append(snapshot(m)||heapText(m)); m~step; end
grown=heapText(m)
same=.true
do k=700 to 1 by -1; m~back; if snapshot(m)||heapText(m)\==snaps[k] then same=.false; end
call ok "700 steps through List.Add, set_Item, RemoveAt, Insert and a foreach, and back: every state and every list is what it was", same & m~steps=0 & heapText(m)=="" & grown\==""
m=.DotNetMachines~load(dir"csharp6.dll"); m~run(100000); total=m~steps; full=m~environment~output
m~goTo(total%2); half=m~environment~output; m~run(100000)
call ok "from the middle of the run forward again: the same output after" total "steps", m~steps=total & m~environment~output==full & half~length<full~length & half\==""
/* what is at the edge: the program says which case it runs; each refusal has a name */
edge=fileText(dir"csharp8.dll")
r=.DotNetMachines~runProgram(edge,.array~of("enumtext")); r2=.DotNetMachines~runProgram(edge,.array~of("enumhole")); r3=.DotNetMachines~runProgram(edge,.array~of("width"))
call ok "three cases that 0.1-dev6 refused run now, as on the runtime: the name of an enum value, an enum in a hole, a hole with a width and a format", r["output"]=="asked: enumtext"nl"Hearts"nl"done"nl & r2["output"]=="asked: enumhole"nl"suit Hearts"nl"done"nl & r3["output"]=="asked: width"nl"    1|FF"nl"done"nl
call runsCase edge,"sortmixed","A|done"
call runsCase edge,"keytype","1|done"
call runsCase edge,"ownequals","True|done"
call runsCase edge,"addrange","2|done"
r=.DotNetMachines~runProgram(edge,.array~of("interface"))
call ok "foreach over a list through IEnumerable<int> runs from 0.1-dev23, as on the runtime", r["output"]=="asked: interface"nl"1"nl"done"nl
call runsCase edge,"keys","1|done"
r=.DotNetMachines~runProgram(edge,.array~of("sortok"))
call ok "texts of a-z and 0-9 are sorted, as the runtime sorts them: ab10b2", r["output"]=="asked: sortok"nl"ab10b2"nl"done"nl
r=.DotNetMachines~runProgram(edge,.array~of("plaincontains"))
call ok "objects without an Equals of their own are found when they are one object: 1 False", r["output"]=="asked: plaincontains"nl"1 False"nl"done"nl

/* ---- floating point, formats and the names of enums (dev7) ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp9.dll"))
want=fileText(dir"csharp9.expected")
call ok "csharp9.dll: the text of more than 80 floats, float32 and float64 arithmetic, NaN, conversions both ways, Math, the formats F N D X, Parse and TryParse, lists of floats, the names of enums with and without [Flags]: the" want~countStr(nl) "lines the .NET runtime printed" r["fault"], r["status"]=="RETURNED" & r["output"]==want & want~countStr(nl)>130
call ok "in what was compared: the shortest digits, the E form, a float32, a remainder, a NaN, [Flags], and texts of exceptions", want~pos("0.30000000000000004"nl)>0 & want~pos("1.2345678901234568E+17"nl)>0 & want~pos("5E-324"nl)>0 & want~pos("0.33333334"nl)>0 & want~pos("0.0999999999999997")>0 & want~pos("Read, Exec | None")>0 & want~pos("Negating the minimum value of a twos complement number is invalid.")>0 & want~pos("The given key 'Green' was not present in the dictionary.")>0
m=.DotNetMachines~load(dir"csharp9.dll"); c=m~program~classes
names=""; do pair over c["Perm"]~enumNames; names=names pair[1]"="pair[2]; end
call ok "the names of an enum are read with their values, and whether it has [Flags]:" names, names~strip=="None=0 Read=1 Write=2 Exec=4 All=7" & c["Perm"]~enumFlags & \c["Colour"]~enumFlags & c["Neg"]~enumNames[1][2]=-5000000000 & c["Small"]~enumNames[2][2]=200
p=m~program
call ok "the text of an enum value: a name, a number, names for bits, a number when bits are left", p~enumText("Colour",5)=="Green" & p~enumText("Colour",7)==7 & p~enumText("Colour",-1)==-1 & p~enumText("Perm",5)=="Read, Exec" & p~enumText("Perm",7)=="All" & p~enumText("Perm",9)==9 & p~enumText("Perm",0)=="None" & p~enumText("NoZero",0)==0 & p~enumText("NoZero",3)=="A, B" & p~enumText("Small",200)=="B"
call ok "two names for one value: the one the runtime writes (dev8)", p~enumText("Dup",1)=="One" & p~enumText("Dup",2)=="Two" & p~enumText("Dup",3)==3
m=.DotNetMachines~load(dir"csharp9.dll"); snaps=.array~new
do 400; snaps~append(snapshot(m)); m~step; end
same=.true
do k=400 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "400 steps through floats and back: every state is what it was", same & m~steps=0
m=.DotNetMachines~load(dir"circle.dll"); m~run(100000)
call ok "circle.dll (ilasm made it from examples/circle.il) prints what the .NET runtime printed", m~status=="RETURNED" & m~environment~output==fileText(here"circle.expected")
edge=fileText(dir"csharp10.dll")
t=""
do w over .array~of("pow","sin"); r=.DotNetMachines~runProgram(edge,.array~of(w)); t=t r["output"]~makearray[2]; end
call ok "two cases that 0.1-dev8 refused run now and give what .NET 8 gives (Math.Pow, Math.Sin):" t, t~strip=="1024 0.479425538604203"
call runsCase edge,"round2","1234.57|done"      /* until dev28 refused by name */
t=""
do w over .array~of("toint","touint","nanint","dup"); r=.DotNetMachines~runProgram(edge,.array~of(w)); t=t r["output"]~makearray[2]; end
call ok "four cases that 0.1-dev7 refused run now and give what .NET 8 gives (casts that do not fit, a value with two names):" t, t~strip=="-2147483648 1294967295 0 One"
call runsCase edge,"exp","1.23E+003|done"      /* these four were refused until dev26 */
call runsCase edge,"custom","1234.57|done"
call runsCase edge,"general","1234.6|done"
call runsCase edge,"comma","1000.5|done"
t=""
do w over .array~of("hasflag","enumformat","enumparse","gettype"); r=.DotNetMachines~runProgram(edge,.array~of(w)); t=t r["output"]~makearray[2]; end
call ok "four cases that 0.1-dev12 refused run now and give what .NET 8 gives (HasFlag, ToString(format) of an enum, Enum.Parse, GetType):" t, t~strip=="True 1 Red System.Double"
call refusedCase edge,"zeros","with both 0 and -0"
call refusedCase edge,"doublekey","keys of type float64"
r=.DotNetMachines~runProgram(edge,.array~of("decimal"))
call ok "the case decimal, refused until 0.1-dev9, runs: 1.5m + 1.5m is 3.0", r["status"]=="RETURNED" & r["output"]~makearray[2]=="3.0"
r=.DotNetMachines~runProgram(edge,.array~of("ok")); r2=.DotNetMachines~runProgram(edge,.array~of("dupok"))
call ok "beside them, what is modelled gives what the runtime gives", r["output"]=="asked: ok"nl"54772.25575051661 Green Read, Write 0.500|  Green|3000000000"nl"done"nl & r2["output"]=="asked: dupok"nl"Two 7"nl"done"nl

/* ---- the runtime personality (dev8): casts that do not fit, as .NET 8, 9, 10 and 11 give them ---- */
casts=fileText(dir"csharp11.dll")
do major over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(casts,,,,,major)
  want=fileText(dir"csharp11.net"major)
  call ok "csharp11.dll run as .NET" major "("r["runtime"]"): 70 values to 11 integer types, what that runtime printed" r["fault"], r["status"]=="RETURNED" & r["output"]==want & want~countStr(nl)=70
end
call ok "the four runtimes differ where they should: .NET 8 from 9, 9 from 11, and 9 is 10", fileText(dir"csharp11.net8")\==fileText(dir"csharp11.net9") & fileText(dir"csharp11.net9")\==fileText(dir"csharp11.net11") & fileText(dir"csharp11.net9")==fileText(dir"csharp11.net10")
r=.DotNetMachines~runProgram(casts)
call ok "without a choice an assembly is run as the runtime it was made for:" r["runtime"], r["runtime"]=="net8-x64" & r["output"]==fileText(dir"csharp11.net8")
/* ---- a value of an enum that several names have (dev8) ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp12.dll"))
want=fileText(dir"csharp12.expected")
call ok "csharp12.dll: 47 enums with names that share values (2 to 100 names, with a sign, long, sbyte, [Flags]): the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 all print" r["fault"], r["status"]=="RETURNED" & r["output"]==want & want~countStr(nl)>50
r=.DotNetMachines~runProgram(fileText(dir"csharp13.dll"))
want=fileText(dir"csharp13.expected")
call ok "csharp13.dll: Pow, Exp, Log, the circle functions and the others of Math and MathF, with the bits of each result: the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 all print (dev9)" r["fault"], r["status"]=="RETURNED" & r["output"]==want & want~countStr(nl)>100
r=.DotNetMachines~runProgram(fileText(dir"csharp13.dll"),.array~of("beside"))
call ok "four calls where the runtime on Linux prints the float beside: the chip prints the correctly rounded one (Math.Cbrt(27) is 3)", r["output"]==fileText(dir"csharp13.rounded") & r["output"]\==fileText(dir"csharp13.linux") & r["output"]~makearray[1]=="Cbrt(27) = 3 (4008000000000000)"
bytes=fileText(dir"csharp14.dll"); want=fileText(dir"csharp14.expected"); want11=fileText(dir"csharp14.net11")
r=.DotNetMachines~runProgram(bytes)
call ok "csharp14.dll: decimal as programs use it (arithmetic that keeps the scale, rounding, overflow, Parse, the formats, conversions, lists, a bill with VAT): the" want~countStr(nl) "lines .NET 8, 9 and 10 print (dev10)" r["fault"], r["status"]=="RETURNED" & r["output"]==want & want~countStr(nl)>80
r=.DotNetMachines~runProgram(bytes,,,,,11)
call ok "the same run as .NET 11 prints what .NET 11 prints: (decimal)0.1 is 0.1000000000000000055511151231 there", r["output"]==want11 & want11\==want & want11~pos("0.1000000000000000055511151231")>0
want=fileText(dir"csharp15.expected"); t=""
do as over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(fileText(dir"csharp15.dll"),,,,,as)
  if r["status"]=="RETURNED" & r["output"]==want then t=t as
end
call ok "csharp15.dll: DateTime and TimeSpan as programs use them (parts, adding days and months, differences, 30 formats, Parse, the exceptions, working days of a month, dates in a list and as keys): the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 all print (dev11); run as" t, t=" 8 9 10 11" & want~countStr(nl)>90
/* dev13: System.Type and System.Enum.  csharp17 is what programs do most; csharp18 the less usual cases, and its first
   two lines are personality-dependent: the FullName of a generic type names the version of the runtime. */
want=fileText(dir"csharp17.expected"); t=""
do as over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(fileText(dir"csharp17.dll"),,,,,as)
  if r["status"]\=="RETURNED" | r["output"]\==want then t=t as
end
call ok "csharp17.dll: typeof, GetType, the names of 23 types, Enum.Parse, TryParse, IsDefined, GetNames, HasFlag, the formats, 6 exceptions: the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 print" t, t==""
t=""
do as over .array~of(8,9,10,11)
  want=fileText(dir"csharp18.expected"); if as>8 then want=fileText(dir"csharp18.net"as)
  r=.DotNetMachines~runProgram(fileText(dir"csharp18.dll"),,,,,as)
  if r["status"]\=="RETURNED" | r["output"]\==want then t=t as
end
call ok "csharp18.dll: the less usual cases (generic types, enums of all 8 integer types, 17 texts Parse does not take, 31 exceptions): the 65 lines each of .NET 8, 9, 10 and 11 prints, which differ in the version a FullName names" t, t==""
want=fileText(dir"csharp19.expected"); t=""
do as over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(fileText(dir"csharp19.dll"),,,,,as)
  if r["status"]\=="RETURNED" | r["output"]\==want then t=t as
end
call ok "csharp19.dll: Enum.IsDefined and Enum.GetName of 24 kinds of value for 7 enums (3 different exceptions), TryParse with a type, ToObject, GetHashCode, the white space Parse drops: the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 print" t, t==""
edge=fileText(dir"csharp20.dll")
call refusedCase edge,"fullname","the FullName of"
call refusedCase edge,"fold","upper case of a letter that is not ASCII"
t=""
do w over .array~of("guidvalue","genericname","guidname","hash32","foldexact","foldlong","valuesgeneric","samename","hash16","values","assignable"); r=.DotNetMachines~runProgram(edge,.array~of(w)); t=t||r["output"]~makearray~section(2)~toString("L","~")"|"; end
call ok "csharp20.dll: beside the two cases that are refused by name, eleven give what .NET 8 gives (three refused until 0.1-dev13, typeof(Guid).IsValueType until 0.1-dev18)", t=="True~done|List`1 System.Collections.Generic.List`1[Kind]~done|Guid System.Guid System~done|2~done|False True S~done|Requested value 'ÉÉ,a' was not found.~done|A~Bee~done|True Bee False Bee Kind True~done|1~done|A~Bee~done|True~done|"
/* dev14: foreach over a System.Array, GetHashCode of an int16 enum, one type against another */
want=fileText(dir"csharp21.expected"); t=""
do as over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(fileText(dir"csharp21.dll"),,,,,as)
  if r["status"]\=="RETURNED" | r["output"]\==want then t=t as
end
call ok "csharp21.dll: foreach over Enum.GetValues(type) and other arrays through IEnumerator, its two exceptions and Reset, the hash of int16 enums, IsAssignableFrom and IsSubclassOf of 20 types against each other, IsInstanceOfType: the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 print" t, t==""
/* dev15: delegates and lambdas */
do n over .array~of(22,23)
  want=fileText(dir"csharp"n".expected"); t=""
  do as over .array~of(8,9,10,11)
    r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),,,,,as)
    wanted=want~changestr("Version=8.0.0.0","Version="as".0.0.0")
    if r["status"]\=="RETURNED" | r["output"]\==wanted then t=t as
  end
  if n=22 then what="delegates and lambdas: static, instance, virtual, captured and curried, += and -=, == of two, Combine and Remove, what is thrown inside one"
  else what="delegates where the calls cross: events, recursion, a catch in the middle of a list, struct and interface methods, static initializers, generic delegate types, delegates in a List"
  call ok "csharp"n".dll:" what": the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 print" t, t==""
end
/* a list of methods that is half way through is state on the tape: 41 steps back and on again, over and over */
do n over .array~of(22,23)
  m=.DotNetMachines~image(fileText(dir"csharp"n".dll"),"",1000); turns=0
  do forever
    s=m~sprint(97); turns=turns+1
    if wordpos(s,"RETURNED REFUSED EXITED")>0 | turns>2000 then leave
    do 41; m~back; end
  end
  call ok "csharp"n".dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp"n".expected")
end
edge=fileText(dir"csharp24.dll")
call refusedCase edge,"text","the text of a delegate of a generic type"
call refusedCase edge,"dynamic","DynamicInvoke"
call refusedCase edge,"method","get_Method"
call refusedCase edge,"target","get_Target"
do w over .array~of("hash","invocations"); r=.DotNetMachines~runProgram(edge,.array~of(w)); call ok "csharp24.dll" w "is run since dev33", r["status"]=="RETURNED"; end
call refusedCase edge,"begin","BeginInvoke"
call runsCase edge,"sort","3|2|1"
call runsCase edge,"foreach","3|1|2"
call runsCase edge,"find","3"
r=.DotNetMachines~runProgram(edge,.array~of("compare"))
call ok "CompareTo of an int runs from 0.1-dev23, as on the runtime", r["output"]~left(18)=="asked: compare"nl"-1"nl
edge=fileText(dir"csharp21.dll")
call refusedCase edge,"arrays","an array of one type against an array of another"
r=.DotNetMachines~runProgram(fileText(dir"csharp21.dll"),.array~of("unknown"))
call ok "csharp21.dll: typeof(Guid).IsInstanceOfType of a text is False (refused until 0.1-dev18)", r["status"]=="RETURNED" & r["output"]~makearray~lastItem~strip=="done" & r["output"]~pos("False")>0
edge=fileText(dir"csharp20.dll")
want=fileText(dir"csharp16.expected"); t=""
do as over .array~of(8,9,10,11)
  r=.DotNetMachines~runProgram(fileText(dir"csharp16.dll"),,,,,as)
  if r["status"]=="RETURNED" & r["output"]==want then t=t as
end
call ok "csharp16.dll: the methods of string, char and StringBuilder (Substring, IndexOf, Replace, Split in 10 forms, Join in 8, Trim, Pad, comparisons, 12 exceptions, a small CSV, a path taken apart): the" want~countStr(nl) "lines .NET 8, 9, 10 and 11 all print (dev12); run as" t, t=" 8 9 10 11" & want~countStr(nl)>45
m=.DotNetMachines~load(dir"csharp12.dll"); p=m~program
s=p~enumSorted("U"); s2=p~enumSorted("B")
call ok "the names are sorted as the runtime sorts them, which does not keep the order of names with one value:" s[2]~toString("L"," ") "/" s2[2]~toString("L"," "), s[2]~toString("L"," ")=="r q p" & s2[2]~toString("L"," ")=="Uno One Zwei" & p~enumText("U",200)=="q" & p~enumText("F",1)=="Read" & p~enumText("F",0)=="None"

/* ---- a program with arguments, run for a host (dev3) ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp3.dll"),.array~of("one","two-three","four five"))
call ok "csharp3.dll: Main(string[] args) gets the arguments; what the runtime printed, and its exit code 21", r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp3.expected") & r["exitCode"]=21 & r["exception"]==""
r=.DotNetMachines~runProgram(fileText(dir"csharp3.dll"),.array~of("crash"))
call ok "an exception that no handler takes: its name, and the first line the runtime writes:" r["stderr"], r["status"]=="REFUSED" & r["exception"]=="System.DivideByZeroException" & r["stderr"]=="Unhandled exception. System.DivideByZeroException: Attempted to divide by zero." & r["output"]=="arguments: 1"nl"[crash]"nl & r["exitCode"]==""
r=.DotNetMachines~runProgram(fileText(dir"csharp3.dll"))
call ok "without arguments the array is empty, not null", r["output"]=="arguments: 0"nl & r["exitCode"]=0
r=.DotNetMachines~runProgram(fileText(dir"csharp1.dll"),,,50)
call ok "a host can stop a program after so many instructions", r["status"]=="STEP_LIMIT" & r["exitCode"]==""
r=.DotNetMachines~runProgram(fileText(dir"hello.dll"))
call ok "a Main that returns nothing ends with 0", r["status"]=="RETURNED" & r["exitCode"]=0

/* ---- what the reader found ---- */
i=.CilImage~new(fileText(dir"factorial.dll"),"factorial.dll"); p=i~read
call ok "the version text of the metadata:" i~runtimeVersion, i~runtimeVersion~left(1)=="v"
call ok "the tables: 2 methods, 1 method of another assembly", i~rows("06")=2 & i~rows("0A")=1 & i~rows("02")=2
call ok "a method lies at its relative virtual address", p~entryMethod~address>8192 & p~segments~items=2
m=.DotNetMachines~load(dir"factorial.dll")
call ok "a place is named by its method:" m~where(m~program~entry+3), m~where(m~program~entry+3)~pos("Program::Main+3")>0
x=m~cpu~instructionAt(m~program~entry+3)
call ok "an instruction is shown with the names of the metadata:" x~text, x~text=="call Program::Fact(int32)"
m=.DotNetMachines~load(dir"hello.dll")
x=m~cpu~instructionAt(m~program~entry)
call ok "a text of the #US heap:" x~text, x~text=='ldstr "Hello from CIL"'
m=.DotNetMachines~load(dir"guess.dll")
call ok "a parameter that is a pointer", m~program~methodList[1]~signature=="Program::Count(int32&)" & m~program~methodList[1]~argNames[1]=="counter"

/* ---- taken back ---- */
m=.DotNetMachines~load(dir"csharp1.dll"); snaps=.array~new
do 200; snaps~append(snapshot(m)); m~step; end
same=.true
do k=200 to 1 by -1; m~back; if snapshot(m)\==snaps[k] then same=.false; end
call ok "200 steps into the program of the C# compiler, and back: every state is what it was", same & m~steps=0
m~run(100000)
call ok "and on to the end", m~status=="RETURNED" & m~environment~output==fileText(dir"csharp1.expected")

/* ---- refused ---- */
good=fileText(dir"hello.dll")
call no "source text given as an assembly",.array~of(".method static void Main() cil managed { ret }")~toString,"NOT_AN_IMAGE"
call no "a file that is cut short",good~left(300),"BAD_IMAGE"
call no "a file cut in its metadata",good~left(800),"BAD_IMAGE"
cli=good~pos("48000000"x||"0200"x||"0500"x)
call ok "the CLI header is found in the fixture", cli>0
call no "an assembly with no entry point: a library",good~overlay("00000000"x,cli+20),"NO_ENTRY_POINT"
pe=c2d(good~substr(61,4)~reverse)
call no "a PE file with no CLI header",good~overlay("0000000000000000"x,pe+24+96+14*8+1),"NOT_MANAGED"
call no "a file with a wrong PE signature",good~overlay("XX",pe+1),"NOT_AN_IMAGE"
call no "metadata without its signature",good~changestr("BSJB","BSJX"),"BAD_IMAGE"
m=.DotNetMachines~load(dir"csharp1.dll")
ctor=m~program~methodList[4]
call ok "a method the program never calls is read and not run", ctor~codeSize>0

say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

broken:
  co=condition("O"); f=faultFrom(co)
  say "BROKEN" f~string f~hint "line" sigl
  exit 2

::requires "DotNetMachines.cls"
::options digits 45
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine no
  use arg what,bytes,code
  signal on syntax
  m=.DotNetMachines~image(bytes)
  call ok what "is refused with" code": it was accepted", .false
  return
syntax:
  co=condition("O"); f=faultFrom(co)
  call ok what "is refused with" code": got" f~string, f~code==code
  return
::routine runsCase                            /* refused until 0.1-dev23; what the .NET runtimes 8 and 11 print now */
  use arg bytes,what,want
  r=.DotNetMachines~runProgram(bytes,.array~of(what))
  call ok "the case" what "runs from 0.1-dev24, as on the runtime" r["fault"], r["status"]=="RETURNED" & r["output"]==("asked:" what"|"want"|")~changeStr("|","0A"x)
  return
::routine refusedCase
  use arg bytes,what,word,code="NOT_MODELLED"
  r=.DotNetMachines~runProgram(bytes,.array~of(what))
  text=""; if r["fault"]\==.nil then text=r["fault"]~string
  call ok "the case" what "is refused by name ("code":" word"), after what it printed before", r["status"]=="REFUSED" & text~pos(code)>0 & text~pos(word)>0 & r["output"]=="asked:" what||"0A"x
  return
::routine heapText                           /* what the collections of a machine hold, as one text */
  use arg m
  h=m~cpu~heap; t=""
  do n=1 to h~count
    c=h~at("C."n)
    if c==.nil then iterate
    t=t n":"h~at("CV."n)"("
    do v over c
      if v~isA(.array) then t=t v[1]~string"="v[2]~string","
      else t=t v~string","
    end
    t=t")"
  end
  return t
::routine fileText
  use arg path
  s=.stream~new(path)
  if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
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
::routine snapshot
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
