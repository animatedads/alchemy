/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesJavaKeys.cls: the same messages as NotNotesPlainKeys, done by      */
/* Java's own library through BSF4ooRexx.  Loaded by notNotesDesktop.rex only.*/
/* PBKDF2-SHA256 here is PBKDF2WithHmacSHA256 over the Base64 text of the     */
/* password, so that every device gives Java the same characters.             */
::class NotNotesJavaKeys public
::method init
  expose hex factory digester decoder random
  hex = bsf.loadClass("java.util.HexFormat")~of
  factory = bsf.loadClass("javax.crypto.SecretKeyFactory")~getInstance("PBKDF2WithHmacSHA256")
  digester = bsf.loadClass("java.security.MessageDigest")~getInstance("SHA-256")
  decoder = bsf.loadClass("java.util.Base64")~getDecoder
  random = .bsf~new("java.security.SecureRandom")
::method method
  return "PBKDF2-SHA256"
::method rounds
  return 600000
::method isStrong
  return .true
::method derive
  expose hex factory
  use strict arg password, salt, rounds
  letters = .bsf~new("java.lang.String", password~encodeBase64)~toCharArray
  spec = .bsf~new("javax.crypto.spec.PBEKeySpec", letters, hex~parseHex(salt~lower), rounds, 256)
  answer = hex~formatHex(factory~generateSecret(spec)~getEncoded)
  spec~clearPassword
  return answer
::method sha256
  expose hex digester decoder
  use strict arg text
  return hex~formatHex(digester~digest(decoder~decode(text~encodeBase64)))
::method cipher
  expose hex decoder
  use strict arg text, key, nonce
  machine = bsf.loadClass("javax.crypto.Cipher")~getInstance("ChaCha20")
  keySpec = .bsf~new("javax.crypto.spec.SecretKeySpec", hex~parseHex(key~lower), "ChaCha20")
  start = .bsf~new("javax.crypto.spec.ChaCha20ParameterSpec", hex~parseHex(nonce~lower), 1)
  machine~bsf.invoke("init", 1, keySpec, start)  -- INIT is ooRexx's own                   -- 1: ENCRYPT_MODE; decrypting is the same
  return hex~formatHex(machine~doFinal(decoder~decode(text~encodeBase64)))~x2c
::method streamCipher                -- as NotNotesPlainKeys has it
  use strict arg text, key, nonce
  native = .NotNotesNativeKeys~new      -- ooRexx 5.4: 1 MB a second, Java from here a fifth of that
  if native~works then return native~streamCipher(text, key, nonce)
  return self~javaStream(text, key, nonce)
::method javaStream
  expose hex
  use strict arg text, key, nonce
  numeric digits 20
  mac = bsf.loadClass("javax.crypto.Mac")~getInstance("HmacSHA256")
  mac~bsf.invoke("init", .bsf~new("javax.crypto.spec.SecretKeySpec", hex~parseHex(key~lower), "HmacSHA256"))
  stream = .mutableBuffer~new( , text~length + 32)
  do counter = 1 to (text~length + 31) % 32
    stream~append(hex~formatHex(mac~doFinal(hex~parseHex(nonce~lower || counter~d2x(16)~lower)))~x2c)
  end
  return bitxor(text, stream~string~left(text~length))
::method random
  expose random
  use strict arg bytes
  -- a java.math.BigInteger of that many random bits, written with all its digits
  number = .bsf~new("java.math.BigInteger", bytes * 8, random)
  return number~toString(16)~right(bytes * 2, "0")~upper
::method module_version
  return "0.1-dev13"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesKeys.cls"
::requires "BSF.CLS"
