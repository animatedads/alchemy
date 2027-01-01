/* test_sources.rex MODEL FOLDER - the collector fetches the logs of machines
   that are no controllers too: who sat where, in one table.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg model root .
t = .AdTest~new("sources"); call SysMkDir root; c = .SteelCage~fromFile(model, root); .local~cageOf = c; boss = "logon Administrator Lab-Admin-1"; tab = "09"x; nl = "0a"x
t~has(c~do("LOG1: subscribe hqpc"), "HQPC is a source from now on", "a new source"); t~has(c~do("LOG1: subscribe HQPC"), "already", "once only"); t~has(state("HQPC"), "WinRM does not answer", "Windows 11 has it switched off")
c~do("HQPC: logon ann Wrong-1x"); c~do("HQPC:" boss); c~do("HQPC: Enable-PSRemoting -Force"); t~has(state("HQPC"), "Access is denied", "the group of the domain does not count there")
t~is(c~do("HQPC: Add-LocalGroupMember 'Event Log Readers' LOG1$"), "", "into the group of the machine"); t~has(state("HQPC"), "3 new events; up to record 3", "now it comes")
t~is(ask("account, pc, address, detail FROM events WHERE dc = 'HQPC' AND id = 4625"), "ann"tab"HQPC"tab"127.0.0.1"tab"type 2 0xc000006d 0xc000006a", "who tried, and why not"); t~is(ask("account, detail FROM events WHERE dc = 'HQPC' AND id = 4624"), "Administrator"tab"type 2 id 0x10008", "who came in")
t~has(state("HQPC"), "0 new events; up to record 3", "nothing twice")
/* over the network, and in the same table as the controllers */
c~do("DC1: Invoke-Command -ComputerName HQPC { hostname }"); c~do("LOG1: collect"); t~is(ask("address FROM events WHERE dc = 'HQPC' AND id = 4624 ORDER BY n DESC LIMIT 1"), "10.0.10.5", "DC1 was there"); a = ask("detail FROM events WHERE dc = 'HQPC' AND id = 4624 ORDER BY n DESC LIMIT 1"); t~is(ask("detail FROM events WHERE dc = 'HQPC' AND id = 4634"), a~subWord(3), "and left: the same number")
t~is(ask("COUNT(*) FROM bookmarks"), "3", "two controllers and a PC")
/* by itself, every quarter of an hour; what was lost is known */
c~do("HQPC: logon ann Winter-2026x"); c~do("DC1: wait 20m"); t~is(ask("COUNT(*) FROM events WHERE dc = 'HQPC' AND account = 'ann' AND id = 4624"), "1", "it fetches by itself")
c~do("HQPC:" boss); c~do("HQPC: wevtutil sl Security /ms:1024"); do 3; c~do("HQPC: logon ann Winter-2026x"); end; t~has(state("HQPC"), "records were gone", "a log that is too short"); t~is(ask("dc FROM gaps"), "HQPC", "and the table says so")
c~do("cut HQPC"); t~has(state("HQPC"), "WinRM does not answer", "the cable"); c~do("mend HQPC"); c~do("HQPC:" boss); c~do("HQPC: Clear-EventLog Security"); c~do("LOG1: collect"); t~is(ask("actor FROM events WHERE dc = 'HQPC' AND id = 1102"), "Administrator", "who cleared it")
/* who may not ask */
m = c~thing("HQPC")~client~log; t~is(m~answerLine("LOGS", "EVENTS 41 1 X 0 40")~lastItem, "END NO TICKET", "a ticket of one's own making"); parse value c~thing("BRPC")~client~machineServiceFor("HQPC") with . card; t~is(m~answerLine("LOGS", "EVENTS" card "0 40")~lastItem, "END NO ACCESS", "another machine")
parse value c~thing("LOG1")~client~machineServiceFor("HQPC") with . card; t~is(m~answerLine("LOGS", "EVENTS" card "0 40")~lastItem~word(2), "OK", "the collector"); t~is(m~answerLine("LOGS", "CLEARLOG" card)~lastItem, "END NO WHAT", "and he may only read"); t~is(c~thing("BRPC")~client~log~answerLine("LOGS", "EVENTS" card "0 40")~lastItem, "END NO TICKET", "his ticket is good for one machine")
/* a person in the group reads at the machine itself */
c~do("HQPC:" boss); c~do("HQPC: Add-LocalGroupMember 'Event Log Readers' ann"); c~do("HQPC: logon ann Winter-2026x"); t~is(c~do("HQPC: @(Get-WinEvent -LogName Security).Count") > 0, 1, "ann reads it now"); t~has(c~do("LOG1: unsubscribe HQPC"), "no source any more", "enough"); c~do("LOG1: collect"); t~is(c~do("LOG1: status")~pos("HQPC"), 0, "not asked any more"); t~is(ask("COUNT(*) FROM events WHERE dc = 'HQPC'") > 3, 1, "the table keeps what it has")
/* named in the model */
f = .stream~new(model)~~open("read"); old = f~arrayIn; f~close; new = root"/named.cage"; f = .stream~new(new)~~open("write replace"); here = qualify(filespec("L", model))
do l over old; if l~abbrev("collector") then l = l~changeStr("ringer 10.0.10.30", "ringer 10.0.10.30 sources hqpc,BRPC"); f~lineOut(l~changeStr("load ./", "load" here)); end; f~close
call SysMkDir root"/n"; c = .SteelCage~fromFile(new, root"/n"); .local~cageOf = c; t~has(state("BRPC"), "WinRM does not answer", "BRPC stands in the model as a source"); t~has(state("HQPC"), "WinRM does not answer", "and HQPC")
exit t~finish
::routine state; use strict arg n; .cageOf~do("LOG1: collect"); do l over .cageOf~do("LOG1: status")~makeArray("0a"x); if l~abbrev(n":") then return l; end; return "none"
::routine ask; use strict arg q; r = .cageOf~do("LOG1: sql SELECT" q); parse var r . "0a"x r; return r
::requires "Match.cls"
::requires "AdTest.cls"
