i = .Intent~new("SEND", , "text/plain")~register(.T~new, "got")
say "waiting"; a = .Intent~wait(200)
if a == .nil then say "nothing came"
::class T
::method got
  use arg i; say "GOT" i~type i["uri:STREAM"] i["STREAM"]; say "FILE" i~file; say "IN IT:" linein(i~file)
::requires "intent.cls"
