/* IBM 3477 FC/FG, RFC 1205 and IBM SC30-3533-02 chapter 12. */
failures = 0
cp = .CodePage037~new
query = "04F30005D97000"x
do kind over .array~of("IBM-3477-FC","IBM-3477-FG")
  expectedModel = "0FC"; expectedCaps = "31"
  if kind == "IBM-3477-FG" then do
    expectedModel = "0FG"; expectedCaps = "30"
  end
  rt = .TN5250RuntimeSession~new("WIDE-"||kind,kind)
  auto = rt~automationPort
  call check auto~snapshot~rows=24 & auto~snapshot~columns=80, "initial normal geometry"
  neg = rt~feedNetwork("FFFD18FFFA1801FFF0"x)
  call check neg~ok, "terminal-type negotiation"
  call check pos("FFFA1800"x||kind||"FFF0"x,neg~value~outboundBytes)>0, "actual negotiated FC/FG identity"
  q = send(rt,.TN5250Opcode~OUTPUT_ONLY,query)
  call check q~ok, "wire query"
  reply = decode(q~value~outboundBytes)
  call check reply~length=61, "query length"
  call check cp~decode(reply~substr(31,4))=="3477", "device type"
  call check cp~decode(reply~substr(35,3))==expectedModel, "device model"
  call check reply~substr(51,1)~c2x==expectedCaps, "size and colour bits"
  call check reply~substr(54,1)=="00"x, "no 5292 graphics advertisement"
  call check send(rt,.TN5250Opcode~OUTPUT_ONLY,"04110008110101"x||cp~encode("NORMAL"))~ok, "normal text"
  call check send(rt,.TN5250Opcode~OUTPUT_ONLY,"042000"x)~ok, "CUA switches to wide"
  s=auto~snapshot
  call check s~rows=27 & s~columns=132, "alternate geometry"
  call check s~textRows[1]==copies(" ",132), "old screen cleared"
  call check s~metadata["errorRow"]=27, "wide error row"
  call check s~keyboardState=="LOCKED", "CUA keyboard lock"
  call check s~metadata["displayColour"]=(kind=="IBM-3477-FC"),"snapshot colour profile"
  q=send(rt,.TN5250Opcode~OUTPUT_ONLY,query)
  call check decode(q~value~outboundBytes)~substr(51,1)~c2x==expectedCaps,"wide query remains dual-size capable"
  /* Bottommost row and final column are both reached by real WTD orders. */
  wtd="04110008111B81"x||"1D4000200003"x||cp~encode("END")||"131B82"x||"04520000"x
  call check send(rt,.TN5250Opcode~PUT_GET,wtd)~ok, "wide WTD, field and READ MDT"
  s=auto~snapshot
  call check s~textRows[27]~right(3)=="END", "writes through final column"
  call check s~cursorRow=27 & s~cursorColumn=130, "wide cursor"
  call check s~field("F3562")\==.nil, "wide field at expected address"
  call check auto~watchAlong~current~columns=132,"wide watch-along"
  call check auto~setField(s~generation,"F3562","XYZ")~ok,"wide input field"
  call check auto~press(s~generation,"ENTER")~ok,"wide Enter"
  out=rt~drainTerminalOutput
  call check out~ok,"wide input output"
  data=decode(out~value)
  call check data~left(3)=="1B82F1"x, "wide cursor and AID"
  call check pos("111B82"x||cp~encode("XYZ"),data)>0,"wide MDT address"
  saved=send(rt,.TN5250Opcode~SAVE_SCREEN,"0402"x)
  call check saved~ok,"wide SAVE"
  token=decode(saved~value~outboundBytes)
  call check send(rt,.TN5250Opcode~OUTPUT_ONLY,"0440"x)~ok,"CU returns to normal"
  s=auto~snapshot
  call check s~rows=24 & s~columns=80,"normal geometry restored"
  call check s~field("F3562")==.nil,"wide field discarded"
  call check s~metadata["errorRow"]=24,"normal error row"
  call check send(rt,.TN5250Opcode~RESTORE_SCREEN,token)~ok,"wide RESTORE"
  s=auto~snapshot
  call check s~rows=27 & s~columns=132,"RESTORE reinstates wide dimensions"
  call check s~textRows[27]~right(3)=="XYZ","RESTORE wide field contents"
  call check s~field("F3562")\==.nil,"RESTORE wide field"
  bad=send(rt,.TN5250Opcode~OUTPUT_ONLY,"042080"x)
  call check \bad~ok & bad~code=="5250_CUA_PARAMETER","invalid 3477 CUA refuses"
  call check auto~snapshot~columns=132,"invalid CUA retains geometry"
  bad=send(rt,.TN5250Opcode~OUTPUT_ONLY,"04110000111B85"x||cp~encode("X"))
  call check \bad~ok,"column 133 refused"
  call check send(rt,.TN5250Opcode~OUTPUT_ONLY,"0440"x)~ok,"return to normal again"
  bad=send(rt,.TN5250Opcode~OUTPUT_ONLY,"04110000111B84"x||cp~encode("X"))
  call check \bad~ok,"wide address refused in normal"
end
if failures>0 then do
  say "FAIL 3477 profiles" failures
  exit 1
end
say "PASS 3477 FC/FG profiles"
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
  record=.TN5250RecordCodec~decode(events[1]~data)
  return record~value~payload
check: procedure expose failures
  use arg ok, label
  if \ok then do
    say "FAIL:" label
    failures+=1
  end
  return
::requires "TN5250Automation.cls"
