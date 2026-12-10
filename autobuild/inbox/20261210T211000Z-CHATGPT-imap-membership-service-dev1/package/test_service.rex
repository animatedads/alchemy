/* Independent expected-state assertions for the synthetic service adapter. */
s=.ImapMembershipService~new
call check s~state=="EMPTY","unprovisioned"
call check s~handle("SNAPSHOT",.nil)=="NO IMAP_MEMBERSHIP_UNAVAILABLE","missing denied"
call check s~handle("PROVISION",.nil)=="OK REV 1 UIDVALIDITY 12345 UIDNEXT 3 VISIBLE 1 2","initial"
call check s~handle("FLAGS 1 1 \Deleted \Flagged",.nil)=="OK REV 2 UIDVALIDITY 12345 UIDNEXT 3 VISIBLE 1 2","store"
checkpoint=s~state
call check s~handle("FLAGS 1 2 \Seen",.nil)=="NO IMAP_MAILBOX_REFRESH_REQUIRED" & s~state==checkpoint,"stale"
call check s~handle("FLAGS 2 1 \Flagged \Deleted",.nil)~word(3)==2 & s~state==checkpoint,"idempotent"
t=.ImapMembershipService~new; t~state=checkpoint
call check t~state==checkpoint,"state restoration exact"
call check t~handle("EXPUNGE 2 1",.nil)=="OK REV 3 UIDVALIDITY 12345 UIDNEXT 3 VISIBLE 2","expunge"
call check t~handle("DELIVER mail-c",.nil)=="OK REV 4 UIDVALIDITY 12345 UIDNEXT 4 VISIBLE 2 3","no UID reuse"
call check t~handle("FLAGS 4 1 \Seen",.nil)=="NO IMAP_MEMBERSHIP_UNAVAILABLE","tombstone"
call check t~handle("DELIVER mail-c",.nil)=="NO IMAP_SMTP_HISTORY_CHANGED","duplicate"
call check s~state==checkpoint,"replica independent"
call check t~effects("FLAGS 4 2 \Seen")=="NONE","no side effect"
call check badRestore(t,"IMAP1 12345 4 mail-a:1:")==.true,"bad tombstone rejected"
call check badRestore(t,"IMAP1 12345 4 mail-a:0: mail-a:0:")==.true,"duplicate restore rejected"
call check badRestore(t,"IMAP1 99999 4 mail-a:0:")==.true,"UID generation mismatch rejected"
say "PASS service contract 16 assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
badRestore: procedure
  use strict arg svc,raw
  before=svc~state
  signal on syntax name denied
  svc~state=raw
  return .false
  denied:
  return svc~state==before
::requires "ImapMembershipService.cls"
