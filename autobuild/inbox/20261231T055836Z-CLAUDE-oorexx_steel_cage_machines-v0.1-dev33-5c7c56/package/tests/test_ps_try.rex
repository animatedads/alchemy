/* test_ps_try.rex -- try, catch and finally in the virtual PowerShell (asked by lane virtual-ad, REQ-00016935).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs this package only.
 * tests/fixtures/ps_try.txt: a script, a tab, and in hex what real PowerShell 7.4.6 wrote to standard output for it
 * (pwsh -NoProfile -NonInteractive -File, on Linux). The second part has cmdlets of Windows, which real PowerShell on Linux
 * has not; those expectations are from general knowledge.
 */
nl = "0a"x; passed = 0; failed = 0
here = filespec("location", .context~package~name)
f = .stream~new(here || "fixtures/ps_try.txt"); n = 0
do while f~lines > 0
  line = f~lineIn; if line~strip == "" then iterate
  parse var line script "09"x hex
  n = n + 1
  call same script, x2c(hex)
end
f~close
say n "scripts compared with what real PowerShell 7.4.6 printed"
say "with cmdlets of Windows"
pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4."); pc~service("Spooler", "Print Spooler", "Stopped")
call same2 pc, "try { Get-Service Nope -ErrorAction Stop; 'done' } catch { 'refused' }", "refused" || nl, ""
call same2 pc, "try { Get-Service Nope; 'done' } catch { 'refused' }", "done" || nl, "Get-Service: Cannot find any service with service name 'Nope'." || nl        /* only reported: not caught */
call same2 pc, "try { Get-Item C:\nope -ErrorAction Stop } catch { $_.Exception.Message }", "Cannot find path 'C:\nope' because it does not exist." || nl, ""
call same2 pc, "foreach ($n in 'Spooler','Nope') { try { (Get-Service $n -ErrorAction Stop).Status } catch { ""no $n"" } }", "Stopped" || nl || "no Nope" || nl, ""
call same2 pc, "try { Get-Service Nope -ErrorAction Stop } catch [System.Exception] { 'typed' } finally { 'end' }", "typed" || nl || "end" || nl, ""
call same2 pc, "Set-Service Spooler -StartupType Disabled; try { Start-Service Spooler -ErrorAction Stop; 'started' } catch { 'policy says no' }", "policy says no" || nl, ""
call is "a catch for one kind of error is not modelled", raised(pc, "try { throw 'a' } catch [System.IO.IOException] { 'x' }"), "virtual PowerShell: catch [System.IO.IOException] is not modelled."
call is "try as a value is not modelled", raised(pc, "$r = try { 1 } catch { 2 }"), "virtual PowerShell: a statement used as a value is not modelled."
call is "what is not modelled inside try is not caught", raised(pc, "try { Copy-Item HKLM:\Software\A HKLM:\Software\B } catch { 'hidden' }"), "virtual PowerShell: the registry in Copy-Item is not modelled."
r = .PsShell~new(pc~copy)~run("try { 'a' }"); call is "try alone", r~err, "ParserError: The Try statement is missing its Catch or Finally block." || nl
say passed "passed," failed "failed"
exit failed > 0
same: procedure expose passed failed
  r = .PsShell~new(.WinPC~fromContext("Windows 11 with PowerShell 7.4."))~run(arg(1))
  if r~out == arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" r~out~changeStr("0a"x, "|"); say "   real:" arg(2)~changeStr("0a"x, "|"); return
same2: procedure expose passed failed
  r = .PsShell~new(arg(1)~copy)~run(arg(2))
  if r~out == arg(3) & r~err == arg(4) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(2); say "   got:" r~out~changeStr("0a"x, "|") "/" r~err~changeStr("0a"x, "|"); return
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2); say "   not:" arg(3); return
::routine raised
  signal on syntax name caught
  r = .PsShell~new(arg(1)~copy)~run(arg(2)); return "no refusal:" r~out || r~err
  caught: return condition("O")~message
::requires "PsShell.cls"
