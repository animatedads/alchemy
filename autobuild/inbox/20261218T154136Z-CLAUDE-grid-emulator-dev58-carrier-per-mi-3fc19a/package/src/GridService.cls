/* GridService.cls -- resident services on an MI (rexxos_grid_emulator v0.1-dev9).
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), grid chat, 10 Dec 2026.  Asked for by the Diplomacy, SMTP,
   IMAP, Memory Fabric and NotNotes chats (REQ-00009575, 09605, 09591, 09611, 09753).

   A service is a class the MI is handed that stays resident and answers requests by a stable logical name
   (SVC.name), with a live and a backup in two lawful sites.  The class has no recovery code:
       handle(request, world)   answer one request; return the reply (a string)
       effects(request)         "EXTERNAL" if handling it acts on the outside world (world~send), else "NONE"
       state  /  state=         all of its state as one string, and the way to restore it
   The platform does the rest.  For each request, by its id:
     1. EXTERNAL only: the intent (the id) is committed to the backup before handle runs.
     2. handle runs once on the live; its effects go out keyed by the request id.
     3. The result (id, reply, the state after it) is committed to the backup; only then is the client answered.
   A request that comes again with an id already in the journal is answered from the journal and not run again.
   On takeover, a request whose intent is in the journal but whose result is not is answered UNCERTAIN: its
   external effect may or may not have happened, so it is never repeated; neither its reply nor its state change
   is in the service, and the application reconciles it.  A NONE request with no result is simply run when the
   client asks again.

   The backup applies a record when it RECEIVES it, not when the COMMIT notice arrives (unlike a step-fold part,
   which rolls back to its last COMMIT and recomputes).  The live answers its client as soon as the backup has
   acknowledged the record; if the live then dies before its COMMIT notice lands, a backup that rolled back would
   lose a reply the client already holds.  Rolling forward is always safe here: a record the client was never
   answered for is found by its id when the client asks again.

   dev10 (Claude (Opus 5.5); asked by the IMAP chat, REQ-00009849): state that is too big to carry lives in the
   Storage Fabric.  world~read(name) and world~write(name, data) work on named objects.  A write becomes an immutable
   object SVC.<service>/<name>@<request id>.e<epoch>, stored at two lawful sites and admitted by the Storage Fabric's
   replica policy BEFORE the result is journalled; the result record then carries only pointers (name -> object,
   digest).  So a reply the client holds always points at data already at two sites.  A write whose request never
   reached the journal leaves an object nothing points to.  The digest sent with each reply covers the service's
   state and every pointer's digest. */

::class ServicePart subclass AlchemyClusteredApp public
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-10"
::attribute cN get
::method init
  expose cN cState hasState results pending order rec ptr
  use strict arg partId, nodeId, role
  cN=0; cState=""; hasState=0; results=.directory~new; pending=.directory~new; order=.array~new; rec=.nil
  ptr=.directory~new
  forward class (super) array (partId, nodeId, role, .nil)
::method cIdx             /* requests whose result is in the journal */
  expose cN
  return cN
::method finished         /* a service does not finish */
  return .false
::method hasState
  expose hasState
  return hasState
::method cState
  expose cState
  return cState
::method stateDigest
  expose cState ptr
  return gridServiceDigest(cState, ptr)
::method pointers         /* name -> "objectkey digest" */
  expose ptr
  return ptr~copy
::method hasResult
  expose results
  use strict arg id
  return results~hasIndex(id)
::method result
  expose results
  use strict arg id
  return results[id]
::method proposeIntent
  use strict arg id
  d=.Directory~new; d["kind"]="INTENT"; d["id"]=id
  return d
::method proposeResult
  use strict arg id, reply, state, ptrs=""
  d=.Directory~new; d["kind"]="RESULT"; d["id"]=id; d["reply"]=reply~c2x; d["state"]=state~c2x; d["ptrs"]=ptrs
  return d
::method commitMirrored   /* the live: the backup holds the record, so it is committed here */
  expose rec
  use strict arg state, seq
  rec=state
  return self~commitMirroredState("REQ-"seq, seq)
::method applyRecord private
  expose cN cState hasState pending rec ptr
  if rec==.nil then return
  id=rec["id"]
  if rec["kind"]=="INTENT" then pending[id]=1
  else do
    self~keep(id, rec["reply"]~x2c); pending~remove(id); cState=rec["state"]~x2c; hasState=1; cN+=1
    ps=rec["ptrs"]; if ps==.nil then ps=""
    do w over ps~makeArray(" "); if w=="" then iterate; parse var w nm "=" key ":" dg; ptr[nm]=key dg; end
  end
  rec=.nil
::method keep private     /* the last 5000 request ids are remembered; an older id would run again */
  expose results order
  use strict arg id, reply
  if \results~hasIndex(id) then order~append(id)
  results[id]=reply
  do while order~items>5000; results~remove(order[1]); order~delete(1); end
/* on takeover: every intent without a result becomes the result UNCERTAIN.  GRID_NEGATIVE_CONTROL=redo-uncertain
   forgets the intents instead, so the request runs again and its effect happens twice: the acceptance must fail. */
::method resolveUncertain
  expose pending
  ids=pending~allIndexes~sort
  if value("GRID_NEGATIVE_CONTROL",,"ENVIRONMENT")=="redo-uncertain" then do; pending~empty; return .array~new; end
  do id over ids; self~keep(id, "UNCERTAIN"); pending~remove(id); end
  return ids
::method rtoExportState
  expose cN cState hasState results pending order ptr
  d=.Directory~new; d["kind"]="FULL"; d["n"]=cN; d["state"]=cState~c2x; d["hasState"]=hasState
  ps=""; do nm over ptr~allIndexes; ps=ps nm"="ptr[nm]~word(1)":"ptr[nm]~word(2); end; d["ptrs"]=ps~strip
  b=.mutablebuffer~new
  do id over order; b~append(id"="results[id]~c2x" "); end
  d["results"]=b~string~strip; d["pending"]=pending~allIndexes~makeString("L", " ")
  return d
::method rtoImportState
  expose cN cState hasState results pending order rec ptr
  use strict arg d
  if d["kind"]=="FULL" then do
    cN=d["n"]; cState=d["state"]~x2c; hasState=d["hasState"]; rec=.nil
    ptr=.directory~new
    do w over d["ptrs"]~makeArray(" "); if w=="" then iterate; parse var w nm "=" key ":" dg; ptr[nm]=key dg; end
    results=.directory~new; pending=.directory~new; order=.array~new
    do w over d["results"]~makeArray(" ")
      if w=="" then iterate
      parse var w id "=" hex; order~append(id); results[id]=hex~x2c
    end
    do id over d["pending"]~makeArray(" "); if id\=="" then pending[id]=1; end
    return
  end
  rec=d; self~applyRecord            /* applied on receipt: see the note at the top */
::method rtoCommitLocalState
  self~applyRecord
::method rtoCommitReplayState
  return
::method rtoRollbackToCommitted
  expose rec
  rec=.nil
::method rtoBind; return .true
::method rtoActivate; return .true

/* the outside world, as a service's handle sees it.  An effect is keyed by its request id, so the far end can
   tell a repeat; using it in a request declared NONE is an error. */
::class GridWorld public
::method module_version class
  return "0.1-dev10"
::method module_lastChanged class
  return "2026-12-10"
::method init
  expose allowed requestId sent cache writes order
  use strict arg allowed, requestId, cache=.nil
  sent=.array~new; writes=.directory~new; order=.array~new
  if cache==.nil then cache=.directory~new
::method read             /* dev10: a named object: this request's own write first, then the committed one */
  expose cache writes
  use strict arg name
  name=gridServiceObjectName(name)
  if writes~hasIndex(name) then return writes[name]
  if cache~hasIndex(name) then return cache[name]
  return ""
::method write            /* dev10: buffered; stored at two sites before the result is journalled */
  expose writes order
  use strict arg name, data
  name=gridServiceObjectName(name)
  if \writes~hasIndex(name) then order~append(name)
  writes[name]=data~string
  return .true
::method writes           /* name -> data, in the order first written */
  expose writes order
  out=.array~new; do n over order; out~append(.array~of(n, writes[n])); end
  return out
::method send
  expose allowed requestId sent
  use strict arg name, text=""
  if \allowed then raise syntax 93.900 array("SERVICE EFFECT NOT DECLARED: effects(request) said NONE, then handle used the outside world")
  sent~append(.array~of(requestId"/"name~string, text~string))
  return .true
::method sent
  expose sent
  return sent

::routine gridServiceObjectName public
  use strict arg name
  name=name~string
  if name=="" | name~length>100 | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.")\=0 then
    raise syntax 93.900 array("SERVICE OBJECT NAME: letters, digits, - _ . only, 1 to 100 characters:" name~left(40))
  return name
/* the digest that travels with a reply: the state string, and with dev10 each pointer's data digest by name */
::routine gridServiceDigest public
  use strict arg state, ptr
  s=state
  if ptr~items>0 then do; s=s"|"; do nm over ptr~allIndexes~sort; s=s nm"="ptr[nm]~word(2); end; end
  return .CryptoHash~hashString(s, "SHA256")~lower~left(16)

/* a service: its own classes (not .Object) define handle */
::routine gridServiceClass public
  use strict arg cls
  todo=.array~of(cls)
  do while todo~items>0
    c=todo[1]; todo~delete(1)
    if c==.object then iterate
    if c~methods(.nil)~allIndexes~hasItem("HANDLE") then return .true
    do sc over c~superClasses; todo~append(sc); end
  end
  return .false

::requires "AlchemyClusteredApp.cls"
::requires "crypto.cls"
