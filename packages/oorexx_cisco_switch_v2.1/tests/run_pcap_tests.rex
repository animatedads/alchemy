/* run_pcap_tests.rex - v0.7 classic pcap replay/capture.
   Hand-built hex fixtures, independent of the writer.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0

/* hand-built frames */
udp = "BBBBBBBBBBBB" || "AAAAAAAAAAAA" || "0800" || -
  "4500002000014000401100000A0000010A000002" || -
  "04D20035000C0000" || "74657374"
tcpVlan = "BBBBBBBBBBBB" || "CCCCCCCCCCCC" || "8100000A" || "0800" || -
  "4500002C00024000400600000A000A010A000A02" || -
  "C000005000000001000000005018FFFF00000000" || "47455420"
arp = "FFFFFFFFFFFF" || "AAAAAAAAAAAA" || "0806" || -
  "0001080006040001" || "AAAAAAAAAAAA" || "0A000001" || -
  "000000000000" || "0A000002"
icmp = "BBBBBBBBBBBB" || "AAAAAAAAAAAA" || "0800" || -
  "4500002000034000400100000A0000010A000002" || -
  "0800000000010001" || "70696E67"
/* global header little-endian micro, snaplen 262144, linktype 1 */
global = "D4C3B2A1" || "02000400" || "00000000" || "00000000" || -
  "00000400" || "01000000"
hex = global
hex = hex || record(1700000000, 0, udp)
hex = hex || record(1700000000, 500000, tcpVlan)
hex = hex || record(1700000001, 0, arp)
hex = hex || record(1700000001, 250000, icmp)
file = "/tmp/cisco-hand.pcap"
call writeHex file, hex

r = .Pcap~read(file)
call ck r["ok"], 1, "pcap reads hand-built file"
call ck r["endian"], "little", "pcap little endian magic"
call ck r["resolution"], "micro", "pcap micro resolution"
call ck r["frames"]~items, 4, "pcap frame count"
f = r["frames"][1]
call ck f["srcMac"], "AAAA.AAAA.AAAA", "udp src mac exact"
call ck f["dstMac"], "BBBB.BBBB.BBBB", "udp dst mac exact"
call ck f["proto"], "udp", "udp proto"
call ck f["srcIp"], "10.0.0.1", "udp src ip"
call ck f["dstPort"], 53, "udp dst port 53"
call ck f["payloadHex"], "74657374", "udp payload hex not executed"
f = r["frames"][2]
call ck f["vlan"], 10, "vlan tag parsed"
call ck f["proto"], "tcp", "tcp proto"
call ck f["dstPort"], 80, "tcp dst port 80"
call ckin f["tcpFlags"], "PSH", "tcp flags PSH"
call ckin f["tcpFlags"], "ACK", "tcp flags ACK"
f = r["frames"][3]
call ck f["proto"], "arp", "arp proto"
call ck f["arpOp"], 1, "arp request op"
call ck f["dstIp"], "10.0.0.2", "arp target ip"
f = r["frames"][4]
call ck f["proto"], "icmp", "icmp proto"
call ck f["icmpType"], 8, "icmp echo request type"

/* write parsed frames back: byte-identical round trip */
outFile = "/tmp/cisco-roundtrip.pcap"
.Pcap~write(outFile, r["frames"], "little micro")
call ck readHex(outFile), hex, "capture round-trip identical bytes"

/* big-endian nano writer parses back */
nanoFile = "/tmp/cisco-nano.pcap"
.Pcap~write(nanoFile, r["frames"], "big nano")
rn = .Pcap~read(nanoFile)
call ck rn["ok"], 1, "big nano pcap reads"
call ck rn["endian"], "big", "big endian magic"
call ck rn["resolution"], "nano", "nano resolution"
call ck rn["frames"][2]["vlan"], 10, "big nano vlan preserved"

/* filters */
call ck .Pcap~filterMatch(r["frames"][1], "udp and dst port 53"), 1, "filter udp port"
call ck .Pcap~filterMatch(r["frames"][1], "tcp"), 0, "filter tcp rejects udp"
call ck .Pcap~filterMatch(r["frames"][2], "vlan 10 and host 10.0.10.2"), 1, "filter vlan host"
call ck .Pcap~filterMatch(r["frames"][3], "arp or icmp"), 1, "filter or"
call ck .Pcap~filterMatch(r["frames"][4], "not icmp"), 0, "filter not"
call ckin .Pcap~filterMatch(r["frames"][1], "frobnicate"), -
  "% Invalid pcap filter", "bad filter refused named"

/* replay into switch ports, decisions journalled, digest stable */
sw = .CiscoSwitch~new
sw~cli(.array~of("enable","configure terminal","hostname SWP","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit","end"))
res = .Pcap~replay(file, sw~port(24), "fast filter vlan 10")
call ck res["ok"], 1, "replay vlan frame ok"
call ck res["count"], 1, "replay filter count"
call ckin res["decisions"][1], "FLOOD", "replay decision flood"
call ckin sw~journal~makeString("L"), "PCAP-REPLAY", "replay decision journalled"
sw2 = .CiscoSwitch~new
sw2~cli(.array~of("enable","configure terminal","hostname SWP","vlan 10","exit", -
  "interface GigabitEthernet0/1","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/2","switchport access vlan 10","exit", -
  "interface GigabitEthernet0/24","switchport mode trunk", -
  "switchport trunk allowed vlan 10","exit","end"))
res2 = .Pcap~replay(file, sw2~port(24), "fast filter vlan 10")
call ck res2["digest"], res["digest"], "replay digest deterministic"
res = .Pcap~replay(file, sw~port(1), "fast filter arp or icmp")
call ck res["count"], 2, "replay arp icmp count"
/* recorded speed advances ticks by recorded relative time */
tickBefore = sw~tickNow
res = .Pcap~replay(file, sw~port(1), "recorded filter udp or tcp")
if sw~tickNow - tickBefore > 400 then call ck "ticks","ticks","recorded replay advances ticks"
else call ck sw~tickNow - tickBefore, ">400", "recorded replay advances ticks"
/* CLI replay + show */
outs = sw~cli(.array~of("show pcap" file, -
  "replay pcap" file "interface GigabitEthernet0/1 fast filter icmp"))
call ckin outs~makeString("L"), "frames 4", "cli show pcap"
call ckin outs~makeString("L"), "Pcap replay", "cli replay pcap"
call ckin outs~makeString("L"), "digest", "cli replay digest shown"
/* endpoint replay */
EP = .NetworkEndpoint~new("EP1","BBBB.BBBB.BBBB","10.0.0.2",10,"Host","Host")
res = .Pcap~replay(file, EP, "fast filter icmp")
call ck res["count"], 1, "endpoint replay count"
call ck EP~queueDepth, 1, "endpoint replay queued"

/* corrupt / truncated / refused by name with offset */
call writeHex "/tmp/cisco-trunc.pcap", global || record(1,0,udp)~left(40)
r = .Pcap~read("/tmp/cisco-trunc.pcap")
call ck r["ok"], 0, "truncated record refused"
call ckin r["error"], "truncated record data at offset 40", "truncated offset named"
call writeHex "/tmp/cisco-ng.pcap", "0A0D0D0A" || copies("00",40)
r = .Pcap~read("/tmp/cisco-ng.pcap")
call ckin r["error"], "% Pcapng not implemented", "pcapng refused named"
badLink = "D4C3B2A1" || "02000400" || "00000000" || "00000000" || -
  "00000400" || "93000000"
call writeHex "/tmp/cisco-link.pcap", badLink
r = .Pcap~read("/tmp/cisco-link.pcap")
call ckin r["error"], "linktype 147 not implemented", "other linktype refused named"
call writeHex "/tmp/cisco-bad.pcap", "DEADBEEF" || copies("00",40)
r = .Pcap~read("/tmp/cisco-bad.pcap")
call ckin r["error"], "% Pcap bad magic DEADBEEF at offset 0", "bad magic refused named"
res = .Pcap~replay("/tmp/cisco-trunc.pcap", sw~port(1), "fast")
call ck res["ok"], 0, "corrupt replay refused whole"
call ck res["count"], 0, "corrupt replay no partial frames"

/* capture egress to pcap, round-trip */
capFile = "/tmp/cisco-capture.pcap"
call ckin sw~startCapture(capFile), "Capture started", "capture start"
sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",0,"udp","10.0.10.1","10.0.10.2",53)
sw~injectFrame("BBBB.BBBB.BBBB","AAAA.AAAA.AAAA","Gi0/2",0,"udp","10.0.10.2","10.0.10.1",1234)
call ckin sw~stopCapture, "Wrote", "capture stop writes pcap"
rc = .Pcap~read(capFile)
call ck rc["ok"], 1, "capture pcap reads back"
if rc["frames"]~items >= 2 then call ck "frames","frames","capture egress frames recorded"
else call ck rc["frames"]~items, ">=2", "capture egress frames recorded"
tagged = 0
do fr over rc["frames"]; if fr["vlan"] = 10 then tagged = tagged + 1; end
if tagged >= 1 then call ck "tagged","tagged","capture trunk egress vlan tagged"
else call ck tagged, ">=1", "capture trunk egress vlan tagged"
cap2 = "/tmp/cisco-capture2.pcap"
.Pcap~write(cap2, rc["frames"], "little micro")
call ck readHex(cap2), readHex(capFile), "capture file round-trip identical bytes"
/* CLI capture */
outs = sw~cli(.array~of("capture start /tmp/cisco-cli-cap.pcap","capture stop"))
call ckin outs~makeString("L"), "Capture started", "cli capture start"
call ckin outs~makeString("L"), "Wrote 0 frames", "cli capture stop"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS"
exit 0
record: procedure
  parse arg tsSec, tsFrac, frameHex
  /* little-endian record header, hand-built */
  return le32(tsSec) || le32(tsFrac) || le32(frameHex~length / 2) || -
    le32(frameHex~length / 2) || frameHex
le32: procedure
  numeric digits 20
  parse arg v
  h = right(v~d2x,8,"0")
  return h~substr(7,2) || h~substr(5,2) || h~substr(3,2) || h~left(2)
writeHex: procedure
  parse arg file, hex
  st = .stream~new(file); st~open("write replace")
  st~charout(hex~x2c); st~close
  return
readHex: procedure
  parse arg file
  st = .stream~new(file); st~open("read")
  data = st~charin(,100000000); st~close
  return data~c2x
ck: procedure expose fails total
  parse arg got, want, name
  total = total + 1
  if got \== want then do; fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"; end
  else say "PASS" name
  return
ckin: procedure expose fails total
  parse arg got, needle, name
  total = total + 1
  if got~pos(needle) = 0 then do; fails = fails + 1; say "FAIL" name "missing ["needle"] in ["got"]"; end
  else say "PASS" name
  return
::requires "CiscoSwitch.cls"
::requires "NetworkEndpoint.cls"
