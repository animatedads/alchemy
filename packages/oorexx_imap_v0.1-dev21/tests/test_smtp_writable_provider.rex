/* Explicit trusted fixture. Native crypto installed before any state hash. */
guard=.ImapNativeCryptoSwitch~install
root=value("IMAP_SMTP_TEST_ROOT",,"ENVIRONMENT")
if root="" then raise syntax 88.900 array("disposable root required")
meta=root||"/imap-metadata"; call SysMkDir meta
catPath=root||"/catalogue.tsv"
cat=.StorageCatalogue~new
store=.StorageFabricSmtpStore~new(root,cat,"imap-smtp-mutation","smtp-mail",catPath)
alice="alice@example.test"; bob="bob@example.test"
a="Subject: first"||'0d0a0d0a'x||"first"
b="Subject: second"||'0d0a0d0a'x||"second"
c="Subject: confidential"||'0d0a0d0a'x||"bob private"
id1=deliver(store,alice,"INBOX",a)
id2=deliver(store,alice,"INBOX",b)
id3=deliver(store,bob,"INBOX",c)
id4=deliver(store,alice,"INBOX-UNSIGNED","Subject: unsigned"||'0d0a0d0a'x||"unsigned")
bindings=.table~new; bindings["ALICE"]=alice; bindings["BOB"]=bob
bridge="bridge/posix_imap_metadata.bridge.json"
factory=.ImapSmtpWritableFactory~new(store,bindings,12345,meta,bridge)
call check factory~forPrincipal("alice","MAIL.IMAP")==.nil,"exact principal binding"
call check factory~forPrincipal("ALICE","MAIL.SMTP")==.nil,"exact domain"
p=factory~forPrincipal("ALICE","MAIL.IMAP")
call check \p~select("INBOX")~ok,"missing state fails closed (no automatic generation)"
do who over .array~of("ALICE","BOB")
  do box over .array~of("INBOX","INBOX-UNSIGNED")
    call check factory~provisionMailbox(who,box)~ok,"trusted provision:" who box
  end
end
call check \factory~provisionMailbox("ALICE","INBOX")~ok,"cannot reinitialize existing state"
q=factory~forPrincipal("ALICE","MAIL.IMAP")
r=p~select("INBOX"); call check r~ok & \r~value~readOnly & r~value~uidNext==3 & r~value~unseenCount==2,"writable selected mailbox"
r=q~select("INBOX"); call check r~ok,"independent second session"
cursor=q~currentChangeCursor("INBOX")~value
r=p~storeFlags("INBOX","1",.true,"+FLAGS",.array~of("\Seen","\Flagged")); call check r~ok & r~value[1][2]~flags~hasItem("\Seen"),"persist seen and flagged"
call check q~storeFlags("INBOX","1",.true,"+FLAGS",.array~of("\Deleted"))~ok,"a session that has not heard of the new mail can still set a flag (dev20)"
r=q~changesSince("INBOX",cursor); call check r~ok & r~value~events~items==0,"its STORE answer already told it all the flags"
cursor=r~value~nextCursor
r=q~select("INBOX"); call check r~value~unseenCount==1,"refresh unseen count"
r=q~storeFlags("INBOX","1",.true,"-FLAGS",.array~of("\Flagged")); call check r~ok & \r~value[1][2]~flags~hasItem("\Flagged"),"remove flag"
call check q~storeFlags("INBOX","1",.true,"+FLAGS",.array~of("\Deleted"))~ok,"mark deleted"
call check \q~storeFlags("INBOX","2",.true,"FLAGS",.array~of("\Recent"))~ok,"unsupported flags denied"
call check \q~storeFlags("INBOX","1,",.true,"FLAGS",.array~new)~ok,"malformed set denied"
r=q~expungeMessages("INBOX",.ImapUidSet~parse("1")); call check r~ok & r~value~items==1 & r~value[1][2]==1,"UID EXPUNGE removes membership only"
r=q~fetchMessages("INBOX","1",.false); call check r~ok & r~value[1][2]~uid==2 & r~value[1][2]~bytes==b,"sequence renumbered; surviving UID unchanged"
r=q~fetchMessages("INBOX","1",.true); call check r~ok & r~value~items==0,"expunged UID unavailable"
call check store~loadMessage(id1)~ok & store~mailboxCount(alice,"INBOX")==2,"immutable object and original SMTP delivery receipt intact"
r=p~changesSince("INBOX",p~currentChangeCursor("INBOX")~value); call check r~ok & r~value~events[1]~kind=="EXPUNGE","other session sees expunge"
r=p~select("INBOX"); call check r~value~messageCount==1 & r~value~uidNext==3,"expunge does not reuse UID"
id5=deliver(store,alice,"INBOX","Subject: third"||'0d0a0d0a'x||"third")
r=q~changesSince("INBOX",cursor); call check r~ok & r~value~events[1]~kind=="EXISTS","new SMTP delivery seen"
r=q~select("INBOX"); call check r~value~uidNext==4 & r~value~messageCount==2,"new delivery allocated UID 3"
r=q~fetchMessages("INBOX","*",.true); call check r~ok & r~value[1][2]~uid==3,"UID star after tombstone"
r=q~searchMessages("INBOX","ALL",.true); call check r~ok & r~value[1]==2 & r~value[2]==3,"UID search preserves gaps"
r=q~select("INBOX",.true); call check r~value~readOnly,"EXAMINE read-only"
call check \q~storeFlags("INBOX","2",.true,"+FLAGS",.array~of("\Deleted"))~ok,"EXAMINE denies STORE"
call check \q~expungeMessages("INBOX")~ok,"EXAMINE denies EXPUNGE"
call check q~select("INBOX-UNSIGNED")~value~messageCount==1,"unsigned classification remains separate"
call check \q~appendMessage("INBOX","forged")~ok,"no APPEND into managed mailboxes"
call check \q~copyMessages("INBOX-UNSIGNED","1",.true,"INBOX")~ok,"cannot promote unsigned message"
call check \q~moveMessages("INBOX-UNSIGNED","1",.true,"INBOX")~ok,"cannot move into signed mailbox"
cat2=.StorageCatalogue~new; cat2~load(catPath)
reopened=.StorageFabricSmtpStore~new(root,cat2,"imap-smtp-mutation","smtp-mail",catPath)
factory2=.ImapSmtpWritableFactory~new(reopened,bindings,12345,meta,bridge)
p2=factory2~forPrincipal("ALICE","MAIL.IMAP")
r=p2~select("INBOX"); call check r~ok & r~value~uidNext==4 & r~value~uidValidity=="12345" & r~value~messageCount==2,"restart preserves UIDVALIDITY, holes and UIDNEXT"
r=p2~fetchMessages("INBOX","1:3",.true); call check r~ok & r~value[1][2]~uid==2 & r~value[2][2]~uid==3,"restart preserves exact surviving UIDs"
other=factory2~forPrincipal("BOB","MAIL.IMAP")
r=other~select("INBOX"); call check r~ok & r~value~messageCount==1,"other recipient unaffected"
r=other~fetchMessages("INBOX","1",.true); call check r~value[1][2]~bytes==c,"other recipient only own bytes"
call check p2~storeFlags("INBOX","2",.true,"+FLAGS",.array~of("\Seen"))~ok,"persist flag across reopen"
p3=factory2~forPrincipal("ALICE","MAIL.IMAP"); call check p3~select("INBOX")~value~unseenCount==1,"new provider sees persisted seen"
statePath=meta||"/"||.SHA256~new(alice)~digest||"-INBOX.state"
/* Separate open file description holds the process-independent native lock. */
lockLib=.foreign~load(bridge)
fd=lockLib~invokeArray("open",.array~of(statePath||".lock",655426,384))
call check fd>=0,"native lock opened"
call check lockLib~invokeArray("flock",.array~of(fd,6))==0,"independent exclusive lock acquired"
r=p3~status("INBOX"); call check \r~ok & r~code=="IMAP_MEMBERSHIP_BUSY","contended authority fails without partial write"
call check lockLib~invokeArray("close",.array~of(fd))==0,"native lock released"
lockLib~close
call check p3~status("INBOX")~ok,"same state usable after release"
call charout statePath||".tmp","ABANDONED TEMP"
call stream statePath||".tmp","c","close"
call check p3~status("INBOX")~ok,"abandoned temporary checkpoint ignored"
call check p3~storeFlags("INBOX","2:3",.true,"+FLAGS",.array~of("\Deleted"))~ok,"mark two UIDs deleted"
call check p3~close("INBOX",.true,"fixture-close")~ok,"CLOSE expunges flagged memberships"
call check p3~select("INBOX")~value~messageCount==0,"CLOSE hides both memberships"
call check p3~status("INBOX")~value~uidNext==4,"CLOSE does not recycle UIDs"
call charout statePath,"BROKEN"
call stream statePath,"c","close"
call check \p3~status("INBOX")~ok,"corrupt checkpoint rejected"
call check \factory2~provisionMailbox("ALICE","INBOX")~ok,"corrupt state never silently reprovisioned"
call check other~status("INBOX")~ok,"corruption isolated to recipient/mailbox"
unsignedPath=meta||"/"||.SHA256~new(alice)~digest||"-INBOX-UNSIGNED.state"
call SysFileDelete unsignedPath
call check \p3~status("INBOX-UNSIGNED")~ok,"lost checkpoint rejected rather than UID reset"

say "PASS durable flags, expunge tombstones, stable UID and recipient isolation"
guard~target~close
exit 0
deliver: procedure
  use strict arg store,recipient,mailbox,bytes
  env=.SmtpEnvelope~new("sender@example.test"); env~addRecipient(recipient)
  msg=.SmtpMessage~new(env,bytes)
  if mailbox=="INBOX" then msg~metadata["delivery.trust"]="SIGNED"; else msg~metadata["delivery.trust"]="UNTRUSTED"   /* as the gateway records it (SMTP dev8) */
  session=.SmtpSession~new("fixture","127.0.0.1","",.false,.true)
  r=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("example.test"))~deliverLocal(session,msg,env~recipients,mailbox)
  call check r~ok,"SMTP durable local delivery:" mailbox recipient
  return r~value
check: procedure
  use strict arg passed,label
  if \passed then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
::requires "ImapSmtpWritableProvider.cls"
::requires "StorageFabric.cls"
