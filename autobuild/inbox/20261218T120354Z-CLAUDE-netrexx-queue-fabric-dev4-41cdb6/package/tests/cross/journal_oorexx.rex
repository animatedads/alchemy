/* journal_oorexx.rex MODE FILE -- the ooRexx end of the authenticated-journal cross-test, with Queue Fabric dev11's
   own QueueHmacSha512RecordProtector and QueueEd25519CheckpointAuthority (QfJournalCross.nrx is the other end).
     write FILE   protect the test journal; FILE gets one "STREAM<tab>LINE" per record, in write order
     read FILE    unprotect FILE (written by NetRexx), printing "STREAM c2x(payload)" per record
   Keys: HMAC K1 = SHA-256("k1"), K2 = SHA-256("k2") from record 7 of JOBS.INBOX on; Ed25519 checkpoint key CP1,
   seed SHA-256("checkpoint"); a checkpoint every 4 records per stream.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg mode file .
k1 = .SHA256~new("k1")~digest; k2 = .SHA256~new("k2")~digest
seed = .SHA256~new("checkpoint")~digest
auth = .QueueEd25519CheckpointAuthority~new("CP1", seed)
p = .QueueHmacSha512RecordProtector~new("K1", k1, auth, 4)
ignore = p~addTrustedKey("K2", k2)
if mode == "write" then do
  out = .stream~new(file); out~open("write replace")
  do i = 1 to 12
    if i = 7 then ignore = p~rotateKey("K2", k2)
    out~lineout("jobs.inbox" || "09"x || p~protect("jobs.inbox", payload(i)))
    if i // 3 = 0 then out~lineout("Audit" || "09"x || p~protect("Audit", "audit" i))
  end
  out~close
  exit 0
end
in = .stream~new(file); in~open("read")
started = .set~new
do while in~lines > 0
  parse value in~linein with stream "09"x line
  key = stream~translate
  if \started~hasIndex(key) then do; ignore = p~beginRead(stream); started~put(key); end
  say key c2x(p~unprotect(stream, line))
end
in~close
exit 0

payload: procedure
  use arg i
  select
    when i = 1 then return "record one"
    when i = 2 then do; s = ""; do b = 0 to 255; s = s || d2c(b); end; return s; end
    when i = 3 then return ""
    when i = 4 then return "Jos" || "c3a9"x
    otherwise return "block" i
  end
::requires "ObjectQueueCrypto.cls"
