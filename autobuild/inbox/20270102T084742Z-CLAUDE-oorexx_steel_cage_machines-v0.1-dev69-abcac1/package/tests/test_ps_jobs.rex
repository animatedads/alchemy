/* test_ps_jobs.rex -- v0.1-dev40: background jobs in the virtual PowerShell (Start-, Get-, Wait-, Receive-, Remove- and Stop-Job).
 * Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31. Needs this package only.
 * The behaviour of checks 1 to 16 was read from PowerShell 7.4.6 on Linux. One difference is made on purpose: a job here has
 * run to its end when Start-Job returns, so it is never seen Running.
 */
nl = "0a"x; passed = 0; failed = 0
pc = .WinPC~fromContext("Windows Server 2022 with PowerShell 7.4.")
pc~mkdir("C:\work"); pc~cwd = "C:\work"
sh = .PsShell~new(pc); sh~keep = .true; .local~sh = sh
head = "Id     Name            PSJobTypeName   State         HasMoreData     Location             Command" || nl || "--     ----            -------------   -----         -----------     --------             -------"
call is 1, T("Start-Job -Name web { 1 }"), nl || head || nl || "1      web             BackgroundJob   Completed     True            localhost             1"
call is "2 ids go up by two; a long name is cut; a thrown job is Failed", T("Start-Job -Name averylongjobname_of_many_letters { throw 'x' } | Out-Null; Start-Job { } | Out-Null; Get-Job"), nl || head || nl || "1      web             BackgroundJob   Completed     True            localhost             1" || nl || "3      averylongjobna… BackgroundJob   Failed        False           localhost             throw 'x'" || nl || "5      Job5            BackgroundJob   Completed     False           localhost"
call is "3 output comes once", T("Receive-Job -Id 1; ""more=$((Get-Job -Id 1).HasMoreData)""; Receive-Job -Id 1"), "1" || nl || "more=False"
call is "4 what was thrown is told", T("Receive-Job -Name avery*"), "x"
call is "5 -ArgumentList and param", T("Start-Job -ArgumentList 1,2 { param($a,$b) ""$a+$b"" } | Receive-Job -Wait -AutoRemoveJob"), "1+2"
call is "6 $using: is read, a plain variable is not; -Keep keeps", T("$v = 'outer'; $j = Start-Job { ""u=$using:v v=[$v]"" }; Receive-Job $j -Keep; Receive-Job $j; Receive-Job $j"), "u=outer v=[]" || nl || "u=outer v=[]"
call is "7 env, variables, functions and the folder of a job are its own; its files stay", T("function hi { 'hi' }; Start-Job { $env:FOO = 'x'; $v = 'in'; Set-Location C:\; Set-Content C:\work\made.txt 'by a job' } | Out-Null; ""[$env:FOO][$v]$((Get-Location).Path)""; Get-Content C:\work\made.txt"), "[][outer]C:\work" || nl || "by a job"
call is "8 a job of PowerShell 7 starts in the current folder", T("Start-Job { (Get-Location).Path } | Receive-Job"), "C:\work"
call is "9 no job is left after -AutoRemoveJob; Format-Table", T("Get-Job | Remove-Job; Start-Job { 1..3 } | Receive-Job -Wait -AutoRemoveJob; (Get-Job).Count"), "1" || nl || "2" || nl || "3" || nl || "0"
call is "10 an error that does not stop the job", T("Start-Job { Write-Error 'bad'; 'after' } | Wait-Job | Receive-Job"), "after" || nl || "Write-Error: bad"
call is "11 Write-Host comes at Receive-Job, not into the variable", T("$r = Start-Job { Write-Host 'hosted'; 5 } | Receive-Job; ""got $r"""), "hosted" || nl || "got 5"
call is 12, T("Get-Job -Id 99"), "Get-Job: The command cannot find a job with the job ID 99. Verify the value of the Id parameter and then try the command again."
call is 13, T("Remove-Job -Name nothere"), "Remove-Job: The command cannot find the job because the job name nothere was not found. Verify the value of the Name parameter, and then try the command again."
call is "14 Where-Object on the state", T("Get-Job | Remove-Job; Start-Job -Name a { 1 } | Out-Null; Start-Job -Name b { throw 'no' } | Out-Null; (Get-Job | Where-Object State -eq 'Completed').Name; (Get-Job -State Failed).Name"), "a" || nl || "b"
call is "15 Wait-Job gives the job back; .State and .Name", T("$w = Get-Job -Name a | Wait-Job; ""$($w.Name) $($w.State)"""), "a Completed"
call is "16 the aliases", T("gjb | rjb; sajb { 'al' } | wjb | rcjb"), "al"
call is "17 Stop-Job on an ended job does nothing", T("$s = Start-Job { 2 }; Stop-Job $s; $s.State"), "Completed"
say "not modelled, and said; the session is as it was"
call is 18, T("Start-Job -FilePath C:\work\x.ps1"), "virtual PowerShell: Start-Job -filepath is not modelled"
call is 19, T("Start-Job { Get-EventLog }"), "virtual PowerShell: the cmdlet Get-EventLog is not modelled"
call is "20 after it the folder, the variables and the output are the caller's", T("""$v $((Get-Location).Path)"""), "outer C:\work"
call is 21, T("Receive-Job -Id 1 -AutoRemoveJob"), "Receive-Job: Parameter set cannot be resolved using the specified named parameters. One or more parameters issued cannot be used together or an insufficient number of parameters were provided."
r = sh~run("Start-Job { 1 } | Out-Null; (Get-Job).Count")
sh~keep = .false
call is "22 a new session has no jobs", T("(Get-Job).Count"), "0"
pc5 = .WinPC~fromContext("Windows 10 with Windows PowerShell 5.1.")
.local~sh = .PsShell~new(pc5)
call is "23 Windows PowerShell 5.1 starts a job in Documents", T("Start-Job { (Get-Location).Path } | Receive-Job"), pc5~home || "\Documents"
say "test_ps_jobs:" passed "passed," failed "failed"
exit failed > 0
is: procedure expose passed failed
  use arg n, got, want
  if got == want then passed = passed + 1
  else do; failed = failed + 1; say "FAILED" n; say "   got:" got; say "   not:" want; end
  return
T: procedure
  signal on syntax name said
  r = .local~sh~run(arg(1)); return (r~out || r~err)~strip("T", "0a"x)
  said:
  c = condition("O")
  if c["ADDITIONAL"]~items > 0 then return c["ADDITIONAL"][1]
  return c~message
::requires "PsShell.cls"
