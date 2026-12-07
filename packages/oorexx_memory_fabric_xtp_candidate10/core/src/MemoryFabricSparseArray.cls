/* MemoryFabricSparseArray.cls
 * ooRexx Memory Fabric v0.1-dev10
 * memory.fabric.sparse-array/0.1
 *
 * Sparse arbitrary-ordinal logical addressing for Memory-Fabric-backed arrays.
 * Logical distance is deliberately decoupled from physical residency.
 * Multiple read cursors over one logical object may retain independent resident
 * islands; overlapping/adjacent windows coalesce without forcing the gap
 * between distant readers to materialise.
 *
 * Ordinals are canonical positive decimal strings and are never converted to
 * floating point or to an ooRexx Array index.
 */

::class MemoryFabricOrdinal public
::method init
  expose text
  use strict arg candidate
  text=self~canonical(candidate)

::method value
  expose text
  return text

::method string
  expose text
  return text

::method canonical private
  use strict arg candidate
  s=candidate~string~strip
  if s="" then raise syntax 88.900 array("ordinal must not be empty")
  do i=1 to s~length
    ch=s~substr(i,1)
    if pos(ch,"0123456789")=0 then raise syntax 88.900 array("ordinal must contain decimal digits only")
  end
  do while s~length>1 & s~substr(1,1)="0"
    s=s~substr(2)
  end
  if s="0" then raise syntax 88.900 array("Memory Fabric ordinals are one-based")
  return s

::method compare
  expose text
  use strict arg other
  o=self~coerce(other)
  b=o~value
  if text~length<b~length then return -1
  if text~length>b~length then return 1
  do i=1 to text~length
    aDigit=text~substr(i,1)+0
    bDigit=b~substr(i,1)+0
    if aDigit<bDigit then return -1
    if aDigit>bDigit then return 1
  end
  return 0

::method equals
  use strict arg other
  return self~compare(other)=0

::method add
  expose text
  use strict arg other
  b=self~coerce(other)~value
  a=text
  i=a~length
  j=b~length
  carry=0
  answer=""
  do while i>0 | j>0 | carry>0
    da=0
    db=0
    if i>0 then da=a~substr(i,1)+0
    if j>0 then db=b~substr(j,1)+0
    total=da+db+carry
    digit=total//10
    carry=total%10
    answer=digit||answer
    i-=1
    j-=1
  end
  return .MemoryFabricOrdinal~new(answer)

::method addSmall
  use strict arg amount
  amount=amount~string~strip
  if amount="0" then return .MemoryFabricOrdinal~new(self~value)
  return self~add(.MemoryFabricOrdinal~new(amount))

::method subtract
  expose text
  use strict arg other
  o=self~coerce(other)
  if self~compare(o)<0 then raise syntax 88.900 array("ordinal subtraction would be negative")
  a=text
  b=o~value
  i=a~length
  j=b~length
  borrow=0
  answer=""
  do while i>0
    da=(a~substr(i,1)+0)-borrow
    db=0
    if j>0 then db=b~substr(j,1)+0
    if da<db then do
      da+=10
      borrow=1
    end
    else borrow=0
    digit=da-db
    answer=digit||answer
    i-=1
    j-=1
  end
  do while answer~length>1 & answer~substr(1,1)="0"
    answer=answer~substr(2)
  end
  /* zero is valid as a distance even though it is not a valid ordinal. */
  return answer

::method successor
  return self~addSmall(1)

::method predecessor
  if self~value="1" then return .nil
  d=self~subtract(.MemoryFabricOrdinal~new("1"))
  return .MemoryFabricOrdinal~new(d)

::method coerce private
  use strict arg candidate
  if candidate~isA(.MemoryFabricOrdinal) then return candidate
  return .MemoryFabricOrdinal~new(candidate)


::class MemoryFabricLogicalRange public
::method init
  expose first last
  use strict arg firstArg, lastArg
  first=self~ordinal(firstArg)
  last=self~ordinal(lastArg)
  if first~compare(last)>0 then raise syntax 88.900 array("range start is after range end")

::attribute first get
::attribute last get

::method contains
  expose first last
  use strict arg index
  x=self~ordinal(index)
  return first~compare(x)<=0 & last~compare(x)>=0

::method overlapsOrAdjacent
  expose first last
  use strict arg other
  if last~successor~compare(other~first)>=0 then do
    if other~last~successor~compare(first)>=0 then return .true
  end
  return .false

::method merge
  expose first last
  use strict arg other
  if \self~overlapsOrAdjacent(other) then return .nil
  f=first
  l=last
  if other~first~compare(f)<0 then f=other~first
  if other~last~compare(l)>0 then l=other~last
  return .MemoryFabricLogicalRange~new(f,l)

::method itemCountText
  expose first last
  d=last~subtract(first)
  if d="0" then return "1"
  return .MemoryFabricOrdinal~new(d)~addSmall(1)~value

::method ordinal private
  use strict arg x
  if x~isA(.MemoryFabricOrdinal) then return x
  return .MemoryFabricOrdinal~new(x)


::class MemoryFabricResidentExtent public
::method init
  expose logicalRange readers
  use strict arg logicalRange, readers=.nil
  if readers=.nil then readers=.directory~new

::attribute logicalRange get
::method readerCount
  expose readers
  return readers~items
::method hasReader
  expose readers
  use strict arg cursorId
  return readers[cursorId~string]<>.nil
::method addReader
  expose readers
  use strict arg cursorId
  readers[cursorId~string]=.true
  return self
::method readerIds
  expose readers
  return readers~allIndexes


::class MemoryFabricReadCursor public
::method init
  expose cursorId taskId readerId objectId objectEpoch position direction residentRange horizonDistance active
  use strict arg cursorId, taskId, readerId, objectId, objectEpoch, positionArg, windowFirstArg, windowLastArg, horizonDistance=0, direction="FORWARD"
  cursorId=cursorId~string
  taskId=taskId~string
  readerId=readerId~string
  objectId=objectId~string
  objectEpoch=objectEpoch+0
  position=.MemoryFabricOrdinal~new(positionArg)
  residentRange=.MemoryFabricLogicalRange~new(windowFirstArg,windowLastArg)
  if \residentRange~contains(position) then raise syntax 88.900 array("cursor position must lie in resident window")
  direction=direction~string~upper
  if direction<>"FORWARD" & direction<>"BACKWARD" then raise syntax 88.900 array("cursor direction must be FORWARD or BACKWARD")
  horizonDistance=horizonDistance+0
  if horizonDistance<0 then raise syntax 88.900 array("event horizon distance must be non-negative")
  active=.true

::attribute cursorId get
::attribute taskId get
::attribute readerId get
::attribute objectId get
::attribute objectEpoch get
::attribute position get
::attribute direction get
::attribute residentRange get
::attribute horizonDistance get
::attribute active get

::method setHorizonDistance
  expose horizonDistance active
  use strict arg distance
  numeric digits 30
  if \active then return .false
  distance=distance+0
  if distance<0 then return .false
  horizonDistance=distance
  return .true

::method moveTo
  expose position residentRange active
  use strict arg newIndex
  if \active then return .false
  x=.MemoryFabricOrdinal~new(newIndex)
  if \residentRange~contains(x) then return .false
  position=x
  return .true

::method replaceWindow
  expose residentRange position active
  use strict arg newRange
  if \active then return .false
  if \newRange~contains(position) then return .false
  residentRange=newRange
  return .true

::method atEventHorizon
  expose position residentRange horizonDistance direction active
  if \active then return .false
  if horizonDistance=0 then return .false
  h=.MemoryFabricOrdinal~new(horizonDistance)
  if direction="FORWARD" then do
    threshold=position~add(h)
    return threshold~compare(residentRange~last)>=0
  end
  if position~value="1" then return .true
  remaining=position~subtract(residentRange~first)
  /* remaining is a non-negative decimal distance; compare as ordinal only if >0. */
  if remaining="0" then return .true
  return .MemoryFabricOrdinal~new(remaining)~compare(h)<=0

::method close
  expose active
  active=.false
  return .true


::class MemoryFabricAdaptiveHorizonPolicy public
::method recommendDistance
  use strict arg consumptionRateItemsPerSecond, transferLatencyMilliseconds, safetyFactor=1.5, minimumDistance=1, maximumDistance=0
  numeric digits 30
  rate=consumptionRateItemsPerSecond+0
  latency=transferLatencyMilliseconds+0
  safety=safetyFactor+0
  minimum=minimumDistance+0
  maximum=maximumDistance+0
  if rate<0 | latency<0 | safety<=0 | minimum<0 | maximum<0 then raise syntax 88.900 array("invalid adaptive horizon observation")
  /* ceil(rate * latency/1000 * safety), avoiding a zero warning window. */
  raw=rate*latency*safety/1000
  distance=raw~trunc
  if distance<raw then distance+=1
  if distance<minimum then distance=minimum
  if maximum>0 & distance>maximum then distance=maximum
  return distance


::class MemoryFabricHorizonDemand public
::method init
  expose demandId objectId objectEpoch direction requestedRange state firstAccess cursorIds taskIds readerIds
  use strict arg demandId, objectId, objectEpoch, direction, requestedRange, firstAccess
  demandId=demandId~string
  objectId=objectId~string
  objectEpoch=objectEpoch+0
  direction=direction~string~upper
  state="TRIGGERED"
  firstAccess=.MemoryFabricOrdinal~new(firstAccess)
  cursorIds=.directory~new
  taskIds=.directory~new
  readerIds=.directory~new

::attribute demandId get
::attribute objectId get
::attribute objectEpoch get
::attribute direction get
::attribute requestedRange get
::attribute state get
::attribute firstAccess get
::method join
  expose cursorIds taskIds readerIds
  use strict arg cursor
  cursorIds[cursor~cursorId]=.true
  taskIds[cursor~taskId]=.true
  readerIds[cursor~readerId]=.true
  return self
::method cursorIds
  expose cursorIds
  return cursorIds~allIndexes
::method taskIds
  expose taskIds
  return taskIds~allIndexes
::method readerIds
  expose readerIds
  return readerIds~allIndexes
::method participantCount
  expose cursorIds
  return cursorIds~items
::method satisfy
  expose state
  if state="TRIGGERED" then state="SATISFIED"
  return state


::class MemoryFabricSparseArray public
::method init
  expose objectId objectEpoch cursors values horizonProjected projectionGeneration horizonDemands horizonSequence
  use strict arg objectId, objectEpoch=1
  objectId=objectId~string~strip
  objectEpoch=objectEpoch+0
  if objectId="" | objectEpoch<1 then raise syntax 88.900 array("invalid sparse-array identity")
  cursors=.directory~new
  values=.directory~new
  horizonProjected=.false
  projectionGeneration=1
  horizonDemands=.directory~new
  horizonSequence=0

::attribute objectId get
::attribute objectEpoch get

/* Baseline AT is observation-free.  armHorizonProjection() installs an
 * instance-level AT method on this same object. */
::method at
  use strict arg logicalIndex
  return self~fabricBaseAt(logicalIndex)

::method fabricBaseAt private
  expose values
  use strict arg logicalIndex
  key=.MemoryFabricOrdinal~new(logicalIndex)~value
  return values[key]

::method putValue
  expose values
  use strict arg logicalIndex, value
  key=.MemoryFabricOrdinal~new(logicalIndex)~value
  values[key]=value
  return value

::method removeValue
  expose values
  use strict arg logicalIndex
  key=.MemoryFabricOrdinal~new(logicalIndex)~value
  return values~remove(key)

::method armHorizonProjection
  expose horizonProjected projectionGeneration
  if horizonProjected then return projectionGeneration
  self~setMethod("AT", "use strict arg i; v=self~fabricBaseAt(i); self~fabricObserveRead(i); return v")
  horizonProjected=.true
  projectionGeneration+=1
  return projectionGeneration

::method disarmHorizonProjection
  expose horizonProjected projectionGeneration
  if \horizonProjected then return projectionGeneration
  self~unsetMethod("AT")
  horizonProjected=.false
  projectionGeneration+=1
  return projectionGeneration

::attribute horizonProjected get
::attribute projectionGeneration get

::method fabricObserveRead private
  expose cursors horizonDemands horizonSequence objectId objectEpoch
  use strict arg logicalIndex
  access=.MemoryFabricOrdinal~new(logicalIndex)
  do c over cursors~allItems
    if \c~active then iterate
    if \c~residentRange~contains(access) then iterate
    if \self~cursorHorizonCrossedByAccess(c,access) then iterate
    req=self~requestedRangeFor(c)
    if req=.nil then iterate
    key=c~direction||"|"||req~first~value||"|"||req~last~value
    d=horizonDemands[key]
    makeNew=(d=.nil)
    if \makeNew then makeNew=(d~state="SATISFIED")
    if makeNew then do
      horizonSequence+=1
      id=objectId||":"||objectEpoch||":"||horizonSequence
      d=.MemoryFabricHorizonDemand~new(id,objectId,objectEpoch,c~direction,req,access)
      horizonDemands[key]=d
    end
    d~join(c)
  end
  return .true

::method cursorHorizonCrossedByAccess private
  use strict arg cursor, access
  h=cursor~horizonDistance
  if h<=0 then return .false
  r=cursor~residentRange
  if cursor~direction="FORWARD" then do
    offset=.MemoryFabricOrdinal~new(h~string)
    distance=r~last~subtract(r~first)
    if distance="0" then threshold=r~first
    else if .MemoryFabricOrdinal~new(distance)~compare(offset)<0 then threshold=r~first
    else threshold=.MemoryFabricOrdinal~new(r~last~subtract(offset))
    return access~compare(threshold)>=0
  end
  threshold=r~first~addSmall(h)
  if threshold~compare(r~last)>0 then threshold=r~last
  return access~compare(threshold)<=0

::method requestedRangeFor private
  use strict arg cursor
  r=cursor~residentRange
  count=r~itemCountText
  if cursor~direction="FORWARD" then do
    first=r~last~successor
    last=first~addSmall(count)~predecessor
    return .MemoryFabricLogicalRange~new(first,last)
  end
  if r~first~value="1" then return .nil
  previous=r~first~predecessor
  span=.MemoryFabricOrdinal~new(count)
  before=previous~subtract(.MemoryFabricOrdinal~new("1"))
  if before="0" then first=.MemoryFabricOrdinal~new("1")
  else if .MemoryFabricOrdinal~new(before)~compare(span)<0 then first=.MemoryFabricOrdinal~new("1")
  else first=.MemoryFabricOrdinal~new(previous~subtract(span))~successor
  return .MemoryFabricLogicalRange~new(first,previous)

::method horizonDemands
  expose horizonDemands
  answer=.array~new
  do d over horizonDemands~allItems
    answer~append(d)
  end
  return answer

::method activeHorizonDemands
  expose horizonDemands
  answer=.array~new
  do d over horizonDemands~allItems
    if d~state="TRIGGERED" then answer~append(d)
  end
  return answer

::method satisfyHorizonDemand
  expose horizonDemands
  use strict arg demandId
  do d over horizonDemands~allItems
    if d~demandId=demandId~string then do
      d~satisfy
      return .true
    end
  end
  return .false

::method openCursor
  expose objectId objectEpoch cursors
  use strict arg cursorId, taskId, readerId, position, windowFirst, windowLast, horizonDistance=0, direction="FORWARD"
  key=cursorId~string
  if cursors[key]<>.nil then return .nil
  c=.MemoryFabricReadCursor~new(key,taskId,readerId,objectId,objectEpoch,position,windowFirst,windowLast,horizonDistance,direction)
  cursors[key]=c
  return c

::method cursor
  expose cursors
  use strict arg cursorId
  return cursors[cursorId~string]

/* Adapt one cursor's event horizon from observed consumption and acquisition
 * latency.  Policy changes trigger position only; Memory Fabric remains the
 * movement authority and Instrumentation remains the observation/history owner. */
::method adaptCursorHorizon
  expose cursors
  use strict arg cursorId, consumptionRateItemsPerSecond, transferLatencyMilliseconds, safetyFactor=1.5, minimumDistance=1, maximumDistance=0
  c=cursors[cursorId~string]
  if c=.nil then return .nil
  p=.MemoryFabricAdaptiveHorizonPolicy~new
  d=p~recommendDistance(consumptionRateItemsPerSecond,transferLatencyMilliseconds,safetyFactor,minimumDistance,maximumDistance)
  if \c~setHorizonDistance(d) then return .nil
  return d

::method cursorHorizonThreshold
  expose cursors
  use strict arg cursorId
  c=cursors[cursorId~string]
  if c=.nil then return .nil
  h=c~horizonDistance
  if h<=0 then return .nil
  r=c~residentRange
  if c~direction="FORWARD" then do
    offset=.MemoryFabricOrdinal~new(h~string)
    distance=r~last~subtract(r~first)
    if distance="0" then return r~first
    if .MemoryFabricOrdinal~new(distance)~compare(offset)<0 then return r~first
    return .MemoryFabricOrdinal~new(r~last~subtract(offset))
  end
  threshold=r~first~addSmall(h)
  if threshold~compare(r~last)>0 then threshold=r~last
  return threshold

::method closeCursor
  expose cursors
  use strict arg cursorId
  c=cursors[cursorId~string]
  if c=.nil then return .false
  c~close
  cursors~remove(cursorId~string)
  return .true

::method activeCursorCount
  expose cursors
  return cursors~items

::method stateAt
  use strict arg logicalIndex
  x=.MemoryFabricOrdinal~new(logicalIndex)
  do e over self~residentExtents
    if e~logicalRange~contains(x) then return "RESIDENT"
  end
  return "REFERENCE_ONLY"

::method residentExtents
  expose cursors
  /* Number of active cursors is expected to be small compared with the logical
   * object.  Sort windows by exact decimal ordinal, then merge only overlapping
   * or adjacent windows.  No representation is created for gaps. */
  windows=.array~new
  do c over cursors~allItems
    if c~active then windows~append(c)
  end
  sorted=.array~new
  do c over windows
    inserted=.false
    if sorted~items=0 then sorted~append(c)
    else do
      do i=1 to sorted~items
        if c~residentRange~first~compare(sorted[i]~residentRange~first)<0 then do
          tmp=.array~new
          do j=1 to i-1; tmp~append(sorted[j]); end
          tmp~append(c)
          do j=i to sorted~items; tmp~append(sorted[j]); end
          sorted=tmp
          inserted=.true
          leave
        end
      end
      if \inserted then sorted~append(c)
    end
  end

  answer=.array~new
  do c over sorted
    r=c~residentRange
    if answer~items=0 then do
      e=.MemoryFabricResidentExtent~new(.MemoryFabricLogicalRange~new(r~first,r~last))
      e~addReader(c~cursorId)
      answer~append(e)
      iterate
    end
    current=answer[answer~items]
    merged=current~logicalRange~merge(r)
    if merged=.nil then do
      e=.MemoryFabricResidentExtent~new(.MemoryFabricLogicalRange~new(r~first,r~last))
      e~addReader(c~cursorId)
      answer~append(e)
    end
    else do
      readers=current~readerIds
      replacement=.MemoryFabricResidentExtent~new(merged)
      do id over readers; replacement~addReader(id); end
      replacement~addReader(c~cursorId)
      answer[answer~items]=replacement
    end
  end
  return answer

::method residentLogicalItemsText
  total="0"
  do e over self~residentExtents
    n=e~logicalRange~itemCountText
    if total="0" then total=n
    else total=.MemoryFabricOrdinal~new(total)~add(.MemoryFabricOrdinal~new(n))~value
  end
  return total

::method eventHorizonCursors
  expose cursors
  answer=.array~new
  do c over cursors~allItems
    if c~atEventHorizon then answer~append(c)
  end
  return answer

::method extendForwardWindow
  expose cursors
  use strict arg cursorId, itemCount
  c=cursors[cursorId~string]
  if c=.nil | \c~active | c~direction<>"FORWARD" then return .nil
  itemCount=itemCount+0
  if itemCount<1 then return .nil
  old=c~residentRange
  newLast=old~last~addSmall(itemCount)
  newRange=.MemoryFabricLogicalRange~new(old~first,newLast)
  if \c~replaceWindow(newRange) then return .nil
  return newRange

::method moveCursorTo
  expose cursors
  use strict arg cursorId, index
  c=cursors[cursorId~string]
  if c=.nil then return .false
  return c~moveTo(index)
