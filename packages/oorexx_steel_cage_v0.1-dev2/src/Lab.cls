/* Lab.cls - an AlchemyOS4 with its real telnet server, and a 5250 of the Terminal Machine; the bytes between them go through ByteLines, or directly.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  AlchemyOS4: Claude (Opus 5.6).  Terminal Machine: ChatGPT. */
::requires "ByteLine.cls"
::requires "As400System.cls"
::requires "As400Telnet.cls"
::requires "As400Server.cls"
::requires "TN5250Automation.cls"
::requires "socket.cls"
::class Doorman
::method check
  return arg(2) == "SESAME"
::class LabAs400 public
::attribute server get
::attribute job get
::attribute port get
::method init
  expose server job port
  use strict arg root, sources
  s = .As400System~new(root); job = s~newJob("LAB", "QSECOFR"); say s~attach(job, sources, "SHOP")~toString~changeStr("0A"x, "; ")~left(160); self~do("CHGCURLIB SHOP")
  do port = 23500 to 23560; s~network~server = .As400TelnetServer~new(s, .Doorman~new, port); if job~do("STRTCPSVR")~ok & s~network~serving then leave; end
  server = s~network~server
::method do
  expose job
  o = job~do(arg(1)); if \o~ok then raise syntax 93.900 array(arg(1)":" o~text); return o~text
::class Lab5250 public
::attribute lost get                      /* why the line is gone, or "" */
::attribute bytesOut get
::attribute bytesIn get
::method init                             /* the AS/400, and two ByteLines: ours and the AS/400's; without them the bytes go directly */
  expose host near far sock run lost bytesOut bytesIn
  use strict arg host, near = .nil, far = .nil
  lost = ""; bytesOut = 0; bytesIn = 0; run = .TN5250RuntimeSession~new("LAB"); sock = .Socket~new
  if sock~connect(.InetAddress~new("127.0.0.1", host~port)) \= 0 then raise syntax 93.900 array("no telnet server")
  self~turnAll
::method over private                     /* from one end to the other: -> what arrived */
  expose lost
  use strict arg a, b, bytes, port
  if a == .nil then return bytes
  if \a~put(bytes, port) then lost = a~why
  return b~get
::method turnAll
  expose host near far sock run lost bytesOut bytesIn
  idle = 0
  do while idle < 4 & lost == ""
    did = .As400Server~turn(.array~of(host~server), 0.01)
    if sock~select(.array~of(sock), .array~new, .array~new, 0.02) < 1 then do; if did = 0 then idle += 1; iterate; end
    idle = 0; b = sock~recv(4096); if b == .nil | b == "" then do; lost = "the AS/400 closed the connection"; return; end
    bytesIn += b~length; r = run~feedNetwork(self~over(far, near, b, 50000)); if r~ok then self~say(r~value~outboundBytes)
  end
::method say private
  expose near far sock bytesOut
  use strict arg b
  bytesOut += b~length; b = self~over(near, far, b, 23)
  do while b \== ""; n = sock~send(b); if n < 1 then return; b = b~substr(n + 1); end
::method key                              /* key, then row, column, text .. */
  expose run lost
  aid = "F1"x; if arg(1) \== "ENTER" then aid = d2c(48 + arg(1)~substr(2)); b = "0101"x || aid
  do i = 2 to arg() by 3; b = b || "11"x || d2c(arg(i)) || d2c(arg(i + 1)) || dspfToEbcdic(arg(i + 2)); end
  self~say(.TelnetCodec~frameRecord(.TN5250RecordCodec~encode("00"x, b)~value)); self~turnAll; return self~text
::method text
  expose run
  t = .array~new; do r over run~snapshot~textRows; t~append(r~translate(" ", "00"x)~strip("T")); end; return t~toString("L", "0A"x)
::method off
  expose sock host
  sock~close; do 4; ignore = .As400Server~turn(.array~of(host~server), 0.01); end
