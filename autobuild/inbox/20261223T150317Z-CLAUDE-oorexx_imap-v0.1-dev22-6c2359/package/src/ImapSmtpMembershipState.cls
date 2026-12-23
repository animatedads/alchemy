/* Trusted, metadata-only SMTP membership lifecycle authority.
 * SMTP remains the sole owner of immutable message bytes and delivery
 * membership.  Every UID is the original, verified SMTP journal ordinal.
 * The checkpoint adds persistent IMAP flags and expunged tombstones only.
 * Provisioning is explicit; missing, invalid or reordered state fails closed.
 */
::options digits 30
::class ImapMailboxFlags public
::constant supported "\Answered \Flagged \Deleted \Seen \Draft"
::method canonical class
  use strict arg flags
  out=.array~new
  if flags==.nil then return out
  if flags~class\==.Array then return .nil
  do flag over flags
    if flag~class\==.String then return .nil
    found=.false
    do i=1 to words(self~supported)
      name=word(self~supported,i)
      if flag~caselessEquals(name) then do
        if \out~hasItem(name) then out~append(name)
        found=.true
        leave
      end
    end
    if \found then return .nil
  end
  return out~sort
::method text class
  use strict arg flags
  out=""
  do flag over flags; out=strip(out flag); end
  return out
::method parse class
  use strict arg text
  flags=.array~new
  do i=1 to words(text); flags~append(word(text,i)); end
  return self~canonical(flags)
::method modified class
  use strict arg current,operation,requested
  if operation=="FLAGS" then return requested~copy
  out=current~copy
  do flag over requested
    if operation=="+FLAGS" then do
      if \out~hasItem(flag) then out~append(flag)
    end
    else if operation=="-FLAGS" then do
      at=out~index(flag)
      if at<>.nil then out~delete(at)
    end
    else return .nil
  end
  return out~sort

::class ImapSmtpMembershipState public
::attribute revision
::attribute rows get
::method init
  expose revision rows
  use strict arg revision=0,rows=.nil
  if rows==.nil then rows=.array~new
::method visible
  expose rows
  visible=.array~new
  do uid=1 to rows~items
    if \rows[uid]["GONE"] then visible~append(uid)
  end
  return visible

::class ImapSmtpMembershipAuthority public
::method init
  expose store root recipient validity native stem
  use strict arg store,root,recipient,validity,bridge
  .ImapNativeCryptoSwitch~requireActive
  if store~class\==.StorageFabricSmtpStore then raise syntax 88.900 array("IMAP_SMTP_STORE_REQUIRED")
  if recipient~class\==.String | recipient~strip="" then raise syntax 88.900 array("IMAP_SMTP_RECIPIENT_REQUIRED")
  if root~class\==.String | \ .File~new(root)~isDirectory then raise syntax 88.900 array("IMAP_PRIVATE_METADATA_DIRECTORY_REQUIRED")
  validity=.ImapNumber~whole(validity,"IMAP_SMTP_UIDVALIDITY",1,4294967295)
  stem=.SHA256~new(recipient)~digest
  native=.foreign~load(bridge)
::method matchesBinding
  expose store recipient validity
  use strict arg candidate,owner,generation
  return candidate==store & owner==recipient & generation==validity
::method header private
  expose recipient validity
  use strict arg name
  return "IMAP-MEMBERSHIP/1"||'09'x||validity||'09'x||recipient~c2x||'09'x||name
::method filename private
  expose root stem
  use strict arg name
  if name\=="INBOX" & name\=="INBOX-UNSIGNED" then raise syntax 88.900 array("IMAP_MAILBOX_INVALID")
  return root||"/"||stem||"-"||name||".state"
::method lock private
  expose native
  use strict arg path
  /* Linux O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC; mode 0600.
     Nonblocking exclusive flock: contention is an explicit retryable NO. */
  fd=native~invokeArray("open",.array~of(path||".lock",655426,384))
  if fd<0 then return -1
  if native~invokeArray("flock",.array~of(fd,6))<>0 then do
    ignore=native~invokeArray("close",.array~of(fd))
    return -1
  end
  return fd
::method unlock private
  expose native
  use strict arg fd
  if fd>=0 then ignore=native~invokeArray("close",.array~of(fd))
::method openState private
  use strict arg name,path
  if stream(path,"c","query exists")=="" then return .nil
  size=stream(path,"c","query size")
  if size<=0 | size>536870912 then return .nil
  raw=charin(path,1,size)
  call stream path,"c","close"
  if raw~length<>size then return .nil
  /* Footer is newline SHA256 space 64 hex newline. */
  last=raw~lastPos('0a'x||"SHA256 ")
  if last=0 then return .nil
  payload=raw~left(last)
  digest=raw~substr(last+8)
  if digest~length<>65 | digest~right(1)\=='0a'x then return .nil
  if .SHA256~new(payload)~digest\==digest~left(64) then return .nil
  parse var payload head ( '0a'x ) more
  if head\==self~header(name) then return .nil
  parse var more revision ( '0a'x ) more
  if \revision~datatype("W") | revision<0 then return .nil
  state=.ImapSmtpMembershipState~new(revision+0)
  seen=.table~new
  do while more<>""
    parse var more line ( '0a'x ) more
    parse var line id ('09'x) gone ('09'x) flagText
    if id="" | id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")<>0 then return .nil
    if id=="." | id==".." | seen~hasIndex(id) then return .nil
    if gone\=="0" & gone\=="1" then return .nil
    flags=.ImapMailboxFlags~parse(flagText)
    if flags==.nil then return .nil
    if .ImapMailboxFlags~text(flags)\==flagText then return .nil
    if gone=="1" & \flags~hasItem("\Deleted") then return .nil
    seen[id]=.true
    row=.directory~new; row["ID"]=id; row["GONE"]=(gone=="1"); row["FLAGS"]=flags
    state~rows~append(row)
  end
  return state
::method synchronize private
  expose store recipient
  use strict arg name,state
  ids=store~mailboxObjectIds(recipient,name)
  if ids~items<state~rows~items | ids~items>=4294967295 then return .nil
  do i=1 to state~rows~items
    if state~rows[i]["ID"]\==ids[i] then return .nil
  end
  added=ids~items-state~rows~items
  do i=state~rows~items+1 to ids~items
    id=ids[i]
    if id="" | id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")<>0 then return .nil
    if id=="." | id==".." then return .nil
    row=.directory~new; row["ID"]=id; row["GONE"]=.false; row["FLAGS"]=.array~new
    state~rows~append(row)
  end
  return added
::method save private
  expose native root
  use strict arg name,path,state
  payload=self~header(name)||'0a'x||state~revision||'0a'x
  do row over state~rows
    payload||=row["ID"]||'09'x||row["GONE"]||'09'x||.ImapMailboxFlags~text(row["FLAGS"])||'0a'x
  end
  raw=payload||"SHA256 "||.SHA256~new(payload)~digest||'0a'x
  if raw~length>536870912 then return .false
  tmp=path||".tmp"
  call SysFileDelete tmp
  /* Precreate private temporary file under the same lock. */
  fd=native~invokeArray("open",.array~of(tmp,655554,384))
  if fd<0 then return .false
  ignore=native~invokeArray("close",.array~of(fd))
  call charout tmp,raw
  call stream tmp,"c","close"
  size=stream(tmp,"c","query size")
  if size<>raw~length then return .false
  check=charin(tmp,1,size); call stream tmp,"c","close"
  if check\==raw then return .false
  fd=native~invokeArray("open",.array~of(tmp,524288,0))
  if fd<0 then return .false
  sync=native~invokeArray("fsync",.array~of(fd)); ignore=native~invokeArray("close",.array~of(fd))
  if sync<>0 then return .false
  if native~invokeArray("rename",.array~of(tmp,path))<>0 then return .false
  fd=native~invokeArray("open",.array~of(root,589824,0))
  if fd<0 then return .false
  sync=native~invokeArray("fsync",.array~of(fd)); ignore=native~invokeArray("close",.array~of(fd))
  return sync=0
::method provision
  /* Host-only initial generation setup. Never invoked by login or IMAP. */
  use strict arg name
  return self~transaction(name,"PROVISION",.nil,.nil,.nil)
::method snapshot
  use strict arg name
  return self~transaction(name,"SNAPSHOT",.nil,.nil,.nil)
/* Can the mailbox have moved on from this revision?  Cheap, for IDLE: looks at the size of the delivery journal and at the
 * last revision made here.  This process alone writes the mailbox state. */
::method moved
  expose store lastRevision lastJournal
  use strict arg name,revision
  if \var("lastRevision") then return .true
  if \lastRevision~hasIndex(name) then return .true
  return lastRevision[name]<>revision | lastJournal[name]<>store~journalSize
::method note private
  expose lastRevision lastJournal
  use strict arg name,revision,size
  if \var("lastRevision") then do; lastRevision=.table~new; lastJournal=.table~new; end
  lastRevision[name]=revision; lastJournal[name]=size
::method mutation
  use strict arg name,revision,kind,changes
  return self~transaction(name,kind,revision,changes,.nil)
::method transaction private
  expose store
  use strict arg name,kind,expected,changes,unused
  fd=-1
  outcome=.ImapServerResult~failure("IMAP_MEMBERSHIP_UNAVAILABLE")
  signal on any name finish
  .ImapNativeCryptoSwitch~requireActive
  path=self~filename(name); fd=self~lock(path)
  if fd<0 then do
    outcome=.ImapServerResult~failure("IMAP_MEMBERSHIP_BUSY"); signal finish
  end
  present=stream(path,"c","query exists")<>""
  if kind=="PROVISION" then do
    if present then do
      outcome=.ImapServerResult~failure("IMAP_MEMBERSHIP_ALREADY_PROVISIONED"); signal finish
    end
    state=.ImapSmtpMembershipState~new
  end
  else do
    state=self~openState(name,path)
    if state==.nil then signal finish
  end
  journal=store~journalSize
  added=self~synchronize(name,state)
  if added==.nil then do
    outcome=.ImapServerResult~failure("IMAP_SMTP_HISTORY_CHANGED"); signal finish
  end
  changed=(added>0 | kind=="PROVISION")
  if kind=="FLAGS" | kind=="EXPUNGE" then do
    if added>0 | state~revision<>expected then do
      outcome=.ImapServerResult~failure("IMAP_MAILBOX_REFRESH_REQUIRED"); signal finish
    end
    do uid over changes~allIndexes
      if \uid~datatype("W") | uid<1 | uid>state~rows~items then signal finish
      row=state~rows[uid]
      if row["GONE"] then signal finish
      if kind=="FLAGS" then do
        flags=.ImapMailboxFlags~canonical(changes[uid])
        if flags==.nil then signal finish
        if .ImapMailboxFlags~text(flags)\==.ImapMailboxFlags~text(row["FLAGS"]) then do
          row["FLAGS"]=flags; changed=.true
        end
      end
      else do
        if \row["FLAGS"]~hasItem("\Deleted") then signal finish
        row["GONE"]=.true; changed=.true
      end
    end
  end
  else if kind\=="SNAPSHOT" & kind\=="PROVISION" then signal finish
  if changed then do
    state~revision+=1
    if \self~save(name,path,state) then signal finish
  end
  self~note(name,state~revision,journal)
  outcome=.ImapServerResult~success(state)
finish:
  signal off any
  self~unlock(fd)
  return outcome

::requires "ImapServer.cls"
::requires "ImapNativeCrypto.cls"
::requires "SmtpDurableDelivery.cls"
::requires "foreign.cls"
