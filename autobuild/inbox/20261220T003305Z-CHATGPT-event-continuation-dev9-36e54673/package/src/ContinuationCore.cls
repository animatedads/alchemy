/* Alchemy Event Continuation 0.1-dev9.
   ooRexx domain: durable edge detection, leased delivery, receipt and completion.
   No browser, HTTP, process or storage-provider policy in these objects. */

::class ContinuationBuild public
::constant API 'alchemy.event.continuation/0.1'
::constant RELEASE '0.1-dev9'

::class ContinuationClock public
::method now class
  /* Subtract a fixed base-day origin to keep the second counter within
     default NUMERIC DIGITS 9 for the prototype's operating horizon.
     Absolute B-days * 86400 would round away lease-second precision. */
  return (date('B') - 738000) * 86400 + time('S')

::class ContinuationWatch public
::attribute watchId get
::attribute testName get
::attribute path get
::attribute target get
::attribute message get
::attribute threshold get
::attribute fireBudget get
::attribute expiresAt get
::attribute actionClass get

::method init
  expose watchId testName path target message threshold observed initialized fireBudget expiresAt actionClass
  use strict arg watchId, testName, path, target, message, threshold=0, fireBudget=0, expiresAt=0, actionClass='NOTIFY'
  actionClass=actionClass~upper
  testName=testName~upper
  if watchId='' | target='' | path='' | message='' then -
    raise syntax 93.900 array('Watch requires id, path, target and message')
  if \self~safe(watchId) | \self~safe(path) | \self~safe(target) | \self~safe(message) then -
    raise syntax 93.900 array('Watch contains newline, tab or NUL')
  if pos('|',watchId)>0 then raise syntax 93.900 array('Watch ID contains journal delimiter')
  if \datatype(threshold,'W') then raise syntax 93.900 array('Threshold must be an integer')
  if threshold<0 then raise syntax 93.900 array('Threshold must be nonnegative')
  if \datatype(fireBudget,'W') then raise syntax 93.900 array('Fire budget must be an integer')
  if fireBudget<0 then raise syntax 93.900 array('Fire budget must be nonnegative')
  if \datatype(expiresAt,'W') then raise syntax 93.900 array('Expiry must be an integer')
  if expiresAt<0 then raise syntax 93.900 array('Expiry must be nonnegative')
  if actionClass<>'NOTIFY' then raise syntax 93.900 array('Only NOTIFY is admitted by the prototype')
  observed=.false
  initialized=.false

::method safe
  use strict arg value
  return pos('00'x,value)=0 & pos('0A'x,value)=0 & pos('0D'x,value)=0 & pos('09'x,value)=0

::method condition
  use strict arg predicates=.nil
  if predicates==.nil then predicates=.ContinuationPredicateRegistry~new
  return predicates~evaluate(self)

/* Predicate registration separates the Watch model from the concrete test.
   Additional provider instances must be injected again on restart. */
/* Persist the FALSE re-arm edge.  E|... is the durable TRUE edge.
   Replaying those records, not inspecting an old 'seen' flag, recovers the
   correct state if the daemon restarts between absence and re-appearance. */
::method sample
  expose watchId observed initialized
  use strict arg store,predicates=.nil,now=.nil
  if now==.nil then now=.ContinuationClock~now
  if \store~allowed(self,now) then return .nil
  current=self~condition(predicates)
  if \initialized then do
    initialized=.true
    observed=store~latched(watchId)
  end
  if \current then do
    if observed then do
      store~rearm(watchId)
      observed=.false
    end
    return .nil
  end
  if observed then return .nil
  ev=store~enqueue(self,now)
  observed=.true
  return ev


::class ContinuationPredicateRegistry public
::method init
  expose providers
  providers=.directory~new
  p=.ContinuationFilePredicate~new
  self~register('FILE_EXISTS',p)
  self~register('FILE_ABSENT',p)
  self~register('FILE_SIZE_GE',p)

::method register
  expose providers
  use strict arg testName, provider
  if testName='' | provider==.nil then return .false
  if \provider~hasMethod('EVALUATE') then return .false
  providers[testName~upper]=provider
  return .true

::method supports
  expose providers
  use strict arg testName
  return providers~hasIndex(testName~upper)

::method evaluate
  expose providers
  use strict arg watch
  name=watch~testName
  if \self~supports(name) then raise syntax 93.900 array('Unknown predicate provider: '||name)
  return providers[name]~evaluate(watch)

::class ContinuationFilePredicate public
::method evaluate
  use strict arg watch
  testName=watch~testName
  path=watch~path
  threshold=watch~threshold
  exists=(stream(path,'C','QUERY EXISTS')<>'')
  select
    when testName='FILE_EXISTS' then return exists
    when testName='FILE_ABSENT' then return \exists
    when testName='FILE_SIZE_GE' then do
      if \exists then return .false
      call stream path,'C','OPEN READ'
      count=chars(path)
      call stream path,'C','CLOSE'
      return count>=threshold
    end
  end
  return .false

::class ContinuationEvent public
::attribute eventId get
::attribute watchId get
::attribute target get
::attribute message get
::attribute received get
::attribute receiptOwner get
::attribute attempts get
::attribute dead get
::attribute completed get
::attribute leaseOwner get
::attribute leaseUntil get
::attribute publicationRef get
::attribute mailboxRead get
::attribute occurredAt get

::method init
  expose eventId watchId target message received receiptOwner completed leaseOwner leaseUntil attempts dead publicationRef mailboxRead occurredAt
  use strict arg eventId, watchId, target, message, occurredAt=0
  attempts=0
  publicationRef=''
  mailboxRead=.false
  dead=.false
  received=.false
  receiptOwner=''
  completed=.false
  leaseOwner=''
  leaseUntil=0

::method setLease
  expose leaseOwner leaseUntil attempts received receiptOwner
  use strict arg owner, until
  received=.false
  receiptOwner=''
  leaseOwner=owner
  leaseUntil=until+0
  attempts+=1

::method markPublished
  expose publicationRef
  use strict arg ref
  publicationRef=ref

::method markMailboxRead
  expose mailboxRead
  mailboxRead=.true

::method deliverable
  expose leaseOwner leaseUntil completed dead publicationRef
  use strict arg now
  return publicationRef<>'' & \dead & \completed & (leaseOwner='' | now>=leaseUntil)

::method owned
  expose leaseOwner leaseUntil completed
  use strict arg owner, now
  return \completed & leaseOwner==owner & now<leaseUntil

::method markReceived
  expose received receiptOwner
  use strict arg owner
  received=.true
  receiptOwner=owner

::method markCompleted
  expose completed
  completed=.true

::method markDead
  expose dead
  dead=.true

/* Stable byte representation for hashing. Fields are hex encoded to preserve
   exact bytes and delimiters. Legacy records have occurredAt=0 (unknown). */
::method evidenceBytes
  expose eventId watchId target message occurredAt
  return 'EVC1|'||c2x(watchId)~lower||'|'||c2x(eventId)~lower||'|'||c2x(target)~lower||'|'||c2x(message)~lower||'|'||occurredAt

::method nudge
  expose watchId
  return 'The event you registered a request for '||watchId||' has occurred, check Rasen Falcon MCP'

::method wire
  expose eventId target
  return eventId||'09'x||target||'09'x||self~nudge

::class ContinuationStore public
::attribute journalPath get

::method init
  expose journalPath events order latches sequence registered watchOrder maxAttempts counts
  use strict arg journalPath,maxAttempts=3
  if \datatype(maxAttempts,'W') | maxAttempts<1 then raise syntax 93.900 array('maxAttempts must be >=1')
  maxAttempts=maxAttempts
  events=.directory~new
  order=.array~new
  latches=.directory~new
  counts=.directory~new
  sequence=1
  registered=.directory~new
  watchOrder=.array~new
  self~replay

::method replay
  expose journalPath events order latches sequence registered watchOrder counts
  if stream(journalPath,'C','QUERY EXISTS')='' then return
  call stream journalPath,'C','OPEN READ'
  do while lines(journalPath)>0
    line=linein(journalPath)
    parse var line type '|' eventId '|' rest
    select
      when type='W' then do
        parse var rest testName '|' filePath '|' target '|' message '|' threshold
        if registered~hasIndex(eventId) then iterate
        watch=.ContinuationWatch~new(eventId,testName,filePath,target,message,threshold)
        registered[eventId]=watch
        watchOrder~append(eventId)
        latches[eventId]=.false
        counts[eventId]=0
      end
      when type='W2' then do
        parse var rest encodedTest '|' encodedPath '|' encodedTarget '|' encodedMessage '|' threshold
        if registered~hasIndex(eventId) then iterate
        watch=.ContinuationWatch~new(eventId,x2c(encodedTest),x2c(encodedPath),x2c(encodedTarget),x2c(encodedMessage),threshold)
        registered[eventId]=watch
        watchOrder~append(eventId)
        latches[eventId]=.false
        counts[eventId]=0
      end
      when type='W3' then do
        parse var rest encodedTest '|' encodedPath '|' encodedTarget '|' encodedMessage '|' threshold '|' fireBudget '|' expiresAt '|' actionClass
        if registered~hasIndex(eventId) then iterate
        watch=.ContinuationWatch~new(eventId,x2c(encodedTest),x2c(encodedPath),x2c(encodedTarget),x2c(encodedMessage),threshold,fireBudget,expiresAt,actionClass)
        registered[eventId]=watch
        watchOrder~append(eventId)
        latches[eventId]=.false
        counts[eventId]=0
      end
      when type='E3' then do
        parse var rest encodedWatch '|' encodedTarget '|' encodedMessage '|' occurredAt
        if events~hasIndex(eventId) then iterate
        ev=.ContinuationEvent~new(eventId,x2c(encodedWatch),x2c(encodedTarget),x2c(encodedMessage),occurredAt)
        events[eventId]=ev
        order~append(eventId)
        latches[ev~watchId]=.true
        counts[ev~watchId]=counts[ev~watchId]+1
        seqPart=eventId~substr(4)
        if datatype(seqPart,'W') then sequence=max(sequence,seqPart+1)
      end
      when type='E2' then do
        parse var rest encodedWatch '|' encodedTarget '|' encodedMessage
        if events~hasIndex(eventId) then iterate
        ev=.ContinuationEvent~new(eventId,x2c(encodedWatch),x2c(encodedTarget),x2c(encodedMessage))
        events[eventId]=ev
        order~append(eventId)
        latches[ev~watchId]=.true
        counts[ev~watchId]=counts[ev~watchId]+1
        seqPart=eventId~substr(4)
        if datatype(seqPart,'W') then sequence=max(sequence,seqPart+1)
      end
      when type='E' then do
        parse var rest watchId '|' target '|' message
        if events~hasIndex(eventId) then iterate
        ev=.ContinuationEvent~new(eventId,watchId,target,message)
        events[eventId]=ev
        order~append(eventId)
        latches[watchId]=.true
        if \counts~hasIndex(watchId) then counts[watchId]=0
        counts[watchId]=counts[watchId]+1
        seqPart=eventId~substr(4)
        if datatype(seqPart,'W') then sequence=max(sequence,seqPart+1)
      end
      when type='S' then do
        if registered~hasIndex(eventId) then latches[eventId]=.false
      end
      when type='K' then do
        parse var rest owner '|' until
        if events~hasIndex(eventId) then events[eventId]~setLease(owner,until)
      end
      when type='P' then do
        if events~hasIndex(eventId) then events[eventId]~markPublished(x2c(rest))
      end
      when type='M' then do
        if events~hasIndex(eventId) then do
          ev=events[eventId]
          if ev~publicationRef<>'' & ev~publicationRef==x2c(rest) then ev~markMailboxRead
        end
      end
      when type='R' then do
        if events~hasIndex(eventId) then events[eventId]~markReceived(rest)
      end
      when type='C' then do
        if events~hasIndex(eventId) then events[eventId]~markCompleted
      end
      when type='D' then do
        if events~hasIndex(eventId) then events[eventId]~markDead
      end
    end
  end
  call stream journalPath,'C','CLOSE'

::method appendRecord
  expose journalPath
  use strict arg record
  call stream journalPath,'C','OPEN WRITE APPEND'
  call lineout journalPath,record
  call stream journalPath,'C','CLOSE'

::method registeredWatches guarded
  expose registered watchOrder
  out=.array~new
  do id over watchOrder
    out~append(registered[id])
  end
  return out

::method registerWatch guarded
  expose registered watchOrder latches counts
  use strict arg watch
  id=watch~watchId
  if registered~hasIndex(id) then return .false
  self~appendRecord('W3|'||id||'|'||c2x(watch~testName)||'|'||c2x(watch~path)||'|'||c2x(watch~target)||'|'||c2x(watch~message)||'|'||watch~threshold||'|'||watch~fireBudget||'|'||watch~expiresAt||'|'||watch~actionClass)
  registered[id]=watch
  watchOrder~append(id)
  latches[id]=.false
  counts[id]=0
  return .true

::method hasWatch guarded
  expose registered
  use strict arg watchId
  return registered~hasIndex(watchId)

::method latched guarded
  expose latches
  use strict arg watchId
  if latches~hasIndex(watchId) then return latches[watchId]
  return .false

::method fireCount guarded
  expose counts
  use strict arg watchId
  if counts~hasIndex(watchId) then return counts[watchId]
  return 0

::method allowed guarded
  expose counts registered
  use strict arg watch,now
  id=watch~watchId
  if \registered~hasIndex(id) then return .false
  if watch~expiresAt>0 & now>=watch~expiresAt then return .false
  if watch~fireBudget>0 & counts[id]>=watch~fireBudget then return .false
  return .true

::method rearm guarded
  expose registered latches
  use strict arg watchId
  if \registered~hasIndex(watchId) then return .false
  if \latches[watchId] then return .false
  self~appendRecord('S|'||watchId||'|0')
  latches[watchId]=.false
  return .true

::method enqueue guarded
  expose events order latches sequence registered counts
  use strict arg watch,now=.nil
  if now==.nil then now=.ContinuationClock~now
  if \registered~hasIndex(watch~watchId) then -
    raise syntax 93.900 array('Cannot enqueue an unregistered watch')
  if \self~allowed(watch,now) then -
    raise syntax 93.900 array('Fire budget exhausted or watch expired')
  id='EV-'||right(sequence,8,'0')
  ev=.ContinuationEvent~new(id,watch~watchId,watch~target,watch~message,now)
  /* Append first. Do not expose an event that is not in the journal. */
  self~appendRecord('E3|'||id||'|'||c2x(watch~watchId)||'|'||c2x(watch~target)||'|'||c2x(watch~message)||'|'||now)
  sequence+=1
  events[id]=ev
  order~append(id)
  latches[watch~watchId]=.true
  counts[watch~watchId]=counts[watch~watchId]+1
  return ev

/* A durable local outbox is not a Rasen Falcon message. The caller must
   provide an authenticated sink adapter and store its returned receipt before
   any browser nudge can be leased. This demo sink uses local-only IDs. */
::method unpublished guarded
  expose events order
  out=.array~new
  do id over order
    ev=events[id]
    if ev~publicationRef=='' & \ev~dead then out~append(ev)
  end
  return out

::method publishResult guarded
  expose events
  use strict arg eventId,reference
  if \events~hasIndex(eventId) then return .false
  if reference='' | pos('|',reference)>0 | pos('0A'x,reference)>0 | pos('0D'x,reference)>0 | pos('09'x,reference)>0 then return .false
  ev=events[eventId]
  if ev~publicationRef<>'' then return ev~publicationRef==reference
  /* Append-before-expose. This only records a provider's receipt: it does
     not create or authorise a real mailbox message. */
  self~appendRecord('P|'||eventId||'|'||c2x(reference))
  ev~markPublished(reference)
  return .true

::method markMailboxRead guarded
  expose events
  use strict arg eventId,owner,now,reference
  if \events~hasIndex(eventId) then return .false
  ev=events[eventId]
  if ev~publicationRef=='' | ev~publicationRef<>reference then return .false
  if \ev~owned(owner,now) | ev~receiptOwner<>owner then return .false
  if ev~mailboxRead then return .true
  self~appendRecord('M|'||eventId||'|'||c2x(reference))
  ev~markMailboxRead
  return .true

::method pending guarded
  expose events order maxAttempts
  use strict arg now=.nil
  if now==.nil then now=.ContinuationClock~now
  do id over order
    ev=events[id]
    if ev~deliverable(now) then do
      if ev~attempts>=maxAttempts then do
        self~appendRecord('D|'||id||'|RETRY_EXHAUSTED')
        ev~markDead
        iterate
      end
      return ev
    end
  end
  return .nil

::method eventById guarded
  expose events
  use strict arg id
  if events~hasIndex(id) then return events[id]
  return .nil

::method deadLetters guarded
  expose events order
  out=.array~new
  do id over order
    if events[id]~dead then out~append(events[id])
  end
  return out

::method claim guarded
  expose events maxAttempts
  use strict arg eventId,owner,now,seconds=45
  if \events~hasIndex(eventId) then return .false
  if owner='' | pos('|',owner)>0 | pos('0A'x,owner)>0 | pos('09'x,owner)>0 then return .false
  if \datatype(seconds,'W') then return .false
  if seconds<1 | seconds>300 then return .false
  ev=events[eventId]
  if ev~completed | ev~dead | ev~publicationRef=='' then return .false
  /* An exact repeat by the current lease owner is idempotent. It must not
     increment the retry budget or extend a lease indefinitely. */
  if \ev~deliverable(now) then return ev~leaseOwner==owner
  /* A direct claim by event ID may not bypass the bounded pending queue. */
  if ev~attempts>=maxAttempts then do
    self~appendRecord('D|'||eventId||'|RETRY_EXHAUSTED')
    ev~markDead
    return .false
  end
  until=now+seconds
  self~appendRecord('K|'||eventId||'|'||owner||'|'||until)
  ev~setLease(owner,until)
  return .true

::method receive guarded
  expose events
  use strict arg eventId,owner,now
  if \events~hasIndex(eventId) then return .false
  ev=events[eventId]
  if \ev~owned(owner,now) then return .false
  if ev~receiptOwner<>owner then do
    self~appendRecord('R|'||eventId||'|'||owner)
    ev~markReceived(owner)
  end
  return .true

::method complete guarded
  expose events
  use strict arg eventId,owner,now
  if \events~hasIndex(eventId) then return .false
  ev=events[eventId]
  if ev~completed then return ev~leaseOwner==owner
  if \ev~owned(owner,now) | ev~receiptOwner<>owner | \ev~mailboxRead then return .false
  self~appendRecord('C|'||eventId||'|1')
  ev~markCompleted
  return .true

/* Explicit local-only result publisher; never call this a Rasen receipt. */
::class ContinuationDemoResultSink public
::method publish
  use strict arg event
  return 'demo:'||event~eventId

::class ContinuationCoordinator public
::attribute store get

::method init
  expose store watches eventSource predicates resultSink
  use strict arg journalPath,eventSource=.nil,predicates=.nil,resultSink=.nil
  resultSink=resultSink
  eventSource=eventSource
  if predicates==.nil then predicates=.ContinuationPredicateRegistry~new
  else predicates=predicates
  store=.ContinuationStore~new(journalPath)
  watches=store~registeredWatches

::method addWatch guarded
  expose watches store predicates
  use strict arg watch
  if \predicates~supports(watch~testName) then raise syntax 93.900 array('Predicate not registered: '||watch~testName)
  if store~registerWatch(watch) then watches~append(watch)
  return self

::method hasWatch
  expose store
  use strict arg id
  return store~hasWatch(id)

::method flushResults guarded
  expose store resultSink eventSource
  if resultSink==.nil then return 0
  count=0
  do ev over store~unpublished
    ref=resultSink~publish(ev)
    if ref<>'' then do
      if \store~publishResult(ev~eventId,ref) then -
        raise syntax 93.900 array('Result sink receipt rejected')
      count+=1
      if eventSource<>.nil then eventSource~emit('CONTINUATION.FIRED',ev~wire)
    end
  end
  return count

::method markRead
  expose store
  use strict arg eventId,owner,now=.nil,reference=.nil
  if now==.nil then now=.ContinuationClock~now
  if reference==.nil then do
    ev=store~eventById(eventId)
    if ev==.nil then return .false
    reference=ev~publicationRef
  end
  return store~markMailboxRead(eventId,owner,now,reference)

::method tick guarded
  expose watches store predicates
  use strict arg now=.nil
  if now==.nil then now=.ContinuationClock~now
  results=.array~new
  do watch over watches
    ev=watch~sample(store,predicates,now)
    if ev<>.nil then do
      results~append(ev)
    end
  end
  published=self~flushResults
  return results

::method next
  expose store
  use strict arg now=.nil
  if now==.nil then now=.ContinuationClock~now
  return store~pending(now)

::method claim
  expose store
  use strict arg eventId,owner,now=.nil,seconds=45
  if now==.nil then now=.ContinuationClock~now
  return store~claim(eventId,owner,now,seconds)

::method receive
  expose store
  use strict arg eventId,owner,now=.nil
  if now==.nil then now=.ContinuationClock~now
  return store~receive(eventId,owner,now)

::method complete
  expose store
  use strict arg eventId,owner,now=.nil
  if now==.nil then now=.ContinuationClock~now
  return store~complete(eventId,owner,now)

::method run unguarded
  do forever
    ignored=self~tick
    call SysSleep 1
  end
