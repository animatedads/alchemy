/* Durable SMTP delivery/spool integration for Storage Fabric.
 * Message bytes are stored once. Mailbox/quarantine/spool are projections.
 */
::class SmtpDurableBuild public
::constant API "smtp.durable.delivery/0.1"

::class SmtpSpoolState public
::constant PENDING "PENDING"
::constant DISPATCHING "DISPATCHING"
::constant DELIVERED "DELIVERED"
::constant DEFERRED "DEFERRED"
::constant FAILED "FAILED"
::constant HELD "HELD"
::constant UNCERTAIN "UNCERTAIN"

::class SmtpSpoolRecord public
::attribute spoolId get
::attribute objectId get
::attribute principalId get
::attribute recipients get
::attribute state
::attribute attempts
::attribute lastCode
::attribute lastDetail
::attribute nextAttemptAt
::attribute evidenceRef get
::method init
  expose spoolId objectId principalId recipients state attempts lastCode lastDetail nextAttemptAt evidenceRef
  use strict arg spoolIdArg,objectIdArg,principalArg,recipientsArg,evidenceArg=""
  spoolId=spoolIdArg~string; objectId=objectIdArg~string; principalId=principalArg~string
  recipients=recipientsArg; state=.SmtpSpoolState~PENDING; attempts=0; lastCode=""; lastDetail=""; nextAttemptAt=""; evidenceRef=evidenceArg~string

/* dev9.1.  What "stored" means here: the bytes are in the file, and the system says that the file is on the disk.
 * On a full disk lineout reports no error for a line that is lost (measured, 23 Dec 2026), so the size decides; and a line
 * that got only half way is taken out again, or the next line would be glued to it and lost with it. */
::class SmtpDurableFiles public
::method library private
  expose lib
  if \var("lib") then do
    bridge=value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")
    if bridge="" then bridge=.File~new(.context~package~name)~absoluteFile~parentFile~parentFile~absolutePath||"/bridge"
    lib=.foreign~load(bridge||"/posix_atomic_file.bridge.json")
  end
  return lib
/* lineout, and not a stream opened "write append": on a 9p share of an MI that writes past the end of the file. */
::method append
  use strict arg path,line
  signal on any name failed
  if \self~cutUnfinished(path) then return .false
  before=self~sizeOf(path)
  ignore=lineout(path,line); ignore=lineout(path)
  if self~sizeOf(path)=before+line~length+1 then if self~sync(path) then return .true
  if self~sizeOf(path)>before then ignore=self~library~truncate(path,before)
  return .false
failed:
  return .false
::method sizeOf private
  use strict arg path
  size=stream(path,"c","query size")
  if size=="" then return 0
  return size
::method cutUnfinished
  use strict arg path
  signal on any name failed
  size=self~sizeOf(path)
  if size=0 then return .true
  last=charin(path,size,1)
  if last=="0a"x then do; call stream path,"c","close"; return .true; end
  keep=size
  do until p>0 | keep=0                    /* back to the end of the last whole line */
    n=min(keep,65536); p=charin(path,keep-n+1,n)~lastPos("0a"x)
    if p>0 then keep=keep-n+p; else keep-=n
  end
  call stream path,"c","close"
  return self~library~truncate(path,keep)=0
failed:
  return .false
::method sync
  use strict arg path
  signal on any name failed
  fd=self~library~open(path,524288)        /* O_RDONLY|O_CLOEXEC */
  if fd<0 then return .false
  done=self~library~fsync(fd)=0; ignore=self~library~close_fd(fd)
  return done
failed:
  return .false

::class StorageFabricSmtpStore public
::method init
  expose root catalogue providerId capacityDomainId cataloguePath sequence zoneGate files
  files=.SmtpDurableFiles~new
  use strict arg rootArg,catalogueArg,providerArg="smtp-local",domainArg="smtp-mail",cataloguePathArg="",zoneGate=.nil
  root=rootArg~string; catalogue=catalogueArg; providerId=providerArg~string; capacityDomainId=domainArg~string
  cataloguePath=cataloguePathArg~string; sequence=0
  if root="" then raise syntax 88.900 array("SMTP durable store root is mandatory")
  if catalogue==.nil then raise syntax 88.900 array("StorageCatalogue is mandatory")
  call SysMkDir root
  call SysMkDir root||"/objects"
  call SysMkDir root||"/meta"

::method publicZoneGate
  expose zoneGate
  return zoneGate
::method dispatchFenceRoot
  expose root
  return root

::method persist
  expose root catalogue providerId capacityDomainId cataloguePath sequence zoneGate files
  use strict arg session,message,purpose="MESSAGE"
  if zoneGate<>.nil & purpose="OUTBOUND" then do
    admission=zoneGate~checkMessage(message)
    if \admission~ok then return admission
  end
  existing=message~metadata["storage.objectId"]
  if existing<>.nil then if existing~string<>"" then do
    o=catalogue~get(existing~string)
    if o<>.nil then do
      if zoneGate<>.nil & purpose="OUTBOUND" then do
        prior=self~loadMessage(existing~string)
        if \prior~ok then return prior
        priorGate=zoneGate~checkMessage(prior~value)
        if \priorGate~ok then return priorGate
        if prior~value~metadata["smtp.zone.objectId"]<>message~metadata["smtp.zone.objectId"] | prior~value~metadata["smtp.zone.digest"]<>message~metadata["smtp.zone.digest"] then
          return .SmtpResult~failure("SMTP_ZONE_REPLAY_MISMATCH")
      end
      return .SmtpResult~success(existing~string,"STORED_REPLAY")
    end
  end
  sequence+=1
  id="smtp-"||date("S")||"-"||time("S")||"-"||session~sessionId~translate("____"," :/\")||"-"||sequence
  path=root||"/objects/"||id||".eml"
  tmp=path||".tmp"
  call charout tmp,message~content
  call charout tmp
  if stream(tmp,"c","query size")<>message~content~length then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_WRITE_SIZE_MISMATCH")
  end
  check=charin(tmp,1,message~content~length)
  call stream tmp,"c","close"
  if check<>message~content then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_READBACK_MISMATCH")
  end
  if \files~sync(tmp) then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_SYNC_FAILED")
  end
  call SysFileMove tmp,path
  if result<>0 then return .SmtpResult~failure("STORAGE_COMMIT_FAILED",result)

  ref=.StorageRef~new(id)
  obj=.StorageObject~new(ref,id,message~content~length,"message/rfc822")
  loc=.StorageLocation~new(providerId,path,capacityDomainId,.StorageLocationState~AVAILABLE,"",.true,"smtp-byte-readback",.StorageSafetyClass~SAFE,.StorageLifecycleState~STABLE,"")
  obj~addLocation(loc)
  obj~setEA(.StorageEA~new("smtp","purpose",purpose,"STRING","smtp.server/0.1","smtp"))
  obj~setEA(.StorageEA~new("smtp","mailFrom",message~envelope~mailFrom,"STRING","smtp.server/0.1","smtp"))
  obj~setEA(.StorageEA~new("smtp","principalId",session~principalId,"STRING","smtp.server/0.1","smtp"))
  do k over message~metadata~allIndexes
    if k~left(10)="signature." | k~left(7)="policy." | k~left(6)="model." | k~left(9)="delivery." then
      obj~setEA(.StorageEA~new("smtp",k,message~metadata[k],"STRING","smtp.event/0.1","smtp"))
  end
  metaResult=self~writeMeta(id,session,message)
  if \metaResult~ok then do
    call SysFileDelete path
    return metaResult
  end

  catalogue~put(obj)
  if cataloguePath<>"" then do
    catalogueResult=self~recordInCatalogue(cataloguePath,obj)
    if \catalogueResult~ok then return catalogueResult
  end

  message~metadata["storage.objectId"]=id
  message~metadata["storage.location"]=path
  return .SmtpResult~success(id,"STORED")

::method addMembership
  expose root members
  use strict arg objectId,recipient,mailbox
  /* The duality, held by the store itself: an object goes only where its gateway classification puts it. */
  if mailbox\=="QUARANTINE" then do
    right=.SmtpMailClassification~mailboxFor(self~readMeta(objectId)["delivery.trust"])
    if right==.nil then return .SmtpResult~failure("DELIVERY_NOT_CLASSIFIED",objectId)
    if mailbox\==right then return .SmtpResult~failure("DELIVERY_TRUST_MISMATCH",objectId)
  end
  if self~hasMembership(objectId,recipient,mailbox) then return .SmtpResult~success(objectId,"MEMBERSHIP_EXISTS")
  line=self~enc(objectId)||"09"x||self~enc(recipient)||"09"x||self~enc(mailbox)
  w=self~appendJournalLine(root||"/memberships.tsv",line,"MEMBERSHIP_WRITE_FAILED")
  if \w~ok then return w
  members~put(line)
  return .SmtpResult~success(objectId,"MEMBERSHIP_ADDED")

::method hasMembership
  expose root members
  use strict arg objectId,recipient,mailbox
  /* The journal is read once; after that this store, which alone writes it, keeps the lines in memory. */
  if \var("members") then do
    members=.set~new
    p=root||"/memberships.tsv"
    if stream(p,"c","query exists")<>"" then do
      do while lines(p)>0; members~put(linein(p)); end
      call stream p,"c","close"
    end
  end
  return members~hasIndex(self~enc(objectId)||"09"x||self~enc(recipient)||"09"x||self~enc(mailbox))

::method mailboxObjectIds
  expose root
  use strict arg recipient,mailbox
  out=.array~new
  seen=.directory~new
  p=root||"/memberships.tsv"
  if stream(p,"c","query exists")="" then return out
  do while lines(p)>0
    l=linein(p); f=self~splitTabs(l)
    if f~items<3 then iterate
    objectId=self~dec(f[1])
    if self~dec(f[2])<>recipient then iterate
    if self~dec(f[3])<>mailbox then iterate
    if seen[objectId]==.nil then do
      out~append(objectId)
      seen[objectId]=.true
    end
  end
  call stream p,"c","close"
  return out

::method journalSize
  expose root
  size=stream(root||"/memberships.tsv","c","query size")
  if size="" then return 0
  return size
::method mailboxCount
  use strict arg recipient,mailbox
  return self~mailboxObjectIds(recipient,mailbox)~items

::method loadMailboxMessage
  use strict arg recipient,index,mailbox
  ids=self~mailboxObjectIds(recipient,mailbox)
  if index<1 | index>ids~items then return .SmtpResult~failure("MAILBOX_INDEX_OUT_OF_RANGE",index)
  return self~loadMessage(ids[index])

::method enqueue
  expose root
  use strict arg spoolId,objectId,session,recipients,evidenceRef=""
  recips=""
  do i=1 to recipients~items
    if i>1 then recips=recips||","; recips=recips||recipients[i]
  end
  line=self~enc(spoolId)||"09"x||self~enc(objectId)||"09"x||self~enc(session~principalId)||"09"x||self~enc(recips)||"09"x||.SmtpSpoolState~PENDING||"09"x||"0"||"09"x||self~enc(evidenceRef)
  w=self~appendJournalLine(root||"/spool.tsv",line,"SPOOL_ENQUEUE_WRITE_FAILED")
  if \w~ok then return w
  return .SmtpResult~success(spoolId,"SPOOLED")

::method spoolIds
  expose root
  use strict arg
  ids=.array~new; seen=.directory~new
  p=root||"/spool.tsv"
  if stream(p,"c","query exists")="" then return ids
  do while lines(p)>0
    f=self~splitTabs(linein(p))
    if f~items<7 then iterate
    id=self~dec(f[1])
    if seen~hasIndex(id) then iterate
    seen[id]=.true; ids~append(id)
  end
  call stream p,"c","close"
  return ids

/* dev9: the spool entries that may still need work, in one pass over the journals (loadSpool reads them whole for each) */
::method openSpoolIds
  expose root
  use strict arg
  state=.table~new; ids=self~spoolIds
  j=root||"/spool-state.tsv"
  if stream(j,"c","query exists")<>"" then do
    do while lines(j)>0
      f=self~splitTabs(linein(j)); if f~items>=7 then state[self~dec(f[1])]=f[2]
    end
    call stream j,"c","close"
  end
  open=.array~new
  do id over ids
    now=state[id]
    if now=="DELIVERED" | now=="FAILED" then iterate
    open~append(id)
  end
  return open
::method loadSpool
  expose root
  use strict arg spoolId
  p=root||"/spool.tsv"
  if stream(p,"c","query exists")="" then return .SmtpResult~failure("SPOOL_NOT_FOUND",spoolId)
  found=.nil
  do while lines(p)>0
    l=linein(p); fields=self~splitTabs(l)
    if fields~items<7 then iterate
    if self~dec(fields[1])<>spoolId then iterate
    recips=.array~new; rs=self~dec(fields[4])
    if rs<>"" then do i=1 to words(changestr(",",rs," ")); recips~append(word(changestr(",",rs," "),i)); end
    found=.SmtpSpoolRecord~new(self~dec(fields[1]),self~dec(fields[2]),self~dec(fields[3]),recips,self~dec(fields[7]))
    found~state=fields[5]; found~attempts=fields[6]
  end
  call stream p,"c","close"
  if found==.nil then return .SmtpResult~failure("SPOOL_NOT_FOUND",spoolId)
  j=root||"/spool-state.tsv"
  if stream(j,"c","query exists")<>"" then do
    do while lines(j)>0
      l=linein(j); fields=self~splitTabs(l)
      if fields~items<7 then iterate
      if self~dec(fields[1])<>spoolId then iterate
      found~state=fields[2]; found~attempts=fields[3]; found~lastCode=self~dec(fields[4]); found~lastDetail=self~dec(fields[5]); found~nextAttemptAt=self~dec(fields[6])
    end
    call stream j,"c","close"
  end
  return .SmtpResult~success(found,"SPOOL_LOADED")

::method transitionSpool
  expose root
  use strict arg spoolId,state,attempts,lastCode="",lastDetail="",nextAttemptAt=""
  allowed=" PENDING DISPATCHING DELIVERED DEFERRED FAILED HELD UNCERTAIN "
  if pos(" "||state||" ",allowed)=0 then return .SmtpResult~failure("SPOOL_STATE_INVALID",state)
  l=self~enc(spoolId)||"09"x||state||"09"x||attempts||"09"x||self~enc(lastCode)||"09"x||self~enc(lastDetail)||"09"x||self~enc(nextAttemptAt)||"09"x||self~enc(date("S")||"T"||time("N"))
  w=self~appendJournalLine(root||"/spool-state.tsv",l,"SPOOL_STATE_WRITE_FAILED")
  if \w~ok then return w
  return .SmtpResult~success(spoolId,"SPOOL_STATE_RECORDED")

::method recipientStates
  expose root
  use strict arg spoolId,recipients
  d=.directory~new
  do r over recipients; d[r~string]=.SmtpSpoolState~PENDING; end
  p=root||"/spool-recipient-state.tsv"
  if stream(p,"c","query exists")="" then return d
  do while lines(p)>0
    l=linein(p); f=self~splitTabs(l)
    if f~items<7 then iterate
    if self~dec(f[1])<>spoolId then iterate
    recipient=self~dec(f[2]); info=.directory~new
    info["state"]=f[3]; info["attempts"]=f[4]; info["code"]=self~dec(f[5]); info["detail"]=self~dec(f[6]); info["nextAttemptAt"]=self~dec(f[7]); if f~items>=8 then info["recordedAt"]=self~dec(f[8])
    d[recipient]=info
  end
  call stream p,"c","close"
  return d

::method transitionRecipient
  expose root
  use strict arg spoolId,recipient,state,attempts,lastCode="",lastDetail="",nextAttemptAt=""
  allowed=" PENDING DISPATCHING DELIVERED DEFERRED FAILED HELD UNCERTAIN "
  if pos(" "||state||" ",allowed)=0 then return .SmtpResult~failure("RECIPIENT_STATE_INVALID",state)
  l=self~enc(spoolId)||"09"x||self~enc(recipient)||"09"x||state||"09"x||attempts||"09"x||self~enc(lastCode)||"09"x||self~enc(lastDetail)||"09"x||self~enc(nextAttemptAt)||"09"x||self~enc(date("S")||"T"||time("N"))
  w=self~appendJournalLine(root||"/spool-recipient-state.tsv",l,"RECIPIENT_STATE_WRITE_FAILED")
  if \w~ok then return w
  return .SmtpResult~success(recipient,"RECIPIENT_STATE_RECORDED")

::method recordBounce
  expose root
  use strict arg spoolId,objectId,recipient,code,detail
  l=self~enc(spoolId)||"09"x||self~enc(objectId)||"09"x||self~enc(recipient)||"09"x||self~enc(code)||"09"x||self~enc(detail)||"09"x||self~enc(date("S")||"T"||time("N"))
  w=self~appendJournalLine(root||"/bounce.tsv",l,"BOUNCE_WRITE_FAILED")
  if \w~ok then return w
  return .SmtpResult~success(recipient,"BOUNCE_EVIDENCE_RECORDED")

::method appendJournalLine private
  expose files
  use strict arg path,line,code
  if files~append(path,line) then return .SmtpResult~success(path,"JOURNAL_WRITE_OK")
  return .SmtpResult~failure(code,"the line is not on the disk")
/* dev9.1: one line at the end of a file of this store's owner; .true only when it is on the disk */
::method appendLine
  expose files
  use strict arg path,line
  return files~append(path,line)
/* dev9.1: for the one process that writes this store, when it starts: a line that a power cut left unfinished goes, before a
 * reader takes it for a whole one ("INBOX" can be the beginning of "INBOX-UNSIGNED").  Its mail had no 250. */
::method repair
  expose root cataloguePath files
  ok=.true
  do name over .array~of("memberships.tsv","spool.tsv","spool-state.tsv","spool-recipient-state.tsv","bounce.tsv","submissions.tsv","notices.tsv")
    ok=ok & files~cutUnfinished(root||"/"||name)
  end
  if cataloguePath<>"" then ok=ok & files~cutUnfinished(cataloguePath)
  return ok

::method splitTabs private
  use strict arg line
  a=.array~new; rest=line
  do forever
    p=pos("09"x,rest)
    if p=0 then do; a~append(rest); leave; end
    a~append(substr(rest,1,p-1)); rest=substr(rest,p+1)
  end
  return a

::method publicZoneCheckFor
  expose zoneGate
  use strict arg objectId
  if zoneGate==.nil then return .SmtpResult~failure("SMTP_PUBLIC_ZONE_DENIED")
  return zoneGate~admitReference(zoneGate~referenceFromMetadata(self~readMeta(objectId)))

/* dev8.3, for a reader in another process (IMAP): the catalogue records added to the file since it was last read.
 * Only whole lines are taken. */
::method refreshCatalogue
  expose catalogue cataloguePath readTo
  if cataloguePath="" then return .false
  if \var("readTo") then readTo=0
  size=stream(cataloguePath,"c","query size")
  if size="" then return .false
  if size<=readTo then return .false
  text=charin(cataloguePath,readTo+1,size-readTo); call stream cataloguePath,"c","close"
  last=text~lastPos("0a"x)
  if last=0 then return .false
  part=SysTempFileName("/tmp/smtp-catalogue-?????")
  call charout part,text~left(last); call stream part,"c","close"
  more=.StorageCatalogue~new~~load(part); call SysFileDelete part
  do object over more~all; if catalogue~get(object~ref~objectId)==.nil then catalogue~put(object); end
  readTo+=last
  return .true
::method known private
  expose catalogue
  use strict arg objectId
  object=catalogue~get(objectId)
  if object==.nil then if self~refreshCatalogue then object=catalogue~get(objectId)
  return object
/* For a reader in another process: a mail's size and text from its file alone.  The gateway writes the file whole, reads it
 * back, renames it, and only then lists the mail in a mailbox; the text of a stored mail never changes.  Reading the
 * catalogue and the metadata as well took most of the time of opening a mailbox.  .nil when there is no such mail. */
::method messageSize unguarded
  expose root
  use strict arg objectId
  size=stream(root||"/objects/"||objectId||".eml","c","query size")
  if size=="" then return .nil
  return size
::method messageContent unguarded
  expose root
  use strict arg objectId
  s=.stream~new(root||"/objects/"||objectId||".eml")
  if s~open("read shared binary")\=="READY:" then return .nil
  size=s~chars; text=s~charin(1,size); s~close
  if text~length<>size then return .nil
  return text
/* when the gateway stored it, from the object's own name: "23-Dec-2026 11:44:13 +0000" (the server's clock is UTC) */
::method messageReceived class
  use strict arg objectId
  parse var objectId "smtp-" day "-" seconds "-" .
  if day~length<>8 | \day~datatype("W") | \seconds~datatype("W") then return ""
  if seconds<0 | seconds>=86400 then return ""
  month=word("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec",day~substr(5,2))
  return day~right(2)"-"month"-"day~left(4) right(seconds%3600,2,0)":"right(seconds//3600%60,2,0)":"right(seconds//60,2,0) "+0000"
::method loadMessage
  expose root
  use strict arg objectId
  path=root||"/objects/"||objectId||".eml"
  if stream(path,"c","query exists")="" then return .SmtpResult~failure("STORAGE_OBJECT_NOT_FOUND",objectId)
  object=self~known(objectId)
  if object==.nil then return .SmtpResult~failure("STORAGE_CATALOGUE_OBJECT_NOT_FOUND",objectId)
  size=stream(path,"c","query size")
  if size<>object~sizeBytes then return .SmtpResult~failure("STORAGE_OBJECT_SIZE_MISMATCH",objectId)
  content=charin(path,1,size); call stream path,"c","close"
  if content~length<>size then return .SmtpResult~failure("STORAGE_OBJECT_READ_SHORT",objectId)
  metaPath=root||"/meta/"||objectId||".tsv"
  if stream(metaPath,"c","query exists")="" then return .SmtpResult~failure("STORAGE_META_NOT_FOUND",objectId)
  meta=self~readMeta(objectId)
  if \meta~hasIndex("mailFrom") | \meta~hasIndex("recipients") then return .SmtpResult~failure("STORAGE_META_INCOMPLETE",objectId)
  env=.SmtpEnvelope~new(meta["mailFrom"])
  recips=meta["recipients"]
  if recips<>.nil then if recips<>"" then do i=1 to words(changestr(",",recips," ")); env~addRecipient(word(changestr(",",recips," "),i)); end
  msg=.SmtpMessage~new(env,content)
  do k over meta~allIndexes; msg~metadata[k]=meta[k]; end
  return .SmtpResult~success(msg,"LOADED")

::method writeMeta private
  expose root files
  use strict arg id,session,message
  p=root||"/meta/"||id||".tsv"
  tmp=p||".tmp"
  call SysFileDelete tmp
  recips=""
  do i=1 to message~envelope~recipients~items
    if i>1 then recips=recips||","; recips=recips||message~envelope~recipients[i]
  end

  metaLines=.array~new
  metaLines~append("mailFrom"||"09"x||self~enc(message~envelope~mailFrom))
  metaLines~append("recipients"||"09"x||self~enc(recips))
  metaLines~append("sessionId"||"09"x||self~enc(session~sessionId))
  metaLines~append("principalId"||"09"x||self~enc(session~principalId))
  metaLines~append("authenticated"||"09"x||session~authenticated)
  metaLines~append("tlsActive"||"09"x||session~tlsActive)
  do k over message~metadata~allIndexes
    metaLines~append(self~enc(k)||"09"x||self~enc(message~metadata[k]))
  end

  do line over metaLines
    rc=lineout(tmp,line)
    if rc<>0 then do
      ignore=lineout(tmp)
      call SysFileDelete tmp
      return .SmtpResult~failure("STORAGE_META_WRITE_FAILED","lineout rc="||rc)
    end
  end
  rc=lineout(tmp)
  if rc<>0 then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_META_WRITE_FAILED","close rc="||rc)
  end

  check=.array~new
  do while lines(tmp)>0
    check~append(linein(tmp))
  end
  call stream tmp,"c","close"
  if check~items<>metaLines~items then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_META_READBACK_MISMATCH","line count")
  end
  do i=1 to metaLines~items
    if check[i]<>metaLines[i] then do
      call SysFileDelete tmp
      return .SmtpResult~failure("STORAGE_META_READBACK_MISMATCH","line "||i)
    end
  end

  if \files~sync(tmp) then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_META_WRITE_FAILED","sync")
  end
  call SysFileMove tmp,p
  if result<>0 then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_META_COMMIT_FAILED",result)
  end
  return .SmtpResult~success(p,"STORAGE_META_COMMITTED")

/* dev8: a delivery adds its own line to the catalogue file and does not write the whole file again (the time of a
 * delivery grew with the number of mails).  StorageCatalogue~load reads the lines in any order and passes over a line
 * cut short by a power failure; that mail had no 250 yet. */
::method recordInCatalogue private
  use strict arg path,obj
  if stream(path,"c","query exists")="" then return self~checkpointCatalogue(path)
  tmp=path||".one"
  call SysFileDelete tmp
  .StorageCatalogue~new~~put(obj)~save(tmp)
  size=stream(tmp,"c","query size")
  if size="" | size=0 then return .SmtpResult~failure("STORAGE_CATALOGUE_CHECKPOINT_FAILED","no record")
  text=charin(tmp,1,size); call stream tmp,"c","close"; call SysFileDelete tmp
  if text~length<>size then return .SmtpResult~failure("STORAGE_CATALOGUE_CHECKPOINT_FAILED","record read short")
  w=self~appendJournalLine(path,text~left(text~length-1),"STORAGE_CATALOGUE_CHECKPOINT_FAILED")
  if \w~ok then return w
  return .SmtpResult~success(path,"STORAGE_CATALOGUE_COMMITTED")

::method checkpointCatalogue private
  expose catalogue
  use strict arg path
  tmp=path||".tmp"
  call SysFileDelete tmp
  catalogue~save(tmp)
  if stream(tmp,"c","query exists")="" then return .SmtpResult~failure("STORAGE_CATALOGUE_CHECKPOINT_FAILED","temporary checkpoint missing")
  size=stream(tmp,"c","query size")
  if size<=0 then do
    call SysFileDelete tmp
    return .SmtpResult~failure("STORAGE_CATALOGUE_CHECKPOINT_FAILED","temporary checkpoint empty")
  end
  /* SysFileMove refuses an existing target. A POSIX rename on this same
     directory atomically replaces a prior catalogue without a deletion gap. */
  r=self~replaceCheckpoint(tmp,path)
  if \r~ok then do
    call SysFileDelete tmp
    return r
  end
  return .SmtpResult~success(path,"STORAGE_CATALOGUE_COMMITTED")

::method replaceCheckpoint private
  use strict arg tmp,path
  lib=.nil
  signal on syntax name failed
  bridge=value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")
  if bridge="" then do
    parse source . . sourceFile
    bridge=filespec("P",sourceFile)||"../bridge"
  end
  lib=.foreign~load(bridge||"/posix_atomic_file.bridge.json")
  rc=lib~invokeArray("rename",.array~of(tmp,path))
  lib~close
  if rc<>0 then return .SmtpResult~failure("STORAGE_CATALOGUE_COMMIT_FAILED",rc)
  return .SmtpResult~success(path,"ATOMIC_RENAME")
failed:
  return .SmtpResult~failure("STORAGE_CATALOGUE_COMMIT_FAILED",condition("D"))

::method readMeta private
  expose root
  use strict arg id
  d=.directory~new; p=root||"/meta/"||id||".tsv"
  if stream(p,"c","query exists")="" then return d
  do while lines(p)>0
    l=linein(p); q=pos("09"x,l); if q=0 then iterate
    d[self~dec(substr(l,1,q-1))]=self~dec(substr(l,q+1))
  end
  call stream p,"c","close"; return d

::method enc private
  use strict arg s
  return .StorageCodec~enc(s)
::method dec private
  use strict arg s
  return .StorageCodec~dec(s)

::class StorageFabricSmtpDeliveryProvider subclass SmtpDeliveryProvider public
::method init
  expose store localDomains publisher sequence mailboxes
  /* mailboxes: .nil (any address of a local domain), or a Table address -> mailbox address, both in lower case */
  use strict arg storeArg,localDomainsArg,publisherArg=.nil,mailboxes=.nil
  store=storeArg; localDomains=localDomainsArg; publisher=publisherArg; sequence=0
::method classifyRecipients
  expose localDomains
  use strict arg message
  d=.directory~new; local=.array~new; relay=.array~new
  do r over message~envelope~recipients
    domain=self~domainOf(r); isLocal=.false
    do x over localDomains; if domain~caselessEquals(x~string) then isLocal=.true; end
    if isLocal then local~append(r); else relay~append(r)
  end
  d["local"]=local; d["relay"]=relay; return d
::method recipientStatus
  expose localDomains mailboxes
  use strict arg address
  domain=self~domainOf(address); isLocal=.false
  do x over localDomains; if domain~caselessEquals(x~string) then isLocal=.true; end
  if \isLocal then return "RELAY"
  if mailboxes==.nil then return "LOCAL"
  if mailboxes~hasIndex(self~canonical(address)) then return "LOCAL"
  return "UNKNOWN"
::method canonical private
  use strict arg address
  a=.SmtpMailAddress~mailbox(address)
  if a==.nil then return address~string~lower
  return a~lower
/* one person, one mailbox: capitals and aliases do not make another */
::method mailboxOwner private
  expose mailboxes
  use strict arg address
  a=self~canonical(address)
  if mailboxes<>.nil then if mailboxes~hasIndex(a) then return mailboxes[a]
  return a
::method deliverLocal
  expose store
  use strict arg session,message,recipients,mailbox
  if .SmtpMailClassification~mailboxFor(message~metadata["delivery.trust"])\==mailbox then return .SmtpResult~failure("DELIVERY_NOT_CLASSIFIED")
  p=store~persist(session,message,"INBOUND")
  if \p~ok then return p
  do r over recipients
    m=store~addMembership(p~value,self~mailboxOwner(r),mailbox)
    if \m~ok then return m
  end
  return .SmtpResult~success(p~value,"DELIVERED_DURABLE")
::method quarantine
  expose store
  use strict arg session,message,reason
  message~metadata["quarantine.reason"]=reason
  p=store~persist(session,message,"QUARANTINE")
  if \p~ok then return p
  do r over message~envelope~recipients; ignore=store~addMembership(p~value,r,"QUARANTINE"); end
  return .SmtpResult~success(p~value,"QUARANTINED_DURABLE")
::method relaySigned
  expose store publisher sequence
  use strict arg session,message,recipients,signatureEvidence
  p=store~persist(session,message,"OUTBOUND")
  if \p~ok then return p
  sequence+=1; spoolId="smtp-out-"||session~sessionId||"-"||sequence
  q=store~enqueue(spoolId,p~value,session,recipients,signatureEvidence~certificateId)
  if \q~ok then return q
  message~metadata["spool.id"]=spoolId
  /* The ledger commit is the acceptance boundary. Queue notification is a
     recoverable wakeup, not a second write of the submission transaction. */
  if publisher<>.nil then do
    if \self~notifyQueue(publisher,spoolId,p~value,session~principalId) then
      return .SmtpResult~success(spoolId,"SPOOLED_DURABLE_WAKEUP_PENDING")
  end
  return .SmtpResult~success(spoolId,"SPOOLED_DURABLE")
::method notifyQueue private
  use strict arg publisher,spoolId,objectId,principalId
  signal on any name failed
  pub=publisher~publish(spoolId,objectId,principalId)
  if pub==.nil then return .false
  return pub~ok
failed:
  return .false
::method domainOf private
  use strict arg address
  s=address~string~strip; p=lastpos("@",s); if p=0 then return ""; return substr(s,p+1)~strip("B","<>")

::requires "SmtpCore.cls"
::requires "StorageFabric.cls"

::requires "foreign.cls"
