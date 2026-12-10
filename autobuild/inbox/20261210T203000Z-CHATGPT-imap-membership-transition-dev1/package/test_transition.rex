/* Architecture Tom Dyer; test ChatGPT. No host or native crypto needed. */
numeric digits 30
checks=0
ids=.array~of("mail-a","mail-b")
r=.ImapMembershipTransition~apply(.nil,ids,"PROVISION")
call check r~ok,"provision"
s=r~value
call check s~revision==1 & s~rows~items==2,"initial revision and UIDs"
call check .ImapMembershipTransition~apply(s,ids,"PROVISION")~code=="IMAP_MEMBERSHIP_ALREADY_PROVISIONED","no silent reprovision"
call check .ImapMembershipTransition~apply(.nil,ids,"SNAPSHOT")~code=="IMAP_MEMBERSHIP_UNAVAILABLE","missing state denied"
r=.ImapMembershipTransition~apply(s,ids,"SNAPSHOT")
call check r~ok & r~value~revision==1 & r~value\==s,"snapshot independent copy, no revision increment"
changes=.table~new; changes[1]=.array~of("\flagged","\Deleted","\Flagged")
r=.ImapMembershipTransition~apply(s,ids,"FLAGS",1,changes)
call check r~ok,"flags mutation"
f=r~value
call check f~revision==2 & .ImapMailboxFlags~text(f~rows[1]["FLAGS"])=="\Deleted \Flagged","canonical flags and revision"
call check s~rows[1]["FLAGS"]~items==0 & s~revision==1,"original not mutated"
call check .ImapMembershipTransition~apply(f,ids,"FLAGS",1,changes)~code=="IMAP_MAILBOX_REFRESH_REQUIRED","stale revision denied"
r=.ImapMembershipTransition~apply(f,ids,"FLAGS",2,changes)
call check r~ok & r~value~revision==2,"idempotent STORE"
bad=.table~new; bad[1]=.array~of("\Seen"); bad[2]=.array~of("\Invalid")
call check \ .ImapMembershipTransition~apply(f,ids,"FLAGS",2,bad)~ok,"invalid second change rejected"
call check .ImapMailboxFlags~text(f~rows[1]["FLAGS"])=="\Deleted \Flagged","failed multi-change preserves original"
bad=.table~new; bad[2]=.true
call check \ .ImapMembershipTransition~apply(f,ids,"EXPUNGE",2,bad)~ok,"nondeleted expunge rejected"
bad[1]=.true
call check \ .ImapMembershipTransition~apply(f,ids,"EXPUNGE",2,bad)~ok,"mixed valid and invalid expunge rejected"
call check f~visible~items==2,"failed expunge no tombstone"
bad~remove(2)
r=.ImapMembershipTransition~apply(f,ids,"EXPUNGE",2,bad)
call check r~ok,"expunge"
e=r~value
call check e~revision==3 & e~visible~items==1 & e~visible[1]==2,"UID hole preserved"
call check e~rows[1]["ID"]=="mail-a" & e~rows[1]["GONE"],"immutable delivery identity and tombstone"
call check \ .ImapMembershipTransition~apply(e,ids,"FLAGS",3,changes)~ok,"tombstone cannot be restored"
empty=.table~new
r=.ImapMembershipTransition~apply(e,ids,"EXPUNGE",3,empty)
call check r~ok & r~value~revision==3,"idempotent empty expunge"
more=.array~of("mail-a","mail-b","mail-c")
call check .ImapMembershipTransition~apply(e,more,"FLAGS",3,empty)~code=="IMAP_MAILBOX_REFRESH_REQUIRED","new delivery invalidates stale selection"
r=.ImapMembershipTransition~apply(e,more,"SNAPSHOT")
call check r~ok & r~value~revision==4,"append-only synchronization"
n=r~value
call check n~visible~items==2 & n~visible[1]==2 & n~visible[2]==3,"new UID not recycled"
call check .ImapMembershipTransition~apply(n,ids,"SNAPSHOT")~code=="IMAP_SMTP_HISTORY_CHANGED","truncation refused"
call check .ImapMembershipTransition~apply(e,.array~of("mail-b","mail-a"),"SNAPSHOT")~code=="IMAP_SMTP_HISTORY_CHANGED","reorder refused"
call check .ImapMembershipTransition~apply(e,.array~of("mail-a","mail-b","mail-b"),"SNAPSHOT")~code=="IMAP_SMTP_HISTORY_CHANGED","duplicate new delivery refused"
call check .ImapMembershipTransition~apply(e,.array~of("mail-a","mail-b","../bad"),"SNAPSHOT")~code=="IMAP_SMTP_HISTORY_CHANGED","invalid delivery ID refused"
sparse=.array~new(3); sparse[1]="mail-a"; sparse[3]="mail-c"
call check \ .ImapMembershipTransition~apply(.nil,sparse,"PROVISION")~ok,"sparse journal refused"
n~rows[2]["FLAGS"]~append("\Seen")
call check e~rows[2]["FLAGS"]~items==0,"deep copy of flags"
call check \ .ImapMembershipTransition~apply(e,ids,"SNAPSHOT FLAGS")~ok,"unknown operation refused"
aliases=.table~new; aliases["02"]=.array~of("\Seen")
call check \ .ImapMembershipTransition~apply(e,ids,"FLAGS",3,aliases)~ok,"noncanonical UID refused"
say "PASS membership transition" checks "checks"
exit 0
check:
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  checks+=1; say "PASS" label
  return
::requires "ImapMembershipTransition.cls"
::requires "ImapMembershipTypes.cls"
