/* test_ps_doors.rex -- Get-Date and the clock of a machine; who judges a script under AllSigned; a drive of a module; how many
 * arguments a cmdlet takes by place. Asked for by lane virtual-ad: REQ-00017457, REQ-00018359, REQ-00018405, REQ-00019085.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
 * tests/fixtures/ps_dates.txt holds scripts and, in hex, what real PowerShell 7.4.6 printed for them on that day
 * (release for Linux, -NoProfile, DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1).
 */
parse source . . me
t = .Count~new; nl = "0a"x
s = .stream~new(filespec("location", me) || "fixtures/ps_dates.txt"); lines = s~arrayIn; s~close
do line over lines
  if line~left(7) == "SCRIPT " then do; script = line~substr(8); iterate; end
  t~is(script, shown(machine(), script), x2c(line~substr(5)~strip))
end
/* --- the clock */
pc = machine()
t~is("no clock", shown(pc, "Get-Date"), "(virtual PowerShell: the time of day: this machine has no clock, so Get-Date without -Date is not modelled)")
pc~clock = .Hands~new(1798448400)
t~is("a clock", shown(pc, "Get-Date -Format s; (Get-Date).AddHours(-10).ToString('s')"), "2026-12-28T09:00:00" || nl || "2026-12-27T23:00:00" || nl)
pc~clock~time = 1798448400 + 90
t~is("the clock goes", shown(pc, "Get-Date -Format s"), "2026-12-28T09:01:30" || nl)
t~is("a copy has the clock", shown(pc~copy, "Get-Date -Format s"), "2026-12-28T09:01:30" || nl)
t~has("a parameter that is not modelled", shown(pc, "Get-Date -UFormat %s"), "Get-Date -uformat is not modelled")
t~has("a letter that is not modelled", shown(pc, "Get-Date -Format 'HH:mm:ss.fff'"), "the letter f in a date format is not modelled")
t~has("a date less a date", shown(pc, "(Get-Date) - (Get-Date)"), "(a TimeSpan) is not modelled")
t~has("a text that is not read", shown(pc, "Get-Date '28 December 2026'"), "is not modelled")
/* --- who judges a script */
pc = machine(); pc~policies["localmachine"] = "AllSigned"
ignore = pc~file("C:\good.ps1", "'I ran'" || "0d0a"x); ignore = pc~file("C:\bad.ps1", "'I ran too'")
t~has("nobody judges", both(pc, "C:\good.ps1"), "is not digitally signed")
judge = .Judge~new; pc~signatures = judge
t~is("the judge lets it run", both(pc, "C:\good.ps1"), "I ran" || nl)
t~is("the judge saw the file as it is", judge~seen, "C:\good.ps1|'I ran'" || "0d0a"x)
t~has("the judge refuses", both(pc, "C:\bad.ps1"), "the seal is broken")
t~is("dot-sourced: asked too", both(pc, ". C:\good.ps1"), "I ran" || nl)
t~is("a copy has the judge", both(pc~copy, "C:\good.ps1"), "I ran" || nl)
/* --- a drive of a module */
pc = machine(); sh = .PsShell~new(pc); m = .CertDrive~new; sh~addModule(m)
t~is("dir of the drive", sh~run("Get-ChildItem Cert:\CurrentUser\My")~out, "get-childitem Cert:\CurrentUser\My" || nl)
t~is("by its alias and by name", sh~run("dir -Path cert:\x -CodeSigningCert")~out, "get-childitem cert:\x signing" || nl)
t~is("Get-Item, Test-Path, Remove-Item", sh~run("Get-Item Cert:\a; Test-Path Cert:\b; Remove-Item Cert:\c")~out, "get-item Cert:\a" || nl || "test-path Cert:\b" || nl || "remove-item Cert:\c" || nl)
t~is("a disk is not the drive", sh~run("Test-Path C:\Windows; (Get-ChildItem C:\ -Directory).Count -gt 2")~out, "True" || nl || "True" || nl)
t~has("the parameter belongs to the drive", sh~run("Get-ChildItem C:\ -CodeSigningCert")~err, "matches parameter name 'CodeSigningCert'")
t~has("no module, no parameter", both(machine(), "Get-ChildItem C:\ -CodeSigningCert"), "matches parameter name 'CodeSigningCert'")
/* --- who may change something of the whole machine (mayChange). The texts are from general knowledge; no Windows was at hand */
pc = machine(); sh = .PsShell~new(pc); guard = .Guard~new; sh~addModule(guard)
svc = pc~services~allIndexes~sort[1]; svc = pc~services[svc]; id = svc~get("Name")~string; svc~set("Status", "Running"); svc~set("StartType", "Automatic"); full = id; shownName = svc~get("DisplayName")~string
t~is("stop", sh~run("Stop-Service" id)~err, "Stop-Service: Service '" || shownName "(" || id || ")' cannot be stopped due to the following error: Cannot open '" || id || "' service on computer '.'." || nl)
t~has("restart", sh~run("Restart-Service" id)~err, "cannot be stopped due to")
t~has("startup type", sh~run("Set-Service" id "-StartupType Disabled")~err, "cannot be configured due to the following error: Access is denied.")
t~is("the service is as it was", svc~get("Status") svc~get("StartType"), "Running Automatic")
t~is("the question", guard~asked, "service" id || ";service" id || ";service" id || ";")
keys = pc~registry~items; files = tree(pc)
t~is("a key", sh~run("New-Item HKLM:\Software\X")~err, "New-Item: Requested registry access is not allowed." || nl)
t~is("a value", sh~run("Set-ItemProperty HKLM:\Software\Microsoft -Name a -Value 1")~err, "Set-ItemProperty: Requested registry access is not allowed." || nl)
t~is("nothing was written", pc~registry~items, keys)
guard~asked = ""
t~is("HKCU is the person's own", sh~run("New-Item HKCU:\Software\X; Set-ItemProperty HKCU:\Software\X -Name a -Value 1; Remove-ItemProperty HKCU:\Software\X a; Remove-Item HKCU:\Software\X")~err || guard~asked, "")
p = "C:\Windows\x.txt"; no = "Access to the path 'C:\Windows\x.txt' is denied."
ignore = pc~file("C:\Windows\old.txt", "old"); files = tree(pc)
do line over .array~of("New-Item" p, "'a' | Set-Content" p, "'a' | Out-File" p, "'a' | Add-Content" p, "'a' | Tee-Object" p, "New-Item -ItemType Directory" p, "Copy-Item C:\Windows\old.txt" p, "[pscustomobject]@{a=1} | Export-Csv" p)
  t~has(line, sh~run(line)~err, no)
end
t~has(">", sh~run("'a' >" p)~err, no)
do line over .array~of("Remove-Item C:\Windows\old.txt", "Clear-Content C:\Windows\old.txt", "Rename-Item C:\Windows\old.txt new.txt", "Move-Item C:\Windows\old.txt C:\Users\old.txt")
  t~has(line, sh~run(line)~err, "Access to the path 'C:\Windows\old.txt' is denied.")
end
do line over .array~of("echo a>" || p, "copy C:\Windows\old.txt" p, "md C:\Windows\new", "del C:\Windows\old.txt")
  t~has("cmd /c" line, sh~run('cmd /c "' || line || '"')~out, "Access is denied.")
end
t~is("the files are as they were", tree(pc), files)
t~is("a copy from there to one's own folder", sh~run("Copy-Item C:\Windows\old.txt C:\Users\mine.txt; Get-Content C:\Users\mine.txt")~out, "old" || nl)
/* --- arguments by place */
sh = .PsShell~new(machine()); sh~addModule(m)
do x over .array~of("Test-Path C:\ b|b", "Get-Process svchost b c|b", "Get-Content C:\a b|b", "Start-Sleep 0 1|1", "New-Item C:\n b|b", "Get-ChildItem C:\ *.x c|c", "Set-Location C:\ b|b", "Copy-Item a b c|c", "Get-Location x|x")
  parse var x line "|" word
  t~has(line, both(machine(), line), "A positional parameter cannot be found that accepts argument '" || word || "'.")
end
t~is("any number", both(machine(), "Write-Output a b c"), "a" || nl || "b" || nl || "c" || nl)
t~is("the second place of Get-ChildItem is the filter", both(machine(), "(Get-ChildItem C:\ Win*).Name"), "Windows" || nl)
t~has("a module says it for its own", sh~run("Get-Seal one two")~err, "accepts argument 'two'")
t~is("as many as it takes", sh~run("Get-Seal one")~out, "seal one" || nl)
exit t~report("test_ps_doors")

::routine machine; return .WinPC~fromContext("Windows 11 with PowerShell 7.4.")
::routine shown
  use strict arg pc, script
  signal on syntax name refused
  r = .PsShell~new(pc)~run(script)
  return r~out
refused:
  return "(" || condition("O")~additional[1]~string || ")"
::routine both
  use strict arg pc, script
  r = .PsShell~new(pc)~run(script)
  return r~out || r~err
::routine tree
  use strict arg pc, at = "C:"
  out = ""
  do n over pc~children(at || "\"); out = out n["path"] || ":" || n["data"]~length; if n["type"] == "d" then out = out tree(pc, n["path"]); end
  return out
::class Guard
::attribute asked
::method init; expose asked; asked = ""
::method cmdlets; return .directory~new
::method text; return .nil
::method mayChange
  expose asked
  use strict arg shell, kind, name
  asked = asked || kind name || ";"
  return kind == "file" & name~caselessPos("C:\Windows\") \= 1
::class Hands
::attribute time
::method init; expose time; use strict arg time
::class Judge
::attribute seen
::method refuses
  expose seen
  use strict arg shell, name, path, text
  seen = path || "|" || text
  if path~pos("bad") > 0 then return name || ": the seal is broken"
  return ""
::class CertDrive
::method cmdlets; d = .directory~new; d["get-seal"] = "name other"; return d
::method positionals; d = .directory~new; d["get-seal"] = 1; return d
::method text; return .nil
::method display; return .nil
::method drives; return "cert"
::method run; use strict arg shell, name, b; return .array~of("seal" b["pos"][1])
::method driveCmd
  use strict arg shell, name, b
  t = name shell~p(b, "path", 1); if shell~has(b, "codesigningcert") then t = t "signing"
  return .array~of(t)
::class Count
::method init; expose n bad; n = 0; bad = 0
::method is
  expose n bad
  use strict arg name, got, want
  n = n + 1; if got == want then return
  bad = bad + 1; say "FAIL" name; say "  got  [" || got~changeStr("0a"x, "|") || "]"; say "  want [" || want~changeStr("0a"x, "|") || "]"
::method has
  expose n bad
  use strict arg name, got, part
  n = n + 1; if got~pos(part) > 0 then return
  bad = bad + 1; say "FAIL" name; say "  got  [" || got~changeStr("0a"x, "|") || "]"; say "  part [" || part || "]"
::method report
  expose n bad
  use strict arg name
  if bad = 0 then do; say "PASS" name || ":" n "checks"; return 0; end
  say "FAIL" name || ":" bad "of" n; return 1
::requires "PsShell.cls"
