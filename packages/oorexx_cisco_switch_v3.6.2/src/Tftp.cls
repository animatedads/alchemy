/* Tftp.cls - TFTP server network object v2.6.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Disconnectable/duplicate like RADIUS provider. NO AUTHENTICATION:
   anyone who can reach UDP/69 can read/write named files. */
::class TftpServer public subclass NetworkEndpoint
::method init
  expose files blockSize timeoutTicks retries disconnectedFlag transfers
  use arg name, mac, ip
  self~init:super(name, mac, ip, 1, "TFTP server", "TFTP")
  files = .directory~new; blockSize = 512
  timeoutTicks = 5; retries = 3; disconnectedFlag = .false
  transfers = .array~new
::method putFile; expose files; use arg name, content; files[name] = content; return "tftp file" name content~length "bytes"
::method getFile; expose files; use arg name
  if files~hasIndex(name) then return files[name]
  return .nil
::method fileNames; expose files; return files~allIndexes~sort
::method setBlockSize; expose blockSize; use arg blockSize; return "tftp blocksize" blockSize
::method blockSize; expose blockSize; return blockSize
::method setTimeout; expose timeoutTicks retries; use arg timeoutTicks, retries
::method disconnect
  expose disconnectedFlag
  disconnectedFlag = .true
  if self~connector \= .nil then self~connector~disconnect
  return "% TFTP server" self~name "accidentally disconnected (cable pull)"
::method reconnect; expose disconnectedFlag; disconnectedFlag = .false; return "TFTP server" self~name "reconnected"
::method isReachable
  expose disconnectedFlag
  if disconnectedFlag then return .false
  if self~variedOff then return .false
  if self~connector \= .nil, -
     (self~connector~faultSummary~pos("link-down") > 0 | -
      self~connector~faultSummary~pos("cable-break") > 0) then return .false
  return .true
::method transfer
  /* op get/put, returns directory verdict/blocks/ticks/content */
  expose files blockSize timeoutTicks retries transfers
  use arg op, name, content
  r = .directory~new
  r["auth"] = "no authentication (UDP/69, anyone reachable)"
  if \self~isReachable then do
    r["verdict"] = "timeout"; r["ticks"] = timeoutTicks * (retries + 1)
    r["retries"] = retries; r["blocks"] = 0
    r["message"] = "% TFTP timeout after" r["ticks"] "ticks ("retries "retries) server" self~name "unreachable; no authentication"
    transfers~append(r); return r
  end
  if op = "get", \files~hasIndex(name) then do
    r["verdict"] = "not-found"; r["ticks"] = 1; r["retries"] = 0; r["blocks"] = 0
    r["message"] = "% TFTP error: file not found" name "on" self~name "(wrong filename?); no authentication"
    transfers~append(r); return r
  end
  if op = "put" then files[name] = content
  data = files[name]
  blocks = (data~length + blockSize - 1) % blockSize
  if blocks = 0 then blocks = 1
  r["verdict"] = "ok"; r["content"] = data; r["blocks"] = blocks
  r["ticks"] = blocks; r["retries"] = 0; r["blockSize"] = blockSize
  r["message"] = "TFTP" op name data~length "bytes" blocks "blocks of" blockSize "via" self~name "; no authentication"
  transfers~append(r); return r
::method transfers; expose transfers; return transfers
::requires "NetworkEndpoint.cls"
