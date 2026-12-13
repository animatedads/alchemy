/* Architecture Tom Dyer; implementation ChatGPT.
 * QGRAPH2 binary representation of the existing QGRAPH1 graph grammar.
 * Reuses traversal, identity and registered type restoration; no journal change. */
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
  return self~pack(legacy~encode(object))
::method decode
  expose legacy
  use strict arg bytes
  return legacy~decode(self~unpack(bytes))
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
::requires 'ObjectQueueFabric.cls'
