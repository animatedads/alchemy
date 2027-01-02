/* test_generics.rex - the generic classes and methods of a program (dev23).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1 printed, each the same (tests/assemblies/README.md). */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"

/* ---- what the runtime printed ---- */
do one over .array~of("43 8 classes, methods, structs, delegates and enums with types; EqualityComparer, IComparable, new T()",,
  "43r 9 the same from the optimising compiler","44 10 implementations under the name of the interface, yield, foreach over every kind of thing",,
  "45 11 in and out, classes inside generic classes, casts, comparers, hash codes, which interfaces a value has","45r 8 the same from the optimising compiler",,
  "46 9 generic methods that are virtual, of an interface, implemented by name; a visitor; Maybe<T>; currying","47 10 types without an end: as many are made as are used",,
  "48 11 a catch of Oops<T> with a filter, a switch and numbers of 8 bytes between the tokens, foreach (object x in ...)","48r 9 the same from the optimising compiler")
  parse var one n as what
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as)
  call ok "csharp"n".dll:" what "- what .NET" as "printed", r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")".expected")
end

/* ---- what is not known is refused, and not answered with no ---- */
r=.DotNetMachines~runProgram(fileText(dir"csharp49.dll"),.array~new,"",20000000)
text=""; if r["fault"]\==.nil then text=r["fault"]~string
call ok "whether 5 is an ISpanFormattable is refused by name:" text, r["output"]=="asked"||"0A"x & text~pos("whether System.Int32 is a System.ISpanFormattable")>0

/* ---- steps back: a copy that is made on the way changes nothing that a step back must restore ---- */
m=.DotNetMachines~load(dir"csharp46.dll")
do 20000
  s=m~sprint(97)
  if wordpos(s,"RETURNED REFUSED EXITED")>0 then leave
  do 41; m~back; end
end
call ok "csharp46.dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp46.expected")
m=.DotNetMachines~load(dir"csharp46.dll"); m~run(1000000); total=m~steps
m~goTo(total%3); early=m~environment~output; m~goTo(1); nothing=m~environment~output; m~goTo(total%3)
call ok "from the end to the beginning and forward to a third of the way: the same output there", nothing=="" & m~environment~output==early & early\==""
m~run(1000000)
call ok "and on to the end", m~status=="RETURNED" & m~environment~output==fileText(dir"csharp46.expected") & m~steps=total

/* ---- what is made ---- */
m=.DotNetMachines~load(dir"csharp43.dll"); p=m~cpu~program
c=p~classes["Stack2`1<int32>"]
call ok "Stack2`1<int32> is a class of its own, made of Stack2`1", c~template==p~classes["Stack2`1"] & c~types[1]=="int32"
f=.nil; do x over c~fields; if x~name=="top" then f=x; end
call ok "its field top is a Node`1<int32>:" f~type, f~type=="class Node`1<int32>"
waiting=0; do x over p~methodList; if x~job\==.nil then waiting=waiting+1; end
call ok "the instructions of a copy are made when it is entered:" waiting "copies wait before the first step", waiting>20
m~run(2000000)
left=0; do x over p~methodList; if x~job\==.nil then left=left+1; end
call ok "after the run" left "were never entered", m~status=="RETURNED" & left>0
places=.set~new; twice=0
do x over p~methodList
  if x~codeSize=0 | x~template==.nil then iterate
  if places~hasIndex(x~address) then twice=twice+1
  places~put(x~address)
end
call ok "no two copies lie at one address", twice=0

/* ---- the names ---- */
n=.CilTypeNames
s=n~split("A/<>c__0`1<class B`2<int32,string>,valuetype C>")
call ok "the types of a class of the compiler are found from the end of its name:" s[1] "|" s[2]~toString("L"," | "), s[1]=="A/<>c__0`1" & s[2]~items=2 & s[2][1]=="class B`2<int32,string>"
call ok "a name without types has none", n~split("P/<>c")==.nil & n~split("<Main>b__0")==.nil
call ok "!0 and !!0 are told apart, and !1 from !10", n~put("X<!0,!!0,!1>",.array~of("a","b"),.array~of("c"))=="X<a,c,b>" & n~put("!10",.array~of(0,1,2,3,4,5,6,7,8,9,"t"))=="t"
call ok "names for a person:" cilRuntimeName("class A`1/B`1<int32,class C>"), cilRuntimeName("class A`1/B`1<int32,class C>")=="A`1+B`1[System.Int32,C]"

say .passed "passed," .failed "failed"
exit .failed>0
::routine ok
  use arg what,right
  if right then do; .local~passed=.passed+1; return; end
  .local~failed=.failed+1; say "FAILED" what
::routine fileText
  use arg path
  s=.stream~new(path)
  if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::requires "DotNetMachines.cls"
