/* CursedLab.cls - three Cisco switches in a ring, an S/370 on one, a database gateway on another, PCs on the third, and somebody with good intentions.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. Switches: Muse.

        SW1 (computer room) ---- SW2 (server room)        all stations in VLAN 10
              \                    /                      trunks on Gi0/23 and Gi0/24, fibre
               ---- SW3 (office) --                       stations on Gi0/2 to Gi0/9, copper */
::options digits 20
::class CursedLab public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-28"
::constant BUDGET 12                                       /* rounds in one pump: a storm must not stop the clock */
::attribute current class
::attribute drops get                                      /* why frames were lost: reason to count */
::attribute log
::attribute desk                                           /* the desk switch, if somebody brought one */
::attribute storm get                                      /* frames were still on their way when the budget was used up */
::attribute stations get
::method init
  expose switches cables stations waiting drops storm
  use arg log=.nil
  self~class~current=self; self~log=log; self~desk=.nil; switches=.directory~new; cables=.directory~new; stations=.directory~new; waiting=.directory~new; drops=.directory~new; storm=0
  do n over .array~of("SW1","SW2","SW3"); self~switch(n); end
  self~trunk("SW1-SW2","SW1",23,"SW2",24); self~trunk("SW2-SW3","SW2",23,"SW3",24); self~trunk("SW3-SW1","SW3",23,"SW1",24)
  self~cli("SW1","spanning-tree vlan 10 priority 4096")
::method switch                                            /* a new one with VLAN 10 and the domain of the house; or one out of the cupboard */
  expose switches
  use arg name,configure=.true
  s=.CiscoSwitch~new; switches[name]=s; s~cli(.array~of("enable","configure terminal","hostname" name,"no ip domain-lookup","end")); if \configure then return s
  self~cli(name,"vtp domain HOUSE","vtp mode server","vlan 10","name MVS","exit"); do i=2 to 9; self~cli(name,"interface GigabitEthernet0/"i,"switchport mode access","switchport access vlan 10","exit"); end; return s
::method named; expose switches; use arg name; return switches[name]
::method cli                                               /* what somebody types in configuration mode. A command the switch refuses stops the lab */
  expose switches
  use arg name; a=.array~of("enable","configure terminal"); do i=2 to arg(); a~append(arg(i)); end; a~append("end"); o=switches[name]~cli(a)
  do l over o; if l~strip~left(1)="%" & l~pos("-5-")=0 & l~pos("-4-")=0 & l~pos("-3-")=0 & l~pos("-6-")=0 then raise syntax 40.900 array(name "refused:" l "after" a~makestring("L","; ")); end; return o
::method show; expose switches; use arg name,what; return switches[name]~cli(.array~of("enable",what))
::method bounce; use arg name; do p over arg(1,"a")~section(2); self~cli(name,"interface GigabitEthernet0/"p,"shutdown","no shutdown","exit"); end                /* the port off and on again */
::method trunk
  use arg cable,a,p,b,q
  do x over .array~of(a p,b q); parse var x n i; self~cli(n,"interface GigabitEthernet0/"i,"switchport mode trunk","switchport trunk allowed vlan 1,10","exit"); end
  return self~plug(cable,self~named(a)~port(p),self~named(b)~port(q),.NetworkConnector~fibre)
::method plug; expose cables; use arg cable,a,b,medium=(.NetworkConnector~copper); c=.NetworkConnector~new(cable); r=c~connect(a,b,medium); if r~left(9)\=="Connected" then raise syntax 40.900 array(r); cables[cable]=c; return c
::method unplug; expose cables; use arg cable; c=cables[cable]; do e over c~ends; if e~isA(.CursedEnd) then e~varyOff; end; c~disconnect; cables~remove(cable)
::method cable; expose cables; use arg cable; return cables[cable]
/* ---- stations ---- */
::method line; use arg name,station; return self~station(.CursedLine~new(name,station))
::method station                                           /* it gets the next port of the switch chosen for it with place */
  expose stations waiting
  use arg end; end~lab=self; stations[end~name]=end; w=waiting[end~name]; if w\==.nil then self~plug(end~name,end,self~named(w[1])~port(w[2])); return end
::method portOf; expose waiting; use arg name; return waiting[name]
::method place; expose waiting; use arg name,switch,port; waiting[name]=.array~of(switch,port)
/* ---- time: every cable has to be pumped, because an answer may wait in another one ---- */
::method pump
  expose cables storm
  n=0; do self~BUDGET; busy=.false; if self~desk\==.nil then self~desk~round; do c over cables~allItems; if c~pendingCount>0 then do; busy=.true; self~why(c~advanceTick); end; end; if \busy then leave; n=n+1; end
  if busy then storm=storm+1; return n>0
::method heard; use arg end,d,decision; self~why(decision)
::method why private                                       /* the reasons are the words after DROP, wherever in the way of the frame it was */
  expose drops
  use arg s
  p=s~pos("DROP "); do while p>0
    parse value s~substr(p+5) with reason where .; if \reason~abbrev("flood-no") then do; k=reason; if where~left(2)="Gi" then do; k=k where; if p>2 then if s~substr(p-1,1)==":" then do; h=s~left(p-2); k=k "of" h~substr(h~lastPos(" ")+1); end; end; if drops[k]==.nil then drops[k]=0; drops[k]=drops[k]+1; end
    p=s~pos("DROP ",p+5); end
  p=s~pos("fault-dropped"); if p>0 then do; parse value s~substr(p) with . what .; k="fault" what; if drops[k]==.nil then drops[k]=0; drops[k]=drops[k]+1; end
::method reasons; expose drops; a=.array~new; do k over drops~allIndexes; a~append(right(drops[k],9) k); end; a=a~sortWith(.DescendingComparator~new); o=.array~new; do i=1 to min(4,a~items); parse value a[i] with n k; o~append(k "("n")"); end; return o~makestring("L",", ")
::method clear; expose drops storm; drops~empty; storm=0

/* the connection of the emulator:   lan 0600-0601 type=3172 mac=... connect=cisco:MVS     the lab plugs in the line MVS.
   With   gateway=10.43.61.1 serve=37075:127.0.0.1:37075   the gateway station of the emulator is there too, as the line GATE. */
::class CursedConnection public subclass S370Connection
::attribute gateway get
::method init; expose gateway; use arg rest,options; self~init:super(rest,options); gateway=.nil; if options["gateway"]\==.nil then do; s=options["serve"]; if s==.nil then s=""; gateway=.S370Gateway~new(options["gateway"],s); .CursedLab~current~line("GATE",gateway); end
::method attach; use arg device; self~attach:super(device); device~attached; if x2d(device~number)//2=0 then .CursedLab~current~line(self~rest,device~station)
::method poll; expose gateway; some=.CursedLab~current~pump; if gateway\==.nil then if gateway~poll then some=.true; return some
::method sockets; expose gateway; if gateway==.nil then return .array~new; return gateway~sockets
::method close; expose gateway; if gateway\==.nil then gateway~close
::requires "CursedLine.cls"
::requires "CiscoSwitch.cls"
