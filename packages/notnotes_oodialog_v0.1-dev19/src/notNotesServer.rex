/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* notNotesServer.rex: the office that people's devices call (README-SERVER). */
use arg first = "", rest = ""
words = .array~new                   -- each argument, or one line of them
if .sysCargs~items > 1 then words = .sysCargs~copy
else if .sysCargs~items = 1 then words = .sysCargs[1]~makeArray(" ")
else words = (first rest)~space~makeArray(" ")
if words~items < 2 then return usage()
root = words[1]
command = words[2]~lower
words = words~section(3)
if \SysIsFileDirectory(root) then call SysMkDir root
signal on syntax name failed
server = .NotNotesServer~new(root)
if command == "serve" then do
  server~serve
  return 0
end
if command == "companies" then do
  do name over server~names
    company = server~company(name)
    say name~left(20) word(company~state "GOOD", 1)~left(8) "until" company~until~left(12) company~keys~items "keys"
  end
  return 0
end
if words~items < 1 then return usage()
if command == "backup" then do
  made = server~backup(words[1])
  say made[2] "files were copied to" made[1]
  return 0
end
name = .NotNotesCompany~nameFrom(words[1])
if name == "" then raise syntax 93.900 array ("A company's short name has letters, digits and -, at most 30.")
company = server~company(name)
words = words~section(2)
if command == "company" then do
  if words~items < 1 then return usage()
  company~make(words[1], words[2] \== .nil & words[2]~string~lower == "examples")
  say name "was made."
  return 0
end
if command == "from-copy" then do
  if words~items < 2 then return usage()
  company~makeFrom(words[1], words[2])
  say name "was made from the copy."
  return 0
end
if \company~exists then raise syntax 93.900 array ("There is no company" name || ".")
select case command
  when "key" then do
    if words~items < 2 then return usage()
    roles = .array~new
    do role over words~section(3)
      roles~append(role~upper)
    end
    key = company~addKey(words[1], words[2]~upper, roles)
    say "For" key~person "of" name || ", on one device:"
    say "  the code" key~code
    say "  (to cancel it: the key" key~badge || ")"
  end
  when "keys" then do key over company~keys
    say key~badge key~state~left(9) key~scope key~person~left(16) key~made key~roles~makeString("L", " ")
  end
  when "cancel" then do
    if words~items < 1 then return usage()
    key = company~cancel(words[1])
    say "The key" key~badge "of" key~person "was cancelled. What is on the device stays there."
  end
  when "lapse" then do
    company~setState("LAPSED")
    say name "is not served any more. Its documents stay."
  end
  when "renew" then do
    until = "-"
    if words~items > 0 then until = words[1]
    company~setState("GOOD", until)
    say name "is served until" until || "."
  end
  otherwise return usage()
end
return 0
failed:
  say .NotNotesWire~reasonIn(condition("O"))
  return 1
usage: procedure
  say "rexx notNotesServer.rex FOLDER serve"
  say "rexx notNotesServer.rex FOLDER companies"
  say "rexx notNotesServer.rex FOLDER company NAME APPLICATION [examples]"
  say "rexx notNotesServer.rex FOLDER from-copy NAME FILE CODE"
  say "rexx notNotesServer.rex FOLDER key NAME PERSON ALL|OWN [APPROVER] [DESIGNER]"
  say "rexx notNotesServer.rex FOLDER keys NAME"
  say "rexx notNotesServer.rex FOLDER cancel NAME KEY"
  say "rexx notNotesServer.rex FOLDER lapse NAME"
  say "rexx notNotesServer.rex FOLDER renew NAME [YYYY-MM-DD]"
  say "rexx notNotesServer.rex FOLDER backup TARGET"
  say "An application is SiteTesting, PurchaseRequests, SiteVisits or ServiceSalesTracker."
  say "The port is 47114, or NOTNOTES_PORT."
  return 2

::requires "NotNotesServer.cls"
