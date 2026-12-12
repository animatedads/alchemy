/* Explicit encyclopedia-only admission. The caller must validate the complete
   XML stream and its pinned archive digest independently. The injected
   digest service must be trusted, in-process and byte-exact. No repair. */
::class WikiRevisionGate public
::method init
  expose digestProvider
  use strict arg digestProvider
  if digestProvider == .nil then raise syntax 93.900 array('Original revision digest provider required')
  if \digestProvider~hasMethod('digestHex') then raise syntax 93.900 array('Digest provider lacks digestHex')

/* Return one classification; no content is emitted here. OUT_OF_SCOPE is
   not a statement that the excluded original revision is intact. */
::method classify
  expose digestProvider
  use strict arg ns, reason, declared, descriptor, content
  if ns == '' | ns~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid namespace')
  if ns~length > 1 & ns~left(1) == '0' then raise syntax 93.900 array('Noncanonical namespace')
  if reason \== 'PRESENT' & reason \== 'DELETED' & reason \== 'EXTERNAL' then raise syntax 93.900 array('Invalid source availability')
  if reason \== 'PRESENT' & content \== '' then raise syntax 93.900 array('Unavailable revision has content')
  if declared \== '' then do
    if declared~length > 20 | declared~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid text byte count')
  end
  if ns \== '0' then return 'OUT_OF_SCOPE'
  if reason \== 'PRESENT' then return reason
  if declared == '' then raise syntax 93.900 array('Missing main namespace byte count')
  expected = self~sha1Hex(descriptor)
  canonical = declared~strip('L','0')
  if canonical == '' then canonical = '0'
  if content == '' & canonical \== '0' then return 'MISSING_TEXT'
  if canonical \== content~length then raise syntax 93.900 array('Main namespace text byte count mismatch')
  observed = digestProvider~digestHex(content)~lower
  if observed~length \= 40 | observed~verify('0123456789abcdef') \= 0 then raise syntax 93.900 array('Malformed digest provider result')
  if observed \== expected then raise syntax 93.900 array('Main namespace revision SHA1 mismatch')
  return 'VERIFIED_ORIGINAL'

/* MediaWiki's padded base36 and hexadecimal are numeric encodings of the
   same 160-bit digest. Reject out-of-range base36 rather than truncating. */
::method sha1Hex
  use strict arg descriptor
  numeric digits 60
  h = descriptor~lower
  if h~length == 40 then do
    if h~verify('0123456789abcdef') \= 0 then raise syntax 93.900 array('Invalid revision SHA1')
    return h
  end
  if h~length \= 31 | h~verify('0123456789abcdefghijklmnopqrstuvwxyz') \= 0 then raise syntax 93.900 array('Invalid revision SHA1')
  n = 0
  do i = 1 to 31
    n = n * 36 + pos(h~substr(i,1),'0123456789abcdefghijklmnopqrstuvwxyz') - 1
  end
  if n >= 2**160 then raise syntax 93.900 array('Revision SHA1 exceeds 160 bits')
  return d2x(n,40)~lower
