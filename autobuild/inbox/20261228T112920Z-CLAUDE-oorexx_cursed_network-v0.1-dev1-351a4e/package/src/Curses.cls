/* Curses.cls - what people do to a network. Each has a story, does it with bring, and takes it back with sorry. All of it happens daily.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. The behaviour is that of Muse's switches.
   repair is what somebody who knows does when taking it back was not enough. */
::options digits 20
::class Curse public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::method all class; return .array~of(.CutCable,.BadPatch,.AllowedVlan,.NativeVlan,.Duplex,.SmallMtu,.PortSecurity,.TwinAddress,.TwinCard,.DeskLoop,.DeskLoopGuarded,.OldSwitch)
::method named class; use arg n; do c over self~all; if c~id~caselessEquals(n) then return c; end; raise syntax 40.900 array("no such curse:" n)
::method id class; return self~id
::method sorry; use arg lab
::method repair; use arg lab; return ""
::method during; use arg lab                                /* before every probe */

::class CutCable public subclass Curse
::method id class; return "cut-cable"
::method story class; return "The cleaners cut the fibre between the office and the computer room."
::method bring; use arg lab; lab~cable("SW3-SW1")~injectFault("link-down","")                       /* the fault cable-break of v2.6 and v2.9 loses the frames, but spanning tree still takes the link for good */
::method sorry; use arg lab; lab~cable("SW3-SW1")~clearFault("")

::class BadPatch public subclass Curse
::method id class; return "bad-patch"
::method story class; return "Somebody makes the patch cables himself. Of a hundred frames, fifteen arrive damaged."
::method bring; use arg lab; do c over .array~of("SW3-SW1","SW1-SW2"); lab~cable(c)~injectFault("corruption","15 4361"); end
::method sorry; use arg lab; do c over .array~of("SW3-SW1","SW1-SW2"); lab~cable(c)~clearFault(""); end

::class AllowedVlan public subclass Curse
::method id class; return "allowed-vlan"
::method story class; return "Somebody adds VLAN 30 to the trunks of the computer room and leaves out the word 'add'."
::method bring; use arg lab; do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"switchport trunk allowed vlan 30","exit"); end
::method sorry; use arg lab; do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"switchport trunk allowed vlan 1,10","exit"); end

::class NativeVlan public subclass Curse
::method id class; return "native-vlan"
::method story class; return "The native VLAN of both trunks is 'tidied up', in the computer room only."
::method bring; use arg lab; lab~cli("SW1","vlan 99","name PARKING","exit"); do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"switchport trunk native vlan 10","exit"); end
::method sorry; use arg lab; do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"no switchport trunk native vlan","exit"); end

::method repair; use arg lab; lab~bounce("SW1",2,23,24); return "ports 2, 23 and 24 of SW1 off and on, so that the addresses are learned again"        /* v2.6 and v2.9 have one entry for an address, not one for each VLAN */

::class Duplex public subclass Curse
::method id class; return "duplex"
::method story class; return "The trunk ports of the computer room are nailed to full duplex, 'to be safe'. The other end still negotiates, and falls back to half."
::method bring; use arg lab; do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"duplex full","exit"); end
::method sorry; use arg lab; do i=23 to 24; lab~cli("SW1","interface GigabitEthernet0/"i,"duplex auto","exit"); end

::class SmallMtu public subclass Curse
::method id class; return "small-mtu"
::method story class; return "A media converter with an MTU of 576 is put into the uplinks. Small packets pass, so everybody says the network is fine."
::method bring; use arg lab; do c over .array~of("SW3-SW1","SW1-SW2"); lab~cable(c)~injectFault("mtu","576"); end
::method sorry; use arg lab; do c over .array~of("SW3-SW1","SW1-SW2"); lab~cable(c)~clearFault(""); end

::class PortSecurity public subclass Curse
::method id class; return "port-security"
::method story class; return "One LAN address allowed on the port of the mainframe. Then somebody tests the socket with a laptop, for one frame."
::method bring; use arg lab
  p=lab~portOf("MVS"); lab~cli(p[1],"interface GigabitEthernet0/"p[2],"switchport port-security maximum 1","switchport port-security violation shutdown","switchport port-security","exit"); m=lab~stations["MVS"]
  m~transmit("FFFFFFFFFFFF"x||m~mac||"9000"x||copies("00"x,46)); m~transmit("FFFFFFFFFFFF"x||"02BADBADBAD0"x||"9000"x||copies("00"x,46)); lab~pump
::method sorry; use arg lab; p=lab~portOf("MVS"); lab~cli(p[1],"interface GigabitEthernet0/"p[2],"no switchport port-security","exit")                        /* the laptop is gone and so is the rule */
::method repair; use arg lab; p=lab~portOf("MVS"); lab~cli(p[1],"interface GigabitEthernet0/"p[2],"shutdown","no shutdown","exit"); return "shutdown, no shutdown on the port"

::class TwinAddress public subclass Curse
::method id class; return "twin-address"
::method story class; return "A new label printer has a fixed IP address: the one of the mainframe. It answers ping, too."
::method bring; use arg lab; lab~place("PRINTER","SW3",5); lab~station(.CursedPC~new("PRINTER","02BADC0FFEE5"x,"10.43.61.2")); self~during(lab)
::method during; use arg lab; lab~stations["PRINTER"]~announce; lab~pump
::method sorry; use arg lab; lab~unplug("PRINTER"); lab~stations~remove("PRINTER")
::method repair; use arg lab; lab~stations["PC1"]~forget; return "arp -d on the PC"

::class TwinCard public subclass Curse
::method id class; return "twin-card"
::method story class; return "A test system is a copy of the mainframe, LAN address included. It says hello every now and then."
::method bring; use arg lab; lab~place("COPY","SW2",5); lab~station(.CursedPC~new("COPY",lab~stations["MVS"]~mac,"10.43.61.77")); self~during(lab)
::method during; use arg lab; lab~stations["COPY"]~announce; lab~pump
::method sorry; use arg lab; lab~unplug("COPY"); lab~stations~remove("COPY")
::method repair; use arg lab; lab~bounce("SW1",23,24); return "the trunks of SW1 off and on: the way to the copy was still in the tables, and the mainframe speaks only when it is asked"

::class DeskLoop public subclass Curse
::method id class; return "desk-loop"
::method story class; return "A desk switch for ten pounds, and a cable left over. Both ends go into the wall. It eats BPDUs, so no spanning tree sees the loop."
::method bring; expose desk; use arg lab; desk=.CursedDeskSwitch~new("DESK"); lab~desk=desk; do i=1 to 2; p=desk~port(i); p~lab=lab; lab~plug("DESK-"i,p,lab~named("SW3")~port(5+i)); end
::method frames; expose desk; return desk~frames
::method during; use arg lab; lab~stations["PC1"]~who("10.43.61.254")                             /* one broadcast is enough; PCs send them all day */
::method sorry; use arg lab; lab~unplug("DESK-2")
::method repair; use arg lab; do i=6 to 7; lab~cli("SW3","interface GigabitEthernet0/"i,"shutdown","no shutdown","exit"); end; lab~unplug("DESK-1"); return "the desk switch in the bin, ports 6 and 7 of SW3 off and on"

::class DeskLoopGuarded public subclass DeskLoop
::method id class; return "desk-loop-guarded"
::method story class; return "The same desk switch, but the ports of the office have storm control with action shutdown."
::method bring; use arg lab; do i=6 to 7; lab~cli("SW3","interface GigabitEthernet0/"i,"storm-control broadcast level 20 action shutdown","exit"); end; self~bring:super(lab)

::class OldSwitch public subclass Curse
::method id class; return "old-switch"
::method story class; return "An old switch from the cupboard goes on the desk for more ports. Same VTP domain, no VLAN 10, and a higher revision number."
::method bring; use arg lab
  lab~switch("SW4",.false); lab~cli("SW4","vtp domain HOUSE","vtp mode server","vlan 77","name CUPBOARD","exit","vtp revision 99","interface GigabitEthernet0/1","switchport mode trunk","exit")
  lab~cli("SW3","interface GigabitEthernet0/9","switchport mode trunk","exit"); lab~plug("SW3-SW4",lab~named("SW3")~port(9),lab~named("SW4")~port(1),.NetworkConnector~fibre)
::method sorry; use arg lab; lab~unplug("SW3-SW4")
::method repair; use arg lab; lab~cli("SW1","vlan 10","name MVS","exit"); return "VLAN 10 made again on SW1; VTP carries it to the others"
::requires "CursedLab.cls"
