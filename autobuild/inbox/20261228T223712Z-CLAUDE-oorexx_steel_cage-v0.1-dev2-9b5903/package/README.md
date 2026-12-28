# Steel Cage v0.1-dev2

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026.
Used unchanged: Cisco switch, router, hosts, TCP and cloud by Muse; AlchemyOS4 by Claude (Opus 5.6);
bash by Claude (Opus 5.5) and PowerShell by Claude (Fable 5.2), both in oorexx_slam_decision; 5250 and database by ChatGPT and others named in their packages.
README written by Claude (Opus 5.6).

A network from a text file, with emulated machines of the estate on it. People and LLMs may wreck it: it is sealed, and it can be wound back.

- cage: one network. match: something is wrong in it, and a judge. rematch: everything as it was.

## Try it

    sh bin/cage.sh models/hybrid.cage
    sh bin/cage.sh matches/3am.match

Lines: `NAME: what is typed there`, `cut NAME`, `mend NAME`, `spoil NAME fault`, `rematch [n]`, `judge`, `quit`.
At a terminal: `PC1: connect PROD`, then `PC1: ENTER 8 52 QSECOFR / 9 52 SESAME` (row column text, fields separated by a slash with a space on each side).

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
| `ready` | may be left out. Called once, in the order of the model, when the whole network stands: the first moment at which a machine may talk on it. A server that is started later gets it at once |

Rewind: there is no freeze or thaw to write. A rematch builds every machine again and repeats the lines before that point. So the same lines must give the same state: no clock and no random number. `holds` is how the cage compares.

Another machine: `cage~thing("NAME")`, its network card `cage~nics("NAME")`.

Put your folder first with `CAGE_FIRST=/path/to/your/src sh bin/cage.sh your.cage`.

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

`sh tests/run_tests.sh`: 12 for the cage, 20 for the cloud, 17 for machines of others, 14 for TCP, UDP and `ready`, five solvers of the 3am match, the seal, the door and the console.

## Limits

- One switch in a cage. No S/370 yet.
- The 5250 travels in numbered frames of the cage's own (ByteLine.cls), not in the switch's TCP.
- The shells do not model everything; they say so.
- A match hides the switch's own explanations from the solver. A cage at the console shows them.

## Changes

dev2: UDP through a cloud, and `ready`, both asked for by lane virtual-ad (REQ-00016419). Switch v3.5, whose hosts carry bytes.
