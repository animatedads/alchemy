/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesKeys.cls: the hashing notNotes uses, behind one object, so that a  */
/* device's own fast service can take the place of the ooRexx one.  Its       */
/* messages: method, rounds, derive, sha256, cipher, streamCipher, random,    */
/* isStrong.                                                                  */

/* The one in use: what a starter put at .local["NOTNOTES.KEYS"], else plain. */
::class NotNotesKeys public
::method best class
  given = .local~at("NOTNOTES.KEYS")
  if given \== .nil then return given
  given = .NotNotesNativeKeys~new
  if \given~works then given = .NotNotesPlainKeys~new
  .local["NOTNOTES.KEYS"] = given
  return given
::method module_version class
  return "0.1-dev18"
::method module_lastChanged class
  return "2026-12-31"

/* In ooRexx alone.  Slow, so the rounds are few and a copied password file   */
/* can be guessed at: isStrong says so and the screens show it.               */
::class NotNotesPlainKeys public
::method method
  return "SALTED-SHA256"
::method rounds
  return 10
::method isStrong
  return .false
::method derive                      -- 64 hexadecimal digits
  use strict arg password, salt, rounds
  value = .SHA256~new(salt || ":" || password)~digest
  do rounds - 1
    value = .SHA256~new(salt || ":" || value || ":" || password)~digest
  end
  return value
::method sha256
  use strict arg text
  return .SHA256~new(text)~digest
::method cipher                      -- ChaCha20 of RFC 8439, counter 1; the same both ways
  use strict arg text, key, nonce      -- key and nonce in hexadecimal digits
  return .NotNotesChaCha~crypt(text, key, nonce)
/* HMAC-SHA256 in counter mode: each 32 bytes of the key stream are the HMAC  */
/* of the nonce and a counter of 8 bytes.  The same both ways.                */
::method streamCipher
  use strict arg text, key, nonce      -- key (32 bytes) and nonce in hexadecimal digits
  numeric digits 20
  key = key~x2c~left(64, "00"x)
  inside = bitxor(key, copies("36"x, 64)) || nonce~x2c
  outside = bitxor(key, copies("5c"x, 64))
  stream = .mutableBuffer~new( , text~length + 32)
  do counter = 1 to (text~length + 31) % 32
    stream~append(self~sha256(outside || self~sha256(inside || counter~d2c(8))~x2c)~x2c)
  end
  return bitxor(text, stream~string~left(text~length))
::method random                      -- bytes as hexadecimal digits; "" when there are none
  use strict arg bytes
  signal on notReady name nothing
  source = .stream~new("/dev/urandom")
  given = source~charIn( , bytes)
  source~close
  if given~length == bytes then return given~c2x
nothing:
  return ""
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2026-12-31"

/* With the native SHA-256 of ooRexx 5.4's own checksum.cls: the desktop and  */
/* the Android app have it, a web page (5.3) has not.  Passwords by PBKDF2    */
/* with HMAC-SHA256 (RFC 8018), one block, over the Base64 of the password,   */
/* as NotNotesJavaKeys does it; only fewer rounds are practical.              */
::class NotNotesNativeKeys public subclass NotNotesPlainKeys
::method init
  expose checksum native
  native = .nil
  checksum = .nil
  signal on syntax name none
  loaded = .context~package~loadPackage("checksum.cls")
  checksum = loaded~publicClasses~at("CHECKSUM")["SHA256"]
  if \checksum~for("abc")~caselessEquals("BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD") then checksum = .nil
  if checksum \== .nil then do
    self~findNative
    /* nobody else makes crypto.cls fast: then this does, for SHA-256        */
    if .CryptoLibraryBuild~referenceSwitch == .nil then .CryptoLibraryBuild~referenceSwitch = .NotNotesHashSwitch~new(checksum)
  end
none:
/* The Android app 0.1-dev67 has crypto in C: it makes crypto.cls fast too.   */
/* Its PBKDF2 is used only when it answers as the loop below does, so that    */
/* nobody's password is refused by another way of counting.                   */
::method findNative private
  expose native
  signal on syntax name none
  found = .context~package~loadPackage("CryptoNative.cls")~publicClasses~at("CRYPTONATIVE")
  if found == .nil then return
  if \found~installed then return
  do password over .array~of("a", "P" || "C3A4"x || "ss w0rd", copies("long", 30))
    if found~pbkdf2(password~encodeBase64, "00112233445566778899AABBCCDDEEFF"x, 3)~c2x~lower \== self~loop(password, "00112233445566778899AABBCCDDEEFF", 3) then return
  end
  native = found
none:
::method isNative
  expose native
  return native \== .nil
::method works
  expose checksum
  return checksum \== .nil
::method method
  return "PBKDF2-SHA256"
::method rounds
  return 20000                         -- 0.4 seconds on the machine it was written on
::method isStrong
  return .true
::method sha256
  expose checksum
  use strict arg text
  return checksum~for(text)~lower
::method derive
  expose native
  use strict arg password, salt, rounds
  if native \== .nil then return native~pbkdf2(password~encodeBase64, salt~x2c, rounds)~c2x~lower
  return self~loop(password, salt, rounds)
::method loop private
  expose checksum
  use strict arg password, salt, rounds
  key = password~encodeBase64
  if key~length > 64 then key = checksum~for(key)~x2c
  key = key~left(64, "00"x)
  inside = bitxor(key, copies("36"x, 64))
  outside = bitxor(key, copies("5c"x, 64))
  last = checksum~for(outside || checksum~for(inside || salt~x2c || "00000001"x)~x2c)~x2c
  total = last
  do rounds - 1
    last = checksum~for(outside || checksum~for(inside || last)~x2c)~x2c
    total = bitxor(total, last)
  end
  return total~c2x~lower
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* What crypto.cls asks when it has a referenceSwitch.  Each question to the  */
/* desk has its session checked with .SHA256 of crypto.cls: 0.02 seconds and  */
/* more in ooRexx, nothing to speak of in checksum.cls.  Whatever else is     */
/* asked is answered with "do it yourself".                                   */
::class NotNotesHashSwitch public
::method init
  expose checksum
  use strict arg checksum
::method exactBytes unguarded
  use strict arg data
  return data
::method invokePure unguarded
  expose checksum
  use strict arg operation, request
  if operation == "crypto.sha256.digest/1" then return .NotNotesHashAnswer~new(.true, checksum~for(request["data_hex"])~lower)
  return .NotNotesHashAnswer~new(.false, "")
::method rejectPureCompleted unguarded
  use strict arg answer, code, detail
  return .NotNotesHashAnswer~new(.false, "")
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-02"
::class NotNotesHashAnswer
::method init
  expose handled value
  use strict arg handled, value
::attribute handled get
::attribute value get
::method evidence
  return .nil
::method code
  return "UNSUPPORTED"
::method fallbackAllowed
  return .true

/* ChaCha20 (RFC 8439), counter from 1.  crypto.cls has one too; this one     */
/* works on four characters at a time instead of hexadecimal digits, because  */
/* a phone has to encrypt some ten thousand of them while somebody waits.     */
::class NotNotesChaCha public
::method crypt class
  use strict arg text, key, nonce
  numeric digits 20
  start = .array~new(16)
  start[1] = "61707865"~x2d
  start[2] = "3320646E"~x2d
  start[3] = "79622D32"~x2d
  start[4] = "6B206574"~x2d
  bytes = key~x2c
  do i = 1 to 8
    start[4 + i] = bytes~substr(4 * i - 3, 4)~reverse~c2d
  end
  bytes = nonce~x2c
  do i = 1 to 3
    start[13 + i] = bytes~substr(4 * i - 3, 4)~reverse~c2d
  end
  stream = .mutableBuffer~new(, text~length + 64)
  do counter = 1 to (text~length + 63) % 64
    start[13] = counter
    stream~append(chachaBlock(start))
  end
  return bitxor(text, stream~string~left(text~length))
::method module_version class
  return "0.1-dev18"
::method module_lastChanged class
  return "2027-01-01"

::routine chachaBlock private
  use strict arg start
  numeric digits 20
  /* columns a and c as numbers' four characters, high byte first            */
  do i = 1 to 16
    x.i = start[i]~d2c(4)
  end
  do 10
    parse value "1 5 9 13 2 6 10 14 3 7 11 15 4 8 12 16 1 6 11 16 2 7 12 13 3 8 9 14 4 5 10 15" with rest
    do 8
      parse var rest a b c d rest
      xa = x.a; xb = x.b; xc = x.c; xd = x.d
      xa = d2c(c2d(xa) + c2d(xb), 4)
      xd = bitxor(xd, xa)
      xd = substr(xd, 3) || left(xd, 2)
      xc = d2c(c2d(xc) + c2d(xd), 4)
      n = c2d(bitxor(xb, xc)) * 4096
      xb = d2c(n // 4294967296 + n % 4294967296, 4)
      xa = d2c(c2d(xa) + c2d(xb), 4)
      xd = bitxor(xd, xa)
      xd = substr(xd, 2) || left(xd, 1)
      xc = d2c(c2d(xc) + c2d(xd), 4)
      n = c2d(bitxor(xb, xc)) * 128
      xb = d2c(n // 4294967296 + n % 4294967296, 4)
      x.a = xa; x.b = xb; x.c = xc; x.d = xd
    end
  end
  block = ""
  do i = 1 to 16
    block = block || reverse(d2c(c2d(x.i) + start[i], 4))
  end
  return block

::requires "crypto.cls"
