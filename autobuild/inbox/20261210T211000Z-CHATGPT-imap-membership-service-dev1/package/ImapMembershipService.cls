/* Architecture Tom Dyer; implementation ChatGPT. Synthetic single-mailbox
   service witness: dev9 state contract, not authenticated production ingress.
   The platform owns request journalling, replication and takeover. */
::options digits 30
::class ImapMembershipService public
::method init
  expose membership
  membership=.nil
::attribute state get
  expose membership
  if membership==.nil then return "EMPTY"
  out="IMAP1 12345" membership~revision
  do row over membership~rows
    out=out row["ID"]||":"||row["GONE"]||":"||.ImapMailboxFlags~text(row["FLAGS"])~c2x
  end
  return out
::attribute state set
  expose membership
  use strict arg raw
  if raw=="EMPTY" then do; membership=.nil; return; end
  if raw~word(1)\=="IMAP1" | raw~word(2)\=="12345" then signal invalid
  rev=raw~word(3)
  if \rev~datatype("W") | rev<1 then signal invalid
  candidate=.ImapSmtpMembershipState~new(rev+0)
  ids=.array~new
  do i=4 to words(raw)
    parse value raw~word(i) with id ":" gone ":" hex
    if gone\=="0" & gone\=="1" then signal invalid
    if hex<>"" then if \hex~datatype("X") | hex~length//2<>0 then signal invalid
    flags=.ImapMailboxFlags~parse(hex~x2c)
    if flags==.nil then signal invalid
    if .ImapMailboxFlags~text(flags)~c2x\==hex then signal invalid
    ids~append(id)
    row=.directory~new; row["ID"]=id; row["GONE"]=(gone=="1"); row["FLAGS"]=flags
    candidate~rows~append(row)
  end
  r=.ImapMembershipTransition~apply(candidate,ids,"SNAPSHOT")
  if \r~ok then signal invalid
  membership=r~value
  return
invalid:
  raise syntax 88.900 array("IMAP_SERVICE_STATE_INVALID")
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose membership
  use strict arg request,world
  parse var request verb expected uid flags
  ids=.array~new
  if membership<>.nil then do row over membership~rows; ids~append(row["ID"]); end
  changes=.table~new
  select
    when verb=="PROVISION" then do
      if words(request)<>1 then return "NO BAD_REQUEST"
      ids=.array~of("mail-a","mail-b")
    end
    when verb=="DELIVER" then do
      /* Commissioned synthetic input only. Never expose to a mail client. */
      if words(request)<>2 then return "NO BAD_REQUEST"
      if membership==.nil then return "NO IMAP_MEMBERSHIP_UNAVAILABLE"
      ids~append(expected); verb="SNAPSHOT"
    end
    when verb=="FLAGS" then do
      if words(request)<3 then return "NO BAD_REQUEST"
      changes[uid]=.ImapMailboxFlags~parse(flags)
      if changes[uid]==.nil then return "NO INVALID_SYSTEM_FLAG"
    end
    when verb=="EXPUNGE" then do
      if words(request)<>3 then return "NO BAD_REQUEST"
      changes[uid]=.true
    end
    when verb=="SNAPSHOT" then do
      if words(request)<>1 then return "NO BAD_REQUEST"
    end
    otherwise return "NO BAD_REQUEST"
  end
  r=.ImapMembershipTransition~apply(membership,ids,verb,expected,changes)
  if \r~ok then return "NO" r~code
  membership=r~value
  return "OK REV" membership~revision "UIDVALIDITY 12345 UIDNEXT" (membership~rows~items+1) "VISIBLE" membership~visible~makeString("L"," ")~strip
::requires "ImapMembershipTypes.cls"
::requires "ImapMembershipTransition.cls"
