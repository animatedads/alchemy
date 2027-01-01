/* linuxbox.rex -- sit down at a virtual Linux server.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 *   rexx tools/linuxbox.rex LAB-FILE            a prompt on the machine
 *   rexx tools/linuxbox.rex LAB-FILE report     the faults with their routes, and out
 *   rexx tools/linuxbox.rex list                the subsystems and the faults
 * At the prompt every line goes to the machine. Lines that begin with ! are for the bench:
 *   !report  !changes  !history PATH  !steps  !login USER SERVICE PASSWORD  !boot  !user NAME  !notes  !quit
 */
parse arg file what .
if file == "" then do; say "rexx linuxbox.rex LAB-FILE [report]   or   rexx linuxbox.rex list"; exit 2; end
if file == "list" then do
  do c over .Subsystem~all
    say c~name~left(10) c~about
    do f over .LinuxFault~all; if f~subsystem == c~name then say "             naughty" c~name f~name~substr(c~name~length + 2)~left(16) f~about "(" || f~systems || ")"; end
  end
  exit 0
end
lab = .LinuxLab~fromFile(file); s = lab~server
if what == "report" then do; say s~report; exit 0; end
do o over lab~outputs; say "--- output of" o[1]; call charout , o[2]~out || o[2]~err; end
user = "root"
do forever
  mark = "$"; if user == "root" then mark = "#"
  call charout , user || "@" || lab~name || ":" || s~world~cwd || mark || " "
  if lines() = 0 then leave
  parse pull line
  if line~strip == "" then iterate
  if line~left(1) \== "!" then do; r = s~run(line, user); call charout , r~out || r~err; iterate; end
  parse var line "!" v rest; rest = rest~strip
  select
    when v == "quit" then leave
    when v == "report" then call charout , s~report
    when v == "user" then do; if s~userLine(rest) == "" then say "no such account"; else user = rest; end
    when v == "boot" then do; b = s~reboot; do x over b; say "not started:" x[1] "-" x[2]; end; if b~items = 0 then say "everything started"; end
    when v == "steps" then do x over s~ledger~steps; say x "-> status" x~status; end
    when v == "changes" then do x over s~ledger~steps; do c over x~changes; say "step" x~seq x~where || ":" c; end; end
    when v == "history" then call charout , s~history(rest)
    when v == "login" then do
      parse var rest who service pw; r = .PamLogin~try(s, service, who, pw)
      do t over r["trace"]; say "  " t; end
      if r["ok"] then say who "is in"; else say who "is refused:" r["text"]
    end
    when v == "notes" then do x over s~world~notes; say "not modelled:" x[2]; end
    otherwise say "!report !changes !history PATH !steps !login USER SERVICE PASSWORD !boot !user NAME !notes !quit"
  end
end
exit 0
::requires "LinuxLab.cls"
