/* Architecture: Tom Dyer. Code: ChatGPT.
 * SIP lifecycle only. Deployment, route publication, leases and authorization
 * remain estate authorities. The host supplies an already constructed server.
 * One owning activity polls; close is serialized with poll. Not a migration API.
 */
::class SipServiceLifecycle public
::method init
  expose server state boundPort
  use strict arg server
  state="STARTING"; boundPort=0
  signal on any name failed
  if server==.nil then raise syntax 88.900 array("SIP server required")
  p=server~port
  if \p~datatype("W") then raise syntax 88.900 array("Invalid SIP bound port")
  if p<1 | p>65535 then raise syntax 88.900 array("Invalid SIP bound port")
  boundPort=p; state="BOUND"
  return
failed:
  state="FAILED"
  ignore=self~releaseServer
  raise propagate
::attribute state get
::attribute boundPort get
::method poll
  expose server state
  use strict arg seconds=1
  if state\=="BOUND" then raise syntax 88.900 array("SIP service not bound")
  if \seconds~datatype("N") then raise syntax 88.900 array("Invalid SIP poll timeout")
  if seconds<0 | seconds>1 then raise syntax 88.900 array("Invalid SIP poll timeout")
  signal on halt name halted
  signal on any name failed
  return server~poll(seconds)
halted:
  ignore=self~close
  raise propagate
failed:
  state="FAILED"
  ignore=self~releaseServer
  raise propagate
::method close
  expose state
  if state=="STOPPED" then return .true
  if state=="FAILED" then return .false
  state="STOPPING"
  if self~releaseServer then do
    state="STOPPED"
    return .true
  end
  state="FAILED"
  return .false
::method releaseServer private
  expose server boundPort
  target=server; server=.nil; boundPort=0
  if target==.nil then return .true
  signal on any name failed
  target~close
  return .true
failed:
  return .false
