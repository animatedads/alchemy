/* As400Des.cls - the way of Cryptographic Support/400 to libcrypto, through the estate's Foreign Runtime.  Bytes in, bytes out.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The cipher and the random bytes: the OpenSSL Project.
 * There is no cipher here, and no substitute in Rexx: without the Foreign Runtime and libcrypto a cryptographic command ends with ALC0064.
 * DES with one key is triple DES with that key three times.  So libcrypto does it with what every OpenSSL 3 has; its plain DES
 * is in a module that many machines are without.
 * DES has been breakable for decades: nothing that needs a secret today belongs under it. */
::requires "As400Core.cls"
/* so many characters out of an alphabet, each as likely as the others, that nobody can guess */
::routine as400Unguessable public
  use strict arg n, alphabet
  m = 256 - 256 // alphabet~length; t = ""; do while t~length < n; do c over .As400Des~random(n * 2)~makeArray(""); if c~c2d < m & t~length < n then t = t || alphabet~substr(c~c2d // alphabet~length + 1, 1); end; end; return t

::class As400Des public
::method runtime class private             /* loaded at the first use: the platform itself runs without it */
  expose library foreign
  if var("LIBRARY") then return library
  signal on syntax name without
  foreign = .context~package~loadPackage("foreign.cls")~publicClasses["FOREIGN"]
  here = filespec("location", .context~package~name); library = foreign~load(here"../native/openssl_des.bridge.json"); signal off syntax
  return library
without:
  c = condition("O"); drop library
  call as400Escape "ALC0064", "Cryptography goes through the Foreign Runtime to libcrypto, and that is not here:" c~message
::method engine class                      /* what does the work, for a person */
  return self~runtime~providerPath
::method run class private                 /* back: decrypt.  data has whole blocks */
  expose foreign
  use strict arg how, key, data, first, back
  if key~length \= 8 then raise syntax 93.900 array("A DES key has 8 bytes, not" key~length".")
  if data~length // 8 \= 0 then raise syntax 93.900 array("DES takes whole blocks of 8 bytes, not" data~length "bytes.")
  if data == "" then return ""
  l = self~runtime; c = l~ctx_new; size = l~struct("I32Box"); size~set("value", 0); out = foreign~buffer(data~length + 8)
  if how == "ECB" then cipher = l~ede3_ecb; else cipher = l~ede3_cbc
  ok = l~cipher_start(c, cipher, .nil, key || key || key, first, 1 - back) = 1
  if ok then ok = l~cipher_padding(c, 0) = 1
  if ok then ok = l~cipher_update(c, out, size, data, data~length) = 1
  n = size~get("value"); r = ""; if ok & n = data~length then r = out~bytes~left(n)
  c~close; size~close; out~close
  if r == "" then call as400Escape "ALC0064", "libcrypto refused the" how "operation."
  return r
/* ---- 8 bytes each time, with nothing between them ---- */
::method encrypt class
  use strict arg key, data
  return self~run("ECB", key, data, copies("00"x, 8), .false)
::method decrypt class
  use strict arg key, data
  return self~run("ECB", key, data, copies("00"x, 8), .true)
/* Cipher block chaining (SC41-3342, 2-1 to 2-3).  A last piece of less than 8 bytes is taken together with the block before it, encrypted once
 * more; without such a block, with the initial chaining value */
::method chain class
  use strict arg key, data, first
  n = data~length - data~length // 8; r = self~run("CBC", key, data~left(n), first, .false)
  if n = data~length then return r
  before = first; if n > 0 then before = r~right(8); rest = data~substr(n + 1)
  return r || rest~bitXor(self~encrypt(key, before)~left(rest~length))
::method unchain class
  use strict arg key, data, first
  n = data~length - data~length // 8; r = self~run("CBC", key, data~left(n), first, .true)
  if n = data~length then return r
  before = first; if n > 0 then before = data~substr(n - 7, 8); rest = data~substr(n + 1)
  return r || rest~bitXor(self~encrypt(key, before)~left(rest~length))
::method random class                      /* so many bytes that nobody can guess */
  expose foreign
  use strict arg n
  l = self~runtime; b = foreign~buffer(n); ok = l~rand_bytes(b, n) = 1; r = b~bytes; b~close
  if \ok then call as400Escape "ALC0064", "libcrypto has no random bytes now."
  return r
/* ---- the parity of a key: no cryptography, only counting ---- */
::method odd class                         /* has every byte an odd number of ones? */
  use strict arg key
  do c over key~makeArray(""); if c~c2x~x2b~countStr("1") // 2 = 0 then return .false; end; return .true
::method madeOdd class                     /* the last bit of a byte makes it so */
  use strict arg key
  t = ""; do c over key~makeArray(""); if c~c2x~x2b~countStr("1") // 2 = 0 then c = c~bitXor("01"x); t = t || c; end; return t
