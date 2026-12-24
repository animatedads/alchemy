/* umicrypto on Linux: published vectors, refusals, and four threads at once.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
pass=0; fail=0
call c UmiSha256("")=="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "SHA-256 of nothing"
call c UmiSha256("abc")=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA-256 abc (FIPS 180-4)"
call c UmiSha256(copies("a", 1000000))=="cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0", "SHA-256 of a million a"
call c UmiSha512("abc")=="ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f", "SHA-512 abc"
call c UmiHmacSha256(copies("0b"x, 20), "Hi There")=="b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7", "HMAC RFC 4231 case 1"
call c UmiHmacSha256("Jefe", "what do ya want for nothing?")=="5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843", "HMAC RFC 4231 case 2"
call c UmiHmacSha256(copies("aa"x, 131), "Test Using Larger Than Block-Size Key - Hash Key First")=="60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54", "HMAC RFC 4231 case 6"
/* RFC 8032 7.1, tests 1 to 3: published test keys */
call ed "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60", "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a", "", "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
call ed "4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb", "3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c", "72", "92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00"
call ed "c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7", "fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025", "af82", "6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a"
call c UmiSame("abc", "abc")=1 & UmiSame("abc", "abd")=0 & UmiSame("abc", "ab")=0 & UmiSame("", "")=1, "UmiSame"
call c refused("Sign")  & refused("Public") & refused("Verify"), "a key that is not 32 bytes is an error, not an answer"
call c UmiEd25519Verify(copies("00"x, 32), "x", "short")=0, "a signature of the wrong length is not valid"
k=copies("07"x, 32); p=UmiEd25519Public(k); a=.array~new
do t=1 to 4; a~append(.busy~new~start("run", k, p, t)); end
ok=.true; do x over a; if x~result\==1 then ok=.false; end
call c ok, "four threads, 200 signatures each, every one verifies and is the same twice"
say "umicrypto:" UmiCryptoVersion() "pass="pass "fail="fail; exit fail>0
c: procedure expose pass fail; use arg ok, what; if ok=1 then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end; return
ed: procedure expose pass fail
  use arg sk, pk, m, sig; sk=sk~x2c; pk=pk~x2c; m=m~x2c; sig=sig~x2c
  t=sig~bitXor("01"x)
  call c UmiEd25519Public(sk)==pk & UmiEd25519Sign(sk, m)==sig & UmiEd25519Verify(pk, m, sig)=1 & UmiEd25519Verify(pk, m||"x", sig)=0 & UmiEd25519Verify(pk, m, t)=0, "Ed25519 RFC 8032, message of" m~length "bytes: public key, signature, and two forgeries refused"
  return
refused: procedure
  use arg w; signal on syntax
  if w=="Sign" then x=UmiEd25519Sign("short", "x"); else if w=="Public" then x=UmiEd25519Public("short"); else x=UmiEd25519Verify("short", "x", copies("0", 64))
  return .false
syntax: return condition("O")~code=88.900 | condition("O")~code~left(2)==40 | condition("O")~code~left(2)==88
::class busy
::method run
  use arg k, p, t; ok=1
  do i=1 to 200; m=t"."i; s=UmiEd25519Sign(k, m); if UmiEd25519Verify(p, m, s)\=1 | UmiEd25519Sign(k, m)\==s then ok=0; end
  return ok
::requires "umicrypto.cls"
