/* Synthetic loopback only. No transport-authentication claim for dev25. */
parse arg root node digest size
install=witnessNative(); ref=witnessRef(digest); book=witnessBook(ref)
service=witnessService(node,root'/'node'.dat',ref,book,size)
forbidden=.StoragePeerCodec~newRequest('probe','USPROBE',node,'READ',ref,0,16)
answer=service~handleFrom('USPROBE',forbidden)
if answer['code']\=='ZONE_FORBIDDEN' | answer~hasIndex('payload') then exit 9
say 'PASS inbound US READ denied before payload (fixture identity)'
h=xtpNativeListenerOpenServices(node,30000,'storage.range.read')
call lineout root'/'node'.ready','ready'; call lineout root'/'node'.ready'
say 'READY' node 'native XTP storage.range.read'
do forever
  bytes=xtpNativeListenerReceive(h)
  if xtpNativeListenerLastService(h)\=='storage.range.read' | length(bytes)>4096 then exit 8
  req=.json~fromJson(bytes)
  /* Dedicated test loopback identity, NEVER used for live ingress. */
  resp=service~handleFrom('MIJOB',req)
  if resp['status']=='OK' & req['operation']=='READ' then say 'SERVED' node req['offset'] req['max_bytes']
  bytes=.json~toJson(resp)
  if xtpNativeSendService('MIJOB',bytes,'storage.range.reply')<>length(bytes) then exit 7
end
::requires 'WitnessFixture.cls'
::requires 'XtpDev25WitnessTransport.cls'
::requires 'json.cls'
