/* Opt-in writable SMTP projection. Authentication and command authorization
 * still belong to ImapRFConnection / ImapMailboxAccessSurface; this provider
 * receives only the trusted recipient binding. No APPEND or inbound
 * classification mutation, no independent RFC822 body or delivery journal. */
::options digits 30
::class ImapSmtpWritableFactory public
::method init
  expose store authorities recipients validity
  use strict arg store,bindings,validity,privateRoot,bridge
  .ImapNativeCryptoSwitch~requireActive
  if store~class\==.StorageFabricSmtpStore | bindings~class\==.Table then raise syntax 88.900 array("IMAP_SMTP_FACTORY_CONFIGURATION_INVALID")
  validity=.ImapNumber~whole(validity,"IMAP_SMTP_UIDVALIDITY",1,4294967295)
  recipients=.table~new; authorities=.table~new
  do principal over bindings~allIndexes
    recipient=bindings[principal]
    if principal~class\==.String | recipient~class\==.String then raise syntax 88.900 array("IMAP_SMTP_MAPPING_INVALID")
    if principal~strip="" | recipient~strip="" then raise syntax 88.900 array("IMAP_SMTP_MAPPING_INVALID")
    recipients[principal]=recipient
    if \authorities~hasIndex(recipient) then authorities[recipient]=.ImapSmtpMembershipAuthority~new(store,privateRoot,recipient,validity,bridge)
  end
::method provisionMailbox
  expose recipients authorities
  /* Explicit host provisioning only; never automatic following lost state. */
  use strict arg principal,name
  if \recipients~hasIndex(principal) then return .ImapServerResult~failure("IMAP_SMTP_PRINCIPAL_UNKNOWN")
  return authorities[recipients[principal]]~provision(name)
::method forPrincipal
  expose store authorities recipients validity
  use strict arg principal,domain
  .ImapNativeCryptoSwitch~requireActive
  if domain\=="MAIL.IMAP" | \recipients~hasIndex(principal) then return .nil
  recipient=recipients[principal]
  return .ImapSmtpWritableProvider~new(store,recipient,validity,authorities[recipient])

::class ImapSmtpWritableProvider subclass ImapSmtpMailboxProvider public
::method init
  expose store validity authority selected pending cursors readModes
  use strict arg store,recipient,validity,authority
  self~init:super(store,recipient,validity)
  selected=.table~new; pending=.table~new; cursors=.table~new; readModes=.table~new
  if authority~class\==.ImapSmtpMembershipAuthority then raise syntax 88.900 array("IMAP_MEMBERSHIP_AUTHORITY_REQUIRED")
  if \authority~matchesBinding(store,recipient,validity) then raise syntax 88.900 array("IMAP_MEMBERSHIP_AUTHORITY_MISMATCH")
::method capabilities
  return .array~of("NAMESPACE","IDLE","UIDPLUS")
::method hasChanges
  expose authority selected
  use strict arg mailbox
  name=self~mailboxKey(mailbox)
  if \selected~hasIndex(name) then return .true
  return authority~moved(name,selected[name]~revision)
::method supportsImplicitSeen
  return .true
::method mailboxKey private
  use strict arg mailbox
  name=mailbox~string~strip~upper
  if name=="INBOX" | name=="INBOX-UNSIGNED" then return name
  return ""
::method describe private
  expose validity
  use strict arg name,state,rw
  visible=state~visible; unseen=0; first=0
  do i=1 to visible~items
    if \state~rows[visible[i]]["FLAGS"]~hasItem("\Seen") then do
      unseen+=1
      if first=0 then first=i
    end
  end
  permanent=.ImapMailboxFlags~supported; if rw then permanent=""
  /* No CONDSTORE claim. Revision is the local durable CAS generation. */
  return .ImapServerMailboxSnapshot~new(name,visible~items,0,unseen,first,validity,state~rows~items+1,"",state~revision,rw,.ImapMailboxFlags~supported,permanent)
::method status
  expose authority
  use strict arg mailbox
  name=self~mailboxKey(mailbox)
  if name="" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  r=authority~snapshot(name)
  if \r~ok then return r
  return .ImapServerResult~success(self~describe(name,r~value,.false))
::method select
  expose authority selected pending cursors readModes
  use strict arg mailbox,readOnly=.false
  name=self~mailboxKey(mailbox)
  if name="" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  if pending~hasIndex(name) then do
    pair=pending~remove(name)
    state=pair[1]; cursors[name]=pair[2]
  end
  else do
    r=authority~snapshot(name)
    if \r~ok then return r
    state=r~value; cursors[name]=0
  end
  selected[name]=state; readModes[name]=(readOnly==.true)
  return .ImapServerResult~success(self~describe(name,state,readModes[name]))
::method close
  expose selected pending cursors readModes
  use strict arg mailbox,expungeDeleted=.false,originId=""
  name=self~mailboxKey(mailbox)
  if \selected~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  if expungeDeleted then do
    r=self~expungeMessages(name,.nil,originId)
    if \r~ok then return r
  end
  selected~remove(name); pending~remove(name); cursors~remove(name); readModes~remove(name)
  return .ImapServerResult~success(.true)
/* The mailbox as this session last told its client.  New mail, or a change by another session, does not alter it until the
 * client is told (NOOP, IDLE), and does not make a FETCH or SEARCH fail (dev20; dev19 answered NO until the next NOOP). */
::method fresh private
  expose selected pending
  use strict arg name
  if \selected~hasIndex(name) | pending~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  return .ImapServerResult~success(selected[name])
/* A change is made on the current state of the mailbox, for those messages that are still there.  Returns that state. */
::method change private
  expose authority
  use strict arg name,kind,uids,operation="",flags=.nil
  do 5
    r=authority~snapshot(name)
    if \r~ok then return r
    now=r~value; changes=.table~new
    do uid over uids
      if uid>now~rows~items then iterate
      row=now~rows[uid]
      if row["GONE"] then iterate
      if kind=="FLAGS" then changes[uid]=.ImapMailboxFlags~modified(row["FLAGS"],operation,flags)
      else if row["FLAGS"]~hasItem("\Deleted") then changes[uid]=.true
    end
    if changes~items=0 then return .ImapServerResult~success(.array~of(now,changes))
    r=authority~mutation(name,now~revision,kind,changes)
    if r~ok then return .ImapServerResult~success(.array~of(r~value,changes))
    if r~code\=="IMAP_MAILBOX_REFRESH_REQUIRED" then return r
  end
  return r
::method parseSet private
  use strict arg spec,maximum
  signal on any name invalid
  if spec="" | spec~right(1)=="," then return .nil
  ranges=.array~new; rest=spec
  do forever
    parse var rest item "," rest
    if item="" then return .nil
    parse var item a ":" b
    if a=="*" then a=maximum
    else do
      if a~verify("0123456789")<>0 then signal invalid
      a=.ImapNumber~whole(a,"IMAP_SEQUENCE",1,4294967295)+0
    end
    if b="" then do
      if item~pos(":")>0 then signal invalid
      b=a
    end
    else if b=="*" then b=maximum
    else do
      if b~verify("0123456789")<>0 then signal invalid
      b=.ImapNumber~whole(b,"IMAP_SEQUENCE",1,4294967295)+0
    end
    ranges~append(.array~of(min(a,b),max(a,b)))
    if rest="" then leave
  end
  return ranges
invalid:
  return .nil
::method pairs private
  use strict arg state,spec,uidMode
  visible=state~visible; maxValue=visible~items
  if uidMode & maxValue>0 then maxValue=visible[maxValue]
  ranges=self~parseSet(spec,maxValue)
  if ranges==.nil then return .nil
  pairs=.array~new
  if ranges~items=1 & \uidMode then do
    do i=max(1,ranges[1][1]) to min(visible~items,ranges[1][2]); pairs~append(.array~of(i,visible[i])); end
    return pairs
  end
  do i=1 to visible~items
    v=i; if uidMode then v=visible[i]
    do range over ranges
      if v>=range[1] & v<=range[2] then do
        pairs~append(.array~of(i,visible[i])); leave
      end
    end
  end
  return pairs
::method fetchMessages
  expose store
  use strict arg mailbox,setSpec,uidMode=.false
  name=self~mailboxKey(mailbox)
  r=self~fresh(name)
  if \r~ok then return r
  state=r~value
  pairs=self~pairs(state,setSpec,uidMode)
  if pairs==.nil then return .ImapServerResult~failure("INVALID_MESSAGE_SET")
  out=.array~new
  do pair over pairs
    uid=pair[2]; row=state~rows[uid]
    msg=.ImapStoredMessage~new(uid,store,row["ID"],row["FLAGS"],max(1,state~revision))
    out~append(.array~of(pair[1],msg))
  end
  return .ImapServerResult~success(out)
::method searchMessages
  use strict arg mailbox,criteria,uidMode=.false
  name=self~mailboxKey(mailbox); r=self~fresh(name)
  if \r~ok then return r
  wanted=criteria~string~strip~upper
  if wordpos(wanted,"ALL SEEN UNSEEN DELETED UNDELETED")=0 then return .ImapServerResult~failure("SEARCH_CRITERIA_UNSUPPORTED")
  state=r~value; visible=state~visible; out=.array~new
  do i=1 to visible~items
    uid=visible[i]; flags=state~rows[uid]["FLAGS"]
    seen=flags~hasItem("\Seen"); deleted=flags~hasItem("\Deleted")
    qualifies=(wanted=="ALL" | (wanted=="SEEN" & seen) | (wanted=="UNSEEN" & \seen) | (wanted=="DELETED" & deleted) | (wanted=="UNDELETED" & \deleted))
    if qualifies then do
      value=i; if uidMode then value=uid
      out~append(value)
    end
  end
  return .ImapServerResult~success(out)
::method storeFlags
  expose authority selected readModes
  use strict arg mailbox,setSpec,uidMode,operation,flags,originId=""
  name=self~mailboxKey(mailbox)
  if readModes[name]\==.false then return .ImapServerResult~failure("MAILBOX_PROVIDER_READ_ONLY")
  requested=.ImapMailboxFlags~canonical(flags)
  if requested==.nil then return .ImapServerResult~failure("INVALID_SYSTEM_FLAG")
  if wordpos(operation,"FLAGS +FLAGS -FLAGS")=0 then return .ImapServerResult~failure("INVALID_STORE_OPERATION")
  r=self~fresh(name)
  if \r~ok then return r
  state=r~value; pairs=self~pairs(state,setSpec,uidMode)
  if pairs==.nil then return .ImapServerResult~failure("INVALID_MESSAGE_SET")
  uids=.array~new; do pair over pairs; uids~append(pair[2]); end
  r=self~change(name,"FLAGS",uids,operation,requested)
  if \r~ok then return r
  now=r~value[1]; out=.array~new
  do pair over pairs
    uid=pair[2]; if now~rows[uid]["GONE"] then iterate
    state~rows[uid]["FLAGS"]=now~rows[uid]["FLAGS"]~copy
    out~append(.array~of(pair[1],.ImapServerMessage~new(uid,"",state~rows[uid]["FLAGS"],"",max(1,now~revision))))
  end
  return .ImapServerResult~success(out)
::method expungeMessages
  expose authority selected readModes
  use strict arg mailbox,uidSet=.nil,originId=""
  name=self~mailboxKey(mailbox)
  if readModes[name]\==.false then return .ImapServerResult~failure("MAILBOX_PROVIDER_READ_ONLY")
  r=self~fresh(name)
  if \r~ok then return r
  state=r~value
  spec="1:*"; if uidSet<>.nil then do
    if uidSet~class\==.ImapUidSet then return .ImapServerResult~failure("INVALID_UID_SET")
    spec=uidSet~wire
  end
  pairs=self~pairs(state,spec,.true)
  if pairs==.nil then return .ImapServerResult~failure("INVALID_UID_SET")
  uids=.array~new; do pair over pairs; uids~append(pair[2]); end
  r=self~change(name,"EXPUNGE",uids)
  if \r~ok then return r
  gone=r~value[2]; out=.array~new
  do pair over pairs
    if \gone~hasIndex(pair[2]) then iterate
    state~rows[pair[2]]["GONE"]=.true; out~append(pair)
  end
  return .ImapServerResult~success(out)
::method currentChangeCursor
  expose cursors
  use strict arg mailbox=""
  name=self~mailboxKey(mailbox)
  if \cursors~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  return .ImapServerResult~success(cursors[name])
::method changesSince
  expose authority selected pending cursors
  use strict arg mailbox,cursor,limit=256
  name=self~mailboxKey(mailbox)
  if \selected~hasIndex(name) | cursors[name]<>cursor then return .ImapServerResult~failure("IMAP_CHANGE_CURSOR_INVALID")
  r=authority~snapshot(name)
  if \r~ok then return r
  old=selected[name]; fresh=r~value
  if fresh~revision<old~revision | fresh~rows~items<old~rows~items then return .ImapServerResult~failure("IMAP_SMTP_HISTORY_CHANGED")
  oldVisible=old~visible; newVisible=fresh~visible; events=.array~new; next=cursor
  do i=1 to old~rows~items
    if old~rows[i]["ID"]\==fresh~rows[i]["ID"] | (old~rows[i]["GONE"] & \fresh~rows[i]["GONE"]) then return .ImapServerResult~failure("IMAP_SMTP_HISTORY_CHANGED")
  end
  /* Highest sequence first, so expunges cannot renumber earlier notices. */
  do i=oldVisible~items to 1 by -1
    uid=oldVisible[i]
    if fresh~rows[uid]["GONE"] then do
      next+=1
      events~append(.ImapMailboxChange~new(next,name,"EXPUNGE",fresh~revision,i,uid,newVisible~items))
    end
  end
  if fresh~rows~items>old~rows~items then do
    next+=1
    events~append(.ImapMailboxChange~new(next,name,"EXISTS",fresh~revision,0,0,newVisible~items))
  end
  do i=1 to newVisible~items
    uid=newVisible[i]
    if uid<=old~rows~items then do
      if .ImapMailboxFlags~text(old~rows[uid]["FLAGS"])\==.ImapMailboxFlags~text(fresh~rows[uid]["FLAGS"]) then do
        next+=1
        events~append(.ImapMailboxChange~new(next,name,"FLAGS",fresh~revision,i,uid,newVisible~items,fresh~rows[uid]["FLAGS"]))
      end
    end
  end
  if events~items>limit then return .ImapServerResult~failure("IMAP_CHANGE_FEED_LIMIT")
  pending[name]=.array~of(fresh,next)
  return .ImapServerResult~success(.ImapMailboxChangeBatch~new(next,events))

::requires "ImapSmtpMailboxProvider.cls"
::requires "ImapSmtpMembershipState.cls"
