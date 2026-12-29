/* HA demo: split brain reproduced, stale primary fenced */
A = .CiscoSwitch~new; B = .CiscoSwitch~new
A~cli(.array~of("enable","configure terminal","hostname CORE-A","interface Gi0/1","switchport mode trunk"))
B~cli(.array~of("enable","configure terminal","hostname CORE-B","interface Gi0/1","switchport mode trunk"))
c = .NetworkConnector~new; say c~connect(A~port(1),B~port(1),.NetworkConnector~fibre)
g = .FirstHopGroup~new("hsrp",1,"10.0.0.254"); g~setTimers(1,3)
say g~addMember(A,"GigabitEthernet0/1",110,.true)
say g~addMember(B,"GigabitEthernet0/1",100,.true)
g~advanceTick; say g~show
say g~writeState("CORE-A","booking","14C-A")
say g~cutLink("CORE-A","CORE-B"); say g~setWitness("CORE-B")
do 4; g~advanceTick; end
say g~show
say g~writeState("CORE-B","booking","14C-B")
say g~writeState("CORE-A","booking","STALE")
say "booking now:" g~readState("booking")
say g~healLink("CORE-A","CORE-B"); g~setWitness("CORE-A CORE-B")
g~advanceTick; say g~show
::requires "HighAvailability.cls"
