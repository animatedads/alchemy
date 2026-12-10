/* Architecture: Tom Dyer. Test adapter, not a new allocator: actual native MF. */
::requires 'MemoryFabricMemoryBlock.cls'
::class ReplicaBag public
::method init
  expose bag h a epoch count
  use strict arg name,mu,path,epoch
  count=0
  bag=.MemoryBlockBag~new(name,mu,path,2097152,2097152,epoch,.true)
  h=bag~allocate(2097152,'REPLICATED','test-replica')
  if h==.nil then raise syntax 88.900 array('MF allocation failed')
  a=bag~attachMI(name,1)
  if a==.nil then raise syntax 88.900 array('MF attachment failed')
::method put
  expose bag h a count
  use strict arg p,bytes
  if \datatype(p,'W') | p<1 | p>32 | bytes~length\==65536 then raise syntax 88.900 array('MF invalid replica page')
  if bag~writeBytesFor(a,h,bytes,(p-1)*65536)\==65536 then raise syntax 88.900 array('MF native write failed')
  count+=1
::method readPage
  expose bag h a
  use strict arg p
  if \datatype(p,'W') | p<1 | p>32 then raise syntax 88.900 array('MF invalid page')
  bytes=bag~readBytesFor(a,h,65536,(p-1)*65536)
  if bytes==.nil then raise syntax 88.900 array('MF native read denied')
  return bytes
::method seed
  do p=1 to 32; self~put(p,copies(d2c(p),65536)); end
::method verify
  expose count
  if count\==32 then return .false
  do p=1 to 32
    if self~readPage(p)\==copies(d2c(p),65536) then return .false
  end
  return .true
::method spare
  expose bag
  return bag~transitionLifecycle('SPARE','RESERVED')
::method activate
  expose bag
  /* Test admission: never activate an incomplete or corrupt snapshot. */
  if \self~verify then return .false
  return bag~transitionLifecycle('ACTIVE','ACCEPTING')
::method state
  expose bag
  return bag~providerState
::method allocated
  expose bag
  return bag~allocatedBytes
::method fence
  expose bag h a
  ignore=bag~transitionLifecycle('OFFLINE','CLOSED')
  return bag~readBytesFor(a,h,1,0)==.nil
::method close
  expose bag h
  if bag~providerState\=='OFFLINE' then do
    if \bag~release(h) then raise syntax 88.900 array('MF release failed')
    if bag~allocatedBytes\==0 then raise syntax 88.900 array('MF release not zero')
  end
  return bag~close
