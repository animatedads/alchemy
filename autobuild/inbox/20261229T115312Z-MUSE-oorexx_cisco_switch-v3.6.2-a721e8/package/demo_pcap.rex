/* demo_pcap.rex - v0.7 pcap replay/capture.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Run: REXX_PATH=src rexx demo_pcap.rex */
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWP","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit","end"))
spec = .directory~new
spec["srcMac"] = "AAAA.AAAA.AAAA"; spec["dstMac"] = "BBBB.BBBB.BBBB"
spec["vlan"] = 0; spec["proto"] = "udp"
spec["srcIp"] = "10.0.10.1"; spec["dstIp"] = "10.0.10.2"
spec["srcPort"] = 1234; spec["dstPort"] = 53; spec["payload"] = "query"
frame = .directory~new
frame["rawHex"] = .Pcap~buildFrame(spec); frame["tsSec"] = 1700000000; frame["tsFrac"] = 0
say .Pcap~write("/tmp/demo.pcap", .array~of(frame), "little micro")
say .Pcap~show("/tmp/demo.pcap")
say sw~startCapture("/tmp/demo-capture.pcap")
res = .Pcap~replay("/tmp/demo.pcap", sw~port(1), "fast")
say res["summary"]
do d over res["decisions"]; say d; end
say sw~stopCapture
say .Pcap~show("/tmp/demo-capture.pcap")
::requires "CiscoSwitch.cls"
