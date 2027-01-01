/* test_linq.rex - the second assembly (guest/guest.dll): LINQ, HashSet, Queue, Stack, Dictionary, sorts with a comparison (dev24).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34, 9.0.23 and 10.0.16 printed; .net11 where 11.0.1 has another text. */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
do one over .array~of("50 8 expected LINQ, 43 lines","50r 9 expected the same from the optimising compiler","50 11 net11 the same as .NET 11",,
  "51 10 expected keys with an Equals of their own, sets, queues, stacks, members of List and Array, tuples, sorts in the order of .NET","51r 11 expected the same from the optimising compiler",,
  "52 9 expected the order of texts, the names of the classes of yield","54 8 expected sequences without elements","54 11 net11 the same as .NET 11",,
  "59 8 expected keys of the program beside keys of the library; a sort that goes so deep that it takes the heap, 11715 comparisons","60 10 expected a comparer that only ToDictionary is given",,
  "61 8 expected Nullable<T>: lifted operators, boxes, comparers, LINQ on it","61r 10 expected the same from the optimising compiler","61 11 net11 the same as .NET 11",,
  "62 9 expected SortedDictionary, SortedList, SortedSet, LinkedList, PriorityQueue","62r 11 expected the same from the optimising compiler","63 10 expected their edges",,
  "64 11 expected what 60 members say to an argument they do not take","65 8 expected every CopyTo with five places to copy to","65 9 net11 the same as .NET 9")
  parse var one n as file what
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as)
  call ok "csharp"n".dll:" what, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")"."file)
end
/* How often a query calls the program: 123 questions; the answers are all the same, and the calls but for the 11 lines that README.md names */
r=.DotNetMachines~runProgram(fileText(dir"csharp56.dll"),.array~new,"",20000000,"",8)
want=fileText(dir"csharp56.net8")~makeArray; got=r["output"]~makeArray; answers=0; calls=0
do k=1 to want~items
  if want[k]==got[k] then iterate
  calls=calls+1; if want[k]~substr(want[k]~lastPos("=")+1)\==got[k]~substr(got[k]~lastPos("=")+1) then answers=answers+1
end
call ok "csharp56.dll: of" want~items "lines" answers "have another answer and" calls "another number of calls", got~items=want~items & answers=0 & calls=8
/* the type of a query is not guessed */
r=.DotNetMachines~runProgram(fileText(dir"csharp58.dll")); text=""; if r["fault"]\==.nil then text=r["fault"]~string
call ok "a query as a text is refused by name; a HashSet, a Stack and a List are shown:" text, text~pos("a class of the inside of the .NET library")>0 & r["output"]~makeArray~items=3
/* steps back through the second assembly */
m=.DotNetMachines~load(dir"csharp54.dll")
do 20000
  s=m~sprint(97); if wordpos(s,"RETURNED REFUSED EXITED")>0 then leave
  do 41; m~back; end
end
call ok "csharp54.dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp54.expected")
/* what is read, and when */
m=.DotNetMachines~load(dir"csharp43.dll"); before=m~program~methodList~items; m~run(2000000)
known=(m~program~classes["System.Linq.Enumerable"]==.nil)
call ok "a program that names nothing of it does not read it", known
m=.DotNetMachines~load(dir"csharp50.dll"); p=m~program; g=p~generics; missing=""
do name over (g~TYPES)~makeArray(" "); if p~classes[name]==.nil then missing=missing name; end
do pair over .array~of("Alchemy.ListMore" g~LISTMORE g~LISTOWN,"Alchemy.ArrayMore" g~ARRAYMORE)
  parse var pair home names
  do n over names~makeArray(" ")
    found=.false; do x over p~classes[home]~methods; if x~name~substr(x~name~lastPos("::")+2)==n then found=.true; end
    if \found then missing=missing home"::"n
  end
end
call ok "every class and member that CilGenerics says it has is there" missing, missing==""
/* a culture */
do c over .array~of(" expected","en-GB gb")
  parse var c culture " " file; if c~left(1)==" " then culture=""
  r=.DotNetMachines~runProgram(fileText(dir"csharp57.dll"),.array~new,"",5000000,"",.nil,.nil,.nil,culture)
  call ok "csharp57.dll: dates in the culture '"culture"' as .NET writes and reads them", r["output"]==fileText(dir"csharp57."file)
end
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
