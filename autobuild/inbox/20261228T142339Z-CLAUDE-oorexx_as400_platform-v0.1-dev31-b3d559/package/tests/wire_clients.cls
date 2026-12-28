/* wire_clients.cls - an FTP client and a 5250 terminal at a station of the laboratory, for the tests.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * .turn is an object with turn(): it lets everything that is under way arrive. */
::requires "As400WireTcp.cls"
::requires "TN5250Automation.cls"
::requires "Dspf5250Target.cls"
::class WireFtp public
::attribute got
::attribute s
::method init
  expose station address text
  use strict arg station, address, port = 21
  text = ""; self~got = ""; self~s = station~call(address, port)
::method string
  return self~s~string
::method on
  return \self~s~isA(.String)
::method ask
  expose text
  use strict arg c = ""
  if c \== "" then ignore = self~s~send(c || "0D0A"x)
  do 12
    do while text~pos("0D0A"x) > 0; parse value text with l "0D0A"x text; if l~left(3)~datatype("W") & l~substr(4, 1) == " " then return l; end
    .turn~turn; b = self~s~recv(32768); if b == "" then return "(closed)"; if b \== .nil then text = text || b
  end
  return "(nothing)"
::method log
  use strict arg user, password
  ignore = self~ask; ignore = self~ask("USER" user); return self~ask("PASS" password)
::method data private
  expose station address
  parse value self~ask("PASV") with "(" . "," . "," . "," . "," h "," l ")"; if l == "" then return "no PASV"; return station~call(address, h * 256 + l)
::method down
  use strict arg c
  d = self~data; r = self~ask(c); if d~isA(.String) then return "DATA" d; if r~left(1) \== "1" then return r; t = .MutableBuffer~new
  do 400; b = d~recv(32768); if b == "" then leave; if b == .nil then .turn~turn; else t~append(b); end; self~got = t~string; return self~ask
::method up
  use strict arg c, t
  d = self~data; r = self~ask(c); if d~isA(.String) then return "DATA" d; if r~left(1) \== "1" then return r
  do 400 while t \== ""; n = d~send(t~left(min(3000, t~length))); if n < 0 then leave; t = t~substr(n + 1); .turn~turn; end; ignore = d~close; return self~ask

::class WireTerminal public
::attribute s
::attribute gone
::method init
  expose run
  use strict arg station, address, port = 23
  self~s = station~call(address, port); run = .TN5250RuntimeSession~new("T"); self~gone = self~s~isA(.String); if \self~gone then self~pump
::method string
  return self~s~string
::method pump
  expose run
  idle = 0; do while idle < 3 & \self~gone
    .turn~turn; b = self~s~recv(32768); if b == .nil then do; idle += 1; iterate; end; if b == "" then do; self~gone = .true; return; end
    idle = 0; f = run~feedNetwork(b); if f~ok then if f~value~outboundBytes \== "" then ignore = self~s~send(f~value~outboundBytes)
  end
::method text
  expose run
  t = ""; do r over run~snapshot~textRows; t = t || r~translate(" ", "00"x)~strip("T") || "0A"x; end; return t
::method key                               /* row, column, text, ... and Enter */
  b = "0101F1"x; do i = 1 to arg() by 3; b = b || "11"x || d2c(arg(i)) || d2c(arg(i + 1)) || dspfToEbcdic(arg(i + 2)); end
  ignore = self~s~send(.TelnetCodec~frameRecord(.TN5250RecordCodec~encode("00"x, b)~value)); self~pump; return self~text
::method signOn
  use strict arg user, password
  return self~key(8, 52, user, 9, 52, password)
::method command
  expose run
  use strict arg c
  row = 20; if run~snapshot~textRows[21]~pos("===>") > 0 then row = 21; return self~key(row, 7, c)
