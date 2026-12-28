/* BoxMachine.cls - the smallest machine that another package can put into a Steel Cage. Copy it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * In a model:  uses BoxMachine.cls            loads this file, by its plain name, from REXX_PATH
 *              box BOX1 10.0.10.60 vlan 10 port 8  words      on the switch
 *              box BOX2 10.3.1.20 cloud IBMC  words           inside a cloud */
.SteelCage~kind("box", .BoxMachine)
::requires "SteelCage.cls"
::class BoxMachine public
::attribute nic get                       /* a VirtualHost, or any endpoint by the switch's ADAPTER.md */
::method init
  expose nic name
  use strict arg cage, name, mac, ip, vlan, words
  nic = .ByteLine~new(name, mac, ip, vlan, "Box", "Host"); nic~serves = "7777"
::method gatewayIs; expose nic; use strict arg nic~gateway      /* the way out of its own network, or "" */
::method do; expose name; use strict arg line; return name "says" line      /* what is typed there -> what it shows */
::method holds; return "nothing"                                 /* all that it holds, as text: the same state gives the same text */
::method about; return "a box that repeats what you say"         /* for the plan of the network */
