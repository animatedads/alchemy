/* test_ps_scripts.rex -- v0.1-dev34: a script file typed by its path or found through PATH, and the execution policy.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. Needs this package only.
 * v0.1-dev34 adds dot-sourcing.
 * Checks 8 to 20 (what a script sees and leaves behind) were compared with PowerShell 7.4.6 on Linux on 2026-12-31: the same
 * script, the same lines, the same answers but for the folder names. The execution policy is not on Linux (there it is always
 * Unrestricted): its words are from general knowledge of Windows.
 */
nl = "0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4.")
pc~mkdir("C:\tools")
pc~file("C:\tools\hello.ps1", "param($Name = 'world', [int]$Times = 1)" || nl || """hello $Name x$Times""" || nl || """args: $($args -join ',')""" || nl || """root: $PSScriptRoot""" || nl || "$inner = 5" || nl || "function Hid { 'hid' }" || nl || "if ($Name -eq 'bad') { exit 7 }" || nl || "'end'" || nl)
pc~file("C:\tools\ret.ps1", "EFBBBF"x || "'a'" || "0d0a"x || "return" || "0d0a"x || "'b'")
pc~file("C:\tools\broken.ps1", "if (")
pc~file("C:\tools\signed.ps1", "'x'" || nl || "# SIG # Begin signature block" || nl || "# MIIF" || nl || "# SIG # End signature block" || nl)
sh = .PsShell~new(pc); sh~keep = .true; .local~sh = sh
more = " For more information, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170."
say "the execution policy"
call is 1, T("Get-ExecutionPolicy"), "Restricted"
call is "2 a new Windows 11 runs no script", T("C:\tools\hello.ps1"), "C:\tools\hello.ps1: File C:\tools\hello.ps1 cannot be loaded because running scripts is disabled on this system." || more
call is 3, T("Get-ExecutionPolicy -List"), nl || "        Scope ExecutionPolicy" || nl || "        ----- ---------------" || nl || "MachinePolicy       Undefined" || nl || "   UserPolicy       Undefined" || nl || "      Process       Undefined" || nl || "  CurrentUser       Undefined" || nl || " LocalMachine      Restricted"
call is 4, T("Set-ExecutionPolicy RemoteSigned -Scope Process; Get-ExecutionPolicy"), "RemoteSigned"
call is "5 a server starts with RemoteSigned", T2("Windows Server 2022 with Windows PowerShell 5.1.", "Get-ExecutionPolicy"), "RemoteSigned"
call is 6, T("Get-ExecutionPolicy -Scope LocalMachine") T("Get-ExecutionPolicy -Scope process"), "Restricted RemoteSigned"
call is 7, T("Set-ExecutionPolicy Nonsense")~abbrev("Set-ExecutionPolicy: Cannot bind parameter 'ExecutionPolicy'. Cannot convert value ""Nonsense"""), .true
say "what a script sees and leaves behind"
call is 8, T("cd C:\tools; ./hello.ps1; ""--1 $LASTEXITCODE $?"""), "hello world x1" || nl || "args: " || nl || "root: C:\tools" || nl || "end" || nl || "--1  True"
call is "9 parameters by name and by place, the rest in $args; its variables are gone", T("./hello.ps1 Tom -Times 3 extra more; ""--2 [$inner]"""), "hello Tom x3" || nl || "args: extra,more" || nl || "root: C:\tools" || nl || "end" || nl || "--2 []"
call is "10 exit ends the script, not the shell", T("./hello.ps1 bad; ""--3 $LASTEXITCODE $?"""), "hello bad x1" || nl || "args: " || nl || "root: C:\tools" || nl || "--3 7 False"
call is 11, T("& ""./hello.ps1"" -Name q; ""--4""")~word(2) T("& 'C:\tools\hello.ps1' z | Select-Object -First 1"), "q hello z x1"
call is "12 return ends it; a mark at the start and Windows line ends are read", T("./ret.ps1; ""--5 $?"""), "a" || nl || "--5 True"
call is "13 its functions are gone", T("try { Hid } catch { ""--6 "" + $_.Exception.Message.Split([char]10)[0] }"), "--6 The term 'Hid' is not recognized as a name of a cmdlet, function, script file, or executable program."
call is "14 the current folder is not asked", T("hello.ps1")~abbrev("The term 'hello.ps1' is not recognized as a name of a cmdlet"), .true
call is 15, T("hello")~abbrev("The term 'hello' is not recognized as a name of a cmdlet"), .true
call is 16, T("$env:PATH = ""C:\tools;"" + $env:PATH; hello.ps1 viaPath | Select-Object -First 1"), "hello viaPath x1"
call is "17 through PATH, without the ending", T("hello pathNoExt | Select-Object -First 1"), "hello pathNoExt x1"
call is "18 at the prompt they are empty", T("""[$PSScriptRoot] [$PSCommandPath]"""), "[] []"
call is 19, T("$r = ./hello.ps1 | Select-Object -First 1; ""--11 $r"""), "--11 hello world x1"
call is "20 a script that cannot be read", T("./broken.ps1")~abbrev("ParserError: C:\tools\broken.ps1"), .true
say "more of the policy"
call is 21, T("Set-ExecutionPolicy AllSigned -Scope CurrentUser")~abbrev("Set-ExecutionPolicy: Windows PowerShell updated your execution policy successfully, but the setting is overridden by a policy defined at a more specific scope."), .true
call is 22, T("(Get-ExecutionPolicy -List | Where-Object Scope -eq CurrentUser).ExecutionPolicy") T("Get-ExecutionPolicy"), "AllSigned RemoteSigned"
call is 23, T("Set-ExecutionPolicy Undefined -Scope Process; .\hello.ps1"), ".\hello.ps1: File C:\tools\hello.ps1 cannot be loaded. The file C:\tools\hello.ps1 is not digitally signed. You cannot run this script on the current system. For more information about running scripts and setting execution policy, see about_Execution_Policies at https://go.microsoft.com/fwlink/?LinkID=135170."
call is "24 a signature is not checked, and that is said", T(".\signed.ps1"), "virtual PowerShell: checking the signature of the script C:\tools\signed.ps1 (the execution policy is AllSigned) is not modelled."
call is 25, T("Set-ExecutionPolicy Bypass -Scope MachinePolicy"), "Set-ExecutionPolicy: Cannot set execution policy. Execution policies at the MachinePolicy or UserPolicy scopes must be set through Group Policy."
pc~policies["machinepolicy"] = "Restricted"
call is "26 Group Policy comes first", T("Set-ExecutionPolicy Bypass -Scope Process -Force 2>$null; Get-ExecutionPolicy; .\hello.ps1")~abbrev("Restricted" || nl || ".\hello.ps1: File C:\tools\hello.ps1 cannot be loaded because running scripts is disabled"), .true
pc~policies~remove("machinepolicy")
call is 27, T("Get-ExecutionPolicy; (.\hello.ps1)[0]"), "Bypass" || nl || "hello world x1"
call is "28 a program on PATH goes to the program door", progOnPath(pc), "virtual PowerShell: running C:\tools\app.exe: it is a program for a processor"
call is "29 what is piped to a script is its $input (v0.1-dev34; tests/test_ps_start.rex)", T("'x' | .\hello.ps1 | Select-Object -First 1"), "hello world x1"
say "dot-sourcing (v0.1-dev34; checks 30 to 36 compared with PowerShell 7.4.6 on 2026-12-31)"
pc~file("C:\tools\lib.ps1", "param($Who = 'nobody')" || nl || "$fromLib = ""lib for $Who""" || nl || "function Get-Lib { ""lib says $fromLib"" }" || nl || """loading $PSScriptRoot""" || nl)
call is "30 what the script sets and defines stays", T(". ./lib.ps1 Tom; ""--1 [$fromLib] [$Who] [$PSScriptRoot] $(Get-Lib)"""), "loading C:\tools" || nl || "--1 [lib for Tom] [Tom] [] lib says lib for Tom"
call is 31, T(". { $inBlock = 3 }; ""--2 $inBlock"""), "--2 3"
call is "32 a block after & has a scope of its own (it had none until v0.1-dev34)", T("& { $inAmp = 4 }; ""--3 [$inAmp]"""), "--3 []"
call is "33 in a function it goes into the function", T("function F { . ./lib.ps1 inner; ""in F: $fromLib"" }; F; ""--4 $fromLib"""), "loading C:\tools" || nl || "in F: lib for inner" || nl || "--4 lib for Tom"
call is 34, T("try { . ./nothere.ps1 } catch { ""--5 "" + $_.Exception.Message.Split([char]10)[0] }"), "--5 The term './nothere.ps1' is not recognized as a name of a cmdlet, function, script file, or executable program."
call is "35 $using: where nothing is remote", T("try { ""x $using:fromLib"" } catch { ""--6 "" + $_.Exception.Message }"), "--6 A Using variable cannot be retrieved. A Using variable can be used only with Invoke-Command, Start-Job, or InlineScript in the script workflow. When it is used with Invoke-Command, the Using variable is valid only if the script block is invoked on a remote computer."
call is 36, T("$a = . ./lib.ps1 q; ""--7 $a"""), "--7 loading C:\tools"
call is "37 the policy is asked for it too", T("Set-ExecutionPolicy Restricted -Scope Process 2>$null; . .\lib.ps1")~abbrev(".\lib.ps1: File C:\tools\lib.ps1 cannot be loaded because running scripts is disabled"), .true
call is "38 only a script file is dot-sourced here, and that is said", T(". Get-Date"), "virtual PowerShell: dot-sourcing Get-Date (only a script file is dot-sourced here) is not modelled."
call is "39 a number that begins with a dot is still a number", T(".5 + 1"), "1.5"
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
T2: procedure
  r = .PsShell~new(.WinPC~fromContext(arg(1)))~run(arg(2)); return (r~out || r~err)~strip("T", "0a"x)
progOnPath: procedure
  use arg pc
  at = 128
  s = "MZ" || copies("00"x, 58) || d2c(at, 4)~reverse || copies("00"x, at - 64)
  coff = "PE" || "0000"x || x2c("8664")~reverse || copies("00"x, 14) || d2c(240, 2)~reverse || d2c(2, 2)~reverse
  opt = x2c("020B")~reverse || copies("00"x, 66) || d2c(3, 2)~reverse || copies("00"x, 112 - 70)
  pc~file("C:\tools\app.exe", s || coff || opt || copies("00"x, 15 * 8) || copies("00"x, 8))
  return T("app one two")~left(77)
::requires "PsShell.cls"
