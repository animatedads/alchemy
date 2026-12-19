/* seal_oorexx.rex -- the QFXTP seal of fixed inputs by the estate's own ooRexx (QueueXTPCrypto~seal, carrier/kit,
   with crypto.cls's HMACSHA512 and ChaCha20, as QueueHmacSha512 forwards to them).  Prints cipherHex and tag.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026. */
key="00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
profile="queue.transport/2-over-xtp/0.1"
nonce="ab"~copies(32)
plain="DELIVER|71756575652E7472616E73706F72742F32|414243"||"0a"x||"line two é"
rootText=profile||"0a"x||"C2S"||"0a"x||"T1-abababab"||"0a"x||"GRID.MI1"||"0a"x||"GRID.MU-LON"||"0a"x||"IN.MI1"||"0a"x||"grid-peer"||"0a"x||"k1"||"0a"x||nonce
root=.HMACSHA512~digest(key,rootText)
encKey=.HMACSHA512~digest(root,"ENC")~left(64)
macKey=.HMACSHA512~digest(root,"MAC")
streamNonce=.HMACSHA512~digest(root,"NONCE")~left(24)
cipher=.ChaCha20~encrypt(plain,encKey,streamNonce)
cipherHex=c2x(cipher)~lower
tag=.HMACSHA512~digest(macKey,rootText||"0a"x||cipherHex)
say "cipher" cipherHex
say "tag" tag
::requires "crypto.cls"
