/* openssl.rex -- OpenSSL and CommonCrypto calls answered by the OpenSSL connector
 *  (package oorexx_rexxmas_connector_openssl v0.1, Claude Fable 5.2, and oorexx_crypto v0.8.7).
 *  Run by run_tests.sh where those packages are. The digests are those of Python's hashlib.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-26. */
e=.OcEngine~new; p=.OpenSslModelledProvider~new; e~addLibrary(.OpenSslConnector~modelled); e~addLibrary(.LibraryConnector~new(commonCryptoContract(), .CommonDigestFrom~new(p)))
s='#import <Foundation/Foundation.h>' || "0a"x || '#import <openssl/sha.h>' || "0a"x || '#include <openssl/evp.h>' || "0a"x || '#import <CommonCrypto/CommonCrypto.h>' || "0a"x || 'static void hex(unsigned char *h, int n) { while (n--) printf("%02x", *h++); printf("\n"); } int main(void){ unsigned char h[SHA512_DIGEST_LENGTH]; NSData *d = [@"abc" dataUsingEncoding:4]; hex(SHA256(d.bytes, d.length, h), 32); hex(CC_SHA256(d.bytes, (CC_LONG)d.length, h), 32); hex(SHA512(d.bytes, d.length, h), 64); hex(CC_SHA512(d.bytes, 3, h), 64); hex(MD5(d.bytes, 3, h), MD5_DIGEST_LENGTH); hex(CC_MD5(d.bytes, 3, h), 16); return 0; }'
e~keepJournal = .true; r = e~run(s); w = ""
do x over .array~of("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f", "900150983cd24fb0d6963f7d28e17f72"); w = w || x || "0a"x || x || "0a"x; end
ok = r["output"] == w & r["recording"]~library~items = 6
say word("WRONG right", ok + 1) "OpenSSL and CommonCrypto, six calls:" r["outcome"] r["code"]; exit \ok
::requires "OcEngine.cls"
::requires "OcRecord.cls"
::requires "RexxmasOpenSslConnector.cls"
::requires "CommonCrypto.cls"
