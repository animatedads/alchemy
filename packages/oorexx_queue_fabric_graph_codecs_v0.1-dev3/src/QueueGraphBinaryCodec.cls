/* Architecture Tom Dyer; implementation ChatGPT.
 * QGRAPH2 binary representation of the existing QGRAPH1 graph grammar.
 * Direct binary traversal and three-pass restoration; same wire grammar, registry and journal. */
::class QueueGraphBinaryCodec public
::constant MAX_BYTES 8388608
::constant MAX_TEXT 20000000
::constant MAX_NODES 65536
::constant MAX_ITEMS 262144
::attribute typeRegistry get
::method init
  expose legacy typeRegistry
  use strict arg typeRegistry=.nil
  legacy=.QueueGraphPayloadCodec~new(typeRegistry)
  typeRegistry=legacy~typeRegistry
::method canEncode
  use strict arg object
  signal on syntax name rejected
  ignore=self~encode(object)
  return .true
rejected:
  return .false
::method encode
  expose legacy
  use strict arg object
  return .QueueGraphDirectEncoder~new(self~MAX_BYTES,self~MAX_NODES,self~MAX_ITEMS)~encode(object)
::method decode
  expose typeRegistry
  use strict arg bytes
  return .QueueGraphDirectDecoder~new(typeRegistry,self~MAX_BYTES,self~MAX_NODES,self~MAX_ITEMS)~decode(bytes)
::method pack
  numeric digits 20
  use strict arg text
  if \text~isA(.String) then raise syntax 88.900 array('QGRAPH1 string required')
  if text~length>self~MAX_TEXT then raise syntax 88.900 array('QGRAPH1 too large')
  lines=.QueueRecordCodec~split(text,'0a'x)
  if lines[1]~left(8)\=='QGRAPH1|' then raise syntax 88.900 array('QGRAPH1 required')
  n=lines~items-1
  if n>self~MAX_NODES then raise syntax 88.900 array('Graph node limit')
  writer=.QueueGraphBinaryWriter~new(self~MAX_BYTES)
  writer~put('QGRAPH2')
  writer~number(n)
  self~writeToken(writer,lines[1]~substr(9),n)
  seen=.table~new; items=0
  do i=2 to lines~items
    fields=.QueueRecordCodec~split(lines[i],'|')
    if fields~items\=5 then raise syntax 88.900 array('Invalid graph node')
    if fields[1]\=='NODE' then raise syntax 88.900 array('Invalid graph node')
    id=self~nodeId(fields[2],n)
    if seen~hasIndex(id) then raise syntax 88.900 array('Duplicate node')
    seen[id]=.true
    writer~number(id); kind=fields[3]; writer~put(kind)
    select
      when kind=='A' | kind=='T' then do
        if kind=='A' then do
          if fields[4]\=='' then raise syntax 88.900 array('Invalid array type')
        end
        else do
          type=self~hexBytes(fields[4])
          if type\=='Table' & type\=='IdentityTable' & type\=='Directory' then raise syntax 88.900 array('Invalid map type')
          writer~bytes(type)
        end
        entries=.array~new
        if fields[5]\=='' then entries=.QueueRecordCodec~split(fields[5],',')
        items+=entries~items
        if items>self~MAX_ITEMS then raise syntax 88.900 array('Graph item limit')
        writer~number(entries~items)
        do entry over entries
          if kind=='A' then self~writeToken(writer,entry,n)
          else do
            pair=.QueueRecordCodec~split(entry,'=')
            if pair~items\=2 then raise syntax 88.900 array('Invalid map entry')
            self~writeToken(writer,pair[1],n)
            self~writeToken(writer,pair[2],n)
          end
        end
      end
      when kind=='P' then do
        type=self~hexBytes(fields[4])
        if type=='' | type~length>4096 then raise syntax 88.900 array('Invalid persistent type')
        writer~bytes(type)
        self~writeToken(writer,fields[5],n)
      end
      otherwise raise syntax 88.900 array('Invalid graph kind')
    end
  end
  return writer~finish
::method unpack
  numeric digits 20
  use strict arg bytes
  if \bytes~isA(.String) then raise syntax 88.900 array('QGRAPH2 string required')
  if bytes~length>self~MAX_BYTES then raise syntax 88.900 array('QGRAPH2 too large')
  reader=.QueueGraphBinaryReader~new(bytes)
  if reader~take(7)\=='QGRAPH2' then raise syntax 88.900 array('QGRAPH2 required')
  n=reader~number
  if n>self~MAX_NODES | n>reader~remaining%5 then raise syntax 88.900 array('Graph node limit')
  out=.QueueGraphBinaryWriter~new(self~MAX_TEXT)
  out~put('QGRAPH1|'||self~readToken(reader,n))
  seen=.table~new; items=0
  do i=1 to n
    id=reader~number
    if id<1 | id>n then raise syntax 88.900 array('Invalid node id')
    if seen~hasIndex(id) then raise syntax 88.900 array('Duplicate node')
    seen[id]=.true
    kind=reader~take(1)
    out~put('0a'x||'NODE|'||id||'|'||kind||'|')
    select
      when kind=='A' | kind=='T' then do
        if kind=='T' then do
          type=reader~bytes
          if type\=='Table' & type\=='IdentityTable' & type\=='Directory' then raise syntax 88.900 array('Invalid map type')
          out~put(c2x(type))
        end
        out~put('|')
        count=reader~number; items+=count
        if items>self~MAX_ITEMS | count>reader~remaining then raise syntax 88.900 array('Graph item limit')
        if kind=='T' then if count>reader~remaining%2 then raise syntax 88.900 array('Truncated map')
        do j=1 to count
          if j>1 then out~put(',')
          out~put(self~readToken(reader,n))
          if kind=='T' then out~put('='||self~readToken(reader,n))
        end
      end
      when kind=='P' then do
        type=reader~bytes
        if type=='' | type~length>4096 then raise syntax 88.900 array('Invalid persistent type')
        out~put(c2x(type)||'|'||self~readToken(reader,n))
      end
      otherwise raise syntax 88.900 array('Invalid graph kind')
    end
  end
  if reader~remaining\=0 then raise syntax 88.900 array('Trailing graph bytes')
  return out~finish
::method nodeId private
  numeric digits 20
  use strict arg id,n
  if id=='' | id~length>6 | verify(id,'0123456789')\=0 then raise syntax 88.900 array('Invalid node reference')
  if id<1 | id>n | id\==(id+0) then raise syntax 88.900 array('Invalid node reference')
  return id+0
::method hexBytes private
  use strict arg hex
  if hex~length//2\=0 | verify(hex,'0123456789ABCDEF')\=0 then raise syntax 88.900 array('Invalid graph hex')
  return x2c(hex)
::method writeToken private
  use strict arg writer,token,n
  if token=='N' then do; writer~put('N'); return; end
  kind=token~left(1); writer~put(kind)
  select
    when kind=='S' then writer~bytes(self~hexBytes(token~substr(2)))
    when kind=='R' then writer~number(self~nodeId(token~substr(2),n))
    otherwise raise syntax 88.900 array('Invalid graph token')
  end
::method readToken private
  use strict arg reader,n
  kind=reader~take(1)
  select
    when kind=='N' then return 'N'
    when kind=='S' then return 'S'||c2x(reader~bytes)
    when kind=='R' then do
      id=reader~number
      if id<1 | id>n then raise syntax 88.900 array('Invalid node reference')
      return 'R'||id
    end
    otherwise raise syntax 88.900 array('Invalid graph token')
  end
::class QueueGraphBinaryWriter
::method init
  expose buffer limit
  use strict arg limit
  buffer=.mutablebuffer~new('')
::method put
  expose buffer limit
  use strict arg bytes
  if buffer~length+bytes~length>limit then raise syntax 88.900 array('Graph byte limit')
  buffer~append(bytes)
::method number
  use strict arg n
  self~put(d2c(n,4))
::method bytes
  use strict arg bytes
  self~number(bytes~length); self~put(bytes)
::method finish
  expose buffer
  return buffer~string
::class QueueGraphBinaryReader
::method init
  expose buffer offset
  use strict arg buffer
  offset=1
::method remaining
  expose buffer offset
  return buffer~length-offset+1
::method take
  expose buffer offset
  numeric digits 20
  use strict arg count
  if count<0 | count>self~remaining then raise syntax 88.900 array('Truncated graph')
  if count=0 then return ''
  bytes=buffer~substr(offset,count); offset+=count
  return bytes
::method number
  numeric digits 20
  return c2d(self~take(4))
::method bytes
  return self~take(self~number)

/* Direct graph traversal. Node IDs allocated on first encounter, nodes emitted
 * postorder, exactly as QueueGraphPayloadCodec. Charge each byte once before
 * appending; the state of a persistent object is visited only once. */
::class QueueGraphDirectEncoder
::method init
  expose limit nodeLimit itemLimit ids nodes used items
  use strict arg limit,nodeLimit,itemLimit
  ids=.identitytable~new
  nodes=.QueueGraphBinaryWriter~new(limit)
  used=11; items=0
::method charge private
  expose used limit
  use strict arg n
  if n>limit-used then raise syntax 88.900 array('Graph byte limit')
  used+=n
::method countItems private
  expose items itemLimit
  use strict arg n
  if n>itemLimit-items then raise syntax 88.900 array('Graph item limit')
  items+=n
::method encode
  expose ids nodes
  use strict arg object
  root=self~token(object)
  return 'QGRAPH2'||d2c(ids~items,4)||root||nodes~finish
::method token private
  expose ids nodes nodeLimit limit
  use strict arg value
  if value==.nil then do
    self~charge(1)
    return 'N'
  end
  if value~class==.String then do
    self~charge(5+value~length)
    return 'S'||d2c(value~length,4)||value
  end
  self~charge(5)
  id=ids~at(value)
  if id\==.nil then return 'R'||d2c(id,4)
  id=ids~items+1
  if id>nodeLimit then raise syntax 88.900 array('Graph node limit')
  ids~put(id,value)
  self~charge(5)
  kind=value~class~id
  select
    when kind=='Array' then do
      count=value~items
      self~countItems(count); self~charge(4)
      body=.QueueGraphBinaryWriter~new(limit)
      do i=1 to count
        body~put(self~token(value[i]))
      end
      nodes~put(d2c(id,4)||'A'||d2c(count,4)||body~finish)
    end
    when kind=='Table' | kind=='IdentityTable' | kind=='Directory' then do
      self~charge(8+kind~length)
      body=.QueueGraphBinaryWriter~new(limit)
      supplier=value~supplier; count=0
      do while supplier~available
        self~countItems(1); count+=1
        body~put(self~token(supplier~index))
        body~put(self~token(supplier~item))
        supplier~next
      end
      nodes~put(d2c(id,4)||'T'||d2c(kind~length,4)||kind||d2c(count,4)||body~finish)
    end
    otherwise do
      if \value~hasMethod('queuePersistentType') then raise syntax 88.900 array('Payload class is not queue-persistable: '||kind)
      if \value~hasMethod('queuePersistentState') then raise syntax 88.900 array('Payload class lacks queuePersistentState: '||kind)
      type=value~queuePersistentType~string
      if type=='' | type~length>4096 then raise syntax 88.900 array('Invalid persistent type')
      self~charge(4+type~length)
      state=self~token(value~queuePersistentState)
      nodes~put(d2c(id,4)||'P'||d2c(type~length,4)||type||state)
    end
  end
  return 'R'||d2c(id,4)

/* Parse and validate all binary descriptions before any registry factory is
 * called. Allocate all placeholders, populate collections, restore domain
 * objects. Table traversal matches the legacy three-pass restoration order. */
::class QueueGraphDirectDecoder
::method init
  expose registry limit nodeLimit itemLimit
  use strict arg registry,limit,nodeLimit,itemLimit
::method decode
  expose registry limit nodeLimit itemLimit
  numeric digits 20
  use strict arg bytes
  if \bytes~isA(.String) then raise syntax 88.900 array('QGRAPH2 string required')
  if bytes~length>limit then raise syntax 88.900 array('QGRAPH2 too large')
  reader=.QueueGraphBinaryReader~new(bytes)
  if reader~take(7)\=='QGRAPH2' then raise syntax 88.900 array('QGRAPH2 required')
  n=reader~number
  if n>nodeLimit | n>reader~remaining%5 then raise syntax 88.900 array('Graph node limit')
  root=self~token(reader,n)
  descriptions=.table~new; objects=.table~new; order=.array~new; items=0
  do i=1 to n
    id=reader~number
    if id<1 | id>n then raise syntax 88.900 array('Invalid node id')
    if descriptions~hasIndex(id) then raise syntax 88.900 array('Duplicate node')
    kind=reader~take(1); type=''; data=.array~new
    select
      when kind=='A' | kind=='T' then do
        if kind=='T' then do
          type=reader~bytes
          if type\=='Table' & type\=='IdentityTable' & type\=='Directory' then raise syntax 88.900 array('Invalid map type')
        end
        count=reader~number
        items+=count
        if items>itemLimit | count>reader~remaining then raise syntax 88.900 array('Graph item limit')
        if kind=='T' then if count>reader~remaining%2 then raise syntax 88.900 array('Truncated map')
        do j=1 to count
          data~append(self~token(reader,n))
          if kind=='T' then data~append(self~token(reader,n))
        end
      end
      when kind=='P' then do
        type=reader~bytes
        if type=='' | type~length>4096 then raise syntax 88.900 array('Invalid persistent type')
        data~append(self~token(reader,n))
      end
      otherwise raise syntax 88.900 array('Invalid graph kind')
    end
    descriptions[id]=.array~of(kind,type,data); order~append(id)
  end
  if reader~remaining\=0 then raise syntax 88.900 array('Trailing graph bytes')
  /* Preserve original allocation order from the wire, as well as collection
   * and restore traversal via a Table keyed by the canonical numeric ID. */
  do id over order
    desc=descriptions[id]
    select
      when desc[1]=='A' then objects[id]=.array~new
      when desc[1]=='P' then objects[id]=registry~createBlank(desc[2])
      when desc[2]=='Directory' then objects[id]=.directory~new
      when desc[2]=='IdentityTable' then objects[id]=.identitytable~new
      otherwise objects[id]=.table~new
    end
  end
  supplier=descriptions~supplier
  do while supplier~available
    id=supplier~index; desc=supplier~item; object=objects[id]; data=desc[3]
    if desc[1]=='A' then do token over data
      object~append(self~resolve(token,objects))
    end
    if desc[1]=='T' then do j=1 to data~items by 2
      object~put(self~resolve(data[j+1],objects),self~resolve(data[j],objects))
    end
    supplier~next
  end
  supplier=descriptions~supplier
  do while supplier~available
    id=supplier~index; desc=supplier~item
    if desc[1]=='P' then do
      object=objects[id]
      if \object~hasMethod('queueRestoreState') then raise syntax 88.900 array('Persistent payload lacks queueRestoreState')
      ignore=object~queueRestoreState(self~resolve(desc[3][1],objects))
    end
    supplier~next
  end
  return self~resolve(root,objects)
::method token private
  numeric digits 20
  use strict arg reader,n
  kind=reader~take(1)
  select
    when kind=='N' then return 'N'
    when kind=='S' then return 'S'||reader~bytes
    when kind=='R' then do
      raw=reader~take(4); id=c2d(raw)
      if id<1 | id>n then raise syntax 88.900 array('Invalid node reference')
      return 'R'||raw
    end
    otherwise raise syntax 88.900 array('Invalid graph token')
  end
::method resolve private
  numeric digits 20
  use strict arg token,objects
  select
    when token=='N' then return .nil
    when token~left(1)=='S' then return token~substr(2)
    when token~left(1)=='R' then do
      object=objects[c2d(token~substr(2))]
      if object==.nil then raise syntax 88.900 array('Unknown graph reference')
      return object
    end
    otherwise raise syntax 88.900 array('Unknown graph token')
  end

::requires 'ObjectQueueFabric.cls'
