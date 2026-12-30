/* UmiWire.cls -- the records between an MI that controls a run and the starter that runs it: one RUN out, one ANSWER back.
 * rexxos_umi_starter v0.1-dev1.  Architecture: Tom Dyer (24 Dec 2026: "umi run outside the mi that controls the run for them").
 * Coding: Claude (Opus 5.6), grid chat.
 *
 * A record is a byte string: 8 bytes of kind, then each field in the order below as a 32-bit little-endian length and its bytes,
 * and nothing after the last.  No names travel, so there is one way to write a record and one way to read it.  Both ends read
 * the other's records as hostile input: a wrong length, a field too many or too few, or a value out of its form refuses the whole.
 *
 *   UMIRUN01  id zone heap libraries sha source entry job step attempt args deadline wait slots ops
 *   UMIANS01  id status code msg output sha256 waited ran slots log errors place
 *   UMISTO01  id                      stop that run
 *   UMIASK01  id                      what can you do
 *   UMICAN01  id zones most running waiting heap freemb guest libraries
 *   UMIMSG01  id op data              a message of the running µMI to its MI (the starter passes it on)
 *   UMIREP01  id status data          the MI's answer: OK and data, or ERROR and its text
 *
 * ops: the operations the MI offers to this run, or nothing; without them the µMI has no message slot.
 * sha is the program's SHA-256; source may be empty when the place was sent the same program before (it answers SEND_PROGRAM when
 * it does not have it any more, and the run is sent again with the program).
 * slots is a record of its own inside: for each slot kind, name, capacity and bytes, as fields.
 */
::class UmiWire public
::constant FIELDS_UMIRUN01 "id zone heap libraries sha source entry job step attempt args deadline wait slots ops"
::constant FIELDS_UMIANS01 "id status code msg output sha256 waited ran slots log errors place"
::constant FIELDS_UMISTO01 "id"
::constant FIELDS_UMIASK01 "id"
::constant FIELDS_UMICAN01 "id zones most running waiting heap freemb guest libraries"
::constant FIELDS_UMIMSG01 "id op data"
::constant FIELDS_UMIREP01 "id status data"
::constant KINDS "UMIRUN01 UMIANS01 UMISTO01 UMIASK01 UMICAN01 UMIMSG01 UMIREP01"
::constant MOST 34603008                  /* 33 MiB: a record; dev7: a message of 32 MiB and its fields */
::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-30"
::method fields class
  use strict arg kind
  if wordpos(kind, self~KINDS)=0 then return ""
  return self~send("FIELDS_"kind)
::method pack class                       /* kind, a directory of its fields */
  use strict arg kind, d
  names=self~fields(kind)
  if names=="" then raise syntax 93.900 array("µMI record: no kind" umiShort(kind, 16))
  b=.mutableBuffer~new(kind)
  do n over names~makeArray(" ")
    v=d[n]; if v==.nil then raise syntax 93.900 array("µMI record" kind": no" n)
    v=v~string; b~append(umiLe4(v~length), v)
  end
  if b~length>self~MOST then raise syntax 93.900 array("µMI record" kind":" b~length "bytes, more than" self~MOST)
  return b~string
/* a directory with "kind" and the fields, or a string that says what is wrong */
::method unpack class
  use strict arg b
  if \b~isA(.string) then return "not a byte string"
  if b~length<8 then return "shorter than a kind"
  if b~length>self~MOST then return b~length "bytes, more than" self~MOST
  kind=b~left(8); names=self~fields(kind)
  if names=="" then return "no known kind"
  d=.directory~new; d["kind"]=kind; at=9
  do n over names~makeArray(" ")
    if at+3>b~length then return kind "ends before" n
    k=umiLe(b, at); at+=4
    if k>b~length-at+1 then return kind": the length of" n "goes past the end"
    d[n]=b~substr(at, k); at+=k
  end
  if at\=b~length+1 then return kind": bytes after its last field"
  return d
/* slots: an array of directories kind name cap bytes, and back */
::method packSlots class
  use strict arg list
  b=.mutableBuffer~new
  do s over list
    do v over .array~of(s["kind"], s["name"], s["cap"], s["bytes"]); v=v~string; b~append(umiLe4(v~length), v); end
  end
  return b~string
::method unpackSlots class
  use strict arg b, most=80
  a=.array~new; at=1
  do while at<=b~length
    v=.array~new
    do 4
      if at+3>b~length then return "a slot is cut short"
      k=umiLe(b, at); at+=4
      if k>b~length-at+1 then return "a slot goes past the end"
      v~append(b~substr(at, k)); at+=k
    end
    if a~items>=most then return "more than" most "slots"
    if wordpos(v[1], "INPUT WORK OUTPUT")=0 then return "a slot of no known kind"
    if \umiWhole(v[3], 0, 16777216) then return "a slot's capacity is not 0 to 16777216"
    if v[4]~length>v[3] then return "a slot holds more than its capacity"
    d=.directory~new; d["kind"]=v[1]; d["name"]=v[2]; d["cap"]=v[3]; d["bytes"]=v[4]; a~append(d)
  end
  return a

::routine umiLe4
  use strict arg n
  return n~d2x~right(8, "0")~x2c~reverse
::routine umiLe                            /* four bytes are up to ten digits */
  use strict arg b, at
  numeric digits 12
  return b~substr(at, 4)~reverse~c2d
::routine umiWhole public                 /* a whole number written the one way, from low to high */
  use strict arg n, low, high
  if n~length=0 | n~length>15 then return .false
  if n~verify("0123456789")>0 then return .false
  if n~length>1 & n~left(1)=="0" then return .false
  numeric digits 20
  return n>=low & n<=high
::routine umiName public                  /* 1 to 64 characters: letters, digits and . _ - */
  use strict arg s
  return s~length>0 & s~length<65 & s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")=0
::routine umiShort public                 /* for a message: printable, at most n */
  use strict arg s, n
  s=s~string; s=s~substr(1, min(n, s~length))
  do while s~verify(xrange("20"x, "7e"x))>0; s=s~overlay("?", s~verify(xrange("20"x, "7e"x))); end
  return s
