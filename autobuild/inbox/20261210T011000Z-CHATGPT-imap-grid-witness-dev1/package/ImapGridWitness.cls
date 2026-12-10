/* Architecture Tom Dyer. Witness ChatGPT. Accepted IMAP protocol classes.
   Each row is an independent synthetic mailbox transaction. RTO2 carries
   the receipts, not the TLS connection or production mailbox. */
::class ImapGridWitness public
::attribute context
::method init
  expose rows context
  use strict arg data,batch
  if batch<>1 then raise syntax 88.900 array("IMAP_WITNESS_BATCH")
  rows=.array~new; context=.nil
  do line over data~makeArray("0a"x)
    line=line~strip
    if line<>"" then do
      if \line~datatype("W") | line<1 | line>32 then raise syntax 88.900 array("IMAP_WITNESS_ROW")
      rows~append(line+0)
    end
  end
::method steps
  expose rows
  return rows~items
::method zero
  return "0 0 0"
::method add
  use strict arg a,b
  numeric digits 40
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2)) (word(a,3)+word(b,3))
::method compute
  expose rows context
  use strict arg k
  numeric digits 40
  if context<>.nil then do
    if context["zone"]~upper\=="UK" then raise syntax 88.900 array("IMAP_WITNESS_NON_UK")
  end
  n=rows[k]
  auth=.ImapTestAuthenticationProvider~new~addUser("alice","secret","person:alice")
  provider=.ImapMemoryMailboxProvider~new
  authority=.ImapTestAllowAllMailboxAuthority~new
  session=.ImapServerSession~new(auth,provider,authority,.false)
  r=session~processLine('A1 LOGIN "alice" "secret"')
  self~check(r~status=="NO","plaintext login")
  ignore=session~setTlsActive(.true)
  self~check(session~processLine('A2 LOGIN "alice" "wrong"')~status=="NO","bad credential")
  self~check(session~processLine('A3 LOGIN "alice" "secret"')~status=="OK","login")
  self~check(session~processLine('A4 CREATE "Archive"')~status=="OK","folder")
  self~check(session~processLine('A5 CREATE "Dest"')~status=="OK","dest")
  msg="Subject: synthetic row "||n||'0d0a0d0a'x||"body "||n||'0d0a'x
  r=session~processLineWithLiteral('A6 APPEND "Archive" (\Flagged) {'||msg~length||'}',msg)
  self~check(r~status=="OK" & r~wire~pos("APPENDUID")>0,"append")
  r=session~processLine('A7 SELECT "Archive"')
  self~check(r~status=="OK" & r~wire~pos("* 1 EXISTS")>0 & r~wire~pos("[UIDNEXT 2]")>0,"select")
  r=session~processLine('A8 UID FETCH 1 (UID FLAGS RFC822.SIZE BODY.PEEK[])')
  self~check(r~status=="OK" & r~wire~pos(msg)>0 & r~wire~pos("\Flagged")>0 & r~wire~pos("UID 1")>0,"exact fetch")
  r=session~processLine('A9 UID SEARCH UNSEEN')
  self~check(r~status=="OK" & r~wire~pos("* SEARCH 1")>0,"peek not seen")
  self~check(session~processLine('A10 UID STORE 1 +FLAGS.SILENT (\Seen)')~status=="OK","store seen")
  r=session~processLine('A11 UID SEARCH UNSEEN')
  self~check(r~status=="OK" & r~wire~pos("* SEARCH 1")==0,"seen applied")
  r=session~processLine('A12 UID COPY 1 "Dest"')
  self~check(r~status=="OK" & r~wire~pos("COPYUID")>0,"copy")
  self~check(session~processLine('A13 UID STORE 1 +FLAGS.SILENT (\Deleted)')~status=="OK","mark deleted")
  r=session~processLine('A14 UID EXPUNGE 1')
  self~check(r~status=="OK" & r~wire~pos("* 1 EXPUNGE")>0,"expunge")
  r=session~processLine('A15 UID SEARCH ALL')
  self~check(r~status=="OK" & r~wire~pos("* SEARCH 1")==0,"source empty")
  self~check(session~processLine('A16 SELECT "Dest"')~status=="OK","select dest")
  r=session~processLine('A17 UID FETCH 1 BODY.PEEK[]')
  self~check(r~status=="OK" & r~wire~pos(msg)>0,"copy exact")
  r=session~processLineWithLiteral('A18 APPEND "INBOX" {1}',"x")
  self~check(r~status=="NO" & r~wire~pos("NOPERM")>0,"no forged signed membership")
  r=session~processLineWithLiteral('A19 APPEND "INBOX-UNSIGNED" {1}',"x")
  self~check(r~status=="NO" & r~wire~pos("NOPERM")>0,"no forged unsigned membership")
  self~check(session~processLine("A20 LOGOUT")~closeConnection,"logout")
  return 1 n (2**(n-1))
::method check private
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("IMAP_WITNESS_FAILED:" label)
::method report
  use strict arg total
  return "transactions="||word(total,1) "idSum="||word(total,2) "receiptMask="||word(total,3)
::requires "ImapServer.cls"
