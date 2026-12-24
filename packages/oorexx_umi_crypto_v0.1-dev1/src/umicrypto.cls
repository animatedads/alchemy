/* umicrypto.cls -- the names a job calls.  ::requires "umicrypto.cls", or copy the lines a job needs: a routine is bound when the
   package loads, so without the injected library the package does not load (never a slow or silent substitute in Rexx).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Cryptography: OpenSSL 3.5.4 (Apache License 2.0). */
::routine UmiSha256        public external "LIBRARY umicrypto UmiSha256"         /* (bytes) -> hex */
::routine UmiSha512        public external "LIBRARY umicrypto UmiSha512"         /* (bytes) -> hex */
::routine UmiHmacSha256    public external "LIBRARY umicrypto UmiHmacSha256"     /* (key, bytes) -> hex */
::routine UmiSame          public external "LIBRARY umicrypto UmiSame"           /* (a, b) -> 1 or 0, in constant time */
::routine UmiEd25519Verify public external "LIBRARY umicrypto UmiEd25519Verify"  /* (public, bytes, signature) -> 1 or 0 */
::routine UmiEd25519Public public external "LIBRARY umicrypto UmiEd25519Public"  /* (private) -> public, raw bytes */
::routine UmiEd25519Sign   public external "LIBRARY umicrypto UmiEd25519Sign"    /* (private, bytes) -> signature, raw bytes */
::routine UmiCryptoVersion public external "LIBRARY umicrypto UmiCryptoVersion"
