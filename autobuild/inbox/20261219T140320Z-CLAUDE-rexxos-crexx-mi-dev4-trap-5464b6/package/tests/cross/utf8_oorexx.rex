/* utf8_oorexx.rex MODE ... -- the ooRexx end of the UTF-8 cross-test (cREXX MI dev3), with Queue Fabric's own codec.
     encode IN BAD   IN: an envelope whose payload holds non-ASCII text, in values and in one key;
                     BAD: the same with one string's bytes replaced by FF41, which is not UTF-8
     expect          print, for each key, "key=HEX bytes N" as ooRexx sees the text it sent
     check OUT       decode OUT (written by cREXX): the received values must come back as sent, and cREXX's own
                     literals "µMI" and "£ José" must arrive as their UTF-8 bytes
   This file is UTF-8, so its literals are UTF-8 bytes, as ooRexx strings are.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 19 Dec 2026. */
parse arg mode file bad .
reg=.QueuePayloadTypeRegistry~new
ignore=reg~register(.QueueTransmissionEnvelope~PERSISTENT_TYPE, .QueueTransmissionEnvelopeFactory~new)
codec=.QueueGraphPayloadCodec~new(reg)
sent=.directory~new
sent["name"]="José García"; sent["cn"]="王小明"; sent["el"]="Ελένη Παππά"; sent["amount"]="£12"
sent["naïve"]="yes"; sent["plain"]="ascii only"; sent["mark"]="ZZ"
keys="name cn el amount naïve plain"
select
  when mode=="encode" then do
    call charout file, envelope(sent); call charout file
    t=envelope(sent); hz=c2x("ZZ")
    at=pos("S"hz, t); if at=0 then do; say "no ZZ token"; exit 1; end
    t=left(t, at)"FF41"substr(t, at+1+length(hz))           /* S5A5A -> SFF41 */
    call charout bad, t; call charout bad
  end
  when mode=="expect" then do w=1 to words(keys)
    k=word(keys, w); say k"="c2x(sent[k]) "bytes" length(sent[k])
  end
  when mode=="check" then do
    text=charin(file, 1, chars(file)); call charout file
    p=codec~decode(text)~payload
    want=sent~copy; want~remove("mark"); want["mi"]="µMI"; want["lit"]="£ José"
    bad=0
    do k over want~allIndexes~sort
      if \p~hasIndex(k) then do; say "MISSING" k; bad=bad+1; iterate; end
      if p[k]\==want[k] then do; say "DIFFERS" k c2x(p[k]) "want" c2x(want[k]); bad=bad+1; end
      else say "same" k c2x(p[k])
    end
    if bad=0 then say "PASS: every value came back as sent; cREXX literals arrived as UTF-8"
    else say "FAIL:" bad "values"
  end
  otherwise do; say "usage: utf8_oorexx.rex encode IN BAD | expect | check OUT"; exit 2; end
end
exit 0

envelope: procedure expose codec
  use arg m
  e=.QueueTransmissionEnvelope~new("T-UTF8", "GRID.MU-LON", "XMIT", "PKG-U", "GRID.MI1", "INBOX", m, .nil, 0, .false, "GRID")
  return codec~encode(e)
::requires "ObjectQueueFabric.cls"
