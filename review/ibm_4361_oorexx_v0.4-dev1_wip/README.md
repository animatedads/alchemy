# IBM 4361 ooRexx machine, v0.4-dev8

Architecture: Tom Dyer. Code, tools and this file: Claude (Opus 5.6), 27 December 2026.
The rules for disks and channel ends draw on Safety24 to Safety30, code: ChatGPT. The 3270 panel model, its data stream and the
Telnet framing are `oorexx_terminal_machine`, code: ChatGPT, used and not copied. Lane: `ibm-4361-emulator`.

A System/370 in ooRexx: BC and EC mode, address translation, storage keys, all interrupt classes, channels with data chaining,
indirect addressing and PCI, count-key-data disks, 3270 displays, console, cards, printers and tapes. It runs MVS 3.8j TK5 with
JES2, VTAM and TSO.

This is not a Hercules port. No Hercules code is in it. Hercules is the witness the machine is compared with, and its CKD_C370 and
AWSTAPE files are the formats of disks and tapes.

## A machine is a configuration object

    c=.S370Configuration~new("TK5")
    c~folders["dasd"]="/volumes"
    c~add("disk","0390","volume=tk5res.390")
    c~add("console","0009","connect=operator:console.log")
    c~add("display","00C0-00C7","model=3279-S3G connect=tn3270:3270")
    c~add("printer","000E","connect=spool:prt00e.txt")
    m=c~build; m~load("0390"); m~run(200000000)

`S370Configuration~read(path)` and `asText` give the same as text; `tools/tk5.conf` is a whole system. `check` names what is wrong,
`advice` what will surprise, for example a printer that is connected to nothing.

| Device | What | Connections |
|---|---|---|
| `disk` | 3330 to 3390, by its volume; never written, changes stay in the machine | |
| `console` | 3215 | `operator:FILE` log, automatic replies, `say(text)` |
| `display` | 3270 panel | `panel:` in this process, `tn3270:PORT` for terminals |
| `printer` `punch` | 1403, 3211, 3525 | `spool:FILE` |
| `reader` | 3505 | `cards:FOLDER` reads what is put there, `deck:FILE,FILE` EBCDIC decks |
| `tape` | 3420 | `tapes:FOLDER` with `mount(name)` |
| `lan` | an IBM 3172, two units, the even one to read | `vnet:NAME` this process, `vnet:NAME@PORT` also others on this computer |
| `line` | a line nobody calls on | |

New kinds join by `S370Configuration~device(kind,class)` and `~scheme(name,class)`.

A display that nobody has switched on, and a printer connected to nothing, answer "intervention required". That is what the real
ones did. MVS then keeps the messages for such a printer in its buffers until they are full.

## The display is a panel

The program writes a whole screen of fields, the person fills it in without the machine, one key sends the changed fields back.
`display~panel` has `rows`, `has(text)`, `type(row,column,text)`, `typeHere(text)`; `display~press("ENTER")`.
A 3279-S3G has six loadable symbol sets with three colour planes; a 3179-G or 3192-G has two and a vector plane. The terminal says
what it can do by query reply, and programs act on that. `S370PanelPicture~svg(panel)` draws text and graphics.
A terminal on TN3270 may ask for one display: terminal type `IBM-3278-2-E@00C0`.

## The network is an IBM 3172

    lan 0600-0601 type=3172 connect=vnet:alchemy@4600

An MVS program opens the two units and drives them with ordinary channel programs, as a LAN Channel Station (LCS): commands STARTUP, STARTLAN,
LANSTAT, STOPLAN, SHUTDOWN, and blocks of Ethernet frames. MVS sees channel-to-channel units; TK5 was generated with them at 500 to 817.
`guest/lantalk.jcl` is a program for MVS that says hello over it. Machines that name the same network hear each other and nobody else.
With `@PORT` the network reaches other processes of the same computer, on 127.0.0.1 only. Whoever can open that port can join: there is
no check yet. There is no way out to a real network. The LAN address is `mac=`, or is made from the serial number and the unit.

`guest/lanping.jcl` is a program for MVS that answers ARP and ping, and pings another address four times. `PARM` gives its own address and the
other one; `P LANPING` stops it. It needs no authorization. It answers one kind of packet: ICMP echo, whole, without IP options.

To let this computer talk to it, for tests, as root:

    gcc -O2 -o tap tests/witness/tap.c
    ./tap 4600 mvs0 &
    ip addr add 10.43.61.1/24 dev mvs0
    ip link set mvs0 up
    ping -W 20 10.43.61.2

That joins the private network to this computer's own network code. It goes no further unless this computer is told to forward packets.

`tools/devices.rex` reads the unit control blocks of a saved MVS and names the devices it was generated for and the configuration lacks.
`tools/operator.rex` accepts a state whose devices have changed since, so a device can be plugged into a running system: VARY it online.

## Run

Needs ooRexx 5.3, and on REXX_PATH `src`, `isa`, `msqlshim`, `oorexx_terminal_machine`, `alchemy_objects`, `oorexx_crypto`; `run_tests.sh` shows how.
No guest software is here; TK5 comes from prince-webdesign.nl/tk5.

    rexx tools/boot.rex tools/tk5.conf VOLUMES 390 135000000 /tmp/mvs.log                    load, log, a state every 10 million instructions
    rexx tools/live.rex tools/tk5.conf VOLUMES STATE SAVE    for people: TN3270 at port 3270; a snapshot every 5 minutes
    rexx tools/terminal.rex tools/tk5.conf VOLUMES STATE IBM-3278-2-E@00C0:3270 SCRIPT       work at a 3270 by a script
    rexx tools/operator.rex tools/tk5.conf VOLUMES STATE LOG 5000000 d t / d a,l             commands at the console

## Evidence, 27 December 2026

- Instructions: 138 of them, five seeds of 20,700 random cases against the witness. None differ, apart from the cases where the witness
  itself departs from the Principles of Operation (LRDR, MXDR, SLA). 690 cases are frozen in `tests/vectors`.
- Control instructions in the problem state: 40, all as the witness. This test found that STCK was refused to ordinary programs.
- TK5: path and all 16 registers equal to the witness for 249,539 steps; path equal for 264,969. After that the time of day differs and
  the console and the screens are the evidence.
- TSO: HERC01 logged on at display 0C0 over TN3270, with the client of the Terminal Machine at the other end. LISTDS answered at READY; a session was taken up again from a state file.
- JES2: a deck put into the card folder was read by 000C, ran IEBGENER with return code 0 and came out on 000E with its banner page.
- 3172: ten channel programs gave the same status, residual count and answer as the LCS of the witness; one place differs, the LAN address,
  because the witness gives its own. Two MVS systems in two processes each printed the greeting of the other.
- Ping: MVS pinged the Linux kernel, 4 of 4 answered. Linux `ping` sent 17 to MVS, 12 of 56, 3 of 1472 and 2 of 1 byte, and all 17 were answered.
  A packet with a wrong checksum was dropped. PINGTIMES
- Graphics: the Sample Operating System of TK5's `ctca_demo` draws its logo with programmed symbols in three planes; 0 of 39,168 dots
  differ from the bitmap it was made from.
- A frozen machine goes on exactly as one that was never stopped.
- About 80,000 to 240,000 instructions a second.

## Open

- The codes of the vector drawing orders are GOCA's and not yet checked against an IBM terminal manual. The size of the picture, 720 by 384,
  is IBM's (announcement letters 185-076 and 187-028, found by lane screen-designer).
- Every display has 24 by 80 characters for programs that use the alternate size.
- TK5's HTTPD and FTPD stop with 0C1: they use X'75', a private instruction of Hercules for TCP/IP. The 3172 is there in its place, and MVS answers ping over it. TCP is still to be written.
- Tapes have been compiled and not yet used by MVS. Lines answer only as if nobody calls.
- Branches, BXH, BXLE and input-output instructions are tested by the guest, not one by one.
- DIAGNOSE, WRD and RDD are refused; dual address space is an operation exception; PER is not modelled.
- Logs go to a plain file, not yet to oorexx_logging. The digest of a state is a checksum, not yet the estate's crypto.
