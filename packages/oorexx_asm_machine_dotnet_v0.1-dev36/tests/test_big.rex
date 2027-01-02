/* test_big.rex - BigInteger, Int128 and UInt128 (dev34): edges, formats, parsing, conversions, random values, and what is refused.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34 printed, .net9, .net10 and .net11 what the later ones printed where they differ.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
.local~dir=here"assemblies/"
do one over .array~of("127 8 BigInteger: 22 values with each other","127 11 the same","128 8 BigInteger: formats, parsing, conversions, logarithms, generic maths","128 11 the same",,
  "129 8 Int128 and UInt128","129 10 the same","130 9 random values of all three","130 11 the same")
  parse var one n as what
  want=""; do v=as to 9 by -1 while want==""; want=fileText(.dir"csharp"n".net"v); end
  if want=="" then want=fileText(.dir"csharp"n".expected")
  r=.DotNetMachines~runProgram(fileText(.dir"csharp"n".dll"),.array~new,"",200000000,"",as)
  call ok "csharp"n".dll on .NET" as":" what, r["status"]=="RETURNED" & r["output"]==want
end
call case "","a BigInteger: a power with the exponent 200000 would have more than 30000 digits","0"
call case "","a BigInteger: a product would have more than 30000 digits","1"
call case "","a BigInteger: a shift by 2000000 would have more than 30000 digits","2"
call case "",'the text "1.5" as a BigInteger with NumberStyles 111',"3"
call case "15","","4"
call case "","BigInteger.ToString with 99999 digits","5"
call case "10142","","6"
call case "869,400","","7"
say .passed "passed," .failed "failed"
exit .failed>0
::routine case
  use arg output,why,n
  r=.DotNetMachines~runProgram(fileText(.dir"csharp131.dll"),.array~of(n),"",200000000,"",8)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  got=r["output"]~changeStr("0A"x,"")
  call ok "csharp131 case" n":" got "|" text, got=="begin,"output & text==why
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
