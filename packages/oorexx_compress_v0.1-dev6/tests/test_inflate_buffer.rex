/* test_inflate_buffer.rex -- dev6: inflate and gunzip build their output in one buffer.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027. */
.local~n = 0; .local~bad = 0
p = .NativeCompressProvider~new; z = .Compress~new

/* matches that overlap themselves, written here bit by bit (fixed Huffman, RFC 1951 3.2.6) */
call ok 'distance 1, length 258', p~inflate(block('a', 258, 1)), copies('a', 259)
call ok 'distance 3, length 258', p~inflate(block('abc', 258, 3)), copies('abc', 87)
call ok 'distance 3, length 3', p~inflate(block('abc', 3, 3)), 'abcabc'
call ok 'distance 2, length 3', p~inflate(block('abc', 3, 2)), 'abcbcb'
call ok 'distance 4 of 4, length 3', p~inflate(block('abcd', 3, 4)), 'abcdabc'
call ok 'a distance before the start is refused', refused(p, block('ab', 3, 3)), 1

/* stored, fixed and dynamic blocks in one stream (made with zlib, the blocks joined by full flushes) */
mixed = 'AAwA8/9zdG9yZWQgcGFydCAAAAD//0rLrEhNUShILCpRSKMREwAAAP//jVhLjt0wDNvzFD1CPydK0UG7mAG6mPujiJ' ||,
  '1IJMU8dNHpS+zoS1Gycbz//XP8env/PL78Pj4+jvW8/vx8+zy+fvv+A3v1/Ll29Lb1a6/em/cTcP4uKfuxBCyhtcF1' ||,
  'k1D6KfJEWhuMe83savVY+2rLWiRV6w9I4Prm3NWPvfF8Ote2gFa3pFbwyugSU1K2eLTEK3hkkYa1ZF0bbaVNaHPZON' ||,
  'oKflPemBYJM39we06R6tShDN+PpANDkqy2cA+pvzOLZ05IFnQ1+UF5h8Vgv2zcKAQuJyTHJEx8TClqSRzv5UC9FdX1' ||,
  '0KFPTum2QnEbCinGx89vnyaKLtesQmFeGV/sYNrKlNofKItUbIaNSc+9ZjAZ6OZMta/9ldhAMJ92lSVlKJQVivhUT3' ||,
  '23v2Ec1tITlAD2U5TMqmA71IwOW//xlQcShREw8a5yNMlTZjTqkexNJGtmUj3GcJOtTb78j0mgEaZBDDgwgtQPlSRj' ||,
  'KBLk0dWvFQh2TSABJDosx61zNHYteb0Qip2GAbXBBHsHV1M6+hoifbq9uhWZA9Ztr6ylbgDrGK8ShK4monwFZRkyuZ' ||,
  'vzxe+cUaCsTAUj1arwMgSpPa7B9il+mbrnPCSaXa4B5YlW4QsD7xXmDgCBI+GEMNjTjU5ZVQoBWA3s6WkoZgmJ9GWL' ||,
  'KoS81TkpHou3ZeOCnw+kgn4lvUsg1FxjotaJ0G4ahl0tAVyk3OedcCYIwZxTXx5n4pypZca1qhwgBa62d291f6xp5G' ||,
  'pQvY2hUdZzqEbiqUkNLrNRf0Ei4MCOASGSCQvDQjqIjMG1GMp2WsCoNeU53nlgnEboCPEfkywUEhQI6RwBjTWUXL7C' ||,
  'O1Wzi68YT6W26eBqYSPqAbrSfbXJxFFQm+oYZIwZU6DCiPviiAFlQMAbq8JZPdgdNdWhYwM+yt7p5OljTAjl7cOxNT' ||,
  'Q0KyUxNUF3TtS5oJy+oQRLDB/uCCLDwN4+VEs4UPJIO/EyGxI3KUBTCKFC7lqqE4Pow41Ss5qa1U4S5YhiPlZZ1SFS' ||,
  'H6eGKgARGAW2efQgSpSWzfKRTy1yPaBdvKtBEBIPYcbnihyrvDAwjL4WJvzBJ+KMc/MchwG93DLo9eKLO4BUun0Tk0' ||,
  'ZO0zdHdTLDgzobfO79GFcG40ozHWHbNOv27gcebsKKenfdBCqabCu1lm4utejDxD8PvIOnI+kIZJ5EPY2Yj/kJtMv5' ||,
  '4V4+Z7V56Tnbsc5mM6rpHmOeF0IZytr6/x8='
mixed = mixed~decodeBase64
out = p~inflate(mixed)
call ok 'three kinds of blocks', out~length c2x(p~crc32(out)), 6111 '61D08F23'   /* (the CRC's bytes as gzip stores them) */
call ok 'a string, not a buffer', out~class~id, 'String'

/* gunzip has its own way in */
text = copies('gunzip takes the same path. ', 400)
g = p~gunzip(p~gzip(text))
call ok 'gunzip', (g == text) g~class~id, '1 String'

/* the limit: at it, and one below it, in every kind of block */
call ok 'limit: exactly as much', p~inflate(mixed, 6111)~length, 6111
do n over .array~of(0, 5, 11, 12, 50, 110, 111, 3000, 6111 - 1)
  call ok 'limit' n, refused(p, mixed, n), 1
end
call ok 'limit: a match is refused before it is made', refused(p, block('a', 258, 1), 258) p~inflate(block('a', 258, 1), 259)~length, '1 259'

/* time: four times the output takes about four times as long, not sixteen.  0.6 MB and 2.4 MB, a wide margin */
a = long(2300); b = long(9200)
call time 'R'; x = p~inflate(a)~length; t1 = time('R'); y = p~inflate(b)~length; t2 = time('E')
call ok 'sizes', x y, 2300 * 258 + 1 9200 * 258 + 1
say 'inflate:' x 'bytes' t1 's,' y 'bytes' t2 's'
call ok 'the time does not grow with the square', t2 < 9 * t1 + 0.5, 1

say 'test_inflate_buffer:' .n - .bad 'of' .n 'passed'
if .bad > 0 then exit 1
say 'PASS inflate into one buffer'
exit 0

::routine ok
  use strict arg what, got, want
  .local~n = .n + 1
  if got == want then return
  .local~bad = .bad + 1
  say 'FAIL' what': got' left(got, 60) 'want' left(want, 60)
::routine refused
  signal on syntax
  use strict arg p, data, limit = .nil
  call (p~inflate(data, limit))
  return 0
syntax:
  return 1
::routine block                           /* letters, one match, the end: one fixed block */
  use strict arg letters, length, distance
  bits = '1' || '10'                      /* final; type 1, its low bit first */
  do i = 1 to length(letters); bits ||= x2b(d2x(48 + c2d(substr(letters, i, 1)), 2)); end
  return packed(bits || match(length, distance) || '0000000')
::routine match
  use strict arg length, distance
  if length = 258 then code = '11000101'  /* symbol 285 */
  else code = '0000001'                   /* symbol 257: length 3 */
  return code || right(x2b(d2x(distance - 1)), 5, '0')
::routine long                            /* a letter, then n matches of 258 at distance 1 */
  use strict arg n
  return packed('110' || x2b(d2x(48 + 97, 2)) || copies(match(258, 1), n) || '0000000')
::routine packed                          /* bits in the order they are read, eight to a byte */
  use strict arg bits
  bits = bits || copies('0', (8 - length(bits) // 8) // 8)
  out = .MutableBuffer~new
  do i = 1 to length(bits) by 8; out~append(x2c(b2x(reverse(substr(bits, i, 8))))); end
  return out~string

::requires '../src/NativeCompressProvider.cls'
::requires '../src/Compress.cls'
