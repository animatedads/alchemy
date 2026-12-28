/* demo_tcp.rex - telnet + FTP through the switch, ACL block,
   cable cut mid-session. Architecture: Tom Dyer. Code: Muse.
   Run: REXX_PATH=src rexx demo_tcp.rex */
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWTCP", -
  "vlan 10","name SYSTEMS","exit", -
  "interface vlan 10","ip address 10.0.10.1 255.255.255.0","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
client = .TcpEndpoint~new("PC1","0200.0000.0001","10.0.10.50",10,"PC","Host")
server = .TcpEndpoint~new("SRV","0200.0000.0002","10.0.10.10",10,"Server","Host")
c1 = .NetworkConnector~new("pc-drop")
say c1~connect(client, sw~port(1), .NetworkConnector~fibre)
c2 = .NetworkConnector~new("srv-drop")
say c2~connect(server, sw~port(2), .NetworkConnector~fibre)
client~announce; server~announce
server~listen(23, .TelnetServer~new(""))
server~listen(21, .FtpServer~new)

say "--- telnet 10.0.10.10"
conn = client~connect(server~macAddress, "10.0.10.10", 23)
say conn~describe
say conn~readAvailable
conn~send("whoami" || "0d0a"x)
say conn~readAvailable

say "--- cable cut mid-session, heal, retransmit"
say c1~injectFault("link-down", "")
conn~send("show" || "0d0a"x)
say "during cut, received: ["conn~peekAvailable"] unacked" conn~unackedCount
do i = 1 to 3; client~advanceTick; end
say c1~clearFault("")
do i = 1 to 4; client~advanceTick; end
say "after heal:" conn~readAvailable
conn~send("quit" || "0d0a"x)
say conn~readAvailable

say "--- FTP"
fc = client~connect(server~macAddress, "10.0.10.10", 21)
say fc~readAvailable
fc~send("USER operator" || "0d0a"x); say fc~readAvailable
fc~send("PASS secret" || "0d0a"x); say fc~readAvailable
fc~send("RETR orders.csv" || "0d0a"x); say fc~readAvailable
fc~send("QUIT" || "0d0a"x); say fc~readAvailable

say "--- ACL deny tcp any host 10.0.10.10 eq 23"
sw~cli(.array~of("enable","configure terminal", -
  "ip access-list extended EDGE", -
  "deny tcp any host 10.0.10.10 eq 23","permit ip any any","exit", -
  "interface GigabitEthernet0/1","ip access-group EDGE in","end"))
bc = client~connect(server~macAddress, "10.0.10.10", 23)
say "telnet now:" bc~describe
do i = 1 to 20; client~advanceTick; end
say "after retransmits:" bc~describe bc~closeReason
fc2 = client~connect(server~macAddress, "10.0.10.10", 21)
say "ftp still:" fc2~describe
::requires "Tcp.cls"
