/* run_virtual_host_tcp_tests.rex - v3.5 byte TCP on VirtualHost
   (REQ-00016411): LDAP-shaped bytes over the one card, service
   table == listener, tcpConnect word probe unchanged.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWVH", -
  "vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport mode access","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport mode access","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/3","switchport access vlan 10","exit","end"))
pc = .VirtualWindowsServer~new("PC01","0200.0000.0050","10.0.10.50",10)
dc = .VirtualWindowsServer~new("DC01","0200.0000.0010","10.0.10.10",10)
lx = .VirtualLinux~new("linux01","0200.0000.0020","10.0.10.20",10)
c1 = .NetworkConnector~new("pc"); c1~connect(pc~port, sw~port(1), .NetworkConnector~fibre)
c2 = .NetworkConnector~new("dc"); c2~connect(dc~port, sw~port(2), .NetworkConnector~fibre)
c3 = .NetworkConnector~new("lx"); c3~connect(lx~port, sw~port(3), .NetworkConnector~fibre)
pc~announce; dc~announce; lx~announce
pc~setGateway("10.0.10.1"); pc~setStatic("10.0.10.50","255.255.255.0","10.0.10.1","10.0.10.10")

/* one card: same MAC/IP for ping, shell, bytes */
call ck pc~macAddress, pc~tcpCard~macAddress, "one MAC"
call ck pc~ipAddress, pc~tcpCard~ipAddress, "one IP"
call ckin pc~ping("10.0.10.10"), "PING OK", "ping still works"

/* listen(389) creates active service; ss/TNC/byte agree */
handler = .LdapHandler~new
call ckin dc~listen(389, handler), "LISTEN", "dc listen 389"
svc = dc~service("tcp389")
call ck svc \= .nil, 1, "listen created service"
call ck svc["status"], "Running", "service Running on Windows"
call ckin pc~powershell~execute("Test-NetConnection 10.0.10.10 -Port 389"), -
  "TcpTestSucceeded : True", "TNC agrees listener up"
call ckin pc~tcpConnect("10.0.10.10", 389), "TCP CONNECTED", "tcpConnect word unchanged"

/* LDAP bytes: connect with no MAC (nextHopMac/ARP), binary BER-ish */
client = .ClientHandler~new
conn = pc~connect("", "10.0.10.10", 389, , client)
call ck conn~state, "ESTABLISHED", "byte connect ESTABLISHED via ARP next hop"
call ck client~connected, 1, "onConnect callback"
ldapBind = "300c020101600702010304008000"x
out = pc~tcpSendData(conn, ldapBind)
call ckin out, "sent 14 of 14", "tcpSendData sent LDAP bind bytes"
call ck handler~got, ldapBind, "LDAP bytes byte-exact at DC"
call ck client~data, "300c020101610a0a0100"~x2c, "LDAP response bytes back"
call ck client~data~length, 10, "onData callback bytes"
conn~readAvailable
/* larger payload segmentation */
handler~reset; client~reset
big = copies("Ab ", 400)
pc~tcpSendData(conn, big)
call ck handler~got~length, 1200, "1200-byte payload segmented whole"
call ck client~data~length, 1200, "echo 1200 back"
conn~readAvailable
call ck pc~queueDepth > 0, 1, "received queueDepth counts frames"
call ck pc~received~items, pc~queueDepth, "received matches queueDepth"
call ckin pc~clearQueue, "cleared", "clearQueue"
call ck pc~queueDepth, 0, "queue empty after clear"
call ck pc~pump, "pumped", "pump"
pc~advanceTick; dc~advanceTick
call ck pc~tcpTick > 0, 1, "advanceTick ticks"

/* close + peer close callback */
conn~close; pc~advanceTick
call ck conn~state, "CLOSED", "close completes"
call ck handler~peerClosed, 1, "onPeerClose at DC"

/* active service without explicit listen accepts bytes (B) */
lx~addService("ldap", "LDAP", "active", 389)
call ckin lx~bash~execute("ss -tln"), "0.0.0.0:389", "ss shows ldap"
c2x = pc~connect(lx~macAddress, "10.0.10.20", 389)
call ck c2x~state, "ESTABLISHED", "byte connect to active service"
pc~tcpSendData(c2x, ldapBind)
srvConn = .nil
do k over lx~connections~allIndexes; srvConn = lx~connections[k]; end
call ck srvConn~appData["bytes"], ldapBind, "default handler buffered bytes"
c2x~close
/* stopping service removes default listener; byte connect refused */
lx~setServiceStatus("ldap", "inactive")
call ck lx~listeners~hasIndex(389), 0, "inactive service unlistens"
rc = pc~connect(lx~macAddress, "10.0.10.20", 389)
call ck rc~state, "CLOSED", "refused after service stop"
call ck rc~closeReason, "reset by peer", "RST named"
call ckin pc~tcpConnect("10.0.10.20", 389), "refused", "word probe agrees refused"

/* caller handler never replaced by service sync */
dc~addService("NTDS", "AD DS", "Running", 389)
call ck dc~listeners[389], handler, "caller handler kept"

/* freeze/thaw carries tcp state */
frozen = pc~freeze
pc2 = .VirtualWindowsServer~thaw(frozen)
call ck pc2~freeze, frozen, "freeze thaw identical with tcp state"

say "VIRTUAL HOST TCP tests:" total - fails "/" total "passed"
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
ckin:
  total = total + 1
  if arg(1)~pos(arg(2)) = 0 then do
    fails = fails + 1
    say "FAIL" arg(3) "got ["arg(1)"] want containing ["arg(2)"]"
  end
  return
::class LdapHandler
::method init; expose got peerClosed; got = ""; peerClosed = 0
::method got; expose got; return got
::method reset; expose got; got = ""; return ""
::method peerClosed; expose peerClosed; return peerClosed
::method onData
  expose got; use arg conn, data
  got = got || data
  if data~length = 14 then conn~send("300c020101610a0a0100"~x2c)
  else conn~send(data)
  return "ldap handled"
::method onPeerClose
  expose peerClosed; use arg conn
  peerClosed = 1
  return conn~close
::class ClientHandler
::method init; expose connected data; connected = 0; data = ""
::method connected; expose connected; return connected
::method data; expose data; return data
::method onConnect; expose connected; use arg conn; connected = 1; return "ok"
::method onData; expose data; use arg conn, bytes; data = data || bytes; return "ok"
::method reset; expose data; data = ""; return ""
::requires "VirtualHosts.cls"
::requires "CiscoSwitch.cls"
