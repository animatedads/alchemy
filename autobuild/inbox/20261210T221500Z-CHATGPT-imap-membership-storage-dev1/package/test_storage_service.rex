/* Independent expected values using the actual dev10 GridWorld. */
s=.ImapStorageMembershipService~new
cache=.directory~new
w=.GridWorld~new(.false,"r1",cache)
call check s~handle("SNAPSHOT",w)=="NO IMAP_MEMBERSHIP_UNAVAILABLE" & w~writes~items==0,"missing state refused"
w=.GridWorld~new(.false,"r2",cache)
call check s~handle("PROVISION",w)=="OK REV 1 UIDVALIDITY 12345 UIDNEXT 3 VISIBLE 1 2","provision"
call check w~writes~items==1 & w~writes[1][1]=="membership","one buffered write"
call check s~state=="IMAP-SF/1 READY" & cache~items==0,"only marker, no premature publication"
call commit w,cache
w=.GridWorld~new(.false,"r3",cache)
call check s~handle("FLAGS 1 1 \Deleted \Flagged",w)~word(3)==2 & w~writes~items==1,"new flags version"
call commit w,cache
before=cache["membership"]
w=.GridWorld~new(.false,"r4",cache)
call check s~handle("FLAGS 1 2 \Seen",w)=="NO IMAP_MAILBOX_REFRESH_REQUIRED" & w~writes~items==0 & cache["membership"]==before,"stale no write"
w=.GridWorld~new(.false,"r5",cache)
call check s~handle("FLAGS 2 1 \Flagged \Deleted",w)~word(3)==2 & w~writes~items==0,"idempotent no version"
t=.ImapStorageMembershipService~new; t~state=s~state
w=.GridWorld~new(.false,"r6",cache)
call check t~handle("EXPUNGE 2 1",w)=="OK REV 3 UIDVALIDITY 12345 UIDNEXT 3 VISIBLE 2","restored service expunge"
call check cache["membership"]==before,"buffer does not mutate committed object"
call commit w,cache
w=.GridWorld~new(.false,"r7",cache)
call check t~handle("DELIVER mail-c",w)=="OK REV 4 UIDVALIDITY 12345 UIDNEXT 4 VISIBLE 2 3","no UID reuse"
call commit w,cache
w=.GridWorld~new(.false,"r8",cache)
call check t~handle("SNAPSHOT",w)=="OK REV 4 UIDVALIDITY 12345 UIDNEXT 4 VISIBLE 2 3" & w~writes~items==0,"read no version"
call check denied(t,.directory~new),"missing committed pointer refused"
bad=.directory~new; bad["membership"]="IMAP1 12345 4 mail-a:1:"
call check denied(t,bad),"corrupt membership refused"
fresh=.ImapStorageMembershipService~new
call check denied(fresh,cache),"unexpected data on empty marker refused"
say "PASS storage membership contract 14 assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
commit: procedure
  use strict arg world,cache
  do item over world~writes; cache[item[1]]=item[2]; end
  return
denied: procedure
  use strict arg service,cache
  w=.GridWorld~new(.false,"bad",cache)
  prior=service~state
  signal on syntax name rejected
  ignore=service~handle("SNAPSHOT",w)
  return .false
rejected:
  return w~writes~items==0 & prior==service~state
::requires "ImapStorageMembershipService.cls"
::requires "GridService.cls"
