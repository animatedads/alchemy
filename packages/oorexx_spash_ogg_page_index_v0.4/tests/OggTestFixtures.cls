/* Synthetic in-memory and sparse virtual Ogg sources for ooRexx tests.
 * No original recording, audio codec, or Python is used.
 */
::options digits 30
::class OggTestFixture public
::method le class
  use strict arg val,bytes
  if val<0 then val=val+18446744073709551616
  b=''
  do i=1 to bytes
    b=b||d2c(val//256,1)
    val=val%256
  end
  return b
::method page class
  use strict arg flags,serial,sequence,granule,payload='Z'
  if payload~length>255 then raise syntax 88.900 array('fixture supports one lace segment')
  h='OggS'||'00'x||d2c(flags,1)||self~le(granule,8)||self~le(serial,4)||self~le(sequence,4)
  return h||'00000000'x||'01'x||d2c(payload~length,1)||payload
::method payload
  use strict arg
  return 'Z'

::class OggTestMemorySource public
::method init
  expose data identity reads mutateAt
  use strict arg binary,id='OGG-TEST-CONTENT-REV1',changeAfterBytes=0
  data=binary;identity=id;reads=0;mutateAt=changeAfterBytes
::method sizeBytes
  expose data
  return data~length
::method sourceIdentity
  expose identity
  return identity
::method mutateIdentity
  expose identity
  identity='MUTATED'
::method readAt
  expose data reads identity mutateAt
  use strict arg at,n
  if at<0 | n<0 then raise syntax 88.900 array('invalid mock byte read')
  reads=reads+n
  if mutateAt>0 then do
    if reads>=mutateAt then identity='MUTATED_DURING_READ'
  end
  if at>=data~length then return ''
  have=data~length-at
  if n>have then n=have
  return substr(data,at+1,n)
::method bytesFetched
  expose reads
  return reads

/* 16,512 synthetic pages x 65,307 bytes = 1,078,349,184 source bytes.
 * Payload bytes are VIRTUAL: only the requested 27-byte header and 255 laces
 * exist in memory. A 1 GiB sparse-index test, NOT valid Vorbis/audio decode.
 */
::class OggTestVirtual1GiB public
::attribute requests get
::attribute fetched get
::method init
  expose requests fetched
  requests=0;fetched=0
::method sizeBytes
  return 16512*65307
::method sourceIdentity
  return 'VIRTUAL_OGG_1GIB_IMMUTABLE_REV1'
::method readAt
  expose requests fetched
  use strict arg at,n
  size=self~sizeBytes
  if at<0 | n<0 | at+n>size then raise syntax 88.900 array('virtual source range violation')
  requests=requests+1;fetched=fetched+n
  index=at%65307
  delta=at//65307
  if delta=0 & n=27 then do
    f=0
    if index=0 then f=2
    if index=16511 then f=4
    return 'OggS'||'00'x||d2c(f,1)||.OggTestFixture~le(index*1024,8)|| -
      .OggTestFixture~le(37,4)||.OggTestFixture~le(index,4)||'00000000'x||'FF'x
  end
  if delta=27 & n=255 then return copies('FF'x,255)
  raise syntax 88.900 array('virtual source must be accessed by metadata pages only')
