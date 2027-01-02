/* test_win_programs.rex -- the program door of a Windows machine: a file typed by its path.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. Needs this package only.
 * Without a processor nothing runs, and the shell says what the file is. A package that has a processor (oorexx_asm_machine with
 * .NET) subclasses WinProgramDoor; the test has a stand-in for it that runs nothing either and shows what it was handed.
 * The headers are made here: the smallest that a PE reader accepts. No real program is in this package.
 */
nl = "0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4."); .local~pc = pc
pc~mkdir("C:\tools")
pc~file("C:\tools\native.exe", pe("8664", "020B", 3, .false, .false))
pc~file("C:\tools\app.exe", pe("8664", "020B", 3, .true, .false))
pc~file("C:\tools\old32.exe", pe("014C", "010B", 2, .false, .false))
pc~file("C:\tools\lib.dll", pe("AA64", "020B", 3, .true, .true))
pc~file("C:\tools\hello.ps1", "'hello'"); pc~file("C:\tools\run.bat", "@echo off"); pc~file("C:\tools\notes.txt", "MZ is how a program begins")
say "what a file is"
i = .WinProgramDoor~kindOf(pc~node("C:\tools\app.exe")["data"], "C:\tools\app.exe")
call is 1, i["kind"] i["machine"] i["bits"] i["dotnet"] i["console"] i["library"], "pe x64 64 1 1 0"
i = .WinProgramDoor~kindOf(pc~node("C:\tools\old32.exe")["data"], "x.exe")
call is 2, i["kind"] i["machine"] i["bits"] i["dotnet"] i["console"] i["library"], "pe x86 32 0 0 0"
i = .WinProgramDoor~kindOf(pc~node("C:\tools\lib.dll")["data"], "lib.dll")
call is 3, i["kind"] i["machine"] i["dotnet"] i["library"] "/" .WinProgramDoor~words(i), "pe arm64 1 1 / PE arm64, .NET, a library"
call is "4 two letters MZ do not make a program", .WinProgramDoor~kindOf("MZ is how a program begins", "notes.txt")["kind"], "other"
call is "4b nor does a short file", .WinProgramDoor~kindOf("MZ", "a.exe")["kind"], "other"
say "no processor: nothing runs, and the shell says what the file is"
call is 5, T("C:\tools\app.exe"), "virtual PowerShell: running C:\tools\app.exe: it is a program for a processor (PE x64, .NET), and no processor is plugged into this machine. Nothing was done; this is not modelled."
call is 6, T("cd C:\tools; .\native.exe one two"), "virtual PowerShell: running C:\tools\native.exe: it is a program for a processor (PE x64, native), and no processor is plugged into this machine. Nothing was done; this is not modelled."
call is 7, T("& 'C:\tools\old32.exe'"), "virtual PowerShell: running C:\tools\old32.exe: it is a program for a processor (PE x86, native), and no processor is plugged into this machine. Nothing was done; this is not modelled."
call is "8 try does not hide it", T("try { C:\tools\app.exe } catch { 'hidden' }")~abbrev("virtual PowerShell: running C:\tools\app.exe: it is a program for a processor"), .true
call is "9 a script by its path: the shell runs it itself, after the execution policy (v0.1-dev28; tests/test_ps_scripts.rex)", T("C:\tools\hello.ps1")~abbrev("C:\tools\hello.ps1: File C:\tools\hello.ps1 cannot be loaded because running scripts is disabled"), .true
call is "10 a batch file runs (v0.1-dev31; tests/test_win_cmd.rex): this one is one line, @echo off", T("C:\tools\run.bat; ""[$LASTEXITCODE]"""), "[0]" || nl
call is 11, T("C:\tools\notes.txt"), "virtual PowerShell: opening C:\tools\notes.txt with the program that Windows keeps for such a file is not modelled."
call is "12 a file that is not there: PowerShell's own words", T("C:\tools\nothere.exe")~abbrev("The term 'C:\tools\nothere.exe' is not recognized as a name of a cmdlet, function, script file, or executable program."), .true
call is 13, T("C:\tools"), "virtual PowerShell: a folder typed as a command is not modelled."
say "a processor is plugged in (a stand-in)"
pc~programs = .TestProcessor~new
call is "14 the door gets the path, the words and what the header says", T("C:\tools\app.exe one -v two"), "ran C:\tools\app.exe [one|-v|two] as PE x64, .NET with " || pc~node("C:\tools\app.exe")["data"]~length || " bytes" || nl
call is "15 what it writes goes down the pipeline", T("(C:\tools\app.exe a | Measure-Object).Count"), "1" || nl
line = "ran C:\tools\native.exe [] as PE x64, native with" pc~node("C:\tools\native.exe")["data"]~length "bytes" || nl
call is "16 the exit code: $? straight after the program, then $LASTEXITCODE", T("C:\tools\native.exe; $?; $LASTEXITCODE"), line || "False" || nl || "3" || nl
call is "16b and of one that ends well", T("C:\tools\app.exe | Out-Null; $?; $LASTEXITCODE"), "True" || nl || "0" || nl
call is "17 by the call operator and a variable", T("$p = 'C:\tools\app.exe'; & $p x")~left(31), "ran C:\tools\app.exe [x] as PE "
call is "18 a script is still not the processor's", T("Set-ExecutionPolicy Bypass -Scope Process; C:\tools\hello.ps1"), "hello" || nl
call is "19 the door goes with a copy of the machine", pc~copy~programs~class~id, "TESTPROCESSOR"
call is "version", .WinProgramDoor~module_version, "0.1-dev75"
say passed "passed," failed "failed"
exit failed > 0
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2)~changeStr("0a"x, "|"); say "   not:" arg(3)~changeStr("0a"x, "|"); return

/* the smallest header: machine and magic in hex, the subsystem, .NET or not, a DLL or not */
::routine pe
  use strict arg machine, magic, subsystem, dotnet, dll
  at = 128
  s = "MZ" || copies("00"x, 58) || d2c(at, 4)~reverse || copies("00"x, at - 64)
  flags = 2; if dll then flags = flags + 8192
  coff = "PE" || "0000"x || x2c(machine)~reverse || copies("00"x, 14) || d2c(240, 2)~reverse || d2c(flags, 2)~reverse
  dirs = 96; if magic == "020B" then dirs = 112
  opt = x2c(magic)~reverse || copies("00"x, 66) || d2c(subsystem, 2)~reverse || copies("00"x, dirs - 70)
  d = copies("00"x, 14 * 8); if dotnet then d = d || d2c(8192, 4)~reverse || d2c(72, 4)~reverse; else d = d || copies("00"x, 8)
  return s || coff || opt || d || copies("00"x, 8)

::class TestProcessor subclass WinProgramDoor
::method binary
  use strict arg shell, path, node, words, info
  if path~caselessPos("native") > 0 then shell~exitOf(3); else shell~exitOf(0)
  return .array~of("ran" path "[" || words~makeString("L", "|") || "] as" self~class~words(info) "with" node["data"]~length "bytes")

::routine T
  signal on syntax name said
  r = .PsShell~new(.local~pc)~run(arg(1)); return r~out || r~err
  said: return condition("O")~message
::requires "PsShell.cls"
