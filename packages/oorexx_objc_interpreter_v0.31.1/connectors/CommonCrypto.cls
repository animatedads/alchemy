/* CommonCrypto.cls -- the digests of Apple's CommonCrypto/CommonDigest.h in one
 *  call, as a contract for the shared connector. No digest is computed here.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-26.
 *  commonCryptoContract()   the contract
 *  .CommonDigestModel       a provider for CC_SHA256 alone, with the SHA-256
 *                           that is in the connector (Luna / ChatGPT). For the
 *                           others give a provider of your own:
 *                           connector~override("CC_MD5", provider)
 *  .CommonDigestFrom~new(provider)   CC_MD5, CC_SHA256 and CC_SHA512 asked of a
 *                           provider for the contract "openssl" 0.1, such as
 *                           .OpenSslModelledProvider~new from the package
 *                           oorexx_rexxmas_connector_openssl (Claude, Fable 5.2)
 */
::requires "RexxmasConnector.cls"
::routine commonCryptoContract public
  h = .directory~new; c = .directory~new; n = "0a"x; t = "typedef unsigned int CC_LONG;" || n
  l = .LibraryContract~new("commoncrypto", "1", h)
  do x over .array~of("MD5 16", "SHA1 20", "SHA224 28", "SHA256 32", "SHA384 48", "SHA512 64")
    parse var x name size; t = t || "#define CC_"name"_DIGEST_LENGTH" size || n
    ps = .array~of(part("data", "BYTES_IN", "lengthParam", "len"), part("len", "INT", "bits", 32, "signed", 0), part("md", "BYTES_OUT", "count", size, "exact", 1))
    l~addFunction(.FunctionContract~new("CC_"name, ps, part("ret", "RETURN_ARG", "argument", "md")))
  end
  c["CommonCrypto/CommonDigest.h"] = t; c["CommonCrypto/CommonCrypto.h"] = t; h["C"] = c
  return .LibraryContract~new("commoncrypto", "1", h, l~functions)
::routine part
  d = .directory~new; do i = 3 to arg() by 2; d[arg(i)] = arg(i + 1); end
  return .ParamContract~new(arg(1), arg(2), d)
::class CommonDigestModel public subclass LibraryProvider
::method init
  self~init:super("rexxmas-sha256", "MODELLED", "canonical")
::method invoke
  use strict arg name, values
  if name \== "CC_SHA256" then raise syntax 88.900 array("this model has CC_SHA256 only, not" name)
  o = .directory~new; o["md"] = .ConnectorHash~sha256(values["data"])~x2c
  return .ConnectorResult~new("md", o)
::class CommonDigestFrom public subclass LibraryProvider
::method init
  expose under
  use strict arg under
  if \under~isA(.LibraryProvider) then raise syntax 88.900 array("a provider is wanted")
  self~init:super("commoncrypto-over:"under~id, under~kind, under~abi)
::method invoke
  expose under
  use strict arg name, values
  if wordpos(name, "CC_MD5 CC_SHA256 CC_SHA512") = 0 then raise syntax 88.900 array("the contract openssl 0.1 has no function for" name)
  v = .directory~new; v["d"] = values["data"]; v["n"] = values["len"]; v["md"] = values["md"]
  return .ConnectorResult~new("md", under~invoke(name~substr(4), v)~outputs)
