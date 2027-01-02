/* test_door.rex - the CIL chip plugged into a Windows machine of Steel Cage: a .NET program typed by its path runs.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Needs src of oorexx_steel_cage_machines (0.1-dev25 or later) on REXX_PATH: its PsShell.cls, used as it is.
 * The programs are those of tests/assemblies, which the C# compiler and ilasm wrote. */
signal on syntax name broken
.local~passed=0; .local~failed=0
nl="0A"x
here=.context~package~name; here=here~left(here~lastPos("/")); dir=here"assemblies/"
pc=.WinPC~fromContext("Windows 11 with PowerShell 7.4."); .local~pc=pc
pc~mkdir("C:\tools")
do f over .array~of("hello","csharp1","csharp2","csharp3","csharp4","csharp5","csharp6","csharp24","csharp9","factorial")
  pc~file("C:\tools\"f".exe",fileText(dir||f".dll"))
end
native=fileText(dir"csharp1.dll"); pe=c2d(native~substr(61,4)~reverse)
pc~file("C:\tools\native.exe",native~overlay("0000000000000000"x,pe+24+96+14*8+1))        /* the same file without its CLI header */
pc~file("C:\tools\broken.exe",fileText(dir"csharp1.dll")~changestr("BSJB","BSJX"))

before=T("C:\tools\csharp1.exe")
call ok "without a processor the machine says what the file is:" before, before~pos("PE x86, .NET")>0 | before~pos(".NET), and no processor is plugged")>0
pc~programs=.WinDotNetDoor~new
no=T("C:\tools\hello.exe")
call ok "a library is not started by its path, as on Windows (ilasm was told to write a .dll):" no, no~pos(".NET, a library), and no processor is plugged")>0
call ok "a program of the C# compiler prints on the Windows machine what the .NET runtime printed", T("C:\tools\csharp1.exe")==fileText(dir"csharp1.expected")
call ok "its arguments reach Main(string[] args)", T("C:\tools\csharp3.exe one two-three 'four five'")==fileText(dir"csharp3.expected")
call ok "what Main returns is $LASTEXITCODE, and $? is False for it", T("C:\tools\csharp3.exe one two-three 'four five' | Out-Null; $?; $LASTEXITCODE")=="False"nl"21"nl
call ok "a program that ends with 0: $? is True", T("C:\tools\csharp1.exe | Out-Null; $?; $LASTEXITCODE")=="True"nl"0"nl
call ok "what it writes goes down the pipeline", T("(C:\tools\csharp1.exe | Measure-Object).Count")=="8"nl
call ok "and can be searched", T("C:\tools\csharp1.exe | Select-String gcd")~pos("gcd of 1071 and 462")>0
call ok "by the call operator, from its folder", T("cd C:\tools; & .\csharp3.exe a")=="arguments: 1"nl"[a]"nl
call ok "a program with classes, virtual calls and boxing runs on the Windows machine", T("C:\tools\csharp4.exe")==fileText(dir"csharp4.expected")
call ok "a program with List, Dictionary, structs and texts with holes runs on the Windows machine (dev6)", T("C:\tools\csharp6.exe")==fileText(dir"csharp6.expected")
call ok "its lines can be counted and searched", T("(C:\tools\csharp6.exe | Select-String dictionary).Count")=="2"nl
edge=T("C:\tools\csharp24.exe method")
call ok "a program that needs what is not modelled: the machine says what it is, by name:" edge~translate(" ",nl)~left(160), edge~pos("NOT_MODELLED")>0 & edge~pos("get_Method")>0 & edge~pos("done")=0
call ok "a program with floats, formats and enum names runs on the Windows machine (dev7)", T("C:\tools\csharp9.exe")==fileText(dir"csharp9.expected")
own=T("C:\tools\csharp5.exe; $LASTEXITCODE")
call ok "a program that catches its exceptions and ends with one of its own class: the output, the line of the runtime, the exit code", own~pos(fileText(dir"csharp5.expected"))=1 & own~pos("Unhandled exception. MyError: at the end")>0 & own~pos("-532462766")>0
crash=T("C:\tools\csharp3.exe crash; $LASTEXITCODE")
call ok "an exception that no handler takes: what was written, the runtime's line, and the exit code of Windows:" crash~changestr(nl,"|"), crash~pos("arguments: 1"nl"[crash]"nl)>0 & crash~pos("Unhandled exception. System.DivideByZeroException: Attempted to divide by zero.")>0 & crash~pos("-532462766")>0
no=T("C:\tools\native.exe")
call ok "a program that is not .NET goes on to the plain refusal:" no, no~pos("native), and no processor is plugged into this machine")>0
no=T("C:\tools\broken.exe")
call ok "a .NET program that cannot be read is refused with the reason:" no, no~pos("cannot be read as a .NET assembly")>0 & no~pos("BAD_IMAGE")>0
no=T("C:\tools\csharp2.exe")
call ok "csharp2 reads the console, and the door has no input: it says no input and still ends with 3", no~pos("no input")>0 & T("C:\tools\csharp2.exe | Out-Null; $LASTEXITCODE")=="3"nl
d=.WinDotNetDoor~new; d~limit=50; pc~programs=d
no=T("C:\tools\csharp1.exe")
call ok "a program that runs too long is stopped and the shell says so:" no, no~pos("stopped after 50 instructions")>0
call ok "the door answers its version", .WinDotNetDoor~module_version~left(5)=="0.1-d" & .WinDotNetDoor~hasMethod("MODULE_LASTCHANGED")
/* oorexx_steel_cage_machines 0.1-dev31: one line makes the .NET door the door of every Windows machine of the process */
if .WinProgramDoor~hasMethod("STANDARD") then do
  .WinProgramDoor~standard=.WinDotNetDoor
  other=.WinPC~fromContext("Windows 11 with PowerShell 7.4."); other~mkdir("C:\apps"); other~file("C:\apps\app.exe",fileText(dir"csharp1.dll"))
  .local~pc=other; got=T("C:\apps\app.exe"); .local~pc=pc
  .WinProgramDoor~standard=.WinProgramDoor
  call ok "with .WinProgramDoor~standard = .WinDotNetDoor a new Windows machine runs .NET programs without being told", got==fileText(dir"csharp1.expected")
  .local~pc=.WinPC~fromContext("Windows 11 with PowerShell 7.4."); .local~pc~mkdir("C:\apps"); .local~pc~file("C:\apps\app.exe",fileText(dir"csharp1.dll"))
  got=T("C:\apps\app.exe"); .local~pc=pc
  call ok "and when the standard is put back, a new machine has no processor again", got~pos("no processor is plugged")>0
end
else say "  not checked: this oorexx_steel_cage_machines has no WinProgramDoor~standard (0.1-dev31 has it)"
pc~programs=.WinDotNetDoor~new; pc~file("C:\apps\vars.exe",fileText(dir"csharp125.dll")); .local~pc=pc      /* dev35: the variables of the machine */
s=.PsShell~new(pc); r=s~run("$env:Shop='Paisley'; C:\apps\vars.exe 5 shop"); t=r~out||r~err
call ok "a program sees the variables of its machine:" t~makearray~toString("L","/"), t~pos("Paisley,null")>0
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0
broken:
  co=condition("O"); say "BROKEN" co~message "line" sigl; exit 2
::requires "SteelCageDotNet.cls"
::options digits 45
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine T
  signal on syntax name said
  r=.PsShell~new(.local~pc)~run(arg(1)); return r~out||r~err
  said: return condition("O")~message
::routine fileText
  use arg path
  s=.stream~new(path)
  if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
