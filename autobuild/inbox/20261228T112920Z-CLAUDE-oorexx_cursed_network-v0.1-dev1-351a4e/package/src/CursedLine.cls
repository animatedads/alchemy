/* CursedLine.cls - what plugs into the ports of Muse's Cisco switches: an S/370 with its IBM 3172, the gateway station, PCs, and a cheap desk switch.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. The switches: Muse, oorexx_cisco_switch, used only through its ADAPTER.md
   and its command line. The S/370: ibm_4361_oorexx, used as it is. Neither is changed.

   A real Ethernet frame goes through the switches as its bytes in hexadecimal, which is one token, as the adapter asks for. */
::options digits 20

/* everything an end of a cable has to answer, ADAPTER.md */
::class CursedEnd public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::attribute name get
::attribute mac get                                        /* six bytes */
::attribute connector get
::attribute variedOff get
::attribute lab
::method init; expose name mac connector variedOff; use arg name,mac; connector=.nil; variedOff=.false; self~lab=.nil
::method kind; return "endpoint"
::method displayName; expose name; return name
::method string; expose name; return name "("self~macAddress")"
::method macAddress; expose mac; h=mac~c2x; return h~left(4)"."h~substr(5,4)"."h~right(4)
::method ipAddress; return ""
::method vlan; return 0
::method platform; return "CursedLab"
::method capabilities; return "Host"
::method up; expose variedOff; return \variedOff
::method queueDepth; return 0
::method linkState; expose connector variedOff; if variedOff then return "varied-off"; if connector==.nil then return "notconnect"; return "connected"
::method attachConnector; expose connector name; use arg c; if connector\==.nil then return "% Endpoint already connected" name; connector=c; return "attached" name
::method detachConnector; expose connector name; use arg c; connector=.nil; return "detached" name
/* what a neighbour owes the switch when its line goes, ADAPTER.md: the address is forgotten and the topology has changed */
::method varyOff
  expose connector variedOff name
  if connector\==.nil then do; peer=connector~peerOfEnd(self); variedOff=.true; if peer\==.nil then if peer~kind="switch-port" then do; peer~switch~forgetMac(self~macAddress); peer~switch~noteTopologyChange("vary-off" name); end; end; variedOff=.true; return "varied off" name
::method varyOn; expose connector variedOff name; variedOff=.false; if connector\==.nil then do; peer=connector~peerOfEnd(self); if peer\==.nil then if peer~kind="switch-port" then peer~switch~noteTopologyChange("vary-on" name); end; return "varied on" name
::method transmit                                          /* the bytes of a frame go to the switch */
  expose connector
  use arg f
  if connector==.nil then return "DROP not-plugged-in"
  d=.CursedFrame~new(f); s=connector~deliverFromEnd(self,d~from,d~to,0,d~protocol,d~sourceIp,d~targetIp,d~port,max(64,f~length-14),f~c2x)
  if self~lab\==.nil then self~lab~heard(self,d,s); return s
::method receiveFrame                                      /* and one comes out of it */
  expose name variedOff
  use arg d
  if variedOff then return "DROP endpoint-varied-off" name
  p=d["payload"]; if p=="" | p~length//2 | \p~datatype("X") then return "FILTERED not-a-frame" name
  self~arrive(p~x2c); return "QUEUED" name
::method arrive; use arg f                                 /* for the classes below */

/* a cable from the LAN adapter of a machine, or from the gateway station of the emulator. Both are members of a segment; so is this end */
::class CursedLine public subclass CursedEnd
::attribute segment
::attribute station get
::method init
  expose station segment
  use arg name,station
  self~init:super(name,station~mac); segment=.S370Segment~new("cursed."name); segment~join(station); segment~join(.CursedTap~new(self))
::method platform; expose station; if station~isA(.S370Station) then return "S370-3172"; return "Gateway"
::method arrive; expose station; use arg f; station~arrive(f)
/* the member of the segment that hears what the station says */
::class CursedTap
::attribute mac get
::attribute segment
::method init; expose line mac; use arg line; mac="tap"                                                                   /* no address of its own */
::method arrive; expose line; use arg f; line~transmit(f)

/* what the switches want to know about a frame */
::class CursedFrame public
::attribute from get
::attribute to get
::attribute protocol get
::attribute sourceIp get
::attribute targetIp get
::attribute port get
::method init
  expose from to protocol sourceIp targetIp port
  use arg f
  to=self~dotted(f~left(6)); from=self~dotted(f~substr(7,6)); protocol="other"; sourceIp=""; targetIp=""; port=0
  select case f~substr(13,2)
    when "0806"x then do; protocol="arp"; sourceIp=self~ip(f~substr(29,4)); targetIp=self~ip(f~substr(39,4)); end
    when "0800"x then do
      protocol="ip"; sourceIp=self~ip(f~substr(27,4)); targetIp=self~ip(f~substr(31,4)); n=(f~substr(15,1)~c2d//16)*4
      select case f~substr(24,1); when "01"x then protocol="icmp"; when "06"x then protocol="tcp"; when "11"x then protocol="udp"; otherwise nop; end
      if protocol="tcp" | protocol="udp" then port=f~substr(15+n+2,2)~c2d
    end
    otherwise nop
  end
::method address class; use arg a; o=a~subchar(1)~c2d; do i=2 to 4; o=o||"."||a~subchar(i)~c2d; end; return o
::method dotted private; use arg b; h=b~c2x; return h~left(4)"."h~substr(5,4)"."h~right(4)
::method ip private; use arg b; return .CursedFrame~address(b)

/* a PC: it answers ARP and ping, and it pings */
::class CursedPC public subclass CursedEnd
::attribute ip get
::attribute answered get                                   /* pings of others it answered */
::attribute replies get                                    /* sequence number to the address the reply came from */
::method init
  expose ip known replies answered
  use arg name,mac,address
  self~init:super(name,mac); ip=.S370Gateway~address(address); known=.directory~new; replies=.directory~new; answered=0
::method ipAddress; expose ip; return .CursedFrame~address(ip)
::method platform; return "PC"
::method forget; expose known; known~empty                 /* arp -d */
::method knows; expose known; use arg address; return known[.S370Gateway~address(address)]
::method who                                               /* ARP: who has it? */
  expose ip
  use arg address
  return self~transmit("FFFFFFFFFFFF"x||self~mac||"0806"x||"0001080006040001"x||self~mac||ip||"000000000000"x||.S370Gateway~address(address)||copies("00"x,18))
::method announce; expose ip; return self~who(self~ipAddress)
::method ping
  expose ip known
  use arg address,sequence,bytes=56
  hw=known[.S370Gateway~address(address)]; if hw==.nil then return "ARP"
  d="0800"x||"0000"x||"4361"x||d2c(sequence,2)||copies("cursed! ",bytes%8+1)~left(bytes); d=d~overlay(.S370Gateway~check(d),3)
  h="4500"x||d2c(20+d~length,2)||d2c(sequence,2)||"0000"x||"40"x||"01"x||"0000"x||ip||.S370Gateway~address(address); h=h~overlay(.S370Gateway~check(h),11)
  return self~transmit(hw||self~mac||"0800"x||h||d)
::method arrive
  expose ip known replies answered
  use arg f
  to=f~left(6); if to\==self~mac & to\=="FFFFFFFFFFFF"x then return
  if f~substr(13,2)=="0806"x then do
    if f~substr(29,4)\==ip then known[f~substr(29,4)]=f~substr(23,6)
    if f~substr(21,2)=="0001"x & f~substr(39,4)==ip & f~substr(23,6)\==self~mac then self~transmit(f~substr(7,6)||self~mac||"0806"x||"0001080006040002"x||self~mac||ip||f~substr(23,10)||copies("00"x,18))
    return; end
  if f~substr(13,2)\=="0800"x | f~substr(31,4)\==ip | f~substr(24,1)\=="01"x then return
  n=f~substr(17,2)~c2d; d=f~substr(35,n-20); if .S370Gateway~sum(d)\=0 then return
  if d~subchar(1)=="00"x & d~substr(5,2)=="4361"x then replies[d~substr(7,2)~c2d]=f~substr(7,6)
  if d~subchar(1)=="08"x then do
    answered=answered+1; d=("00000000"x||d~substr(5)); d=d~overlay(.S370Gateway~check(d),3)
    h=f~substr(15,20)~overlay("0000"x,11)~overlay(f~substr(31,4)||f~substr(27,4),13); h=h~overlay(.S370Gateway~check(h),11); self~transmit(f~substr(7,6)||self~mac||"0800"x||h||d); end

/* five ports for ten pounds: it floods everything and eats BPDUs, so no spanning tree sees a loop through it */
::class CursedDeskSwitch public
::attribute frames get
::attribute lost get                                       /* it has room for a few frames; the rest it forgets */
::constant ROOM 3
::method round; expose now; now=0                          /* the lab says so each time all cables have been pumped once */
::method init; expose ports frames now lost; use arg name,number=5; ports=.array~new; frames=0; now=0; lost=0; do i=1 to number; ports~append(.CursedDeskPort~new(name"-"i,"0261DE5C00"x||d2c(i,1),self)); end
::method port; expose ports; use arg n; return ports[n]
::method flood; expose ports frames now lost; use arg from,f; if now>=self~ROOM then do; lost=lost+1; return; end; now=now+1; frames=frames+1; do p over ports; if p\==from then if p~connector\==.nil then p~transmit(f); end
::class CursedDeskPort subclass CursedEnd
::method init; expose desk; use arg name,mac,desk; self~init:super(name,mac)
::method platform; return "unmanaged"
::method capabilities; return ""
::method arrive; expose desk; use arg f; desk~flood(self,f)
::method transmit; expose carried; use arg f; if \var("carried") then carried=.set~new; carried~put(f~substr(7,6)); return self~transmit:super(f)
::method varyOff                                           /* there are many addresses behind this port, and all of them go */
  expose carried
  c=self~connector; if c\==.nil then do; peer=c~peerOfEnd(self); if peer\==.nil & var("carried") then do a over carried; h=a~c2x; peer~switch~forgetMac(h~left(4)"."h~substr(5,4)"."h~right(4)); end; end
  return self~varyOff:super

::requires "S370Lan.cls"
::requires "S370Configuration.cls"
