/* Shared SMTP delivery membership, not a second mail store.
 * Owner mapping and UIDVALIDITY are trusted deployment configuration.
 * The SMTP 7.7 membership journal is append-only: deduplicated ordinal is UID.
 * If membership is ever rewritten/reordered the host MUST rotate UIDVALIDITY
 * and close existing sessions. A stable journal generation survives restart. */
::class ImapSmtpMailboxFactory public
::method init
  expose store recipients validity
  use strict arg store,bindings,uidValidity
  if store~class \== .StorageFabricSmtpStore then raise syntax 88.900 array("IMAP_SMTP_STORE_REQUIRED")
  if bindings~class \== .Table then raise syntax 88.900 array("IMAP_SMTP_EXACT_BINDINGS_REQUIRED")
  recipients=.table~new
  do principal over bindings~allIndexes
    recipient=bindings[principal]
    if principal~class \== .String | recipient~class \== .String then raise syntax 88.900 array("IMAP_SMTP_BINDING_INVALID")
    if principal~strip="" | recipient~strip="" then raise syntax 88.900 array("IMAP_SMTP_BINDING_INVALID")
    recipients[principal]=recipient
  end
  validity=.ImapNumber~whole(uidValidity,"IMAP_SMTP_UIDVALIDITY",1,4294967295)
::method forPrincipal
  expose store recipients validity
  use strict arg principal,domain
  if domain \== "MAIL.IMAP" then return .nil
  if \recipients~hasIndex(principal) then return .nil
  return .ImapSmtpMailboxProvider~new(store,recipients[principal],validity)

::class ImapSmtpMailboxProvider subclass ImapMailboxProvider public
::method init
  expose store recipient validity selectedRefs pendingRefs
  use strict arg store,recipient,validity
  if store~class \== .StorageFabricSmtpStore then raise syntax 88.900 array("IMAP_SMTP_STORE_REQUIRED")
  if recipient~class \== .String | recipient~strip="" then raise syntax 88.900 array("IMAP_SMTP_RECIPIENT_REQUIRED")
  validity=.ImapNumber~whole(validity,"IMAP_SMTP_UIDVALIDITY",1,4294967295)
  selectedRefs=.table~new; pendingRefs=.table~new
::method capabilities
  return .array~of("NAMESPACE","IDLE")
::method namespace
  return .ImapServerResult~success(.ImapServerNamespace~new("","/"))
::method key private
  use strict arg mailbox
  m=mailbox~string~strip~upper
  if m=="INBOX" | m=="INBOX-UNSIGNED" then return m
  return ""
::method refs private
  expose store recipient
  numeric digits 30
  use strict arg mailbox
  name=self~key(mailbox)
  if name="" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  signal on any name failed
  ids=store~mailboxObjectIds(recipient,name)
  if ids~items>=4294967295 then return .ImapServerResult~failure("UID_SPACE_EXHAUSTED")
  do id over ids
    if id="" | id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")<>0 then return .ImapServerResult~failure("SMTP_MEMBERSHIP_INVALID")
    if id=="." | id==".." then return .ImapServerResult~failure("SMTP_MEMBERSHIP_INVALID")
  end
  return .ImapServerResult~success(ids)
failed:
  return .ImapServerResult~failure("SMTP_MEMBERSHIP_UNAVAILABLE")
/* "*" is any text; "%" is any text without the "/" of a hierarchy (there is none here) */
::method fits class
  use strict arg name,pattern
  p=pattern~verify("*%","M")
  if p=0 then return name==pattern
  if name~left(p-1)\==pattern~left(p-1) then return .false
  rest=pattern~substr(p+1)
  do i=p to name~length+1
    if self~fits(name~substr(i),rest) then return .true
  end
  return .false
/* both mailboxes are always subscribed */
::method subscribeMailbox
  use strict arg mailbox
  if self~key(mailbox)=="" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  return .ImapServerResult~success(.true)
::method listMailboxes
  use strict arg reference="",pattern="*",subscribedOnly=.false
  out=.array~new
  if reference\=="" then pattern=reference||pattern
  do mailbox over .array~of("INBOX","INBOX-UNSIGNED")
    if \self~class~fits(mailbox,pattern~upper) then iterate
    role="SIGNED_INBOX"; if mailbox=="INBOX-UNSIGNED" then role="UNSIGNED_INBOX"
    out~append(.ImapServerMailboxDescriptor~new(mailbox,"/","\NoInferiors",role,.true,.true))
  end
  return out
::method snapshot private
  expose validity
  numeric digits 30
  use strict arg mailbox,refs
  count=refs~items; first=0; if count>0 then first=1
  return .ImapServerMailboxSnapshot~new(mailbox,count,0,count,first,validity,count+1,count+1,count+1,.true,"","")
::method status
  use strict arg mailbox
  r=self~refs(mailbox)
  if \r~ok then return r
  return .ImapServerResult~success(self~snapshot(self~key(mailbox),r~value))
::method select
  expose selectedRefs pendingRefs
  use strict arg mailbox,readOnly=.false
  name=self~key(mailbox)
  if pendingRefs~hasIndex(name) then do
    refs=pendingRefs~remove(name)
  end
  else do
    r=self~refs(mailbox)
    if \r~ok then return r
    refs=r~value
  end
  selectedRefs[name]=refs
  return .ImapServerResult~success(self~snapshot(name,refs))
::method close
  expose selectedRefs
  use strict arg mailbox,expungeDeleted=.false,originId=""
  name=self~key(mailbox)
  if name="" then return .ImapServerResult~failure("NO_SUCH_MAILBOX")
  if expungeDeleted then return .ImapServerResult~failure("MAILBOX_PROVIDER_READ_ONLY")
  selectedRefs~remove(name)
  return .ImapServerResult~success(.true)
::method currentChangeCursor
  expose selectedRefs
  use strict arg mailbox=""
  name=self~key(mailbox)
  if \selectedRefs~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  return .ImapServerResult~success(selectedRefs[name]~items)
::method changesSince
  expose selectedRefs pendingRefs
  numeric digits 30
  use strict arg mailbox,cursorArg,limitArg=256
  name=self~key(mailbox)
  if \selectedRefs~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  old=selectedRefs[name]; cursor=.ImapNumber~whole(cursorArg,"IMAP_SMTP_CURSOR",0)
  limit=.ImapNumber~whole(limitArg,"IMAP_SMTP_CHANGE_LIMIT",1,4096)
  r=self~refs(name)
  if \r~ok then return r
  fresh=r~value
  if cursor<>old~items | fresh~items<cursor | fresh~items-cursor>limit then return .ImapServerResult~failure("SMTP_MEMBERSHIP_HISTORY_CHANGED")
  do i=1 to cursor
    if old[i] \== fresh[i] then return .ImapServerResult~failure("SMTP_MEMBERSHIP_HISTORY_CHANGED")
  end
  out=.array~new
  do i=cursor+1 to fresh~items
    out~append(.ImapMailboxChange~new(i,name,"EXISTS",i+1,i,i,i))
  end
  pendingRefs[name]=fresh
  return .ImapServerResult~success(.ImapMailboxChangeBatch~new(fresh~items,out))
::method contains private
  numeric digits 30
  use strict arg spec,wanted,maximum
  signal on any name failed
  rest=spec~string
  hit=.false
  if rest="" then return .nil
  do forever
    parse var rest item "," rest
    if item="" then return .nil
    parse var item a ":" b
    if a=="*" then a=maximum
    else a=.ImapNumber~whole(a,"IMAP_SMTP_SEQUENCE",1,4294967295)
    if b="" then do
      if item~pos(":")>0 then return .nil
      b=a
    end
    else if b=="*" then b=maximum
    else b=.ImapNumber~whole(b,"IMAP_SMTP_SEQUENCE",1,4294967295)
    if wanted>=min(a,b) & wanted<=max(a,b) then hit=.true
    if rest="" then leave
  end
  if spec~right(1)=="," then return .nil
  return hit
failed:
  return .nil
::method fetchMessages
  expose store selectedRefs
  numeric digits 30
  use strict arg mailbox,setSpec,uidMode=.false
  name=self~key(mailbox)
  if \selectedRefs~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  /* A stale or reordered journal must not reassign sequence/UID identity. */
  r=self~refs(name)
  if \r~ok then return r
  old=selectedRefs[name]; fresh=r~value
  if fresh~items<old~items then return .ImapServerResult~failure("SMTP_MEMBERSHIP_HISTORY_CHANGED")
  do i=1 to old~items
    if fresh[i] \== old[i] then return .ImapServerResult~failure("SMTP_MEMBERSHIP_HISTORY_CHANGED")
  end
  out=.array~new
  do i=1 to old~items
    matched=self~contains(setSpec,i,old~items)
    if matched==.nil then return .ImapServerResult~failure("INVALID_MESSAGE_SET")
    if \matched then iterate
    /* Only the verified recipient's exact membership can supply this ID. */
    loaded=store~loadMessage(old[i])
    if \loaded~ok then return .ImapServerResult~failure("SMTP_OBJECT_UNAVAILABLE")
    msg=.ImapServerMessage~new(i,loaded~value~content,.array~new,"",i+1)
    out~append(.array~of(i,msg))
  end
  return .ImapServerResult~success(out)
::method searchMessages
  expose selectedRefs
  use strict arg mailbox,criteria,uidMode=.false
  name=self~key(mailbox)
  if \selectedRefs~hasIndex(name) then return .ImapServerResult~failure("MAILBOX_NOT_SELECTED")
  wanted=criteria~string~strip~upper
  out=.array~new
  select
    when wanted=="ALL" | wanted=="UNSEEN" | wanted=="UNDELETED" then do
      do i=1 to selectedRefs[name]~items; out~append(i); end
    end
    when wanted=="SEEN" | wanted=="DELETED" then nop
    otherwise return .ImapServerResult~failure("SEARCH_CRITERIA_UNSUPPORTED")
  end
  return .ImapServerResult~success(out)
::requires "ImapServer.cls"
::requires "SmtpDurableDelivery.cls"

/* A message whose text is read from the store only when a data item needs it, and let go after it was sent.  A client asks
 * for the list of a whole mailbox at once, so making one of these is kept cheap: the provider checked the numbers. */
::class ImapStoredMessage subclass ImapServerMessage public
::attribute uid get
::attribute modSeq get
::method init
  expose uid store id flags modSeq text
  use strict arg uid,store,id,flags,modSeq
  text=.nil
::method flags
  expose flags
  return flags
::method hasFlag
  expose flags
  use strict arg wanted
  do f over flags; if f~caselessEquals(wanted) then return .true; end
  return .false
::method setFlags
  expose flags modSeq
  use strict arg flags,modSeq=(modSeq)
  return self
::method internalDate
  expose id
  return .StorageFabricSmtpStore~messageReceived(id)
::method bytes
  expose store id text
  if text<>.nil then return text
  text=store~messageContent(id)
  if text==.nil then raise syntax 88.900 array("SMTP_OBJECT_UNAVAILABLE")
  return text
::method size
  expose store id
  n=store~messageSize(id)
  if n==.nil then return self~bytes~length
  return n
::method release
  expose text
  if text==.nil then return
  text=.nil
  self~release:super
