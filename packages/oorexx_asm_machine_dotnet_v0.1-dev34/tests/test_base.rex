/* test_base.rex - the base library of dev26: formats, cultures, Convert, StringBuilder, Lazy, Random, Stopwatch, class initializers.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34, 9.0.23 and 10.0.16 printed; .net11 where 11.0.1 has another text; .gb under LANG=en_GB. */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
do one over .array~of("67 11 net11 75 formats on 38 numbers as .NET 11","67 9 gb the same in the culture en-GB",,
  "68 8 expected providers of formats, StringBuilder, Lazy, Random with a seed, Stopwatch","69 11 net11 34 composite formats and 42 texts as four types in 14 number styles",,
  "70 9 expected Lazy in its modes, Random, FormattableString, IFormattable of the program, cultures, Parse of every whole number",,
  "71 8 expected System.Convert: 14 targets from texts, floats, decimals, whole numbers and objects; bases; Base64","71 11 net11 the same as .NET 11",,
  "72 10 expected initializers of classes that fail, 46 texts in four bases as eight types, encodings","73 8 expected TypeInitializationException, TargetInvocationException, objects that Activator makes","73r 11 expected the same from the optimising compiler",,
  "74 9 expected texts that are no dates","75 8 expected 88 calls of StringBuilder at the edge","75r 11 expected the same from the optimising compiler",,
  "76 10 expected infinities, defaults and the names of months in two cultures","77 8 expected zeros with a sign in formats with sections","77 11 net11 the same as .NET 11","78 9 expected the culture of a call that failed is gone; bytes that are no UTF-8",,
  "81 9 expected formats of TimeSpan, texts as a TimeSpan (dev27)","82 9 expected 51 texts as a date in six ways, ParseExact, 35 formats of a date","82 10 net10 the same as .NET 10","82 11 net11 the same as .NET 11",,
  "83 8 expected 64 unusual ways to write a date, in two cultures","84 10 expected a fraction that may be missing","84 11 net11 the same as .NET 11",,
  "85 9 expected the other members of DateTime and TimeSpan","86 8 expected DateTimeOffset","86 11 net11 the same as .NET 11","86r 10 net10 the same from the optimising compiler","87 9 expected days or hours in front, products to the nearest tick",,
  "94 8 expected DateOnly and TimeOnly (dev29)","98 10 expected 29 texts and 41 formats as a day and as a time, in two cultures","98r 11 net11 the same from the optimising compiler, as .NET 11",,
  "95 9 expected Math: rounding with digits and modes, Clamp, DivRem, BigMul, bits of a float, static members of the numbers","95 11 net11 the same as .NET 11, which rounds the exact value",,
  "99 10 expected texts searched with a comparison, a place and a length; Split, Replace, CopyTo, Compare")
  parse var one n as file what
  culture=.nil; if file~left(2)=="gb" then culture="en-GB"
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as,"2027-01-01T09:00:00",.nil,culture)
  call ok "csharp"n".dll:" what, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")"."file)
end
do as over .array~of(8,11)                     /* random values: the program makes the same from the same seed (dev29) */
  r=.DotNetMachines~runProgram(fileText(dir"csharp100.dll"),.array~of("60","29"),"",20000000,"",as)
  call ok "csharp100.dll: 120 lines of random values for Math as .NET" as, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp100."word("expected net11",1+(as=11)))
end
/* the same with steps taken back: an exception out of an initializer, a culture that was set, a Random */
do n over .array~of(73,77)
  m=.DotNetMachines~load(dir"csharp"n".dll")
  do 200000
    s=m~sprint(97); if wordpos(s,"RETURNED REFUSED EXITED")>0 then leave
    do 41; m~back; end
  end
  call ok "csharp"n".dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp"n".expected")
end
/* every text of a number that is written is read as the same number again */
n=0; bad=0
do v over .array~of(0,1,-1,127,-128,255,32767,-32768,65535,2147483647,-2147483648,4294967295,9223372036854775807,18446744073709551615)
  do style over .array~of(7,111,511)
    n=n+1; t=v; if style=511 then t=" "v" "
    r=.CilStyles~read(t,style); w=r[2]; if r[1] then w=-w
    if w\=v then bad=bad+1
  end
end
call ok n "whole numbers written and read in three styles," bad "changed", bad=0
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
