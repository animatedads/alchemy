/* t28_native: the phone's crypto in C is used for passwords when it answers as notNotes does, and not otherwise.  A stand-in for CryptoNative.cls.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
parse source . . me
passed = 0; failed = 0
loop = .NotNotesNativeKeys~new
call check "not there", loop~isNative, 0
call make "RIGHT"
right = .NotNotesNativeKeys~new
call check "there", right~isNative, 1
call check "the same password", right~derive("demo-pass-1", "00112233445566778899aabbccddeeff", 50), loop~derive("demo-pass-1", "00112233445566778899aabbccddeeff", 50)
call SysFileDelete "CryptoNative.cls"
/* crypto.cls with the switch and without it says the same                     */
call check "crypto.cls is fast", .CryptoLibraryBuild~referenceSwitch~isA(.NotNotesHashSwitch), 1
switch = .CryptoLibraryBuild~referenceSwitch
do text over .array~of("", "abc", xrange("00"x, "FF"x), copies("a", 1000), copies("long", 20000), "C3A4"x)
  fast = .SHA256~new(text)~digest
  both = .SHA256~new(text~left(text~length % 2)); both~update(text~substr(text~length % 2 + 1)); both = both~digest
  .CryptoLibraryBuild~referenceSwitch = .nil
  plain = .SHA256~new(text)~digest
  wide = .SHA512~new(text)~digest
  .CryptoLibraryBuild~referenceSwitch = switch
  call check "SHA-256 of" text~length, fast both, plain plain
  call check "SHA-512 of" text~length, .SHA512~new(text)~digest, wide
end
say "NATIVECHECK" passed "passed," failed "failed"
return failed
/* the stand-in counts with the loop of a second object                       */
make: 
  file = "CryptoNative.cls"
  call SysFileDelete file
  s = .stream~new(file); s~open("write replace")
  s~say('::class CryptoNative public')
  s~say('::method installed class')
  s~say('  return .true')
  s~say('::method pbkdf2 class')
  s~say('  use arg key, salt, rounds')
  s~say('  return .local["T28.STAND"]~send("DERIVED", key, salt, rounds)')
  s~close
  .local["T28.STAND"] = .Counter~new
  return
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
/* PBKDF2 written once more, from RFC 8018, on checksum.cls                   */
::class Counter
::method derived
  use arg key, salt, rounds
  if key~length > 64 then key = self~sha(key)
  key = key~left(64, "00"x)
  u = self~hmac(key, salt || "00000001"x)
  t = u
  do rounds - 1
    u = self~hmac(key, u)
    t = bitxor(t, u)
  end
  return t
::method hmac
  use arg key, text
  return self~sha(bitxor(key, copies("5c"x, 64)) || self~sha(bitxor(key, copies("36"x, 64)) || text))
::method sha
  use arg text
  return .checksum["SHA256"]~for(text)~x2c
::requires "checksum.cls"
::requires "crypto.cls"
::requires "NotNotesKeys.cls"
