/* AlchemyOS4 dev7 host convention, not claimed IBM TN5250 key encoding. */
rt=.TN5250RuntimeSession~new("GFX","IBM-5292-2","",64,.nil,"ADVANCE","ALCHEMYOS4")
auto=rt~automationPort
q=send(rt,.TN5250Opcode~OUTPUT_ONLY,"04F30005D97000"x)
call check q~ok,"query"
reply=decode(q~value~outboundBytes)
cp=.CodePage037~new
call check cp~decode(reply~substr(31,7))=="5292002","5292 identity"
call check reply~substr(54,1)=="20"x,"opt-in graphics query bit"
plain=.TN5250RuntimeSession~new("PLAIN","IBM-5292-2")
q=send(plain,.TN5250Opcode~OUTPUT_ONLY,"04F30005D97000"x)
call check q~ok & decode(q~value~outboundBytes)~substr(54,1)=="00"x,"no claim by default"
call check \plain~graphicsSnapshot~ok,"default no graphic snapshot"
block="04110008FF93954040404040404040"x
bad=send(plain,.TN5250Opcode~PUT_GET,block||"04520000"x)
call check \bad~ok & bad~code=="5292_WIRE_MODE_REQUIRED","no implicit graphic pacing"
bad=send(rt,.TN5250Opcode~OUTPUT_ONLY,block)
call check \bad~ok & bad~code=="5292_ALCHEMYOS4_FRAME","wrong opcode refused"
bad=send(rt,.TN5250Opcode~PUT_GET,block||"04520008"x)
call check \bad~ok & bad~code=="5292_ALCHEMYOS4_FRAME","wrong READ suffix refused"
bad=send(rt,.TN5250Opcode~PUT_GET,"04110008FF96954040404040404040"x||"04520000"x)
call check \bad~ok & bad~code=="5292_ALCHEMYOS4_QUIET_UNSUPPORTED","no quiet mode with stop-and-wait"
call check send(rt,.TN5250Opcode~OUTPUT_ONLY,"044004110008110101"x||cp~encode("CHART"))~ok,"initial text"
p=.Pen5292~new
p~on~background(0)~mix("REPLACE")~color(2)~style(15,0,15,0)~fill("INSIDE")~box(10,10,30,20)~lines(10,10,39,10,39,29,10,29,10,10)
coords=.array~new
do x=0 to 140
  coords~append(x); coords~append(40)
end
p~color(5)~lines(coords)
streams=p~streams
call check streams~items>1,"continued data"
do i=1 to streams~items
  resp=send(rt,.TN5250Opcode~PUT_GET,streams[i]||"04520000"x)
  call check resp~ok,"graphic block "i
  call check decode(resp~value~outboundBytes)=="01013C"x,"exact single pacing ack"
  call check auto~snapshot~textRows[1]~left(5)=="CHART","graphics not written into text"
  if i<streams~items then do
    call check auto~snapshot~keyboardState=="LOCKED","input locked during burst"
    call check \auto~press(auto~snapshot~generation,"F3")~ok,"no AID during burst"
  end
end
s=auto~graphicsSnapshot
call check s~ok,"detached plane"
d=s~value
call check d["RASTER"]~length=480*288 & d["VISIBLE"] & \d["RECEIVING"],"raster dimensions and visible"
call check d["PPM"]~left(15)=="P6"||"0A"x||"480 288"||"0A"x||"255"||"0A"x,"PPM header"
do y=10 to 29
  do x=10 to 39
    call check d["RASTER"]~substr(y*480+x+1,1)=="02"x,"solid enclosed rectangle "||x||","||y
  end
end
call check d["RASTER"]~substr(40*480+140+1,1)=="05"x,"continued line endpoint"
call check auto~snapshot~keyboardState=="UNLOCKED","picture waits for user"
call check \auto~setField(auto~snapshot~generation,"F0001","X")~ok,"picture cannot accept field data"
call check auto~press(auto~snapshot~generation,"F3")~ok,"F3 can exit picture"
r=rt~drainTerminalOutput
call check r~ok & decode(r~value)=="010133"x,"ordinary user key distinct from pacing"
p=.Pen5292~new
p~background(0)~off
do w over p~streams
  resp=send(rt,.TN5250Opcode~PUT_GET,w||"04520000"x)
  call check resp~ok & decode(resp~value~outboundBytes)=="01013C"x,"clear picture ack"
end
s=auto~graphicsSnapshot
call check s~ok & \s~value["VISIBLE"],"picture hidden"
call check send(rt,.TN5250Opcode~PUT_GET,"044004110008110101"x||cp~encode("MENU")||"04520000"x)~ok,"menu returns"
call check auto~snapshot~textRows[1]~left(4)=="MENU","menu text"
say "PASS 5292 ALCHEMYOS4 WIRE"
exit 0
send: procedure
  use arg rt, opcode, data
  record=.TN5250RecordCodec~encode(opcode,data)
  return rt~feedNetwork(.TN5250RecordCodec~telnetFrame(record~value))
decode: procedure
  use arg bytes
  peer=.TelnetMachine~new(.TN5250TelnetProfile~new)
  peer~feed(bytes)
  events=peer~drainEvents
  if events~items<>1 then return ""
  record=.TN5250RecordCodec~decode(events[1]~data)
  if \record~ok then return ""
  return record~value~payload
check: procedure
  use arg ok,label
  if \ok then do; say "FAIL:" label; exit 1; end
  return
::requires "TN5250Automation.cls"
::requires "Graphics5292.cls"
