/* Local contract test for resident service state and replay. */
a = .LegalInterrogationGridWitness~new
b = .LegalInterrogationGridWitness~new
commands = .array~of("INGEST C1 Consent is required.", "ANSWER Q1 Consent before transfer.", "REVIEW Q1 ACCEPT", "ANSWER Q2 Customer and Supplier.", "REVIEW Q2 ACCEPT", "REOPEN Q1 Scope uncertain.", "ANSWER Q1 Consent before stated transfer.", "REVIEW Q1 ACCEPT")
call Check a~effects("INGEST C1 text") == "NONE", "no external effect"
do i = 1 to commands~items
  replyA = a~handle(commands[i], .nil)
  call Check replyA~left(2) == "OK", replyA
  b~state = a~state
  call Check b~handle("STATUS", .nil) == a~handle("STATUS", .nil), "restored state reproduces status"
  call Check b~state == a~state, "state round trip"
end
before = a~state
call Check a~handle("REVIEW Q2 ACCEPT", .nil) == "ERR NOT_CURRENT_REVIEW", "cannot accept closed review"
call Check a~state == before, "rejected mutation leaves state unchanged"
call Check a~handle("STATUS", .nil)~pos("REV=8") > 0, "exact revision count"
say "LEGAL INTERROGATION GRID WITNESS: PASS"
exit 0
Check:
  use strict arg passed, label
  if passed then return
  say "FAIL" label
  exit 1
::requires "LegalInterrogationGridWitness.cls"
