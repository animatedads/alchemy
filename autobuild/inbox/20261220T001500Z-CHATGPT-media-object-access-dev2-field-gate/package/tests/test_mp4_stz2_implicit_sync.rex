/* Sparse 1GiB MP4: stz2 packed 4/8/16-bit sizes + absent stss.
 * No mdat/sample payload access, 64-bit clocks, snapshot fidelity.
 */
numeric digits 30
z=x2c('00000000')
expected=.array~of(3,7,10,15,2)
call exercise 4,x2c('37AF20')
call exercise 8,x2c('03070A0F02')
call exercise 16,u16(3)||u16(7)||u16(10)||u16(15)||u16(2)
say 'PASS: stz2 4/8/16-bit, implicit sync, 1GiB sparse, snapshot roundtrip'
exit 0

exercise: procedure expose z expected
  use strict arg fieldSize,packed
  stsd=box('stsd',z||u32(1)||u32(8)||'alaw')
  stts=box('stts',z||u32(1)||u32(5)||u32(3000))
  stsc=box('stsc',z||u32(1)||u32(1)||u32(5)||u32(1))
  stz2=box('stz2',z||x2c('000000')||d2c(fieldSize)||u32(5)||packed)
  stco=box('stco',z||u32(1)||u32(1000000200))
  stbl=box('stbl',stsd||stts||stsc||stz2||stco)
  s=.SparseCompactSource~new(stbl)
  atoms=.Mp4AtomScanner~scan(s,0,s~metadataBytes)
  t=.MediaMp4SampleTable~new(atoms[1],9,90000)
  call eq 5,t~sampleCount,'sample count 'fieldSize
  if t~hasSyncTable then call fail 'stss unexpectedly present'
  cursor=1000000200
  do i=1 to 5
    x=t~sample(i)
    call eq expected[i],x~sizeBytes,'compact sample size 'fieldSize i
    call eq cursor,x~byteOffset,'compact byte offset 'fieldSize i
    if \x~syncCandidate then call fail 'implicit sync sample not marked'
    cursor=cursor+expected[i]
  end
  plan=t~planTime(6000)
  call eq 3,plan~target~ordinal,'target sample 'fieldSize
  call eq 3,plan~anchor~ordinal,'implicit sync anchor 'fieldSize
  spans=t~rangesForPlan(plan,32,5)
  call eq 1,spans~items,'one compact sample byte span 'fieldSize
  call eq 10,spans[1]~length,'one sample compressed size 'fieldSize
  manifest=t~exportIndexText
  before=s~bytesRead
  restored=.MediaMp4IndexSnapshot~new(manifest,s,9,90000)
  call eq 5,restored~sampleCount,'snapshot count 'fieldSize
  call eq 3,restored~planTime(6000)~anchor~ordinal,'snapshot implicit sync 'fieldSize
  call eq 1000000210,restored~sample(3)~byteOffset,'snapshot sample offset 'fieldSize
  call eq before,s~bytesRead,'snapshot without payload/metadata source reads 'fieldSize
  if s~bytesRead>4096 then call fail 'unexpected metadata download volume'
  return
eq: procedure
  use strict arg expected,actual,label
  if expected<>actual then call fail label||' expected='||expected||' actual='||actual
  return
fail: procedure
  use strict arg why
  say 'FAIL:' why
  exit 1
u32: procedure
  use strict arg n
  return x2c(d2x(n,8))
u16: procedure
  use strict arg n
  return x2c(d2x(n,4))
box: procedure
  use strict arg kind,payload
  return u32(8+payload~length)||kind||payload

::class SparseCompactSource subclass MediaByteSource public
::attribute metadataBytes get
::attribute bytesRead get
::method init
  expose data metadataBytes bytesRead
  use strict arg binary
  data=binary; metadataBytes=binary~length; bytesRead=0
::method sourceIdentity
  return 'fixture:immutable:stz2'
::method sizeBytes
  return 1073741824
::method readAt
  expose data metadataBytes bytesRead
  use strict arg offset,count
  if offset<0 | count<0 | offset+count>metadataBytes then -
    raise syntax 88.900 array('sample payload wrongly fetched')
  bytesRead=bytesRead+count
  return substr(data,offset+1,count)

::requires '../src/MediaByteSource.cls'
::requires '../src/Mp4File.cls'
::requires '../src/Mp4SampleTable.cls'
::requires '../src/Mp4IndexSnapshot.cls'
