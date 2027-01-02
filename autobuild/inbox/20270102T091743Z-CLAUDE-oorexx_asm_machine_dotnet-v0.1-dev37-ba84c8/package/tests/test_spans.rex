/* test_spans.rex - Span<T>, Memory<T>, MemoryExtensions, stackalloc, Index, Range, ArraySegment<T>, pointers into blocks (dev31).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1 printed: all four the same.  csharp108 and csharp109 were
 * made by the C# compiler 5.0.0 (C# 14) for .NET 10, and .NET 10.0.16 and 11.0.1 print the same.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
do one over .array~of("103 8 the spans of daily C#","103r 11 the same from the optimising compiler","104 8 what each member checks and says",,
  "105 8 segments, ranges, sorting with items, unsafe pointers, 120 random splits and searches","105r 10 the same from the optimising compiler","106 9 IComparable of values in boxes, code pages",,
  "108 10 a program of C# 14 for .NET 10: params ReadOnlySpan, first-class spans, extension members","109 11 Console.WriteLine with a format, and the members of .NET 9 and 10 at their edges")
  parse var one n as what
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as)
  call ok "csharp"n".dll:" what, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")".expected")
end
bytes=fileText(dir"csharp107.dll")             /* what is refused, by its name */
do one over .array~of("neg STACK_OVERFLOW: localloc of","reuse NOT_MODELLED: stind.i4 through a pointer into a block that a Span was made of","other NOT_MODELLED: a second span",,
  "layout NOT_MODELLED: sizeof valuetype P/Ex","pack NOT_MODELLED: sizeof valuetype P/Pk","outside OUTSIDE_BLOCK: ldind.i4 takes 4 byte(s) at offset 8 of a block of 8",,
  "empty NOT_MODELLED: MemoryMarshal.GetReference of an empty span","any NOT_MODELLED: SplitAny with texts","step NOT_MODELLED: a pointer 1 element(s) from local variable","as NOT_MODELLED: Unsafe.As from int32 to float32")
  parse var one word text
  r=.DotNetMachines~runProgram(bytes,.array~of(word),"",20000000); shown=""
  if r["fault"]\==.nil then shown=r["fault"]~string
  call ok "refused:" word "("shown")", r["status"]=="REFUSED" & r["output"]=="begin"||"0A"x & shown~pos(text)=1
end
/* blocks and spans are state: 41 steps back after every 97 */
m=.DotNetMachines~load(dir"csharp103.dll")
do 200000
  s=m~sprint(97); if wordpos(s,"RETURNED REFUSED EXITED")>0 then leave
  do 41; m~back; end
end
call ok "csharp103.dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp103.expected")
say .passed "passed," .failed "failed"
exit .failed>0
::routine ok
  use arg what,right
  if right then do; .local~passed=.passed+1; return; end
  .local~failed=.failed+1; say "FAILED" what
::routine fileText
  use arg name
  s=.stream~new(name); if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::requires "DotNetMachines.cls"
::options digits 30
