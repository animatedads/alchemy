/* run_tcp_tests.rex - v3.1 TCP through the switch.
   Byte payloads, handshake, telnet, FTP, ACL eq 23 block, cable
   cut mid-session retransmit/heal, RST, FIN, window, NAT PAT,
   freeze/thaw, journal, pcap TCP flags, interface vlan SVI.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0

/* --- SVI: interface vlan 10 (Claude report) --- */
sw0 = .CiscoSwitch~new
outs = sw0~cli(.array~of("enable","configure terminal", -
  "interface GigabitEthernet0/1","switchport access vlan 10", -
  "interface vlan 10","ip address 10.0.10.1 255.255.255.0","end"))
call ck outs~makeString("L")~pos("% Invalid"), 0, "interface vlan 10 accepted"
call ck sw0~sviIp, "10.0.10.1", "SVI ip on Vlan10 not Gi0/1"
gi = sw0~ifaceByName("GigabitEthernet0/1")
call ck gi["ip"], "", "Gi0/1 ip untouched"

/* --- topology: client + server vlan 10 --- */
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWTCP", -
  "vlan 10","name SYSTEMS","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
client = .TcpEndpoint~new("PC1","0200.0000.0001","10.0.10.50",10,"PC","Host")
server = .TcpEndpoint~new("SRV","0200.0000.0002","10.0.10.10",10,"Server","Host")
c1 = .NetworkConnector~new("pc-drop")
c1~connect(client, sw~port(1), .NetworkConnector~fibre)
c2 = .NetworkConnector~new("srv-drop")
c2~connect(server, sw~port(2), .NetworkConnector~fibre)
client~announce; server~announce
server~listen(23, .TelnetServer~new(""))
server~listen(21, .FtpServer~new)

/* telnet handshake + session with spaces/CRLF bytes */
conn = client~connect(server~macAddress, "10.0.10.10", 23)
call ck conn~state, "ESTABLISHED", "telnet ESTABLISHED after SYN/SYN-ACK/ACK"
call ck (conn~peekAvailable~pos("login:")) > 0, 1, "telnet banner bytes received"
conn~readAvailable
conn~send("help" || "0d0a"x)
call ck (conn~peekAvailable~pos("commands: help")) > 0, 1, "telnet help reply"
conn~readAvailable
conn~send("whoami" || "0d0a"x)
call ck (conn~peekAvailable~pos("operator via tcp")) > 0, 1, "telnet whoami"
conn~readAvailable
/* binary byte payload round trip via echo handler port 7 */
server~listen(7, .EchoHandler~new)
ec = client~connect(server~macAddress, "10.0.10.10", 7)
blob = "00"x || "hello world with spaces" || "0d0a"x || "ff"x || "01"x
ec~send(blob)
call ck ec~peekAvailable, blob, "binary payload byte-exact"
ec~close
client~advanceTick
call ck ec~state, "CLOSED", "FIN close completes CLOSED"

/* FTP session */
fc = client~connect(server~macAddress, "10.0.10.10", 21)
call ck (fc~peekAvailable~pos("220")) > 0, 1, "ftp banner 220"
fc~readAvailable
fc~send("USER operator" || "0d0a"x)
call ck (fc~peekAvailable~pos("331")) > 0, 1, "ftp USER 331"
fc~readAvailable
fc~send("PASS secret" || "0d0a"x); fc~readAvailable
fc~send("LIST" || "0d0a"x)
call ck (fc~peekAvailable~pos("orders.csv")) > 0, 1, "ftp LIST orders.csv"
fc~readAvailable
fc~send("RETR orders.csv" || "0d0a"x)
call ck (fc~peekAvailable~pos("widget")) > 0, 1, "ftp RETR file bytes"
fc~readAvailable
fc~send("QUIT" || "0d0a"x)
call ck (fc~peekAvailable~pos("221")) > 0, 1, "ftp QUIT 221"

/* RST: no listener */
rc = client~connect(server~macAddress, "10.0.10.10", 9999)
call ck rc~state, "CLOSED", "RST refused closed"
call ck rc~closeReason, "reset by peer", "RST named"

/* cable cut mid-session: retransmit, heal, data lands */
conn~send("show" || "0d0a"x); conn~readAvailable
c1~injectFault("link-down", "")
conn~send("whoami" || "0d0a"x)
call ck conn~peekAvailable, "", "cut cable: no reply yet"
do i = 1 to 3; client~advanceTick; end
call ck conn~unackedCount > 0, 1, "unacked held during outage"
c1~clearFault("")
do i = 1 to 4; client~advanceTick; server~advanceTick; end
call ck (conn~peekAvailable~pos("operator")) > 0, 1, "retransmit after heal delivers"
conn~readAvailable
conn~send("quit" || "0d0a"x)
call ck (conn~peekAvailable~pos("bye")) > 0, 1, "telnet quit bye"

/* ACL eq 23 blocks telnet named, ftp still works */
sw~cli(.array~of("enable","configure terminal", -
  "ip access-list extended EDGE", -
  "deny tcp any host 10.0.10.10 eq 23", -
  "permit ip any any","exit", -
  "interface GigabitEthernet0/1","ip access-group EDGE in","end"))
bc = client~connect(server~macAddress, "10.0.10.10", 23)
call ck bc~state, "SYN-SENT", "ACL eq23 SYN never answered"
do i = 1 to 20; client~advanceTick; end
call ck bc~state, "CLOSED", "ACL block retransmit timeout"
call ck (bc~closeReason~pos("timeout")) > 0, 1, "timeout named"
fc2 = client~connect(server~macAddress, "10.0.10.10", 21)
call ck fc2~state, "ESTABLISHED", "FTP still permitted past ACL"

/* freeze/thaw + journal */
frozen = client~freezeTcp
client2 = .TcpEndpoint~new("PC1","0200.0000.0001","10.0.10.50",10,"PC","Host")
client2~thawTcp(frozen, .nil)
call ck client2~freezeTcp, frozen, "tcp freeze thaw byte identical"
call ck client~tcpJournal~items > 10, 1, "tcp journal recorded"

/* pcap capture with TCP flags */
sw~startCapture("/tmp/tcp-capture.pcap")
pc = client~connect(server~macAddress, "10.0.10.10", 21)
pc~send("PWD" || "0d0a"x)
sw~stopCapture
cap = .Pcap~read("/tmp/tcp-capture.pcap")
flagsSeen = ""
do f over cap["frames"]; flagsSeen = flagsSeen f["tcpFlags"]; end
call ck (flagsSeen~pos("SYN")) > 0, 1, "pcap carries SYN flag"
call ck (flagsSeen~pos("ACK")) > 0, 1, "pcap carries ACK flag"

/* NAT PAT TCP through router */
swN = .CiscoSwitch~new
swN~cli(.array~of("enable","configure terminal", -
  "vlan 10","exit","vlan 20","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 20","exit", -
  "interface GigabitEthernet0/4","switchport access vlan 20","exit","end"))
inside = .TcpEndpoint~new("IN","0200.0000.0011","10.0.10.50",10,"PC","Host")
outside = .TcpEndpoint~new("OUT","0200.0000.0012","203.0.113.10",20,"Server","Host")
router = .Router~new("EDGE")
rin = router~addInterface("Gi0/0","0200.0000.0021","10.0.10.1","255.255.255.0",10)
rout = router~addInterface("Gi0/1","0200.0000.0022","203.0.113.1","255.255.255.0",20)
router~enableNat("Gi0/0","Gi0/1")
router~addStaticArp("10.0.10.50","0200.0000.0011")
router~addStaticArp("203.0.113.10","0200.0000.0012")
nc1 = .NetworkConnector~new("in-drop"); nc1~connect(inside, swN~port(1), .NetworkConnector~fibre)
nc2 = .NetworkConnector~new("rin-drop"); nc2~connect(rin, swN~port(2), .NetworkConnector~fibre)
nc3 = .NetworkConnector~new("rout-drop"); nc3~connect(rout, swN~port(3), .NetworkConnector~fibre)
nc4 = .NetworkConnector~new("out-drop"); nc4~connect(outside, swN~port(4), .NetworkConnector~fibre)
outside~listen(23, .TelnetServer~new(""))
inside~announce; outside~announce
/* client addresses frames to router inside MAC, dst ip outside */
nconn = inside~connect(rin~macAddress, "203.0.113.10", 23)
call ck nconn~state, "ESTABLISHED", "NAT PAT telnet ESTABLISHED"
call ck router~patTable~items, 1, "one PAT tuple for whole session"
nconn~readAvailable
nconn~send("whoami" || "0d0a"x)
call ck (nconn~peekAvailable~pos("operator")) > 0, 1, "NAT PAT data both ways"
call ck router~patTable~items, 1, "PAT tuple reused not per-packet"

say "TCP tests:" total - fails "/" total "passed"
if fails > 0 then exit 1
say "ALL PASS"
exit 0

ck:
  total = total + 1
  if arg(1) \== arg(2) then do
    fails = fails + 1
    say "FAIL" arg(3) "got ["arg(1)"] want ["arg(2)"]"
  end
  return

::class EchoHandler
::method onData
  use arg conn, data
  conn~send(data)
  return "echoed"
::method onPeerClose
  use arg conn
  return conn~close
::requires "Tcp.cls"
::requires "NetworkDevices.cls"
::requires "Pcap.cls"
