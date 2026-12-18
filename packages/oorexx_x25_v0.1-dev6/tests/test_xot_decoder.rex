/* Incremental XOT receive contract, no sockets required. */
signal on syntax name unexpected
encoder=.XotFramer~new
p=.X25Packet~data(7,'00FF7E'x,0,0,1,1,1)
wire=encoder~frame(p)
do split=0 to length(wire)
  decoder=.XotStreamDecoder~new
  a=decoder~push(left(wire,split))
  b=decoder~push(substr(wire,split+1))
  call check a~items+b~items=1,'one packet at every split'
  if a~items=1 then got=a[1]
  else got=b[1]
  call check got~raw=p~raw & got~delivery=1,'binary and D bit preserved'
  call check decoder~finish,'clean EOF'
end
decoder=.XotStreamDecoder~new
both=decoder~push(wire||wire)
call check both~items=2,'coalesced frames'
decoder=.XotStreamDecoder~new
ignored=decoder~push(left(wire,5))
call check \decoder~finish & decoder~failed,'truncated EOF poisons decoder'
decoder=.XotStreamDecoder~new
call reject decoder,'00010003'x||'100117'x,'invalid version'
decoder=.XotStreamDecoder~new
call reject decoder,'00000003'x||'1001F1'x,'invalid packet'
/* RESTART is valid PLP with interface LCN zero, but forbidden over XOT. */
decoder=.XotStreamDecoder~new
call reject decoder,'00000004'x||'1000FB00'x,'link-local restart'
decoder=.XotStreamDecoder~new(4096,1)
call reject decoder,wire,'negotiated data limit'
say 'PASS XOT incremental receive, binary fidelity, EOF and fail-closed policy'
exit 0
reject:
  use strict arg d,bytes,label
  signal on syntax name rejected
  ignored=d~push(bytes)
  signal off syntax
  call check .false,label
rejected:
  signal off syntax
  call check d~failed & \d~finish,label
  return
check:
  use strict arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  return
unexpected:
  say 'FAIL unexpected syntax at' sigl condition('D')
  exit 1
::requires 'XotStreamDecoder.cls'
