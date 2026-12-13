/* Architecture Tom Dyer; implementation ChatGPT.
 * QGRAPH1Z: exact QGRAPH1 compressed using the existing bounded DEFLATE provider.
 * CRC is corruption detection only; authenticate transport before decoding. */
::class QueueGraphCompressedCodec public
::attribute typeRegistry get
::method init
  expose legacy binary compressor typeRegistry
  use strict arg typeRegistry=.nil,compressor=.nil
  binary=.QueueGraphBinaryCodec~new(typeRegistry)
  typeRegistry=binary~typeRegistry
  legacy=.QueueGraphPayloadCodec~new(typeRegistry)
  if compressor==.nil then compressor=.Compress~new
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
  expose binary compressor
  use strict arg text
  /* Enforce same graph bounds before compressing. */
  ignore=binary~pack(text)
  packed=compressor~deflateFixed(text)
  if packed~length>binary~MAX_BYTES-16 then raise syntax 88.900 array('Compressed graph too large')
  return 'QGRAPH1Z'||d2c(text~length,4)||compressor~crc32(text)||packed
::method unpack
  expose binary compressor
  numeric digits 20
  use strict arg bytes
  if \bytes~isA(.String) then raise syntax 88.900 array('QGRAPH1Z string required')
  if bytes~length<17 | bytes~length>binary~MAX_BYTES then raise syntax 88.900 array('Compressed graph size invalid')
  if bytes~left(8)\=='QGRAPH1Z' then raise syntax 88.900 array('QGRAPH1Z required')
  n=c2d(bytes~substr(9,4))
  if n<9 | n>binary~MAX_TEXT then raise syntax 88.900 array('Graph expansion bound')
  text=compressor~inflate(bytes~substr(17),n)
  if text~length\=n then raise syntax 88.900 array('Graph expansion length mismatch')
  if compressor~crc32(text)\==bytes~substr(13,4) then raise syntax 88.900 array('Graph CRC mismatch')
  ignore=binary~pack(text)
  return text
::requires 'QueueGraphBinaryCodec.cls'
::requires 'Compress.cls'
