/* Architecture Tom Dyer; coding ChatGPT. Example application: no paths,
 * network addresses, commands or node selection. Consume an immutable ref. */
::class SovereignReadJob public
::method run
  use strict arg ref, reader, size
  numeric digits 30
  hash=.SHA256~new
  total=0; blocks=0
  do while total<size
    chunk=reader~next(total,min(4096,size-total))
    if chunk==.nil then do; hash~close; return .nil; end
    if chunk~offset<>total | chunk~size<1 | chunk~size>min(4096,size-total) then raise syntax 88.900 array('INVALID_STORAGE_CHUNK')
    hash~update(chunk~data); total+=chunk~size; blocks+=1
  end
  if hash~streamProviderId\=='foreign.openssl.crypto' then raise syntax 88.900 array('NATIVE_CRYPTO_REQUIRED')
  actual=hash~digest~lower; hash~close
  if 'sha256:'||actual\==ref~digest~lower then raise syntax 88.900 array('STORAGE_DIGEST_MISMATCH')
  return .array~of(total,blocks,actual)
::requires 'crypto.cls'
