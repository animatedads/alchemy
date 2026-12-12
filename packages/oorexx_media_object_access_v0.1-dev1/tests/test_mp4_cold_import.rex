/* Metadata-only MP4 loading MUST NOT import PNG/JPEG/native codecs.
 * Run in a fresh ooRexx process with no moa_png/moa_jpeg/moa_h264 present.
 * This proves the MP4 source module's ::requires closure is codec-free.
 */
numeric digits 30
ftyp=atom('ftyp','isom'||u32(0)||'isom')
mvhd=atom('mvhd',x2c('00000000')||u32(0)||u32(0)||u32(1000)||u32(5000))
moov=atom('moov',mvhd)
media=ftyp||moov
src=.MinimalColdSource~new(media)
file=.MediaFile~openMp4(src)
if file~layout<>'MOVIE' then call fail 'MP4 metadata layout'
if file~movieTimeScale<>1000 then call fail 'MP4 movie timescale'
if file~trackCount<>0 then call fail 'unexpected tracks in minimal fixture'
if src~bytesRead>media~length+32 then call fail 'metadata budget unexpectedly exceeded'
say 'PASS: standalone MediaFile~openMp4, no native provider; bytes='src~bytesRead
exit 0
fail: procedure
 use strict arg why
 say 'FAIL:' why
 exit 1
u32: procedure
 use strict arg number
 return x2c(d2x(number,8))
atom: procedure
 use strict arg kind,payload
 return u32(8+payload~length)||kind||payload

::class MinimalColdSource subclass MediaByteSource public
::attribute bytesRead get
::method init
 expose bytes bytesRead
 use strict arg binary
 bytes=binary
 bytesRead=0
::method sizeBytes
 expose bytes
 return bytes~length
::method sourceIdentity
 return 'synthetic:cold-mp4:v1'
::method readAt
 expose bytes bytesRead
 use strict arg offset,n
 if offset<0 | n<0 | offset+n>bytes~length then -
   raise syntax 88.900 array('cold MP4 source out of range',offset,n)
 bytesRead=bytesRead+n
 return substr(bytes,offset+1,n)

::requires '../src/MediaByteSource.cls'
::requires '../src/Mp4File.cls'
