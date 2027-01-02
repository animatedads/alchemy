/* cryptocheck.rex: crypto.cls on the native library, against published answers and against itself in
   plain ooRexx.  The long comparison is crypto/tests/native_*.rex.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
passed = 0; failed = 0
call check .CryptoNative~installed, "crypto.cls has the native library:" .CryptoNative~library
call check .SHA256~new("abc")~digest == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA-256 of abc"
call check .SHA512~new("abc")~digest~left(32) == "ddaf35a193617abacc417349ae204131", "SHA-512 of abc"
call check .CryptoNative~hmacSha256("Jefe", "what do ya want for nothing?")~c2x~lower == "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843", "HMAC-SHA-256, RFC 4231"
call check .CryptoNative~pbkdf2("password", "salt", 4096)~c2x~lower == "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a", "PBKDF2"
seed = "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
keys = .Ed25519~keypair(seed)
call check keys["public"] == "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a", "Ed25519 key, RFC 8032"
signature = .Ed25519~sign("", seed)
call check .Ed25519~verify("", signature, keys["public"]) & \.Ed25519~verify("x", signature, keys["public"]), "Ed25519 signs and tells a change"
data = xrange("00"x, "ff"x); key = "0f"~copies(32); nonce = "a1"~copies(12)
fast = .array~of(.SHA256~new(data)~digest, .ChaCha20~encrypt(data, key, nonce), .HMACSHA512~digest("0b"~copies(20), data))
call check .CryptoNative~random(16) \== .CryptoNative~random(16), "random bytes differ"
call time "R"; do 200; x = .SHA256~new("a token")~digest; end; each = time("E") * 5
switch = .CryptoLibraryBuild~referenceSwitch; .CryptoLibraryBuild~referenceSwitch = .nil
slow = .array~of(.SHA256~new(data)~digest, .ChaCha20~encrypt(data, key, nonce), .HMACSHA512~digest("0b"~copies(20), data))
call time "R"; x = .SHA256~new("a token")~digest; plain = time("E") * 1000
.CryptoLibraryBuild~referenceSwitch = switch
do i = 1 to 3
  call check fast[i] == slow[i], "SHA-256 ChaCha20 HMAC-SHA-512"~word(i) "of all 256 bytes as in plain ooRexx"
end
say "a small SHA-256:" format(each, , 3) "ms; in plain ooRexx" format(plain, , 1) "ms"
call check each * 20 < plain, "it is more than twenty times as fast"
say
say "CRYPTOCHECK" passed "passed," failed "failed"
return failed
check:
  if arg(1) then do; passed = passed + 1; say "PASS " arg(2); end
  else do; failed = failed + 1; say "FAIL " arg(2); end
  return
::requires "crypto.cls"
::requires "CryptoNative.cls"
