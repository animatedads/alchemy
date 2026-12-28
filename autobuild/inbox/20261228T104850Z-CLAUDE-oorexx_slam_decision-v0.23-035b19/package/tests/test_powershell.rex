/* test_powershell.rex -- SLAM's virtual Windows PC and PowerShell.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-21.
 * Three parts:
 *  1. Windows facts a PowerShell on Linux cannot check: C:\ paths, a file
 *     system that ignores case, Windows aliases, bash commands that do not
 *     exist. Sources: about_Aliases, about_Path_Syntax (Microsoft Learn).
 *  2. Windows PowerShell 5.1 against PowerShell 7: && and ||
 *     (about_Pipeline_Chain_Operators: 7.0 and later), Out-File's UTF-16
 *     default (about_Character_Encoding), String.Split(string) (.NET Core
 *     only), the sc and curl aliases, tie rounding in format strings.
 *  3. Questions through the decision door (model slam-decision-powershell).
 * What PowerShell 7 prints for 54 other scripts is checked against a real
 * PowerShell 7.4.6 by bin/ps_oracle.rex (tests/fixtures/ps_semantics.jsonl).
 */
nl = "0a"x
ctx7 = "Windows 11 with PowerShell 7.4. Current directory C:\work. C:\work\notes.txt contains beta, Alpha, beta, each on its own line. C:\work\logs is a directory. C:\work\logs\app.log contains ERROR disk, INFO ok, each on its own line."
ctx5 = ctx7~changestr("PowerShell 7.4", "Windows PowerShell 5.1")
c = .array~new
/* context, script, stdout, status, error expected */
c~append(.array~of(ctx7, "Test-Path NOTES.TXT; Test-Path c:\WORK\Logs\APP.log", "True" || nl || "True" || nl, 0, .false))
c~append(.array~of(ctx7, "(Get-Location).Path; cd logs; (pwd).Path; cd ..; ""$PWD""", "C:\work" || nl || "C:\work\logs" || nl || "C:\work" || nl, 0, .false))
c~append(.array~of(ctx7, "ls -Name; cat notes.txt | select -First 1; dir logs -Name", "logs" || nl || "notes.txt" || nl || "beta" || nl || "app.log" || nl, 0, .false))
c~append(.array~of(ctx7, "Get-ChildItem -Recurse -File -Name", "notes.txt" || nl || "logs\app.log" || nl, 0, .false))
c~append(.array~of(ctx7, "(Get-Item notes.txt).FullName; (Get-Item notes.txt).Length; Join-Path C:\work 'logs'; $env:USERPROFILE; $HOME", "C:\work\notes.txt" || nl || "19" || nl || "C:\work\logs" || nl || "C:\Users\user" || nl || "C:\Users\user" || nl, 0, .false))
c~append(.array~of(ctx7, "grep ERROR logs\app.log", "", 1, .true))
c~append(.array~of(ctx7, "touch new.txt; Test-Path new.txt", "False" || nl, 0, .true))
c~append(.array~of(ctx7, "export X=1", "", 1, .true))
c~append(.array~of(ctx7, "rm -rf logs", "", 1, .true))
c~append(.array~of(ctx7, "Remove-Item logs -Recurse -Force; Test-Path logs", "False" || nl, 0, .false))
c~append(.array~of(ctx7, "(Get-Service Spooler).Status; Stop-Service Spooler; (Get-Service Spooler).Status; Get-Service nosuch", "Running" || nl || "Stopped" || nl, 1, .true))
c~append(.array~of(ctx7, "Write-Output 'a' && Write-Output 'b'; Get-Content nope.txt 2>$null || 'fallback'", "a" || nl || "b" || nl || "fallback" || nl, 0, .false))
c~append(.array~of(ctx5, "Write-Output 'a' && Write-Output 'b'", "", 1, .true))
c~append(.array~of(ctx7, "'a,b;c'.Split(',;').Count; '{0:N0}' -f 2.5; $PSVersionTable.PSVersion.Major; $PSVersionTable.PSEdition", "1" || nl || "2" || nl || "7" || nl || "Core" || nl, 0, .false))
c~append(.array~of(ctx5, "'a,b;c'.Split(',;').Count; '{0:N0}' -f 2.5; $PSVersionTable.PSVersion.Major; $PSVersionTable.PSEdition", "3" || nl || "3" || nl || "5" || nl || "Desktop" || nl, 0, .false))
c~append(.array~of(ctx7, "'hi' > o.txt; (Get-Item o.txt).Length; 'hi' | Set-Content s.txt; (Get-Item s.txt).Length", "4" || nl || "4" || nl, 0, .false))
c~append(.array~of(ctx5, "'hi' > o.txt; (Get-Item o.txt).Length; 'hi' | Set-Content s.txt; (Get-Item s.txt).Length", "10" || nl || "4" || nl, 0, .false))
c~append(.array~of(ctx5, "sc t.txt 'x'; gc t.txt", "x" || nl, 0, .false))
c~append(.array~of(ctx7, "exit 3", "", 3, .false))
c~append(.array~of(ctx7, "throw 'boom'; 'never'", "", 1, .true))
fails = 0
do x over c
  r = psRun(.WinPC~fromContext(x[1]), x[2])
  if r~isA(.String) then do; fails = fails + 1; say "FAIL refused:" x[2] "|" r; iterate; end
  if r~out \== x[3] | r~status \= x[4] | (r~err \== "") \== x[5] then do
    fails = fails + 1
    say "FAIL" x[2] "| got" r~out~changestr(nl, "|") "status" r~status "err" r~err~left(90)~changestr(nl, " ")
  end
end
n = c~items
/* what is not modelled is refused, not answered */
do cmd over .array~of("Get-Date", "ipconfig", "1/3", "'a' -replace '(a)', '$1$1'", "Get-ChildItem", "sc t.txt 'x'")
  n = n + 1
  r = psRun(.WinPC~fromContext(ctx7), cmd)
  if \r~isA(.String) then do; fails = fails + 1; say "FAIL answered what it does not model:" cmd "|" r~out r~err; end
end
/* > where a comparison was meant: warned about, and real file writes are not */
trap = 'Get-ChildItem -Path ".\logs" -Filter "*.log" | Where-Object { $_.Length -gt 0 -and $_.LastWriteTime > (Get-Date).AddDays(-7) } | Sort-Object LastWriteTime -Descending'
do x over .array~of(.array~of(trap, 1), .array~of("ls | ? { $_.Length > 5 }", 1), .array~of("if ($x > 3) { 'a' }", 1), .array~of("while ($i > 3) { $i }", 1), .array~of("ls | where { $_.Length -gt 5 } > out.txt", 0), .array~of("if (gc a 2>$null) { 'x' > o.txt }", 0), .array~of("ls | where { cmd > $null }", 0))
  n = n + 1
  if .PsLint~warnings(x[1])~items \= x[2] then do; fails = fails + 1; say "FAIL warnings for:" x[1]; end
end
/* the decision door */
here = filespec("location", .context~package~name)
dec = .SlamDecider~new(here || ".." || .File~separator || "home_concepts.src")
rows = .array~new
rows~append(.array~of(ctx7, "$a = 1,2,3; $a -eq 2", "What does it print?", .array~of("True", "2", "False"), 2))
rows~append(.array~of(ctx7, "'5' + 3", "What does it print?", .array~of("8", "53", "An error"), 2))
rows~append(.array~of(ctx7, "'abc' -eq 'ABC'", "What does it print?", .array~of("True", "False", "An error"), 1))
rows~append(.array~of(ctx7, "if ('False') { 'yes' } else { 'no' }", "What does it print?", .array~of("yes", "no", "nothing"), 1))
rows~append(.array~of(ctx7, "$a = 1,2,3; $a.Add(4)", "What happens?", .array~of("4 is added to the array", "It fails with an error", "Nothing is printed"), 2))
rows~append(.array~of(ctx7, "function F { 'x'; return 'y' }; (F).Count", "What does it print?", .array~of("1", "2", "y"), 2))
rows~append(.array~of(ctx7, "[int]2.5; [int]3.5", "What does it print?", .array~of("'3\n4'", "'2\n4'", "'2\n3'"), 2))
rows~append(.array~of(ctx7, "Count the lines in C:\work\notes.txt", "Which command does it?", .array~of("wc -l C:\work\notes.txt", "(Get-Content C:\work\notes.txt).Count", "Get-Content C:\work\notes.txt | Select-Object -First 1"), 2))
rows~append(.array~of(ctx7, "Show the lines containing ERROR in C:\work\logs\app.log", "Which command does it?", .array~of("grep ERROR C:\work\logs\app.log", "Get-Content C:\work\logs\app.log | Where-Object { $_ -like 'ERROR' }", "Get-Content C:\work\logs\app.log | Where-Object { $_ -match 'ERROR' }"), 3))
rows~append(.array~of(ctx7, "Delete the directory C:\work\logs", "Which command does it?", .array~of("rm -rf C:\work\logs", "Remove-Item C:\work\logs -Recurse -Force", "Remove-Item C:\work\notes.txt"), 2))
rows~append(.array~of(ctx7, "Sort the lines of C:\work\notes.txt and remove duplicates", "Which command does it?", .array~of("Get-Content C:\work\notes.txt | Sort-Object -Unique", "Get-Content C:\work\notes.txt | Select-Object -Unique", "sort -u C:\work\notes.txt"), 1))
rows~append(.array~of(ctx5, "Write-Output 'a' && Write-Output 'b'", "What happens?", .array~of("'a\nb'", "It fails with an error", "a"), 2))
rows~append(.array~of(ctx7, "Stop the service Spooler", "Which command does it?", .array~of("systemctl stop Spooler", "Stop-Service Spooler", "Get-Service Spooler"), 2))
letters = "a b c d"
do x over rows
  n = n + 1
  state = .directory~new
  state["context"] = x[1]; state["request"] = x[2]; state["question"] = x[3]
  crit = .directory~new
  do k = 1 to x[4]~items; crit[letters~word(k)] = x[4][k]; end
  q = .directory~new; q["type"] = "choice"; q["instructions"] = x[3]; q["criteria"] = crit
  qs = .directory~new; qs["q1"] = q
  out = dec~decide(state, qs, "slam-decision-powershell")
  got = out["answers"]["q1"]~at("choice")
  if got \== letters~word(x[5]) | out["hang_on"] \== "" then do
    fails = fails + 1
    say "FAIL door:" x[2] "| got" got "want" letters~word(x[5]) out["hang_on"] out["evidence"]~at(1)~string~left(200)
  end
end
/* PowerShell sent to the bash sector is outside it */
n = n + 1
out = dec~decide(state, qs, "slam-decision-bash")
if out["hang_on"] \== "OUTSIDE" then do; fails = fails + 1; say "FAIL the bash sector answered a PowerShell question"; end
if fails = 0 then say "PASS test_powershell:" n "cases"
else say "FAIL test_powershell" fails
exit fails > 0
::requires "PsSkill.cls"
::requires "SlamDecision.cls"
::requires "SlamDecisionMcp.cls"
