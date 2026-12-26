/* CppLibOpenSsl.cls - the digests of OpenSSL as entry points for programs that run on the Rexxmas C++ interpreter.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.

   A program writes  #include <openssl/sha.h>  (or <openssl/md5.h>) and calls SHA256(data, length, out). The C++ of the program is
   interpreted as always. The digest itself is not interpreted: it is done by the estate's crypto classes (oorexx_crypto). SHA-256 goes
   through the Foreign Runtime where its provider is installed and falls over to pure ooRexx where it is not; SHA-512 and MD5 have no
   Foreign Runtime provider in oorexx_crypto v0.8.7 and are pure ooRexx. The journal says which it was. Nothing is compiled.

   use:  e = .CppEngine~new; e~addLibrary(.CppLibOpenSsl~new); e~run(source, input)
         e~foreignJournal then has one entry for each call: library, function, input (SHA-256 of the bytes in), bytesIn, output (hex), provider.

   Entry points (one-shot forms, as in OpenSSL):  unsigned char* F(const unsigned char* d, size_t n, unsigned char* md)
   for F = SHA256, SHA512, MD5.  Macros: SHA256_DIGEST_LENGTH 32, SHA512_DIGEST_LENGTH 64, MD5_DIGEST_LENGTH 16.
   Refused by name: md == NULL (OpenSSL then writes to a static buffer; not modelled); SHA1, SHA224, SHA384 and the
   Init/Update/Final forms (no class for them here yet). */
::requires "CppInterpreter.cls"
::requires "crypto.cls"

::class CppLibOpenSsl public subclass CppLibrary
::constant module_version "38.1"
::constant module_lastChanged "2026-12-26"
::method name
  numeric digits 40
  return "openssl"
::method headers
  numeric digits 40
  sha = "#define SHA256_DIGEST_LENGTH 32" || "0a"x || "#define SHA512_DIGEST_LENGTH 64" || "0a"x
  md5 = "#define MD5_DIGEST_LENGTH 16" || "0a"x
  return .directory~new~~put(sha, "openssl/sha.h")~~put(md5, "openssl/md5.h")~~put(sha || md5, "openssl/evp.h")
::method functionNames
  numeric digits 40
  return "SHA256 SHA512 MD5 SHA1 SHA224 SHA384 SHA256_Init SHA256_Update SHA256_Final SHA512_Init SHA512_Update SHA512_Final MD5_Init MD5_Update MD5_Final"
::method call
  numeric digits 40
  use strict arg engine, name, args
  if wordpos(name, self~functionNames) = 0 then return .nil
  if wordpos(name, "SHA256 SHA512 MD5") = 0 then self~refuse(name)
  if args~items \= 3 then raise syntax 93.900 additional (name "takes 3 arguments - does not compile")
  null = args[3]~value = .nil; if \null then if args[3]~value~isA(.String) then null = args[3]~value == 0
  if null then self~refuse(name "with md == NULL, the static buffer of OpenSSL")
  many = args[2]~value; if \datatype(many, "W") | many < 0 then raise syntax 93.900 additional (name "with a length that is no count - UB refused")
  data = engine~bytesIn(args[1], many, name)
  engine~ensureCryptoProvider
  provider = "oorexx_crypto, pure ooRexx"                  /* said as it is: only SHA-256 has a Foreign Runtime provider in oorexx_crypto v0.8.7 */
  select
    when name == "SHA256" then do
      hex = .SHA256~new(data)~digest
      if .CryptoLibraryBuild~referenceSwitch \== .nil then provider = "oorexx_crypto, Foreign Runtime switch"      /* the class falls over to pure ooRexx by itself if the switch does not answer */
    end
    when name == "SHA512" then hex = .SHA512~new(data)~digest
    otherwise hex = .MD5~new(data)~digest
  end
  want = word("64 128 32", wordpos(name, "SHA256 SHA512 MD5"))
  if length(hex) \= want | \datatype(hex, "X") then raise syntax 93.900 additional (name ": the crypto class gave no digest")
  out = x2c(hex)
  engine~bytesOut(args[3], out, name)
  engine~journalForeign(self~name, name, data, out, provider)
  self~lastBuilt = args[3]
  return 1
