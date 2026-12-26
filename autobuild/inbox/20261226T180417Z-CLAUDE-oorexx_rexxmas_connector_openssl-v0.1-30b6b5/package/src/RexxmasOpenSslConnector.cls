/* RexxmasOpenSslConnector.cls - the digests of OpenSSL as a library connector, for the C, C++ and Objective-C interpreters.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.
   The connector core (RexxmasConnector.cls, package oorexx_rexxmas_connector) is by Luna / ChatGPT; this file only uses it.

   What is here:
     .OpenSslContract~digests            the LibraryContract: SHA256, SHA512, MD5 in the one-shot form of OpenSSL
     .OpenSslModelledProvider~new        a MODELLED provider: the digest is done by the estate's crypto classes (oorexx_crypto)
     .OpenSslConnector~modelled          a LibraryConnector of the two, ready for an engine adapter

   The one-shot form:  unsigned char* F(const unsigned char* d, size_t n, unsigned char* md)
     d   BYTES_IN, its length is n      copied unchanged
     n   INT, 64 bits, no sign          size_t of the guest goes as a number, so the width of the guest does not matter
     md  BYTES_OUT, exactly 32, 64 or 16 bytes
     the return value is md

   No OpenSSL is loaded. SHA-256 goes through the Foreign Runtime switch of oorexx_crypto where that is installed and is pure ooRexx
   where it is not; SHA-512 and MD5 are pure ooRexx (oorexx_crypto v0.8.7 has no Foreign Runtime provider for them).
   The provider id says which it was when the provider was made.
   Not here: SHA1, SHA224, SHA384, the Init/Update/Final forms (stateful; the core v0.1 has no handles), md == NULL. */
::requires "RexxmasConnector.cls"
::requires "crypto.cls"

::class OpenSslContract public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-26"
::method digests class                      /* the contract of the three digests */
  numeric digits 40
  sha = "#define SHA256_DIGEST_LENGTH 32" || "0a"x || "#define SHA512_DIGEST_LENGTH 64" || "0a"x
  md5 = "#define MD5_DIGEST_LENGTH 16" || "0a"x
  one = .directory~new~~put(sha, "openssl/sha.h")~~put(md5, "openssl/md5.h")~~put(sha || md5, "openssl/evp.h")
  headers = .directory~new~~put(one, "c")~~put(one, "c++")~~put(one, "objc")
  contract = .LibraryContract~new("openssl", "0.1", headers)
  sizes = .directory~new~~put(32, "SHA256")~~put(64, "SHA512")~~put(16, "MD5")
  do name over sizes
    params = .array~new
    params~append(.ParamContract~new("d", "BYTES_IN", .directory~new~~put("n", "lengthParam")))
    params~append(.ParamContract~new("n", "INT", .directory~new~~put(64, "bits")~~put(0, "signed")))
    params~append(.ParamContract~new("md", "BYTES_OUT", .directory~new~~put(sizes[name], "count")~~put(1, "exact")))
    contract~addFunction(.FunctionContract~new(name, params, .ParamContract~new("return", "RETURN_ARG", .directory~new~~put("md", "argument"))))
  end
  return contract

::class OpenSslModelledProvider public subclass LibraryProvider
::constant module_version "0.1"
::constant module_lastChanged "2026-12-26"
::method init
  numeric digits 40
  self~installSwitch
  id = "oorexx_crypto"                         /* which way SHA-256 goes is fixed when the provider is made, and is in its id */
  if .CryptoLibraryBuild~referenceSwitch \== .nil then id = "oorexx_crypto+foreign-runtime-sha256"
  self~init:super(id, "MODELLED", "canonical-bytes")
::method installSwitch                      /* the estate rule: crypto goes through the Foreign Runtime where crypto supports it; pure ooRexx is the fall-over */
  numeric digits 40
  if .CryptoLibraryBuild~referenceSwitch \== .nil then return
  signal on syntax name stayPure
  package = .context~package
  package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer = package~findClass("CryptoForeignRuntimeInstaller")
  if installer \== .nil then installer~install
  return
  stayPure: return
::method invoke
  numeric digits 40
  use strict arg name, values
  data = values["d"]
  select
    when name == "SHA256" then hex = .SHA256~new(data)~digest
    when name == "SHA512" then hex = .SHA512~new(data)~digest
    when name == "MD5" then hex = .MD5~new(data)~digest
    otherwise raise syntax 93.900 additional ("OPENSSL_PROVIDER: no function" name)
  end
  if \datatype(hex, "X") | length(hex) \= 2 * values["md"] then raise syntax 93.900 additional ("OPENSSL_PROVIDER:" name "gave no digest")
  return .ConnectorResult~new("md", .directory~new~~put(x2c(hex), "md"))

::class OpenSslConnector public
::constant module_version "0.1"
::constant module_lastChanged "2026-12-26"
::method modelled class                     /* a connector with the modelled provider */
  numeric digits 40
  return .LibraryConnector~new(.OpenSslContract~digests, .OpenSslModelledProvider~new)
