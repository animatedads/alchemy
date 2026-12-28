/* ps_oracle.rex -- check the virtual PowerShell against a real one.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-21.
 *
 *  Usage:  rexx bin/ps_oracle.rex CASES.jsonl [PWSH]
 *  Each case: {"id", "context", "command"}. The virtual Windows PC is built
 *  from the context and the command run on it. The same files are then
 *  written under a scratch directory, "C:\" in the command is pointed there,
 *  and real PowerShell 7 (PWSH, or ORACLE_PWSH, or pwsh on PATH) runs it.
 *  Standard output, and "stderr empty or not", must agree. The real
 *  PowerShell runs on Linux: cases must not depend on Windows-only aliases
 *  (ls, cat, sort ...), on path display, or on the dialect of 5.1.
 *  The real PowerShell only checks the virtual one; it never answers a question.
 */
parse arg file pwsh .
if file = "" then do; say "usage: rexx bin/ps_oracle.rex CASES.jsonl [PWSH]"; exit 2; end
if pwsh = "" then pwsh = value("ORACLE_PWSH", , "ENVIRONMENT")
if pwsh = "" then pwsh = "pwsh"
j = .json~new
s = .stream~new(file); s~open("read")
agree = 0; differ = 0; n = 0
scratch = "/tmp/ps_oracle." || time("S") || random(1000, 9999)
do while s~lines > 0
  line = s~linein
  if line~strip == "" then iterate
  r = j~fromJson(.JsonText~utf8(line))
  n = n + 1
  cmd = r["command"]
  vr = virtual(.WinPC~fromContext(r["context"]), cmd)
  if vr~isA(.String) then do
    say "VIRTUAL-REFUSED" r["id"] vr "|" cmd
    differ = differ + 1
    iterate
  end
  /* the same machine, for real */
  w = .WinPC~fromContext(r["context"])
  root = scratch || "." || n
  address system "mkdir -p" root
  do k over w~fs~allIndexes~sort
    node = w~fs[k]
    path = root || "/C" || node["path"]~substr(3)~changestr("\", "/")
    if node["type"] == "d" then call SysMkDir path
    else do
      call SysFileDelete path
      f = .stream~new(path); f~open("write replace"); f~charout(node["data"]~changestr("0d0a"x, "0a"x)); f~close
    end
  end
  real = cmd~changestr("C:\", root || "/C/")
  script = root || ".ps1"
  call SysFileDelete script
  f = .stream~new(script); f~open("write replace")
  /* the real run starts inside the scratch directory, and stops at once
     if it is anywhere else: it must never act on real files */
  here = root || "/C" || w~cwd~substr(3)~changestr("\", "/")
  f~charout("if ((Get-Location).Path -ne '" || here || "') { exit 99 }" || "0a"x || real || "0a"x); f~close
  address system "cd '" || here || "' && NO_COLOR=1 DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 POWERSHELL_TELEMETRY_OPTOUT=1" pwsh "-NoProfile -NonInteractive -File" script ">" root || ".out 2>" root || ".err"
  rout = slurp(root || ".out")~changestr("0d0a"x, "0a"x)
  rerr = slurp(root || ".err") \== ""
  /* scratch paths back to C:\ */
  fixed = .array~new
  do l over rout~makeArray("0a"x)
    k = l~pos(root || "/C")
    if k > 0 then l = l~left(k - 1) || "C:" || l~substr(k + root~length + 2)~changestr("/", "\")
    fixed~append(l)
  end
  tail = ""; if rout~right(1) == "0a"x then tail = "0a"x
  rout = fixed~makeString("L", "0a"x) || tail
  if rout == "0a"x, fixed~items = 0 then rout = "0a"x
  verr = vr~err \== ""
  if rout == vr~out & rerr == verr then agree = agree + 1
  else do
    differ = differ + 1
    say "DIFFER" r["id"] cmd
    say "   real:    " rout~changestr("0a"x, "|") "stderr" rerr
    say "   virtual: " vr~out~changestr("0a"x, "|") "stderr" verr "|" vr~err~left(120)~changestr("0a"x, " ")
  end
end
s~close
address system "rm -rf" scratch || ".*"
say "AGREE" agree "DIFFER" differ "of" n
if differ = 0 then say "PASS ps_oracle"; else say "FAIL ps_oracle"
exit differ > 0

::requires "PsShell.cls"
::requires "SlamDecisionMcp.cls"

::routine slurp
  use strict arg path
  f = .stream~new(path)
  if f~open("read") \= "READY:" then return ""
  t = f~charin(1, f~chars)
  f~close
  return t

::routine virtual
  use strict arg pc, cmd
  signal on syntax name refused
  return .PsShell~new(pc)~run(cmd)
refused:
  c = condition("O")
  msg = c["MESSAGE"]~string
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  return msg || " (line" c["POSITION"] || ")"
