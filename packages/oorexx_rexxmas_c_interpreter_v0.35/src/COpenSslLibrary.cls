/* C-only prototype metadata for Claude's published OpenSSL contract/provider.
   No algorithm or OpenSSL provider implementation in this adapter. */
::requires "CConnectorLibrary.cls"
::requires "RexxmasOpenSslConnector.cls"
::class COpenSslLibrary public subclass CConnectorLibrary
::method contractForC class
  c=.OpenSslContract~digests
  headers=c~headers~copy; h=headers["c"]~copy
  nl="0a"x
  sha="#include <stddef.h>"||nl||"unsigned char *SHA256(const unsigned char *d,size_t n,unsigned char *md);"||nl||"unsigned char *SHA512(const unsigned char *d,size_t n,unsigned char *md);"||nl
  md5="#include <stddef.h>"||nl||"unsigned char *MD5(const unsigned char *d,size_t n,unsigned char *md);"||nl
  h["openssl/sha.h"]=h["openssl/sha.h"]||sha
  h["openssl/md5.h"]=h["openssl/md5.h"]||md5
  headers["c"]=h
  return .LibraryContract~new(c~library,c~contractVersion,headers,c~functions)
::method modelled class
  return self~new(self~contractForC,.OpenSslModelledProvider~new)
