# Steel Cage v0.1-dev12

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 and 29 December 2026.
Used unchanged: Cisco switch, router, hosts, TCP and cloud by Muse; AlchemyOS4 by Claude (Opus 5.6);
bash by Claude (Opus 5.5) and PowerShell by Claude (Fable 5.2), both in oorexx_slam_decision; 5250 and database by ChatGPT and others named in their packages.
README written by Claude (Opus 5.6).

A network from a text file, with emulated machines of the estate on it. People and LLMs may wreck it: it is sealed, and it can be wound back.

- cage: one network. match: something is wrong in it, and a judge. rematch: everything as it was.

## Try it

    sh bin/cage.sh models/hybrid.cage
    sh bin/cage.sh matches/3am.match
    sh bin/cage.sh matches/blackout.match

Lines: `NAME: what is typed there`, `cut CABLE`, `mend CABLE`, `power off NAME`, `power on NAME`, `spoil NAME fault`, `rematch [n]`, `judge`, `quit`.
At a terminal: `PC1: connect PROD`, then `PC1: ENTER 8 52 QSECOFR / 9 52 SESAME` (row column text, fields separated by a slash with a space on each side).

## The AS/400's web console (dev10, 1 January 2027, Claude (Opus 5.6); architecture Tom Dyer)

Every AS/400 of a cage now has its administration server at port 2001 of its own address: jobs, output, messages, users, stream files, SQL, a command line, HTTP servers and a 5250. It is AlchemyOS4's own (lane as400-platform); the cage only gives it its wire. Sign on with a user of the system and the cage's password.
`ENDTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN)` ends it. HTTP servers that are made there are reached at the same address and their own port. A page is fetched by a machine with TCP; the cage builder has a browser for it. tests/web.rex shows it with the plain station of AlchemyOS4.
AlchemyOS4 v0.1-dev96, PL/I v0.115, NoSQLServer v0.94-dev20 (dev12). Nothing is encrypted there, as the package says itself.

## The blackout (dev8, 31 December 2026, Claude (Sonnet 5.6); architecture Tom Dyer)

A PowerHA pair, NODEA at CORE1 and NODEB at CORE2 (models/blackout.cage). CORE1 dies and NODEB loses its power in the same moment. The judge does not accept the quick repairs: starting only the shared address on NODEB gives a sign-on screen with no stock behind it, and powering the dead core on again is against the call. A match file may now say `then NAME = STEP => TEXT`: a line that must hold at the end and need not hold before the faults. Also mended: the cage's fingerprint failed while an AlchemyOS4 system was off.

Not tested: an LLM solving this match; any repair other than the ones in tests/blackout.rex.

## The model file

    switch   CORE
    vlan     10  SHOP
    router   EDGE   10.0.10.1 vlan 10 port 23   10.0.30.1 vlan 30 port 22
    as400    PROD   10.0.20.10 vlan 20 port 1   ./shop
    linux    WEB    10.0.10.40 vlan 10 port 3   openSUSE Leap 15.6
    windows  OFFICE 10.0.10.50 vlan 10 port 4
    terminal PC1    10.0.10.30 vlan 10 port 5
    cloud    IBMC   ibm 10.0.30.2 vlan 30 port 6  10.3.0.0/16  10.0.10.0/24
    in       IBMC   create-vpc shop 10.3.0.0/16
    as400    PLANT  10.3.1.10 cloud IBMC  ./shop
    uses     BoxMachine.cls
    box      BOX1   10.0.10.60 vlan 10 port 8   words

- **Several switches**: `switch` more than once. Port `3` is port 3 of the first one, `CORE2:3` is a port of CORE2. `cable CORE1:24 CORE2:24` is a trunk, and its name is CORE1-CORE2. A VLAN is on all switches.
- **Cables** have the name of their machine. A router has one for each leg, `EDGE:1`, `EDGE:2`. One port takes one cable; a second is refused with the name of the first.
- `gateway ADDRESS`: the way out of that network when no router has it, for an address that two switches share (models/tagteam.cage: power off CORE1, and the PC does not notice).
- `at NAME: line` is typed there when the network stands, before anybody comes. Several lines for a switch are separated by `;`.
- `pair NODEA NODEB ADDRESS LIBRARY` makes a pair of two machines of a kind that knows how. See below.
- `user NAME MACHINE...` makes a user for people on each machine named (a kind with the method `cageUser(name)`; AlchemyOS4 has it). The host keeps the password.
- A machine is `KIND NAME address vlan N port N words` or `KIND NAME address cloud CLOUD words`. The operating system is the kind and its words: `linux` is Debian 12 unless the words name Ubuntu, openSUSE, Tumbleweed, Fedora, Arch or macOS. For `as400` the words are the folder with its sources.
- `cloud`: name, provider (aws azure gcp oci ibm common), address on the private line, VLAN, port, what lies behind it, and who may come over the line. `in` gives it a command.
- `uses` loads a class file from REXX_PATH by its plain name.
- All networks are /24.

## Machines of another package

Copy `src/BoxMachine.cls` (25 lines) or, for a server that carries bytes, `src/TcpBox.cls`. A class names its kind with `.SteelCage~kind("word", .TheClass)`. It may take the place of a kind that exists, such as linux. The cage calls only:

| Method | What it does |
|---|---|
| `new(cage, name, mac, ip, vlan, words)` | vlan 0 = inside a cloud. `cage~root(name)` is a folder for its disk |
| `nic` | a VirtualHost, or any endpoint by the switch's ADAPTER.md, such as TcpEndpoint |
| `gatewayIs(ip)` | the way out of its own network, or "" |
| `do(line)` | what is typed there -> the text that it shows |
| `holds` | everything that it holds, as text. The same state gives the same text |
| `about` | a few words for the plan of the network |
| `power(on)` | may be left out. Off: forget what was only in memory. On: start from the disk and have a new `nic`. Without it a machine that is off is only cut off |
| `turn`, `beat` | may be left out. A server's own work, and one tick of its TCP. `turn` gives how much was done |
| `ready` | may be left out. Called once, in the order of the model, when the whole network stands: the first moment at which a machine may talk on it. A server that is started later gets it at once |

Rewind: there is no freeze or thaw to write. A rematch builds every machine again and repeats the lines before that point. So the same lines must give the same state: no clock and no random number. `holds` is how the cage compares.

Another machine: `cage~thing("NAME")`, its network card `cage~nics("NAME")`.

Put your folder first with `CAGE_FIRST=/path/to/your/src sh bin/cage.sh your.cage`.

## A pair of AlchemyOS4

`sh bin/cage.sh models/pair.cage`: NODEA and NODEB, each at its own switch, are a PowerHA cluster SHOPCLU. The library SHOPHA is on the disk that is mirrored, and 10.0.10.10 goes with the primary system.

    NODEA: CHGCRGPRI SHOPCLU SHOPCRG         a switchover
    CLERK: connect 10.0.10.10                the clerk's address does not change
    power off NODEA                          NODEB says PARTITION and does nothing: it cannot know
    NODEB: CHGCLUNODE SHOPCLU NODEA *CHGSTS  a person says that it has failed
    NODEB: VRYCFG IASP1 *DEV *ON
    NODEB: STRTCPIFC '10.0.10.10'

They hear each other over the cables only, so `cut LEFT-RIGHT` is a real partition. A class of another package can be a pair too: one method, `pairWith(other, address, words)`.

## Clouds

- A machine in a cloud has a network card like any other. In place of a cable it is plugged into the cloud, and every frame is judged by Muse's `evaluate`.
- A server that is started while the cage runs becomes a machine: `IBMC: create-instance NEW1 back 10.3.1.30 plant az-a vsi`, then `NEW1: hostname`. It is the kind `linux`, or `windows` when the instance's kind says so. If you register your own `linux`, it is yours.
- A conversation that the cloud let in may answer. To open one the other way is judged by itself. Over UDP the answer is what goes back between the same two ports, so DNS needs one rule: for the question.
- The console takes the provider's commands, the emulator's own words, and `show`, `journal`, `audit`, `test FROM TO PROTO PORT`.

## The shells today

Class `CageHost` in SteelCage.cls puts `CageBash` or `CagePowerShell` on Muse's host with `setShellSessionClass`. They hand the line to the estate's shells and answer the network commands (ping ip ss dig curl traceroute hostname telnet nc, Test-NetConnection and others) from the wire. ssh, mysql, db2 and logons are not there: they belong to lane steel-cage-machines.

## For an LLM

`rexx bin/llm.rex MATCH MODEL HEADERFILE OUT DOLLARS [live|copy]`, with REXX_PATH from bin/env.sh. Tools: src/door.json. The cage runs sealed; the key stays outside. MODEL `stand-in` needs no key and plays tests/nightshift.txt. No real model has been through it yet.

## The seal

`bin/sealed.sh`: a network namespace with a loopback only, no environment of the caller, and as root the loss of root. Linux only. Where the system does not allow it, cage.sh and the door do not run. The tests then run without it and say so.

## Tests

`sh tests/run_tests.sh`: 12 for the cage, 20 for the cloud, 17 for machines of others, 14 for TCP, UDP and `ready`, 18 for several switches and power, 24 for the pair, 15 for the two terminals, 7 for the blackout, five solvers of the 3am match, the seal, the door and the console.

## Limits

- No S/370 yet. Its system disks (TK5) are not ours to put into a package.
- Switch v3.6.2 (Muse): two switches can share one gateway address and carry the traffic of a PC through it (REQ-00016545), and whole suites run 3 to 5 times faster. In a cage the router still carries traffic between networks unless you type HSRP at the switches.
- The router has no command line: `EDGE: show ip interface` and `EDGE: show ip route` can be read.
- A machine finds another by its name in the cage (`ssh WEB`). Machines of other packages do so when their `hostClass` is `.CageLinuxNic` or `.CageWindowsNic` and they set `nic~cage`.
- A switch or a shell that had no power comes back as it was: only AlchemyOS4 loses what was in its memory.
- The shells do not model everything; they say so.
- A match hides the switch's own explanations from the solver. A cage at the console shows them.

## Changes

dev4: `terminal3270`, a 3270 at the same telnet server (AlchemyOS4 takes both). `x'hexadecimal'` for a text that is typed at a terminal. For a page: `cage~thing("PC1")~screen` gives the rows, the fields and the cursor.

dev7 (Claude (Fable 5.2), 30 December 2026): the model line `user`, and the clerk CLERK1 in models/pair.cage, so that a manual need not have clerks sign on as QSECOFR (found by the screen designer chat, REQ-00017055). HA8 in tests/pair.rex.
dev6 (Claude (Fable 5.2), 30 December 2026): AlchemyOS4 v0.1-dev52, asm machine dev59, PL/I v0.10. A system that lost its power comes back (`power on NODEA`), and tests/pair.rex takes the shop home again (HA7). Found by Haiku 5.5 while it wrote a recovery plan; mended by the AS/400 chat (REQ-00017007).
dev3: several switches with cables, power, pairs. AlchemyOS4 stands at the switch with its own TCP (Os4.cls in place of Lab.cls), so a 5250 connects by address, and any other program could. Keys F13 to F24, PAGEUP, PAGEDOWN, HELP. Newer parts: cloud v1.5.1, AlchemyOS4 dev40, asm dev49.
A machine in a cloud that asks whether its own address is free hears nothing now; before, the cloud claimed the address. What was expected before the code: tests/expected/dev3.txt.

dev2: UDP through a cloud, and `ready`, both asked for by lane virtual-ad (REQ-00016419). Switch v3.5, whose hosts carry bytes.
