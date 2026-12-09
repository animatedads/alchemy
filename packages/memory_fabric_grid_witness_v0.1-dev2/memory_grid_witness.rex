/* Architecture: Tom Dyer. Qualification: ChatGPT.
 * Trusted in-process test bootstrap, not an emulator modification, service,
 * production role resolver, helper daemon, or replacement memory provider.
 * Native bytes are stored once in the actual Memory Fabric core bag.
 * The scenario transports ordinals and numeric reduction state only.
 */
parse arg mode bagPath gridProgram scenario
numeric digits 30
signal on syntax name failed
witness=.MemoryGridWitness~new(bagPath)
.local['MF_GRID_WITNESS']=witness
rc=0
select
  when mode=='SMOKE' then do
    /* Compile exactly as the emulator does, and use two logical MI contexts.
       This mode is NOT an emulator execution. */
    s=.stream~new('MemoryGridPageJob.cls'); s~open('read'); src=s~charin(1,s~chars); s~close
    cls=.Package~new('MemoryGridPageJob',src~makeArray('0a'x))~findClass('MemoryGridPageJob')
    call rejectUS witness
    total='0 0 0'
    do reader=1 to 2
      data=''
      do i=(reader-1)*64+1 to reader*64; data=data||i||'0a'x; end
      ctx=.directory~new; ctx['mi']='SMOKE-'reader; ctx['mu']='MU-TEST'; ctx['incarnation']=1; ctx['zone']='UK'
      ctx['location']='uk-london'; ctx['service']='MI.'||ctx['mi']
      if reader=2 then ctx['zone']='uk' /* compatibility control */
      job=cls~new(data,1); job~context=ctx
      do k=1 to job~steps; total=job~add(total,job~compute(k)); end
    end
    say 'SMOKE result' job~report(total)
    if total\=='128 67108864 4328521728' then rc=1
  end
  when mode=='GRID' then do
    /* CALL (not a child interpreter): dev1 runs its MIs as threads. */
    call (gridProgram) scenario
    rc=result
  end
  otherwise rc=2
end
if rc=0 then rc=witness~audit(mode)
ignore=witness~close
.local~remove('MF_GRID_WITNESS')
exit rc
failed:
  say 'FAIL witness' condition('O')~description
  if symbol('witness')=='VAR' then ignore=witness~close
  .local~remove('MF_GRID_WITNESS')
  exit 1

rejectUS: procedure
  use strict arg witness
  ctx=.directory~new; ctx['mi']='SMOKE-US'; ctx['mu']='MU-US'; ctx['incarnation']=1; ctx['zone']='US'
  ctx['location']='us-newyork'; ctx['service']='MI.SMOKE-US'
  signal on syntax name denied
  ignore=witness~readPage(ctx,1)
  signal off syntax
  raise syntax 88.900 array('US_READER_NOT_DENIED')
  denied:
  if condition('O')['CODE']\=='88.900' then raise propagate
  if condition('O')['ADDITIONAL'][1]\=='FAIL_NON_UK_READER' then raise propagate
  say 'PASS US reader denied before native attachment'
  return

::requires 'MemoryFabricMemoryBlock.cls'
::class MemoryGridWitness
::method init
  expose bag handle owner counts seen totalBytes maxChunk staleDenied
  use strict arg path
  numeric digits 30
  bag=.MemoryBlockBag~new('GRID-WITNESS','MU-TEST',path,67108864,2097152,1,.true)
  handle=bag~allocate(67108864)
  if handle==.nil then raise syntax 88.900 array('BAG_ALLOCATION_FAILED')
  owner=bag~attachMI('OWNER',1)
  do i=1 to 128
    if bag~writeBytesFor(owner,handle,copies(d2c(i),524288),(i-1)*524288)\==524288 then raise syntax 88.900 array('OWNER_WRITE_FAILED')
  end
  if \bag~detachMI(owner) then raise syntax 88.900 array('OWNER_DETACH_FAILED')
  staleDenied=(bag~readBytesFor(owner,handle,1,0)==.nil)
  if \staleDenied then raise syntax 88.900 array('STALE_ATTACHMENT_READ')
  counts=.directory~new; seen=.directory~new; totalBytes=0; maxChunk=0
  say 'MF_NATIVE_OWNER allocated='bag~allocatedBytes 'pageChunk=524288 staleOwnerAttachmentDenied='staleDenied
::method readPage
  expose bag handle counts seen totalBytes maxChunk
  use strict arg ctx,p
  numeric digits 30
  /* Witness assertion only: not a substitute for canonical policy. */
  if ctx['zone']~upper\=='UK' then raise syntax 88.900 array('FAIL_NON_UK_READER')
  mi=ctx['mi']; incarnation=ctx['incarnation']
  a=bag~attachMI(mi,incarnation)
  if a==.nil then raise syntax 88.900 array('ATTACH_FAILED')
  bytes=bag~readBytesFor(a,handle,524288,(p-1)*524288)
  if \bag~detachMI(a) then raise syntax 88.900 array('DETACH_FAILED')
  if bytes==.nil then raise syntax 88.900 array('NATIVE_READ_FAILED')
  if bytes\==copies(d2c(p),524288) then raise syntax 88.900 array('PAGE_CONTENT_MISMATCH')
  if \counts~hasIndex(mi) then counts[mi]=0
  counts[mi]+=1; seen[p]=.true
  totalBytes+=bytes~length; maxChunk=max(maxChunk,bytes~length)
  return 1 bytes~length (c2d(bytes~left(1))*bytes~length)
::method audit
  expose bag handle counts seen totalBytes maxChunk staleDenied
  use strict arg mode
  numeric digits 30
  do mi over counts~allIndexes~sort; say 'MF_NATIVE_READS' mi counts[mi]; end
  say 'MF_NATIVE_AUDIT distinctPages='seen~items 'actualBytes='totalBytes 'maxChunk='maxChunk 'allocated='bag~allocatedBytes 'readerCount='counts~items
  if seen~items\==128 | counts~items<2 | maxChunk\==524288 | \staleDenied then return 1
  if bag~allocatedBytes\==67108864 then return 1
  if mode=='GRID' & \counts~hasIndex('MI-LON') then return 1
  if mode=='GRID' then if counts['MI-LON']<5 | counts['MI-LON']>=128 then return 1
  if \bag~release(handle) then return 1
  say 'MF_NATIVE_RELEASE allocated='bag~allocatedBytes
  if bag~allocatedBytes\==0 then return 1
  return 0
::method close
  expose bag
  return bag~close
