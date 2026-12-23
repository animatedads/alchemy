root=value("IMAP_SMTP_TEST_ROOT",,"ENVIRONMENT")
if root="" then raise syntax 88.900 array("disposable test root required")
catPath=root||"/catalogue.tsv"
catalogue=.StorageCatalogue~new
store=.StorageFabricSmtpStore~new(root,catalogue,"imap-smtp-fixture","smtp-mail",catPath)
alice="alice@example.test"; bob="bob@example.test"
a="From: x@example.test"||'0d0a'x||"Subject: signed"||'0d0a0d0a'x||"hello"
b="Subject: unsigned"||'0d0a0d0a'x||"unsigned"
c="Subject: private"||'0d0a0d0a'x||"bob private"
id=deliver(store,alice,"INBOX",a)
id2=deliver(store,alice,"INBOX-UNSIGNED",b)
id3=deliver(store,bob,"INBOX",c)
call check store~addMembership(id,alice,"INBOX")~ok,"membership replay"
bindings=.table~new; bindings["ALICE"]=alice; bindings["BOB"]=bob
factory=.ImapSmtpMailboxFactory~new(store,bindings,12345)
call check factory~forPrincipal("alice","MAIL.IMAP")==.nil,"exact principal mapping"
call check factory~forPrincipal("ALICE","MAIL.SMTP")==.nil,"exact domain"
p=factory~forPrincipal("ALICE","MAIL.IMAP")
r=p~select("INBOX"); call check r~ok & r~value~readOnly & r~value~uidValidity=="12345" & r~value~messageCount==1,"signed read-only mailbox"
r=p~fetchMessages("INBOX","1",.true); call check r~ok & r~value~items==1 & r~value[1][2]~bytes==a & r~value[1][2]~uid==1,"signed message exact bytes and UID"
r=p~fetchMessages("INBOX","2",.true); call check r~ok & r~value~items==0,"no other-recipient object through UID"
call check p~select("INBOX-UNSIGNED")~value~messageCount==1,"unsigned membership separate"
r=p~fetchMessages("INBOX-UNSIGNED","1",.true); call check r~value[1][2]~bytes==b,"unsigned content exact"
call check \p~appendMessage("INBOX","forged")~ok,"no IMAP delivery mutation"
call check \p~storeFlags("INBOX","1",.true,"+FLAGS",.array~of("\Deleted"))~ok,"no unsupported flags mutation"
call check \p~expungeMessages("INBOX")~ok,"no IMAP expunge"
call check p~close("INBOX",.false,"test")~ok,"read-only CLOSE"
call check p~select("INBOX")~ok,"reselect"
cursor=p~currentChangeCursor("INBOX")~value
id4=deliver(store,alice,"INBOX","Subject: second"||'0d0a0d0a'x||"second")
r=p~changesSince("INBOX",cursor); call check r~ok & r~value~events~items==1 & r~value~events[1]~uid==2,"append creates stable next UID and change event"
r=p~select("INBOX"); call check r~value~uidNext==3,"UIDNEXT after delivery"
r=p~fetchMessages("INBOX","2:1",.true); call check r~value~items==2 & r~value[1][2]~bytes==a,"range and reverse range"
r=p~searchMessages("INBOX","UNSEEN",.true); call check r~ok & r~value~items==2,"read-only search"
cat2=.StorageCatalogue~new; cat2~load(catPath)
reopened=.StorageFabricSmtpStore~new(root,cat2,"imap-smtp-fixture","smtp-mail",catPath)
p2=.ImapSmtpMailboxFactory~new(reopened,bindings,12345)~forPrincipal("ALICE","MAIL.IMAP")
r=p2~select("INBOX"); call check r~value~uidValidity=="12345" & r~value~uidNext==3,"UID generation and next UID survive restart"
r=p2~fetchMessages("INBOX","1",.true); call check r~value[1][2]~uid==1 & r~value[1][2]~bytes==a,"restart returns same immutable object"
q=.ImapSmtpMailboxFactory~new(reopened,bindings,12345)~forPrincipal("BOB","MAIL.IMAP")
call check q~select("INBOX")~value~messageCount==1,"Bob sees own membership only"
r=q~fetchMessages("INBOX","1",.true); call check r~value[1][2]~bytes==c,"Bob's own content only"
broken=.StorageFabricSmtpStore~new(root,.StorageCatalogue~new)
p3=.ImapSmtpMailboxFactory~new(broken,bindings,12345)~forPrincipal("ALICE","MAIL.IMAP")
call check p3~select("INBOX")~ok,"membership visible"
call check \p3~fetchMessages("INBOX","1",.true)~ok,"orphan body denied without catalogue"
say "PASS shared SMTP store restart and IMAP read-side integration"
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
::requires "ImapSmtpMailboxProvider.cls"
::requires "StorageFabric.cls"
