/* test_ps_start.rex -- v0.1-dev30: $input, Get-Command and Start-Process.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. Needs this package only.
 * Checks 1 to 4 ($input) and 5 to 12 (Get-Command of a function, a script and a name that is not there) were compared with
 * PowerShell 7.4.6 on Linux on 2026-12-31. Start-Process starts a program of Windows: its words are from general knowledge of
 * Windows. The processor is a stand-in that shows what it was handed.
 */
nl = "0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows Server 2022 with PowerShell 7.4.")
pc~mkdir("C:\tools"); pc~cwd = "C:\tools"
at = 128
s = "MZ" || copies("00"x, 58) || d2c(at, 4)~reverse || copies("00"x, at - 64)
coff = "PE" || "0000"x || x2c("8664")~reverse || copies("00"x, 14) || d2c(240, 2)~reverse || d2c(2, 2)~reverse
opt = x2c("020B")~reverse || copies("00"x, 66) || d2c(3, 2)~reverse || copies("00"x, 112 - 70)
pc~file("C:\tools\app.exe", s || coff || opt || copies("00"x, 14 * 8) || d2c(8192, 4)~reverse || d2c(72, 4)~reverse || copies("00"x, 8))
pc~file("C:\tools\in.ps1", """got: $(@($input) -join '+')""" || nl); pc~file("C:\tools\hello.ps1", "'hi'")
pc~programs = .TestProcessor~new
sh = .PsShell~new(pc); sh~keep = .true; .local~sh = sh
head = nl || "CommandType     Name                                               Version    Source" || nl || "-----------     ----                                               -------    ------" || nl
say "$input: what was piped to a script file or a function"
call is 1, T("""a"",""b"" | ./in.ps1; ""--1"""), "got: a+b" || nl || "--1"
call is 2, T("./in.ps1; ""--2"""), "got: " || nl || "--2"
call is 3, T("function Sum { $t = 0; foreach ($x in $input) { $t += $x }; $t }; 1,2,3 | Sum; ""--3"""), "6" || nl || "--3"
call is 4, T("function Cnt { @($input).Count }; 5,6 | Cnt; Cnt; ""--4"""), "2" || nl || "0" || nl || "--4"
call is "4b at the prompt it is not modelled, and said", T("$input"), "virtual PowerShell: the variable $input outside a function or a script file is not modelled."
say "Get-Command"
call is 5, T("function G { ""g"" }; Get-Command G"), head || "Function        G                                                             "
call is 6, T("Get-Command ./hello.ps1"), head || "ExternalScript  hello.ps1                                                     C:\tools\hello.ps1"
call is 7, T("(Get-Command ./hello.ps1).Source; (Get-Command ./hello.ps1).Name; (Get-Command G).CommandType"), "C:\tools\hello.ps1" || nl || "hello.ps1" || nl || "Function"
call is 8, T("Get-Command nothere"), "Get-Command: The term 'nothere' is not recognized as a name of a cmdlet, function, script file, or executable program." || nl || "Check the spelling of the name, or if a path was included, verify that the path is correct and try again."
call is 9, T("Get-Command nothere -ErrorAction SilentlyContinue; ""--5 $?"""), "--5 False"
call is 10, T("if (Get-Command G -ErrorAction SilentlyContinue) { ""there"" }"), "there"
call is "11 the current folder is not asked for a bare name", T("Get-Command app -ErrorAction SilentlyContinue; ""$?"""), "False"
call is "12 through PATH: a program and a script", T("$env:PATH += ';C:\tools'; Get-Command app, hello"), head || "Application     app.exe                                            0.0.0.0    C:\tools\app.exe" || nl || "ExternalScript  hello.ps1                                                     C:\tools\hello.ps1"
call is "13 a cmdlet is there, and its table is not kept", T("Get-Command Get-ChildItem")~abbrev("virtual PowerShell: Get-Command of a cmdlet or an alias (Get-ChildItem is there;") T("Get-Command Get-Random"), "1 virtual PowerShell: Get-Command of the cmdlet Get-Random is not modelled."
say "Start-Process"
call is "14 a window of its own: nothing is seen here", T("Start-Process app.exe"), ""
call is "15 in this window; the list is joined and split again; $LASTEXITCODE is not touched", T("Start-Process app.exe -ArgumentList 'one two', 3 -NoNewWindow -Wait; ""[$LASTEXITCODE]"""), "ran C:\tools\app.exe [one|two|3] in C:\tools" || nl || "[]"
call is 16, T("$p = Start-Process .\app.exe fail -PassThru -Wait; $p.ExitCode; $p.HasExited; $p.Name; ""[$LASTEXITCODE] $?"""), "3" || nl || "True" || nl || "app" || nl || "[] True"
call is 17, T("Start-Process app -RedirectStandardOutput C:\tools\out.txt -ArgumentList x; Get-Content C:\tools\out.txt"), "ran C:\tools\app.exe [x] in C:\tools"
call is 18, T("Start-Process nothere.exe"), "Start-Process: This command cannot be run due to the error: An error occurred trying to start process 'nothere.exe' with working directory 'C:\tools'. The system cannot find the file specified."
call is "19 what it writes in this window is not in the pipeline", T("$x = Start-Process app -NoNewWindow; ""x=[$x]"""), "ran C:\tools\app.exe [] in C:\tools" || nl || "x=[]"
call is 20, T("Start-Process app -WorkingDirectory C:\Windows -NoNewWindow; (Get-Location).Path"), "ran C:\tools\app.exe [] in C:\Windows" || nl || "C:\tools"
call is 21, T("Start-Process app -WorkingDirectory C:\nothere"), "Start-Process: Cannot validate argument on parameter 'WorkingDirectory'. The directory C:\nothere does not exist."
call is "22 a program before it keeps its exit code", T("C:\tools\app.exe fail | Out-Null; Start-Process app; ""[$LASTEXITCODE]"""), "[3]"
call is "23 not modelled, and said", T("Start-Process notepad") "/" T("Start-Process C:\tools\hello.ps1") "/" T("Start-Process app -Verb RunAs"), "virtual PowerShell: Start-Process of the program notepad is not modelled. / virtual PowerShell: Start-Process of C:\tools\hello.ps1 (Windows opens it with the program that it keeps for such a file) is not modelled. / virtual PowerShell: Start-Process -verb is not modelled."
call is "24 Windows PowerShell 5.1 says it shorter", T51("Start-Process nothere.exe"), "Start-Process: This command cannot be run due to the error: The system cannot find the file specified."
say passed "passed," failed "failed"
if failed > 0 then exit 1
exit 0
is: procedure expose passed failed
  use arg n, got, want
  if got == want then passed = passed + 1
  else do; failed = failed + 1; say "FAILED" n; say "   got:" got; say "   not:" want; end
  return
T: procedure
  signal on syntax name said
  r = .local~sh~run(arg(1)); return (r~out || r~err)~strip("T", "0a"x)
  said: return condition("O")~message
T51: procedure
  r = .PsShell~new(.WinPC~fromContext("Windows Server 2022 with Windows PowerShell 5.1."))~run(arg(1)); return (r~out || r~err)~strip("T", "0a"x)
::class TestProcessor subclass WinProgramDoor
::method binary
  use strict arg shell, path, node, words, info
  if words~items > 0, words[1] == "fail" then shell~exitOf(3); else shell~exitOf(0)
  return .array~of("ran" path "[" || words~makeString("L", "|") || "] in" shell~pc~cwd)
::requires "PsShell.cls"
