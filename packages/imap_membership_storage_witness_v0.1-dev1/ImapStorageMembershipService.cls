/* Architecture Tom Dyer; adapter ChatGPT.
   Synthetic mailbox membership witness using the accepted dev1 transition
   service and dev10 GridWorld. No application checkpoint or recovery code.
   State contains only a presence marker; membership bytes live in Storage.
   This is not an authenticated service or a second SMTP message store. */
::class ImapStorageMembershipService public
::method init
  expose state
  state="IMAP-SF/1 EMPTY"
::attribute state get
::attribute state set
  expose state
  use strict arg restored
  if restored\=="IMAP-SF/1 EMPTY" & restored\=="IMAP-SF/1 READY" then raise syntax 88.900 array("IMAP_STORAGE_STATE_INVALID")
  state=restored
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose state
  use strict arg request,world
  prior=world~read("membership")
  if state=="IMAP-SF/1 READY" then do
    if prior=="" | prior=="EMPTY" then raise syntax 88.900 array("IMAP_STORAGE_MEMBERSHIP_MISSING")
  end
  else if prior\=="" then raise syntax 88.900 array("IMAP_STORAGE_UNEXPECTED_MEMBERSHIP")
  engine=.ImapMembershipService~new
  if prior\=="" then engine~state=prior
  reply=engine~handle(request,world)
  next=engine~state
  if reply~word(1)\=="OK" then do
    if next\==engineState(prior) then raise syntax 88.900 array("IMAP_REJECTED_REQUEST_MUTATED")
    return reply
  end
  if next=="EMPTY" then raise syntax 88.900 array("IMAP_STORAGE_EMPTY_RESULT")
  if next\==prior then do
    if \world~write("membership",next) then raise syntax 88.900 array("IMAP_STORAGE_BUFFER_REFUSED")
  end
  state="IMAP-SF/1 READY"
  return reply
::routine engineState
  use strict arg raw
  if raw=="" then return "EMPTY"
  return raw
::requires "ImapMembershipService.cls"
