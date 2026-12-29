/* TcpBox.cls - a machine with the switch's own TCP (Muse's TcpEndpoint): the pattern for a server that carries bytes, such as a domain controller or a database.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Its lines: connect ADDRESS PORT | send TEXT | state | read | ask ADDRESS TEXT (UDP) | greeting */
.SteelCage~kind("tcpbox", .TcpBox)
::requires "SteelCage.cls"
::requires "Tcp.cls"
::requires "Udp.cls"
::class UdpAnswerer subclass TcpEndpoint  /* and it answers datagrams at port 53 */
::method receiveFrame
  use arg f; d = .nil; if f["proto"] == "udp", f["dstPort"] = 53, f["dstMac"] == self~macAddress then d = .UdpDatagram~decode(f["payload"])
  if d == .nil then return self~receiveFrame:super(f)
  return self~sendFrame(f["srcMac"], "udp", self~ipAddress, f["srcIp"], d["srcPort"], 64, self~vlan, .UdpDatagram~encode(53, self~name "heard" d["data"]))
::class TcpBox public
::attribute nic get
::method init
  expose nic gate conn heard greeting greets; use strict arg cage, name, mac, ip, vlan, words
  greeting = ""; greets = ""; if words~word(1) == "greets" then greets = words~word(2); nic = .UdpAnswerer~new(name, mac, ip, vlan, "TcpBox", "Host"); ignore = nic~listen(23, .TelnetServer~new("This is" name)); gate = ""; conn = .nil; heard = ""
::method gatewayIs; expose gate; use strict arg gate
::method ready                            /* the whole network stands: the first moment at which it may talk */
  expose greeting greets; if greets == "" then return; x = self~do("connect" greets 23); greeting = self~do("read")
::method holds; return "nothing"
::method about; return "a machine with TCP"
::method do
  expose nic conn heard greeting; use strict arg line; parse var line w a b
  select case w
    when "connect" then do; mac = self~wayTo(a); if mac == "" then return "no way to" a; conn = nic~connect(mac, a, b, , self); do 20 while conn~state == "SYN-SENT"; ignore = nic~advanceTick; end; return conn~state conn~closeReason; end
    when "send" then do; if conn == .nil then return "not connected"; ignore = nic~tcpSendData(conn, line~subword(2) || "0D0A"x); do 20 while conn~unackedCount > 0; ignore = nic~advanceTick; end; return conn~state; end
    when "state" then if conn == .nil then return "not connected"; else return conn~state conn~closeReason
    when "read" then if conn == .nil then return "not connected"; else do; t = heard; heard = ""; return t; end
    when "ask" then do; mac = self~wayTo(a); if mac == "" then return "no way to" a; ignore = nic~sendFrame(mac, "udp", nic~ipAddress, a, 53, 64, nic~vlan, .UdpDatagram~encode(5353, line~subword(3))); ignore = nic~pump; t = "no answer"
      do f over nic~received; if f["proto"] == "udp", f["dstPort"] = 5353 then t = .UdpDatagram~decode(f["payload"])["data"]; end; ignore = nic~clearQueue; return t; end
    when "greeting" then return greeting
    otherwise return "connect ADDRESS PORT | send TEXT | state | read | ask ADDRESS TEXT | greeting"
  end
::method onConnect; return "ok"
::method onData; expose heard; use arg c, data; heard = heard || data; return "ok"      /* TCP brings it here */
::method onPeerClose; use arg c; return c~close
::method wayTo private                    /* the MAC address of the next machine on the way */
  expose nic gate; use strict arg ip; ask = ip; if gate \== "", ip~left(ip~lastPos(".")) \== nic~ipAddress~left(nic~ipAddress~lastPos(".")) then ask = gate
  ignore = nic~clearQueue; d = nic~sendFrame("FFFF.FFFF.FFFF", "arp", nic~ipAddress, ask, 0, 64, nic~vlan, "arp-request:"ask); ignore = nic~pump; mac = ""
  do f over nic~received; if f["proto"] == "arp", f["payload"]~abbrev("arp-reply:"ask":") then mac = f["srcMac"]; end; ignore = nic~clearQueue; return mac
