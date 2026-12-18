/* X25EstateJob.cls -- X.25 line-contract workload for RexxOS grid emulator.
 * Architecture: Tom Dyer. Code: ChatGPT GPT-6, 12 December 2026.
 * The emulator owns placement, residency, fencing, replay and job settlement.
 * One compute(k) is a deterministic, side-effect-free processing of its input.
 * It does NOT open an XTP route, XOT connection or serial device.
 */
::class X25EstateJob public
::method init
  expose input rows
  use strict arg data, rows
  if \datatype(rows,'W') | rows<1 | rows>10000 then raise syntax 88.900 array('invalid emulator row partition')
  if length(data)>3000000 then raise syntax 88.900 array('X25 estate input too large')
  input=.array~new
  headerSeen=0
  do line over data~makeArray('0a'x)
    line=line~strip('T','0d'x)~strip
    if line='' | left(line,1)='#' then iterate
    if line='lcn|payloadHex|qbit|mbit' then do
      if headerSeen | input~items>0 then raise syntax 88.900 array('X25 estate misplaced header')
      headerSeen=1
      iterate
    end
    if countstr('|',line)<>3 then raise syntax 88.900 array('X25 estate invalid field count')
    parse var line lcn '|' payloadHex '|' qbit '|' mbit
    if length(lcn)>4 | verify(lcn,'0123456789')<>0 then raise syntax 88.900 array('X25 estate invalid LCN syntax')
    if \datatype(lcn,'W') | lcn<1 | lcn>4095 then raise syntax 88.900 array('X25 estate invalid LCN')
    if length(payloadHex)<2 | length(payloadHex)>256 | length(payloadHex)//2<>0 | verify(payloadHex,'0123456789ABCDEFabcdef')<>0 then raise syntax 88.900 array('X25 estate invalid binary payload')
    if (qbit<>'0' & qbit<>'1') | (mbit<>'0' & mbit<>'1') then raise syntax 88.900 array('X25 estate invalid flags')
    if input~items>=10000 then raise syntax 88.900 array('X25 estate too many records')
    input~append(line)
  end
  if input~items<1 then raise syntax 88.900 array('X25 estate requires at least one record')
::method steps
  expose input rows
  return (input~items+rows-1)%rows
::method zero
  return '0 0 0'
::method add
  use strict arg a,b
  numeric digits 22
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2)) (word(a,3)+word(b,3))
::method compute
  expose input rows
  use strict arg k
  if \datatype(k,'W') | k<1 | k>self~steps then raise syntax 88.900 array('X25 estate step outside bounds')
  numeric digits 22
  count=0; bytes=0; checksum=0
  do i=(k-1)*rows+1 to min(k*rows,input~items)
    line=input[i]; parse var line lcn '|' payloadHex '|' qbit '|' mbit
    plp=.X25Packet~data(lcn,x2c(payloadHex),0,0,qbit,0,mbit)
    /* Exercise the XOT receive boundary using fragmented TCP-style input.
     * No socket is opened and the packet must survive byte for byte. */
    xot=.XotFramer~new
    wireXot=xot~frame(plp)
    decoder=.XotStreamDecoder~new
    first=decoder~push(left(wireXot,3))
    rest=decoder~push(substr(wireXot,4))
    if first~items<>0 | rest~items<>1 | \decoder~finish then raise syntax 88.900 array('X25 estate XOT framing mismatch')
    if rest[1]~raw<>plp~raw then raise syntax 88.900 array('X25 estate XOT fidelity mismatch')
    /* A fresh link is a deliberate per-record isolation boundary. A grid
     * retry can recompute it without retaining a socket, link timer or LCN. */
    a=.X25LapbLink~new('DTE',2,10,3)
    b=.X25LapbLink~new('DCE',2,10,3)
    if a~start(0)<>'AWAIT_UA' then raise syntax 88.900 array('X25 estate SABM failure')
    tx=a~drainOutgoing
    if b~receive(tx[1],1)<>'LINK_ESTABLISHED_BY_PEER' then raise syntax 88.900 array('X25 estate peer SABM refusal')
    rx=b~drainOutgoing
    if a~receive(rx[1],2)<>'LINK_ESTABLISHED' then raise syntax 88.900 array('X25 estate UA failure')
    if \a~send(plp~raw,3) then raise syntax 88.900 array('X25 estate link send refused')
    tx=a~drainOutgoing
    /* Exercise user-space HDLC bit-stuffing and unstuffing, not a physical
     * serial adapter. Pass only exact input octets to the peer link. */
    wire=.X25HdlcBits~decode(.X25HdlcBits~encode(tx[1]))
    if b~receive(wire,4)<>'DATA_ACCEPTED' then raise syntax 88.900 array('X25 estate peer DATA refusal')
    delivered=b~drainDelivered
    if delivered~items<>1 then raise syntax 88.900 array('X25 estate delivery count mismatch')
    got=.X25Packet~new(delivered[1])
    if got~raw<>plp~raw | got~lcn<>lcn | got~qualifier<>qbit | got~more<>mbit then raise syntax 88.900 array('X25 estate PLP fidelity mismatch')
    ack=b~drainOutgoing
    if a~receive(ack[1],5)<>'ACK_RR' | a~outstanding<>0 then raise syntax 88.900 array('X25 estate RR mismatch')
    count=count+1
    bytes=bytes+length(plp~raw)
    fcs=.X25LapbCodec~fcs(plp~raw)
    checksum=checksum+c2d(substr(fcs,1,1))+256*c2d(substr(fcs,2,1))
  end
  return count bytes checksum
::method report
  use strict arg total
  return 'X25_FRAMES='word(total,1) 'PLP_BYTES='word(total,2) 'FCS_SUM='word(total,3)
::requires 'XotStreamDecoder.cls'
::requires 'X25Packet.cls'
::requires 'X25Lapb.cls'