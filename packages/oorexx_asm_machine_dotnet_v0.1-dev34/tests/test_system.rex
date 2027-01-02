/* test_system.rex - ordinary programs of C# 14 for .NET 10, and what they ask of the chip (dev32): methods of interfaces with a body, static
 * methods of interfaces, arrays with dimensions, ThrowIfNull and the like, Path, readers and writers, the system the host names.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 10.0.16 and 11.0.1 printed (csharp115, csharp116: also 8.0.34 and 9.0.23).  csharp112.windows is NOT measured
 * on Windows: it is what the published source of .NET 10 for Windows gave, compiled and run on Linux.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
do one over .array~of("110 10 interface methods with a body, ThrowIf..., TimeSpan.From... with whole numbers","111 10 generic maths: INumber<T> and its family, static abstract members","111r 11 the same from the optimising compiler",,
  "113 11 TextReader, TextWriter, Console.Out, OSPlatform","115 8 arrays with two to four dimensions","116 9 hash codes of floats, decimals and Guids; Array.Clear","117 10 the class Lock",,
  "118 10 survey: records, patterns, LINQ","119 10 survey: interfaces, a tree, events, generic maths, async","120 11 survey: 60 features of the language","120r 10 the same from the optimising compiler")
  parse var one n as what
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as)
  call ok "csharp"n".dll:" what, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")".expected")
  if n=113 then call ok "Console.Error is kept apart", r["errors"]=="to err"||"0A"x
end
bytes=fileText(dir"csharp112.dll")             /* Path: every 7th of 800 lines */
do system over .array~of("linux","windows")
  r=.DotNetMachines~runProgram(bytes,.array~of("7"),"",20000000,"",10,.nil,.nil,.nil,system); t=r["output"]
  if system=="windows" then do; call ok "the lines of a program on Windows end with two characters", t~countStr("0D0A"x)=t~countStr("0A"x); t=t~changeStr("0D0A"x,"0A"x); end
  call ok "Path on" system, r["status"]=="RETURNED" & t==fileText(dir"csharp112."system)
end
bytes=fileText(dir"csharp114.dll")             /* what hangs on the current folder */
call folder "linux",.nil,"begin_/a_","the current folder","/a"
call folder "linux",.nil,"begin_","a path that depends on the current folder","a"
call folder "linux","/home/x","begin_/home/x/a_/home/b_/home/x_x_1_","","a","../b"
call folder "windows","C:\Users\x","begin_C:\Users\x\a_C:\Users\b_C:\q_C:\Users\x\z_C:\w\v_C:\Users\x_C:\Users\x_x_2_","","a","..\b","\q","C:z","/w/v. ","C:"
call folder "windows","C:\","begin_C:\a_","the full path of D:z","a","D:z"
call folder "windows","C:\","begin_","the full path of a device (\\.\C:\a)","\\.\C:\a"
say .passed "passed," .failed "failed"
exit .failed>0
::routine folder
  use arg system,folder,output,why
  r=.DotNetMachines~runProgram(fileText(.context~package~name~left(.context~package~name~lastPos("/"))"assemblies/csharp114.dll"),arg(5,"A"),"",20000000,"",10,.nil,.nil,.nil,system,folder)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  call ok system "in" folder":" arg(5,"A")~toString("L"," "), r["output"]~changeStr("0D"x,"")~changeStr("0A"x,"_")==output & text==why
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
