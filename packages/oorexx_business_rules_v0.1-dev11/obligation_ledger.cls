/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Explicit, single-writer obligation lifecycle; no implicit rule re-evaluation. */
::requires 'normative_rules.cls'
::class ObligationInstance public
::attribute id get
::attribute subject get
::attribute ruleId get
::attribute revision get
::attribute action get
::attribute issued get
::attribute due get
::attribute asOf get
::attribute performed get
::attribute state get
::attribute violation get
::attribute disposition get
::attribute dispositionEvidence get
::method init
  expose id subject ruleId revision action issued due asOf performed state violation disposition dispositionEvidence
  use strict arg id,subject,ruleId,revision,action,issued,due,asOf,performed,disposition="",dispositionEvidence=""
  state='PENDING';violation=.false
  if performed\=='0' then do
    state='FULFILLED'
    if performed>due then state='LATE_FULFILLED'
  end
  else if asOf>due then state='OVERDUE'
  violation=(state=='OVERDUE' | state=='LATE_FULFILLED')
  if disposition\=='' then do
    state='WAIVED'
    if disposition=='CANCEL' then state='CANCELLED'
    if asOf>due then do
      state=state||'_OVERDUE';violation=.true
    end
  end
::method advance
  use strict arg at,observed
  return .ObligationInstance~new(self~id,self~subject,self~ruleId,self~revision,self~action,self~issued,self~due,at,observed)

::class ObligationLedger public
::method init
  expose entries events
  entries=.directory~new;events=.array~new
::method validDate private
  use strict arg v
  signal on syntax name bad
  if \v~isA(.String) then return .false
  if v~length\==8 | v~verify('0123456789')>0 then return .false
  return date('S',v,'S')==v
bad:
  return .false
::method validField private
  use strict arg v
  if \v~isA(.String) then return .false
  return v~length>0 & v~length<=256
::method ids
  expose entries
  return entries~allIndexes~sort
::method instance
  expose entries
  use strict arg id
  return entries[id]
::method history
  expose events
  return events~copy
::method issue
  use strict arg id,subject,outcome
  if \outcome~isA(.NormativeResult) then return 'INVALID_FINDING'
  if outcome~status\=='OK' then return 'INVALID_FINDING'
  f=outcome~value
  if \f~isA(.NormativeFinding) then return 'INVALID_FINDING'
  if f~modality\=='oblige' | f~state\=='PENDING' then return 'INVALID_FINDING'
  return self~issueFields(id,subject,outcome~ruleId,outcome~revision,f~action,f~asOf,f~due)
::method issueFields private
  expose entries events
  use strict arg id,subject,ruleId,revision,action,issued,due
  do field over .array~of(id,subject,ruleId,revision,action)
    if \self~validField(field) then return 'INVALID_FIELD'
  end
  if \self~validDate(issued) | \self~validDate(due) then return 'INVALID_DATE'
  if issued>due then return 'INVALID_DATE'
  if entries~hasIndex(id) then do
    x=entries[id]
    if x~subject==subject & x~ruleId==ruleId & x~revision==revision & x~action==action & x~issued==issued & x~due==due then return 'DUPLICATE'
    return 'ID_CONFLICT'
  end
  if events~items>=10000 then return 'LIMIT'
  entries[id]=.ObligationInstance~new(id,subject,ruleId,revision,action,issued,due,issued,'0')
  events~append('ISSUE' id~c2x subject~c2x ruleId~c2x revision~c2x action~c2x issued due)
  return 'OK'
::method advance
  use strict arg id,at
  return self~change(id,at,'0','ADVANCE')
::method observe
  use strict arg id,at,performed
  return self~change(id,at,performed,'OBSERVE')
::method change private
  expose entries events
  use strict arg id,at,performed,kind
  if \self~validField(id) then return 'INVALID_FIELD'
  if \entries~hasIndex(id) then return 'NOT_FOUND'
  if \self~validDate(at) then return 'INVALID_DATE'
  x=entries[id]
  if x~disposition\=='' then return 'TERMINAL'
  if at<x~asOf then return 'OUT_OF_ORDER'
  if kind=='OBSERVE' then do
    if \self~validDate(performed) then return 'INVALID_DATE'
    if performed>at | performed<x~issued then return 'INVALID_DATE'
    if x~performed\=='0' then do
      if x~performed==performed & x~asOf==at then return 'DUPLICATE'
      return 'ALREADY_PERFORMED'
    end
    /* Late-arriving evidence is allowed; previous overdue evidence remains in history. */
  end
  else do
    performed=x~performed
    if at==x~asOf then return 'DUPLICATE'
  end
  if events~items>=10000 then return 'LIMIT'
  entries[id]=x~advance(at,performed)
  if kind=='ADVANCE' then events~append('ADVANCE' id~c2x at)
  else events~append('OBSERVE' id~c2x at performed)
  return 'OK'
::method dispose
  use strict arg id,at,kind,actor,grantId,authority
  if \authority~isA(.ObligationDispositionAuthority) then return 'UNAUTHORISED'
  if \self~validField(id) then return 'INVALID_FIELD'
  if self~instance(id)==.nil then return 'NOT_FOUND'
  x=self~instance(id)
  evidence=authority~evidence(grantId,x,kind,actor,at)
  if evidence==.nil then return 'UNAUTHORISED'
  return self~commitDisposition(id,at,kind,actor,grantId,evidence)
::method commitDisposition private
  expose entries events
  use strict arg id,at,kind,actor,grantId,evidence
  do v over .array~of(id,actor,grantId,evidence)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  if kind\=='CANCEL' & kind\=='WAIVE' then return 'INVALID_KIND'
  if \self~validDate(at) then return 'INVALID_DATE'
  if \entries~hasIndex(id) then return 'NOT_FOUND'
  x=entries[id]
  if x~disposition\=='' then return 'TERMINAL'
  if x~performed\=='0' then return 'ALREADY_PERFORMED'
  if at<x~asOf then return 'OUT_OF_ORDER'
  if events~items>=10000 then return 'LIMIT'
  entries[id]=.ObligationInstance~new(x~id,x~subject,x~ruleId,x~revision,x~action,x~issued,x~due,at,'0',kind,evidence)
  events~append('DISPOSE' id~c2x at kind actor~c2x grantId~c2x evidence~c2x)
  return 'OK'
::method snapshot
  expose entries events
  d=.directory~new;d['INSTANCES']=.array~new;d['EVENTS']=events~copy
  do id over self~ids
    x=entries[id];row=.directory~new
    row['ID']=x~id;row['SUBJECT']=x~subject;row['RULE']=x~ruleId;row['REVISION']=x~revision
    row['ACTION']=x~action;row['ISSUED']=x~issued;row['DUE']=x~due;row['ASOF']=x~asOf
    row['PERFORMED']=x~performed;row['STATE']=x~state;row['VIOLATION']=x~violation
    row['DISPOSITION']=x~disposition;row['DISPOSITION_EVIDENCE']=x~dispositionEvidence
    d['INSTANCES']~append(row)
  end
  return d
::method historyGraph
  expose events
  g=.directory~new;g['NODES']=.array~new;g['EDGES']=.array~new;g['DETAILS']=.directory~new
  latest=.directory~new
  do i=1 to events~items
    w=events[i]~makeArray(' ');id=w[2]~x2c;node='event-'||i
    g['NODES']~append(.array~of(node,w[1] id))
    detail=.directory~new;detail['INSTANCE']=id;detail['KIND']=w[1]
    if w[1]=='ISSUE' then do
      detail['RULE']=w[4]~x2c;detail['REVISION']=w[5]~x2c;detail['ASOF']=w[7];detail['DUE']=w[8]
    end
    else do
      detail['ASOF']=w[3]
      if w[1]=='OBSERVE' then detail['PERFORMED']=w[4]
      if w[1]=='DISPOSE' then do
        detail['DISPOSITION']=w[4];detail['ACTOR']=w[5]~x2c
        detail['GRANT']=w[6]~x2c;detail['EVIDENCE']=w[7]~x2c
      end
    end
    g['DETAILS'][node]=detail
    if latest~hasIndex(id) then g['EDGES']~append(.array~of(latest[id],node,'NEXT'))
    latest[id]=node
  end
  return g
::method checkpoint
  expose events
  a=.array~of('OBLIGATION-LEDGER/1')
  do line over events
    a~append(line)
    if line~word(1)=='DISPOSE' then a[1]='OBLIGATION-LEDGER/2'
  end
  a~append('END' events~items)
  return a
::method restore
  expose entries events
  use strict arg a
  if \a~isA(.Array) then return 'INVALID_CHECKPOINT'
  if a~items\==a~size | a~items<2 | a~items>10002 then return 'INVALID_CHECKPOINT'
  if \a[1]~isA(.String) | \a[a~items]~isA(.String) then return 'INVALID_CHECKPOINT'
  if \ .array~of('OBLIGATION-LEDGER/1','OBLIGATION-LEDGER/2')~hasItem(a[1]) then return 'INVALID_CHECKPOINT'
  if a[a~items]\==('END' (a~items-2)) then return 'INVALID_CHECKPOINT'
  trial=.ObligationLedger~new
  do i=2 to a~items-1
    if \a[i]~isA(.String) then return 'INVALID_CHECKPOINT'
    if a[i]~length>2700 then return 'INVALID_CHECKPOINT'
    if trial~replay(a[i])\=='OK' then return 'INVALID_CHECKPOINT'
  end
  /* Compare canonical encoding; reject whitespace, duplicate events, alternate forms. */
  canonical=trial~checkpoint
  do i=1 to a~items
    if canonical[i]\==a[i] then return 'INVALID_CHECKPOINT'
  end
  replacement=.directory~new
  do id over trial~ids
    replacement[id]=trial~instance(id)
  end
  entries=replacement;events=trial~history
  return 'OK'
::method replay private
  use strict arg line
  signal on syntax name bad
  w=line~makeArray(' ')
  select
    when w[1]=='ISSUE' & w~items==8 then return self~issueFields(w[2]~x2c,w[3]~x2c,w[4]~x2c,w[5]~x2c,w[6]~x2c,w[7],w[8])
    when w[1]=='ADVANCE' & w~items==3 then return self~advance(w[2]~x2c,w[3])
    when w[1]=='OBSERVE' & w~items==4 then return self~observe(w[2]~x2c,w[3],w[4])
    when w[1]=='DISPOSE' & w~items==7 then return self~commitDisposition(w[2]~x2c,w[3],w[4],w[5]~x2c,w[6]~x2c,w[7]~x2c)
    otherwise return 'INVALID_CHECKPOINT'
  end
bad:
  return 'INVALID_CHECKPOINT'

/* Report only: no implicit priority, no authority escalation, no action execution. */
::class NormativeConflictReport public
::method examine
  use strict arg outcomes
  d=.directory~new;d['STATUS']='OK';d['CONFLICTS']=.array~new;d['UNRESOLVED']=.array~new
  relevant=.array~new;at=.nil
  do r over outcomes
    if \r~isA(.NormativeResult) then do
      d['UNRESOLVED']~append(r);iterate
    end
    if r~status\=='OK' then do
      d['UNRESOLVED']~append(r);iterate
    end
    f=r~value
    if \f~isA(.NormativeFinding) then do
      d['UNRESOLVED']~append(r);iterate
    end
    if at==.nil then at=f~asOf
    if at\==f~asOf then do
      d['UNRESOLVED']~append(r);iterate
    end
    if f~applicable then relevant~append(r)
  end
  do i=1 to relevant~items
    a=relevant[i];fa=a~value
    do j=i+1 to relevant~items
      b=relevant[j];fb=b~value
      if fa~action\==fb~action then iterate
      if (fa~modality=='prohibit' & fb~modality\=='prohibit') | (fb~modality=='prohibit' & fa~modality\=='prohibit') then do
        c=.directory~new;c['ACTION']=fa~action;c['LEFT']=a~ruleId;c['LEFT_REVISION']=a~revision
        c['RIGHT']=b~ruleId;c['RIGHT_REVISION']=b~revision;c['ASOF']=at
        d['CONFLICTS']~append(c)
      end
    end
  end
  if d['UNRESOLVED']~items>0 then d['STATUS']='INDETERMINATE'
  if d['CONFLICTS']~items>0 then d['STATUS']='CONFLICT'
  return d

/* Optional local file adapter. Caller owns naming, single-writer exclusion,
   fsync/atomic publication and checkpoint authenticity. Never replace a file. */
::class ObligationCheckpointFile public
::method saveNew
  use strict arg ledger,path
  signal on syntax name failed
  signal on notready name failed
  stream=.stream~new(path)
  if stream~query('EXISTS')\=='' then return 'EXISTS'
  if stream~open('WRITE REPLACE')\=='READY:' then return 'IO_ERROR'
  do line over ledger~checkpoint
    if stream~charout(line||'0a'x)\==0 then do
      stream~close;return 'IO_ERROR'
    end
  end
  if stream~close\=='READY:' then return 'IO_ERROR'
  return 'OK'
failed:
  return 'IO_ERROR'
::method load
  use strict arg ledger,path
  signal on syntax name failed
  signal on notready name failed
  stream=.stream~new(path)
  if stream~query('EXISTS')=='' then return 'NOT_FOUND'
  bytes=stream~query('SIZE')
  if \bytes~datatype('W') then return 'IO_ERROR'
  if bytes<1 | bytes>27015402 then return 'INVALID_CHECKPOINT'
  if stream~open('READ')\=='READY:' then return 'IO_ERROR'
  payload=stream~charin(1,bytes)
  if stream~close\=='READY:' then return 'IO_ERROR'
  if payload~length\==bytes | payload~right(1)\=='0a'x then return 'INVALID_CHECKPOINT'
  return ledger~restore(payload~left(bytes-1)~makeArray('0a'x))
failed:
  return 'IO_ERROR'


/* Caller-supplied, reviewed grants. This is a projection of authority evidence,
   not an authentication or institutional approval service. */
::class ObligationDispositionAuthority public
::method init
  expose grants
  grants=.directory~new
::method validField private
  use strict arg v
  if \v~isA(.String) then return .false
  return v~length>0 & v~length<=256
::method validDate private
  use strict arg v
  signal on syntax name bad
  if \v~isA(.String) then return .false
  if v~length\==8 | v~verify('0123456789')>0 then return .false
  return date('S',v,'S')==v
bad:
  return .false
::method grant
  expose grants
  use strict arg grantId,subject,id,ruleId,revision,action,kind,actor,first,last,reference
  do v over .array~of(grantId,subject,id,ruleId,revision,action,kind,actor,reference)
    if \self~validField(v) then return 'INVALID_FIELD'
  end
  if kind\=='CANCEL' & kind\=='WAIVE' then return 'INVALID_KIND'
  if \self~validDate(first) | \self~validDate(last) then return 'INVALID_DATE'
  if first>last then return 'INVALID_DATE'
  if grants~hasIndex(grantId~c2x) then return 'DUPLICATE'
  if grants~items>=4096 then return 'LIMIT'
  d=.directory~new;d['SUBJECT']=subject;d['ID']=id;d['RULE']=ruleId;d['REVISION']=revision
  d['ACTION']=action;d['KIND']=kind;d['ACTOR']=actor;d['FROM']=first;d['UNTIL']=last;d['REFERENCE']=reference
  grants[grantId~c2x]=d
  return 'OK'
::method evidence
  expose grants
  use strict arg grantId,x,kind,actor,at
  if \self~validField(grantId) | \self~validDate(at) then return .nil
  d=grants[grantId~c2x]
  if d==.nil then return .nil
  if d['SUBJECT']\==x~subject | d['ID']\==x~id | d['RULE']\==x~ruleId | d['REVISION']\==x~revision then return .nil
  if d['ACTION']\==x~action | d['KIND']\==kind | d['ACTOR']\==actor then return .nil
  if at<d['FROM'] | at>d['UNTIL'] then return .nil
  return d['REFERENCE']
