/* The mail store on a disk that fills up: what is told as stored is stored, and nothing else.  tests/full_disk_smoke.sh.
 * Coding: Claude (Opus 5.6), 23 Dec 2026, dev9.1. */
parse arg root
store=.StorageFabricSmtpStore~new(root"/store",.StorageCatalogue~new,"p","d",root"/catalogue.tsv")
d=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("x.test"))
s=.SmtpSession~new("s","","p",.false,.false); good=.set~new; refused=0; why=.set~new
do round=1 to 2
  do i=1 to 400
    e=.SmtpEnvelope~new("a@b"); e~addRecipient("t@x.test"); m=.SmtpMessage~new(e,"Subject: "round"."i||"0d0a0d0a"x"text"||"0d0a"x)
    m~metadata["delivery.trust"]="UNTRUSTED"
    r=d~deliverLocal(s,m,e~recipients,"INBOX-UNSIGNED")
    if r~ok then do
      q=store~enqueue("sp"round"."i,r~value,s,e~recipients); if q~ok then good~put(r~value); else do; refused+=1; why~put(q~code); end
    end
    else do; refused+=1; why~put(r~code); end
  end
  say "     round" round": stored" good~items", refused" refused why~allItems~toString("L"," ")
  if round=1 then do
    first=good~items; line=copies("j",60); yes=0          /* the journal routine alone, on what is left of the disk */
    do 100000 while store~appendLine(root"/j",line); yes+=1; end
    parse value stream(root"/j","c","query size") 0 with size .
    call SysFileDelete root"/filler"                       /* room again */
    more=store~appendLine(root"/j",line); size2=stream(root"/j","c","query size")
    if yes>0 & size=yes*61 & more & size2=size+61 then say "PASS a journal takes whole lines only ("yes" lines, then the disk was full)"
    else do; say "FAIL journal lines="yes "size="size "then" more size2; exit 1; end
  end
end
there=.set~new; do id over store~mailboxObjectIds("t@x.test","INBOX-UNSIGNED"); there~put(id); end
spooled=.set~new; do id over store~spoolIds; spooled~put(store~loadSpool(id)~value~objectId); end
lost=0; do id over good; if \there~hasIndex(id) | \spooled~hasIndex(id) then lost+=1; end
other=store~mailboxObjectIds("t@x.test","INBOX")~items
if refused>0 & first>0 & first<400 & good~items>first & lost=0 & other=0 then say "PASS a full disk: every mail that was told as stored is in its mailbox and in the spool, and after there is room it goes on"
else do; say "FAIL lost="lost "other="other "first="first "refused="refused; exit 1; end
/* a power cut in the middle of a line */
call charout root"/store/memberships.tsv","smtp-x"||"09"x||"t%40x.test"||"09"x||"INBOX"; call stream root"/store/memberships.tsv","c","close"
again=.StorageFabricSmtpStore~new(root"/store",.StorageCatalogue~new,"p","d",root"/catalogue.tsv")
if again~repair & again~mailboxObjectIds("t@x.test","INBOX")~items=0 & again~mailboxObjectIds("t@x.test","INBOX-UNSIGNED")~items=there~items then say "PASS half a line of INBOX-UNSIGNED does not become a mail in INBOX"
else do; say "FAIL half a line"; exit 1; end
::requires "src/SmtpDurableDelivery.cls"
