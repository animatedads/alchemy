/* AosPatch.cls - a change to a source member of the system, with no line of that source in our folder.
   A patch file says: the library and the member; the fingerprint of the one card that is replaced (SHA-256 of its columns 1 to 71, blanks at
   the end taken away); the label the card gets; and our own cards that are put in front of it. The patch app reads the member from the running
   system, looks for the card with that fingerprint, and makes the cards for IEBUPDTE: ours with sequence numbers in front of it, and the card
   itself, as the system has it, with the new label. No card with the fingerprint, or more than one: the source is not the one the patch was
   made for, and nothing is changed.
       LIBRARY SYS1.HASPSRC
       MEMBER HASPRDR
       CARD RGET                                the label of the card now: only cards with it are looked at
       FINGERPRINT 64 hexadecimal digits        sh aos.sh fingerprint VOL WORK library member label   says it
       LABEL RGETR
       INSERT
        .. our cards ..
       END
   Architecture: Tom Dyer (fingerprint the cards to replace, then patch over). Code: Claude (Fable 5.2), 31 December 2026. */
::class AosPatch public
::method init
  expose build library member want label inserts old
  use arg build,lines; library=""; member=""; want=""; label=""; old=""; inserts=.array~new; inside=.false
  do l over lines
    if inside then do; if l~strip=="END" then inside=.false; else do; if l~length>71 then build~wrong("patch: a card goes past column 71:" l); inserts~append(l); end; iterate; end
    if l~left(1)=="*" | l="" then iterate
    parse var l key rest; rest=rest~strip
    select case key~upper
      when "LIBRARY" then library=rest~upper
      when "MEMBER" then member=rest~upper
      when "FINGERPRINT" then want=rest~lower
      when "LABEL" then label=rest~upper
      when "CARD" then old=rest~upper
      when "INSERT" then inside=.true
      otherwise build~wrong("patch: not understood:" l)
    end
  end
  if library=="" | member=="" | old=="" | want~length\==64 | label=="" | label~length>8 then build~wrong("patch: LIBRARY, MEMBER, CARD, FINGERPRINT (64 digits) and LABEL (8 characters at most) are needed")
::method member; expose member; return member
::method library; expose library; return library
/* the fingerprint of a card: columns 1 to 71 without the blanks at the end */
::method print class; use arg card; return .SHA256~new(card~left(71)~strip("T"))~digest
/* the member as the running system has it: cards of 80 columns, the sequence number in 73 to 80 */
::method cards
  expose build library member
  t=build~submit("AOSPATCH",.array~of("//PRINT    EXEC PGM=IEBGENER","//SYSPRINT DD  DUMMY","//SYSIN    DD  DUMMY","//SYSUT2   DD  SYSOUT=*","//SYSUT1   DD  DSN="library"("member"),DISP=SHR","//         DD  DATA,DLM='@@'","//AOSPATCH-END","@@"))
  all=t~makearray("0a"x); last=0; do i=1 to all~items; all[i]=all[i]~changestr("0c"x,"")~changestr("0d"x,""); if all[i]~strip=="//AOSPATCH-END" then last=i; end
  if last=0 then build~wrong("the member" library"("member") did not come")
  o=.array~new; do i=last-1 to 1 by -1; l=all[i]; if l~length<80 | l~substr(73,8)="" | l~pos("IEF")=1 then leave; o~append(l~left(80)); end      /* upwards, as long as they are cards with a number */
  r=.array~new; do i=o~items to 1 by -1; r~append(o[i]); end; build~note("patch:" r~items "cards of" library"("member")"); return r
/* where the card with the fingerprint is: its place among the cards. More or less than one stops the build */
::method find
  expose build want library member old
  use arg cards; at=.array~new; do i=1 to cards~items; if cards[i]~left(1)\==" " then if cards[i]~word(1)==old then if self~class~print(cards[i])==want then at~append(i); end      /* the label first: a fingerprint takes its time */
  if at~items\==1 then build~wrong("patch:" at~items "cards of" library"("member") have the label" old "and the fingerprint, 1 is wanted. This source is not the one the patch was made for: nothing is changed")
  return at[1]
/* the input for IEBUPDTE (PARM=MOD): ./ CHANGE, our cards in front, the card itself with the new label */
::method update
  expose build label inserts member
  cards=self~cards; i=self~find(cards); if i<2 then build~wrong("patch: the card is the first of the member")
  to=cards[i]~substr(73,8); from=cards[i-1]~substr(73,8); k=to~verify("0123456789","M"); if k=0 | from~left(k-1)\==to~left(k-1) | \from~substr(k)~datatype("W") | \to~substr(k)~datatype("W") then build~wrong("patch: the sequence numbers" from "and" to "are not of one kind")
  head=to~left(k-1); a=from~substr(k); b=to~substr(k); n=inserts~items; step=(b-a)%(n+1); if step<1 then build~wrong("patch: no room for" n "cards between" from "and" to)
  o=.array~of("./ CHANGE NAME="member); do j=1 to n; o~append(inserts[j]~left(72)||head||(a+j*step)~right(b~length,"0")); end
  o~append(label~left(8)||cards[i]~substr(9,64)||to); build~note("patch:" n "cards in front of" to", which gets the label" label); return o
/* for somebody who makes a patch: the cards with this label, and their fingerprints */
::method show class
  use arg build,library,member,label; p=self~new(build,.array~of("LIBRARY" library,"MEMBER" member,"CARD" label,"FINGERPRINT" copies("0",64),"LABEL X")); n=0
  do c over p~cards; if c~word(1)~upper==label~upper & c~left(1)\==" " then do; n=n+1; say "FINGERPRINT" self~print(c); say "   the card, number" c~substr(73,8)":" c~left(71)~strip("T"); end; end
  if n=0 then say "no card with the label" label "in" library"("member")"; return n
::requires "crypto.cls"
