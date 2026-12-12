/* Synthetic commissioned mailbox fixture; no authenticated ingress.
 * Architecture Tom Dyer; adapter ChatGPT. All transitions remain in the
 * accepted ImapStorageMembershipService. The journal holds three markers,
 * while the estate owns the three independent named storage versions. */
::class ImapScopedMembershipService public
::method init
  expose markers
  markers="000"
::attribute state get
  expose markers
  return "IMAP-SCOPED/1 "||markers
::attribute state set
  expose markers
  use strict arg raw
  if raw~length<>17 | raw~left(14)\=="IMAP-SCOPED/1 " then raise syntax 88.900 array("IMAP_SCOPED_STATE_INVALID")
  candidate=raw~right(3)
  if candidate~verify("01")<>0 then raise syntax 88.900 array("IMAP_SCOPED_STATE_INVALID")
  markers=candidate
::method effects
  use strict arg request
  return "NONE"
::method handle
  expose markers
  use strict arg request,world
  parse var request slot command
  /* Explicit commissioning fixture, NOT an authorization decision. A real
     listener derives scope from authenticated principal and mailbox binding. */
  slots="ALICE-SIGNED ALICE-UNSIGNED BOB-SIGNED"
  idx=wordpos(slot,slots)
  if idx==0 | words(slot)<>1 then return "NO IMAP_SCOPE_UNKNOWN"
  engine=.ImapStorageMembershipService~new
  if markers~substr(idx,1)=="1" then engine~state="IMAP-SF/1 READY"
  projected=.ImapScopedMembershipWorld~new(world,slot)
  reply=engine~handle(command,projected)
  if engine~state=="IMAP-SF/1 READY" then markers=markers~overlay("1",idx)
  return reply
::requires "ImapScopedMembershipWorld.cls"
::requires "ImapStorageMembershipService.cls"
