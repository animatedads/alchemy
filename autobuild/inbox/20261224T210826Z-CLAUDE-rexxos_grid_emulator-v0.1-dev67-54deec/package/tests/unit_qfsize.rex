/* unit_qfsize.rex RUNDIR -- what the genuine grid's Queue Fabric sender refuses, the emulator refuses too, and says so
   (rexxos_grid_emulator v0.1-dev26).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat, 13 Dec 2026.
   REQ-00011425 (Claude (Opus 5.5), node-deploy chat): dev22 cut every big message into pieces, so a task sending 10 KB
   passed here and failed on ED209M.  Two units, A and B, each a GridQf with the grid kit's receiver, in one process:
     - small and 2 KB messages go whole, with no note;
     - the largest message that goes whole is found by the transport's own check (bisection) and printed;
     - a 10 KB message is refused by the sender (XTP_FRAME_TOO_LARGE), noted, then carried in pieces and arrives whole;
     - GRID_QF_STRICT=1: the same message is refused and not sent, as on the genuine grid;
     - after each refusal the lane still carries the next message. */
parse arg run .
pass=0; fail=0
signal on syntax name broken
provider=gridInstallCrypto()
call value "XTP_ROUTE_FILE", run"/routes.tsv", "ENVIRONMENT"
key=.CryptoHash~hashString("unit_qfsize"date("S")time("L"), "SHA256")~lower
notes=.Notes~new
a=.GridQf~new("A", run, key); a~reporter=notes
b=.GridQf~new("B", run, key); b~reporter=notes
pa=a~listen(.array~of("B")); pb=b~listen(.array~of("A"))
call check pa>0 & pb>0, "two units listening through the grid kit's QueueXtpSessionService (ports" pa pb")"
call trip "small", "hello"
call check notes~count=0, "a small message goes whole, with no note"
call trip "2k", copies("x", 2000)
call check notes~count=0, "a 2000-byte string goes whole, with no note"
lo=2000; hi=12000                         /* the largest string that goes whole, by the transport's own check */
call value "GRID_QF_STRICT", "1", "ENVIRONMENT"
do while hi-lo>16
  mid=(lo+hi)%2
  m=.directory~new; m["type"]="SIZE"; m["body"]=copies("y", mid)
  if a~send("B", pb, m) then do; lo=mid; ignore=waitFor(b, "SIZE"); end; else hi=mid
end
say "INFO the largest string that goes whole is about" lo "bytes (genuine sender's check; next refused at" hi")"
call check lo>2000 & lo<4000, "the genuine limit is about 2.6 KB of payload, as measured on the kit (REQ-00011421)"
notes~clear
m=.directory~new; m["type"]="MID"; m["body"]=copies("m", 3000)
ok=a~send("B", pb, m)
call check \ok & notes~has("was refused by the sender (XTP_FRAME_TOO_LARGE)"), "3000 bytes: sent whole, refused by the transport's own check, taken out of the lane"
call trip "after-mid", "next"
notes~clear
m=.directory~new; m["type"]="BIG"; m["body"]=copies("z", 10000)
ok=a~send("B", pb, m)
call check \ok & a~lastError~pos("XTP_FRAME_TOO_LARGE")>0, "GRID_QF_STRICT=1: a 10 KB message is refused by the sender, not sent ("a~lastError")"
call check notes~has("QF TOO BIG A to B: a BIG message") & notes~has("GRID_QF_STRICT=1, so it is not sent"), "and the refusal is a line in the log"
call trip "after-strict", "still here"
call value "GRID_QF_STRICT", "", "ENVIRONMENT"
notes~clear
m=.directory~new; m["type"]="BIG"; m["body"]=copies("z", 10000)
call check a~send("B", pb, m), "without GRID_QF_STRICT the 10 KB message is sent in pieces"
g=waitFor(b, "BIG")
call check g\==.nil, "and arrives whole"
if g\==.nil then call check g["body"]==copies("z", 10000), "byte for byte"
call check notes~has("the genuine grid would not deliver it") & notes~has("pieces"), "the log says the genuine grid would not deliver it"
call trip "after-pieces", "and here"
/* dev51 (REQ-00012389, the cREXX MI chat): bad pieces are refused with a coded note naming the sender; the
   receiver keeps going.  A blank-padded last piece (a cREXX substr pads past the end) killed MU-SJC's pump with 93.931. */
m=.directory~new; m["type"]="PADDED"; m["body"]=copies("p", 3000)
enc=b~codec~encode(m); half=(enc~length+1)%2
call check b~piece(piece("MI9.1", 1, 2, "<"enc~left(half)">"))==.nil, "the first of two pieces is kept"
call check b~piece(piece("MI9.1", 2, 2, "<"enc~substr(half+1)copies(" ", 40)">"))==.nil, "a blank-padded last piece is refused, not raised"
call check notes~has("QF PIECE REFUSED from MI9: QFCHUNK_UNDECODABLE id MI9.1"), "QFCHUNK_UNDECODABLE, naming the sender"
call check b~piece(piece("MI9.2", 1, 1, enc~left(10)))==.nil & notes~has("QF PIECE REFUSED from MI9: QFCHUNK_BAD id MI9.2") & notes~has("not framed"), "an unframed piece: QFCHUNK_BAD"
call check b~piece(piece("MI9.3", 3, 2, "<x>"))==.nil & notes~has("seq 3 is outside 1 to 2"), "seq outside 1 to n: QFCHUNK_BAD"
call check b~piece(piece("MI9.4", 1, "two", "<x>"))==.nil & notes~has("n is not a whole number"), "n not a whole number: QFCHUNK_BAD"
x=b~piece(piece("MI9.5", 1, 3, "<x>")); call check b~piece(piece("MI9.5", 2, 2, "<y>"))==.nil & notes~has("n 2 differs from the set's 3"), "n changed within a set: QFCHUNK_BAD"
call check b~piece(piece("MI9.6", 1, 2, "<"enc~left(half)">"))==.nil, "a good set after bad ones: first piece kept"
g=b~piece(piece("MI9.6", 2, 2, "<"enc~substr(half+1)">"))
call check g\==.nil, "and the set completes"
if g\==.nil then call check g["body"]==copies("p", 3000), "byte for byte"
call trip "after-bad-pieces", "the lane still carries"
a~close; b~close
say "RESULT pass="pass "fail="fail
exit fail>0
broken:
  say "FAIL error" condition("O")["CODE"] condition("O")["MESSAGE"] "line" sigl
  if var("A") then a~close; if var("B") then b~close
  exit 2

trip: procedure expose a b pb pass fail notes
  use arg tag, body
  m=.directory~new; m["type"]="T-"tag; m["body"]=body
  ok=a~send("B", pb, m)
  g=.nil; if ok then g=waitFor(b, "T-"tag)
  call check ok & g\==.nil, "message" tag "("body~length "bytes) delivered"
  return
check: procedure expose pass fail
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end
  else do; fail+=1; say "FAIL" what; end
  return
piece: procedure
  use arg id, seq, n, data
  d=.directory~new; d["type"]="QFCHUNK"; d["id"]=id; d["seq"]=seq; d["n"]=n; d["data"]=data
  return d
waitFor: procedure
  use arg q, type
  do 200
    m=q~recv
    if m\==.nil then do; if m["type"]==type then return m; iterate; end
    call SysSleep 0.05
  end
  return .nil
::class Notes
::method init
  expose lines
  lines=.array~new
::method qfNote unguarded
  expose lines
  use strict arg text
  lines~append(text); say "NOTE" text
::method count
  expose lines
  return lines~items
::method clear
  expose lines
  lines=.array~new
::method has
  expose lines
  use strict arg t
  do l over lines; if l~pos(t)>0 then return .true; end
  return .false
::requires "GridEmulator.cls"
