/* Explicit portable ooRexx compatibility vector: not a service execution mode. */
parse source . . .
seed = "9d61b19deffd5a60ba844af492ec2cc4" || -
       "4449c5697b326919703bac031cae7f60"
pub = "d75a980182b10ab7d54bfed3c964073a" || -
      "0ee172f3daa62325af021a68f707511a"
portable = .NotNotesDetachedSignature~new("REFERENCE_TEST")
digest = .SHA256~new("portable evidence")~digest
proof = portable~sign("STORE:TEST","DOCUMENT:17",7,digest,"ALICE","APPROVE","2026-12-07T19:31:00Z","KEY:ALICE:1",seed)
if \portable~verify(proof,"STORE:TEST","DOCUMENT:17",7,digest,"ALICE","KEY:ALICE:1",pub) then exit 1
say "NOTNOTES_DETACHED_SIGNING_REFERENCE_PASS"
exit 0
::requires "NotNotesDetachedSignature.cls"
