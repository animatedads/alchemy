/* test_win_cmd.rex -- v0.1-dev53: batch files and cmd /c on a Windows machine (class WinCmd, a small cmd.exe).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. Needs this package only.
 * The words of cmd.exe are from general knowledge of Windows; there is no Windows here to compare with. The processor is a
 * stand-in that shows what it was handed; its exit code is 3 when its last word is "fail".
 */
nl = "0a"x; crlf = "0d0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows Server 2022 with PowerShell 7.4.")
pc~mkdir("C:\tools"); pc~cwd = "C:\tools"
at = 128
s = "MZ" || copies("00"x, 58) || d2c(at, 4)~reverse || copies("00"x, at - 64)
coff = "PE" || "0000"x || x2c("8664")~reverse || copies("00"x, 14) || d2c(240, 2)~reverse || d2c(2, 2)~reverse
opt = x2c("020B")~reverse || copies("00"x, 66) || d2c(3, 2)~reverse || copies("00"x, 112 - 70)
pc~file("C:\tools\app.exe", s || coff || opt || copies("00"x, 14 * 8) || d2c(8192, 4)~reverse || d2c(72, 4)~reverse || copies("00"x, 8))
pc~file("C:\tools\deploy.bat", "@echo off" || crlf || "rem a deployment" || crlf || "setlocal" || crlf || "set TARGET=%1" || crlf || "if ""%TARGET%""=="""" (echo usage: deploy NAME & exit /b 2)" || crlf || "echo deploying %TARGET% from %~dp0" || crlf || "if not exist C:\deploy mkdir C:\deploy" || crlf || "cd /d C:\deploy" || crlf || "app.exe %TARGET% > nul" || crlf || "C:\tools\app.exe %TARGET% %2" || crlf || "if errorlevel 1 goto failed" || crlf || "echo %TARGET% ok> C:\deploy\last.txt" || crlf || "type C:\deploy\last.txt" || crlf || "copy C:\deploy\last.txt C:\tools\last.txt" || crlf || "echo done in %CD% with %ERRORLEVEL%" || crlf || "goto :eof" || crlf || ":failed" || crlf || "echo the program failed with %ERRORLEVEL%" || crlf || "exit /b 5" || crlf)
pc~file("C:\tools\loud.bat", "echo hello" || crlf || "@echo quiet" || crlf)
pc~file("C:\tools\outer.cmd", "@echo off" || crlf || "call loud.bat" || crlf || "echo back in outer" || crlf || "loud.bat" || crlf || "echo never" || crlf)
pc~file("C:\tools\bad.bat", "@echo off" || crlf || "echo before" || crlf || "for %%f in (*.txt) do echo %%f" || crlf)
pc~file("C:\tools\block.bat", "@echo off" || crlf || "if exist C:\tools (" || crlf || "  echo yes" || crlf || ")" || crlf)
pc~file("C:\tools\loop.bat", "@echo off" || crlf || ":again" || crlf || "goto again" || crlf)
pc~file("C:\tools\vars.bat", "@echo off" || crlf || "echo [%0] [%~n0] [%~nx0] [%*] [%2] [%9] 100%% [%NOSUCH%]" || crlf || "set GREETING=hello there" || crlf || "echo %greeting%" || crlf || "set GREETING=" || crlf || "if defined GREETING (echo still) else (echo gone)" || crlf || "if /i ""ABC""==""abc"" echo same" || crlf || "if not ""ABC""==""abc"" echo different" || crlf || "goto nowhere" || crlf)
pc~programs = .TestProcessor~new
sh = .PsShell~new(pc); sh~keep = .true; .local~sh = sh
say "a batch file from PowerShell"
call is "1 exit /b is $LASTEXITCODE", T(".\deploy.bat; ""[$LASTEXITCODE] $?"""), "usage: deploy NAME" || nl || "[2] False"
call is "2 words, %~dp0, mkdir, cd, a program, > nul, type, copy", T(".\deploy.bat shop; ""[$LASTEXITCODE] $?"""), "deploying shop from C:\tools\" || nl || "ran C:\tools\app.exe [shop] in C:\deploy" || nl || "shop ok" || nl || "        1 file(s) copied." || nl || "done in C:\deploy with 0" || nl || "[0] True"
call is "3 if errorlevel and goto", T(".\deploy.bat shop fail; ""[$LASTEXITCODE] $?"""), "deploying shop from C:\tools\" || nl || "ran C:\tools\app.exe [shop|fail] in C:\deploy" || nl || "the program failed with 3" || nl || "[5] False"
call is "4 its cd and its set do not stay; its files do", T("(Get-Location).Path; ""[$env:TARGET]""; Get-Content C:\tools\last.txt"), "C:\tools" || nl || "[]" || nl || "shop ok"
call is "5 echo is on until it is turned off", T(".\loud.bat"), nl || "C:\tools>echo hello" || nl || "hello" || nl || "quiet"
call is "6 call comes back; without call the other file takes over; echo off holds in the file that is called", T(".\outer.cmd"), "hello" || nl || "quiet" || nl || "back in outer" || nl || "hello" || nl || "quiet"
call is 7, T(".\vars.bat one two three"), "[C:\tools\vars.bat] [vars] [vars.bat] [one two three] [two] [] 100% []" || nl || "hello there" || nl || "gone" || nl || "same" || nl || "different" || nl || "The system cannot find the batch label specified - nowhere"
call is "8 through PATH, without the ending", T("$env:PATH += ';C:\tools'; cd C:\; deploy north | Select-Object -First 1; cd C:\tools"), "deploying north from C:\tools\"
say "cmd /c"
call is 9, T("cmd /c echo hi there"), "hi there"
call is 10, T("cmd /c ""echo one & echo two"""), "one" || nl || "two"
call is 11, T("cmd /c ""app.exe fail || echo it failed""; $LASTEXITCODE"), "ran C:\tools\app.exe [fail] in C:\tools" || nl || "it failed" || nl || "3"
call is 12, T("cmd /c ""app.exe ok && echo it worked"" | Select-Object -Last 1"), "it worked"
call is 13, T("cmd /c nothere.exe; $LASTEXITCODE"), "'nothere.exe' is not recognized as an internal or external command," || nl || "operable program or batch file." || nl || "9009"
call is 14, T("cmd /c ""if exist C:\tools\app.exe (echo yes) else (echo no)""") T("cmd /c ""if exist C:\nothere (echo yes) else (echo no)"""), "yes no"
call is 15, T("cmd /c exit 7; $LASTEXITCODE"), "7"
call is "16 a quoted word with a blank is one word for the program", T("cmd /c 'app.exe ""one two"" three'"), "ran C:\tools\app.exe [one two|three] in C:\tools"
call is 17, T("cmd /c ""echo line>> C:\tools\log.txt & echo more>> C:\tools\log.txt & type C:\tools\log.txt"""), "line" || nl || "more"
call is 18, T("cmd /c type C:\nothere.txt; $LASTEXITCODE"), "The system cannot find the file specified." || nl || "1"
call is 19, T("cmd /c ""del C:\tools\log.txt & if exist C:\tools\log.txt (echo there) else (echo deleted)"""), "deleted"
say "not modelled, and said in one line; the batch ends there"
call is 20, T(".\bad.bat"), "virtual cmd.exe: a for over a pattern of files (*.txt) is not modelled."
call is "21 a block over several lines", T(".\block.bat"), "yes"
call is 22, T(".\loop.bat"), "virtual cmd.exe: a batch file that does not come to an end (20000 lines were run) is not modelled."
call is 23, T("cmd /c ver") "/" T("cmd") "/" T("cmd /c ""set PATH"""), "virtual cmd.exe: the command ver of cmd.exe is not modelled. / virtual PowerShell: cmd without /c (a prompt of cmd.exe) is not modelled. / virtual cmd.exe: set PATH without = (the list of the variables that begin so) is not modelled."
call is 24, T("cmd /c ""echo a | findstr a"""), "virtual cmd.exe: a pipe between programs (|) is not modelled."
call is "25 the folder of the shell is as it was after a refusal", T("(Get-Location).Path"), "C:\tools"
say "blocks, for, set /a (v0.1-dev53)"
bat = .array~of("@echo off", "set MODE=%1", "if ""%MODE%""==""new"" (", "  echo making", "  rem a comment", "", "  mkdir C:\made", ") else (", "  echo keeping", ")", "if exist C:\made (echo there) else echo absent")
call put "C:\tools\b.bat", bat
call is "26 if ( ) else ( ) over several lines", T(".\b.bat new") "/" T(".\b.bat old; Test-Path C:\made"), "making" || nl || "there / keeping" || nl || "there" || nl || "True"
call put "C:\tools\c.bat", .array~of("@echo off", "set X=1", "if %X%==1 (", "  set X=2", "  echo inside %X%", ")", "echo after %X%")
call is "27 a variable in a block is read when the block is reached, as cmd.exe does", T(".\c.bat"), "inside 1" || nl || "after 2"
call put "C:\tools\f.bat", .array~of("@echo off", "for %%f in (alpha beta, gamma;""two words"") do echo item %%f", "for /L %%i in (1,2,7) do echo n=%%i", "for /l %%i in (3,-1,1) do (", "  echo down %%i", "  echo again %%i", ")", "for /L %%i in (5,1,4) do echo never")
call is "28 for over words and for /L", T(".\f.bat"), "item alpha" || nl || "item beta" || nl || "item gamma" || nl || "item ""two words""" || nl || "n=1" || nl || "n=3" || nl || "n=5" || nl || "n=7" || nl || "down 3" || nl || "again 3" || nl || "down 2" || nl || "again 2" || nl || "down 1" || nl || "again 1"
call is "29 for at cmd /c uses one %", T("cmd /c 'for %v in (a b) do echo %v'"), "a" || nl || "b"
call put "C:\tools\a.bat", .array~of("@echo off", "set /a N=2+3*4", "echo %N%", "set /a N+=10 & set /a M=N/5-7", "call echo %N%", "echo %N% %M%", "set /a ""Q=-7/2""", "echo %Q%", "for /L %%i in (1,1,5) do set /a SUM+=%%i", "echo %SUM% %NOTHING%.", "set /a Z=UNSET+1", "echo %Z%")
call put "C:\tools\a2.bat", .array~of("@echo off", "set /a N=2+3*4", "echo %N%", "set /a N+=10", "set /a M=N/5-7", "echo %N% %M%", "set /a ""Q=-7/2""", "echo %Q%", "for /L %%i in (1,1,5) do set /a SUM+=%%i", "echo %SUM%", "set /a Z=UNSET+1", "echo %Z%")
call is "30 set /a: order of the signs, += , division towards zero, a name that is not set is 0", T(".\a2.bat"), "14" || nl || "24 -3" || nl || "-3" || nl || "15" || nl || "1"
call is "31 at cmd /c the value is written", T("cmd /c ""set /a 1X=1""") "/" T("cmd /c 'set /a X=6*7'"), "virtual cmd.exe: set /a to the name 1X is not modelled. / 42"
call put "C:\tools\g.bat", .array~of("@echo off", "set /a n=0", ":top", "set /a n+=1", "for %%k in (x) do if %n%==3 goto done", "goto top", ":done", "echo went round %n% times", "goto :eof", "echo never")
call is "32 goto from inside a for, a label, goto :eof", T(".\g.bat"), "went round %n% times"~changeStr("%n%", "3")
call is "33 what is not modelled is said", T("cmd /c 'set /a X=(1+2)*3'") "/" T("cmd /c 'set /a X=1/0'") "/" T("cmd /c 'for /F %a in (x) do echo %a'") "/" T("cmd /c 'set /a X=010'"), "virtual cmd.exe: set /a with ( is not modelled. / virtual cmd.exe: set /a: a division by 0 is not modelled. / virtual cmd.exe: for /F is not modelled. / virtual cmd.exe: set /a with the number 010 (octal and hexadecimal) is not modelled."
call put "C:\tools\h.bat", .array~of("if exist C:\tools (", "echo yes", ")")
call is "34 a block with echo on is not modelled", T(".\h.bat"), "virtual cmd.exe: a block or a for with echo on (put @echo off first) is not modelled."
call put "C:\tools\i.bat", .array~of("@echo off", "if exist C:\tools (", "echo yes")
call is "35 a block that is not closed", T(".\i.bat"), "virtual cmd.exe: a block in ( ) that is not closed (line 2 of C:\tools\i.bat) is not modelled."
say passed "passed," failed "failed"
if failed > 0 then exit 1
exit 0
put: procedure expose pc
  use arg path, lines
  pc~file(path, lines~makeString("L", "0d0a"x) || "0d0a"x)
  return
is: procedure expose passed failed
  use arg n, got, want
  if got == want then passed = passed + 1
  else do; failed = failed + 1; say "FAILED" n; say "   got:" got; say "   not:" want; end
  return
T: procedure
  signal on syntax name said
  r = .local~sh~run(arg(1)); return (r~out || r~err)~strip("T", "0a"x)
  said: return condition("O")~message
::class TestProcessor subclass WinProgramDoor
::method binary
  use strict arg shell, path, node, words, info
  if words~items > 0, words[words~items] == "fail" then shell~exitOf(3); else shell~exitOf(0)
  return .array~of("ran" path "[" || words~makeString("L", "|") || "] in" shell~pc~cwd)
::requires "PsShell.cls"
