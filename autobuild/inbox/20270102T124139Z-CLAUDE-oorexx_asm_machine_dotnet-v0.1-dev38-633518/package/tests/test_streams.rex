/* test_streams.rex - MemoryStream, a Stream of the program, StreamReader, StreamWriter, BinaryReader, BinaryWriter, encodings (dev35).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34, 9.0.23 and 10.0.16 printed, csharp133.net11 what 11.0.1 printed (one text differs).
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
.local~dir=here"assemblies/"
do one over .array~of("133 8 MemoryStream, readers and writers","133 11 the same","134 9 encodings, and how often a stream is asked","134 11 the same")
  parse var one n as what
  want=""; do v=as to 9 by -1 while want==""; want=fileText(.dir"csharp"n".net"v); end
  if want=="" then want=fileText(.dir"csharp"n".expected")
  r=.DotNetMachines~runProgram(fileText(.dir"csharp"n".dll"),.array~new,"",200000000,"",as)
  call ok "csharp"n".dll on .NET" as":" what, r["status"]=="RETURNED" & r["output"]==want
end
call case "","System.Text.Encoding::GetString(uint8[]) of bytes that are no UTF-8, with an encoding that throws","0"
call case "","a StreamReader for UTF-32","1"
call case "",'Encoding.GetEncoding("koi8-r")',"2"
call case "","the encoding 12000","3"
call case "","BinaryReader.Read of a character above U+FFFF","4"
call case "","the method System.IO.File::Exists(string) of another assembly","5"
call case "","newobj System.IO.StreamReader::.ctor(string): an object of a class of another assembly","6"
call case "","half a pair of surrogates at the end of a StreamWriter","7"
call case "AéAé","","8"
say .passed "passed," .failed "failed"
exit .failed>0
::routine case
  use arg output,why,n
  r=.DotNetMachines~runProgram(fileText(.dir"csharp135.dll"),.array~of(n),"",200000000,"",8)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  got=r["output"]~changeStr("0A"x,"")
  call ok "csharp135 case" n":" got "|" text, got=="begin,"output & text==why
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
