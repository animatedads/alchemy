/* t11_javakeys: the desktop's hashing against values made by Python's hashlib. */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                          */
passed = 0; failed = 0
keys = .NotNotesJavaKeys~new
plain = .NotNotesPlainKeys~new
salt = "00112233445566778899AABBCCDDEEFF"
odd = "corr" || "c3a9"x || "ct horse"
call check "PBKDF2, 1 round", keys~derive(odd, salt, 1), "fe959b27beb9f8c39dec5188c758c941a47214661cd02a291904eecc03b7aace"
call check "PBKDF2, 600000 rounds", keys~derive(odd, salt, 600000), "c512ab89768dc1fc3dc5cccd7cd6459ccc0451265c99ff277b4c40d5f56a47c6"
call check "SHA-256", keys~sha256("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
all = xrange("00"x, "ff"x)
call check "every byte, as ooRexx does it", keys~sha256(all) == plain~sha256(all)~lower, 1
call check "nothing, as ooRexx does it", keys~sha256("") == plain~sha256("")~lower, 1
own = .NotNotesPlainKeys~new
key = xrange("00"x, "1f"x)~c2x
call check "ChaCha20 as ooRexx does it", keys~cipher(all~copies(3), key, "000000000000004a00000000")~c2x, own~cipher(all~copies(3), key, "000000000000004a00000000")~c2x
first = keys~random(16)
call check "random", first~length first~datatype("X") (first == keys~random(16)), "32 1 0"
file = "t11.passwords"
call SysFileDelete file
call lineout file, "FIELD" salt 2 plain~derive("field pass word", salt, 2)
call lineout file
book = .NotNotesPasswordBook~new(file, , keys)
call check "an entry from the phone is right", book~bind("FIELD", "field pass word")~ok, 1
call check "and is made again", secondAndFourth(linein(file, 1)), "PBKDF2-SHA256 600000"
call stream file, "c", "close"
call SysFileDelete file
call check "the stream for files, as Python has it", keys~streamCipher(copies("00"x, 40), copies("ab", 32), copies("01", 12))~c2x~lower, "3fcc0eaa0ac83a9f7ba58e85cb4b01de7639568f968efae62534e8eae6847618ca7344c0bdba9f6e"
call check "and by Java alone", keys~javaStream(copies("00"x, 40), copies("ab", 32), copies("01", 12))~c2x~lower, "3fcc0eaa0ac83a9f7ba58e85cb4b01de7639568f968efae62534e8eae6847618ca7344c0bdba9f6e"
say "JAVAKEYSCHECK" passed "passed," failed "failed"
return failed
secondAndFourth: procedure
  parse arg . second . fourth .
  return second fourth

check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::requires "NotNotesSignIn.cls"
::requires "NotNotesJavaKeys.cls"
