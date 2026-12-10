/* Architecture Tom Dyer; qualification ChatGPT. Synthetic loopback ONLY.
 * Existing native XTP dev25 named-message API; no secure session claim.
 * Host fixture supplies routes and identity. No alternate carrier. */
::class XtpDev25WitnessTransport public
::method init
  expose handle
  handle=xtpNativeListenerOpenServices('MIJOB',5000,'storage.range.reply')
::method request
  expose handle
  use strict arg peer,request
  signal on syntax name unavailable
  bytes=.json~toJson(request)
  if xtpNativeSendService(peer,bytes,'storage.range.read')<>length(bytes) then return .nil
  bytes=xtpNativeListenerReceive(handle)
  signal off syntax
  if xtpNativeListenerLastService(handle)\=='storage.range.reply' then raise syntax 88.900 array('XTP_SERVICE_MISMATCH')
  if length(bytes)>16384 then raise syntax 88.900 array('XTP_RESPONSE_LIMIT')
  return .json~fromJson(bytes)
unavailable:
  say 'XTP transport unavailable' peer condition('D')
  return .nil
::method close
  expose handle
  return xtpNativeListenerClose(handle)
::routine xtpNativeListenerOpenServices public external 'library oorexx_xtp_native xtpNativeListenerOpenServices'
::routine xtpNativeListenerReceive public external 'library oorexx_xtp_native xtpNativeListenerReceive'
::routine xtpNativeListenerLastService public external 'library oorexx_xtp_native xtpNativeListenerLastService'
::routine xtpNativeListenerClose public external 'library oorexx_xtp_native xtpNativeListenerClose'
::routine xtpNativeSendService public external 'library oorexx_xtp_native xtpNativeSendService'
::requires 'json.cls'
