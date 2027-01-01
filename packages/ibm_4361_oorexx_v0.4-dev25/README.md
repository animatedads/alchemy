# IBM 4361 ooRexx machine, v0.4-dev25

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
| `offload` | an IBM 3172 with Offload: TCP for programs that use X'75' | `services:` ports and addresses of this computer that are named |
| `line` | a line nobody calls on | |

New kinds join by `S370Configuration~device(kind,class)` and `~scheme(name,class)`.

A display that nobody has switched on, and a printer connected to nothing, answer "intervention required". That is what the real
ones did. MVS then keeps the messages for such a printer in its buffers until they are full.

## The display is a panel

The program writes a whole screen of fields, the person fills it in without the machine, one key sends the changed fields back.
A display with `connect=panel:` is off, like a real one, until somebody switches it on: `m~connection("00C0")~switchOn`. Before that every
program gets "intervention required". A panel that was on when the machine was saved is on again after the load, with its text and with the marks
of the fields that were changed. After a state older than v0.4-dev15, say `switchOn`; the session goes on.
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
    rexx tools/learn.rex tools/tk5.conf VOLUMES STATE 3000000 tools/tk5.paths                learn; then  processor paths=tk5.paths  in the configuration (little use since dev11)
    rexx tools/operator.rex tools/tk5.conf VOLUMES STATE LOG 5000000 d t / d a,l             commands at the console

## Services of this computer for MVS

`lan 0600-0601 type=3172 connect=vnet:mq gateway=10.43.61.1 serve=37075:127.0.0.1:37075` puts a station on the private network that stands for this
computer (`S370Gateway.cls`): it answers ARP and ping and gives the named TCP ports to services here. Every other port is refused.

- `guest/masd3172.asm` is a TCP client in MVS with the entry and control block of `MASD75` (MVS Alchemy Services, ChatGPT). Linked in place of the one for X'75',
  it makes programs written for that run here. Steps need `//LANIN DD UNIT=600` and `//LANOUT DD UNIT=601`.
- Muse's MQ (`MQTEST`) and DB2 (`DBTEST`) for MVS 3.8 end with ALL PASS, their sources unchanged.
- `guest/growth.asm` and `guest/gdplay.asm` draw a chart with Muse's `GDDM370` on a 3179-G at unit 1C0.
- The station was tested with the TCP of the Linux kernel: 1 byte to 1 MB, five connections at once, one frame in ten lost. It keeps no segments that come out of
  order, so a network that loses frames makes it slow; the private one does not lose any.
- The card reader here takes the ASCII bar as X'4F' (code page 037), Hercules as X'6A'. A program that compares with it can see the difference.

## TK5's own servers: HTTPD and FTPD

    offload 07C0 type=3172-3 connect=services: serve=8080,2121,22000-22200

HTTPD, FTPD and other programs for TK5 call TCP/IP with X'75', a private instruction of Hercules. A System/370 does not have it and this processor does
not either: it stays an operation exception. What answers it is a pair of things a real system could have had.

- **The device** (`S370Offload.cls`): a 3172 that runs TCP itself, as the real Model 3 could, to spare the host the work. How its requests look is ours, because IBM's
  protocol was not published. `serve` names the ports a program may listen at; they open on 127.0.0.1 only, `8080:18080` opens 8080 as 18080. `reach=HOST:PORT` names what a
  program may call. Everything else is refused with an error number. A socket belongs to the address space that made it. Names are not looked up.
- **The program** (`guest/x75offl.asm`): stands in front of the program interruption handler of MVS. When the interruption is X'75' it asks the device and the program goes on;
  everything else goes to MVS as it was. It checks storage keys, and a page that is not there becomes an ordinary page fault. `PARM='ON,7C0'` puts it in, `PARM=OFF` takes it out.
  It stays until the next IPL, where COMMND75 starts it again. It is authorized as a started task, elsewhere by the SVC 244 of TK5, uses 8 KB of SQA and the storage locations C8 to D3.

No program is changed, and no member that TK5 brought. To set it up once, with a file whose first two lines are your job card:

    rexx guest/mkx75.rex JOBCARD x75.jcl          the job: SYS2.LINKLIB(X75OFFL), SYS1.PROCLIB(X75OFFL), SYS1.PARMLIB(COMMND75)
    rexx tools/diskchanges.rex CONF VOLUMES BEFORE AFTER 390 x75.tracks

BEFORE and AFTER are saved machines, from before and after the job. The second line keeps the 11 tracks (86 KB) the job wrote on TK5RES, because the image files are never
written. From then on the configuration says

    disk 0390 volume=tk5res.390 changes=x75.tracks
    console 0009 connect=operator:console.log replies=tools/tk5x75.conf.replies

The replies answer IEA101A with `R 00,CMD=(00,75)`. COMMND75 starts X75OFFL, and TK5's own start script starts FTPD and HTTPD 5 seconds later. `S X75OFFL` works at any time.
`changes=` serves for any library: each track carries a check of the image's track it was made on, and another volume or another TK5 is refused.

A machine frozen with the servers running takes them up again: they listen, and connections
of before are reported as reset. Without the device the programs end with 0C1, as they always did.

## Several machines as one

The 3172 with Offload can have one port in front of several machines (`share=8080`, class S370Door): a connection goes to the machine with the fewest, of those that live and whose program listens. That is what the Sysplex Distributor of IBM does.

`src/S370Sysplex.cls` is the hardware of a sysplex: one clock, a coupling facility with locks, lists and validity bits, signals, disks that several
machines share with a real RESERVE, and fencing. Programs reach it with DIAGNOSE; [docs/SYSPLEX.md](docs/SYSPLEX.md) has the orders. MVS 3.8j uses it through
`guest/aosxcf.asm`, a started task that is switched on and off while MVS runs: takeover, ENQ and VSAM for all systems. `sh aos.sh plex` in `alchemyos3xx` starts two systems. It is an experiment.

## Speed

### Workers of a server give way to each other (v0.4-dev25)

HTTPD of TK5 has three workers, tasks of MVS. MVS gives its one processor to the first task in the queue that can go on, and to send a page is 199 socket calls that never had to wait here. So the first worker took one request after
the other, and the page of another stood still: with six clients at two systems up to 27 seconds. On a real network a sender waits now and then. Now the 3172 (`S370Offload~others`) answers a send with "try again" when another connection
of the same program has had no call for 100 ms and is not waiting for its client; the socket library of the guest then sleeps 100 ms, and the others go on. At most once in 26 sends of a task, counted in work and not in time: with a limit in
time two workers told each other to wait for ever, and nothing was sent any more. Somebody who stays silent after 20 times is not waited for.
Six clients, half of the pages and the slowest: 0.9 s and 27 s before, 2.1 s and 5.3 s now, 60 to 64 pages in 25 s either way. One or two clients: no difference. `counts["gave way"]` says how often it was.

### One way to the channel for a socket call (v0.4-dev24)

A program of the guest that uses X'75' comes twice for each socket call: with the request, and for the answer. The handler (`guest/x75offl.asm`) went to the 3172 three times for that: request, answer, "taken".
But the answer comes back with the request. Now it stays in the block of the handler, and is fetched only when somebody else has used the block in between; the controller forgets old answers by itself, after 512.
So an SIO and a TIO are left of three of each. A page fault while the answer is given still repeats the instruction, and it finds the answer in the block. `tests/test_x75.rex` has the cases. Put it in with `guest/mkx75.rex`, as before;
the old handler goes on working. With a pair of MVS in turns of 1 ms (`S370Sysplex~quantum=10000`) the emulator then needs about 80 per cent of a processor while two browsers ask without a pause; before, it was the limit.

**Turns.** Several machines go in turns of `quantum`, 200 microseconds unless told otherwise, and each turn looks at all sockets once and enters the processor once. Measured with two MVS and web pages, all in ooRexx 5.3.0 r14545, half of the pages took:
300 microseconds 1.45 s, 1 ms 0.83 s, 3 ms 0.86 s, 10 ms 0.88 s. Whatever they share brings the later one up to the time of the other (`meet`), so longer turns do not change who finds what.

### Staring at a channel (v0.4-dev22)

While it is loaded, MVS waits for the paging disk with TIO and a branch back to it, 600,000 times, and each TIO left the block engine. Nothing can change before the next event, so all turns up to it
are counted at once. The first 24 million instructions of an IPL take 9 seconds instead of 34, and the state file afterwards is the same to the last byte. `tests/test_stare.rex` compares it with stepping.

### A block of instructions in one call (v0.4-dev16)

Tom Dyer's design: take a block of instructions, give it to an external function of ooRexx that deals with all of it in one call, and come back.
One steps when one wants to see under the hood, and has the performance when one does not.

    sh native/build.sh FOLDER                  # needs g++ and the headers of ooRexx; then put FOLDER into LD_LIBRARY_PATH

The configuration uses it when it is there. `processor engine=step`, or `S370_BLOCKS=0` in the environment, has every instruction done in ooRexx, and so
does a trace, for as long as it is set: `cpu~trace=...` steps, `cpu~trace=.nil` goes on in blocks. Without the library the machine is what it was, only slower, and since
v0.4-dev22 it says so once, on the error stream and through the Alchemy logging framework when that is in REXX_PATH, with the command that builds the engine
(`src/S370Notice.cls`). Before that nothing told you: a Muse waited 20 minutes for a compilation that takes less than two.

- **Nothing is copied.** `native/s370block.cpp` works on the data of the machine's own `MutableBuffer`s: 16 MB of storage, the storage keys, the registers.
- **It knows only the good case.** In front of anything irregular (a page fault, protection, a bad operand, SIO, an exponent that overflows, an operation it has not)
  it returns with nothing of that instruction done, and ooRexx executes it. Interruptions are made in one place, and `S370Cpu.cls` stays the definition of the machine.
  Supervisor calls, LPSW, the masks, keys, RRB and the clock are inside, because MVS uses them every few hundred instructions.
- **The count of instructions is the clock of this machine, and it stays exact.** It is told when the next interruption can come, and stops there.
  So a state saved with one engine goes on with the other, and `behaviour` has not changed.
- **It is our own code**, 300 lines after the Principles of Operation. Nothing of Hercules is in it.

Measured on 28 December 2026, one processor of this computer, TK5 Update 6:

| | every instruction in ooRexx | in blocks |
|---|---|---|
| MVS settled, 20 million instructions | 264,000 to 384,000 a second | 11,780,000 a second |
| IPL until MVS is complete, about 205 million instructions | 649 to 900 s | 50 s |
| instructions in a call | | 1,400 to 1,900 |
| a loop of long multiply, divide and subtract (v0.4-dev17) | 102,000 a second | 30,900,000 a second |

`tests/test_block.rex` runs MVS twice from one state, stepping and in blocks, and compares registers, PSW, keys, timers and all of storage again and again.
It found a fault on its first day (LRA has an index register; the other operations of that range have none).
`tests/test_block_edges.rex` goes where such an engine is likely to be wrong: operands and code across 2 KB, a protected block behind the boundary, EXECUTE, bad decimal digits,
code that changes itself, also after ooRexx has decoded it. Muse, who tested this version independently, named that gap. It was tried against five faults put into the engine on purpose and finds each.
Hexadecimal floating point came into the engine with v0.4-dev17: 21,420 random cases of its 44 operations, the same bit for bit as `S370Float.cls`; seven faults put in on purpose were all found. `cpu~aside=.directory~new` counts what came back to ooRexx.

Tom Dyer's idea: run in profile mode, find where behaviour starts and ends, store it under a key, then switch between learning, step by step,
and operating, by jumps. Three things came of it on 27 December 2026.

| What | Effect on a settled MVS |
|---|---|
| RRB, SSK and their like forget the translations of one block, no longer all of them | 54,406 to 101,367 instructions a second, two runs side by side |
| The heap of the interpreter is stretched once at the start (`S370Cpu~stretch`, `S370_ROOM`) | 134,794 to 335,571, one run alone. Collection of garbage had taken over 40 per cent of the time |
| Stored operations (`S370Paths.cls`) | 1.2 to 1.3 times more at the time. Since v0.4-dev11 they gain nothing measurable: the loop itself has caught up |

### What v0.4-dev11 changed, and what any ooRexx program can take from it

The profiler said: 19 new objects, 7 array look-ups and 13 method calls for each guest instruction, and more than a third of the time in making and collecting objects.

| Finding | Remedy |
|---|---|
| `c2d` and `x2d` give a string of digits, not a whole number, and adding 0 does not cast it: that is a banned convention here (Tom Dyer's rule), and `tests/check_plus_zero.rex` fails when one is found. Every sum with one is decimal arithmetic on strings and gives the next string | `S370Bytes.cls`, `~whole` and `~place`: whole numbers from the start |
| `c2d` of a word 144 to 220 ns, `d2c` 280 to 310 ns | Tables of the values met (Tom Dyer's idea): bytes to number a `.Directory` with an UNKNOWN method that fills it, 54 ns; number to bytes a stem, as Tom proposed, faster than the directory in this direction |
| TM and CLI: a function and two comparisons | The condition code of every byte in a table for each mask |
| Finding the next instruction made four objects | An instruction knows the one behind it; an entry whose storage changed is labelled GONE |
| Translating an address made six | The tables hold the difference between real and virtual. Stores look for code only in blocks that have some |
| Masking interruptions off, or a new key, led to a full look for interruptions | Only when more is allowed than before |
| Purging the translation tables made new ones: up to 1.2 ms | They are kept and cleared: 1.4 microseconds each |
| `when x2d("0A")` is worked out anew at every pass | Constants |
| Room in the heap | 10,000,000 objects if 6 GB are free (1.5 GB used), 5,000,000 at 3 GB, else 2,000,000; `S370_ROOM` sets it |

| Work, without stored operations | dev10 | dev11 |
|---|---|---|
| Start page from HTTPD, 9,920,000 instructions, two runs each in turn | 39.4 and 49.0 s | 22.4 and 25.9 s |
| The first 60,000,000 instructions of an IPL, side by side | 261 s | 190 s |
| TSO up, 6,000,000 instructions | 268,000 a second | 359,000 to 431,000 |
| HTTPD and FTPD waiting | 206,000 | 300,000 to 325,000 |
| Settled | 244,000 | 364,000 to 380,000 |

After each of the last four the whole states of dev10 and dev11 are equal byte for byte. This computer has two virtual cores at 2.1 GHz, and the same run differs by 10 to 25 per cent from one time to the next.

- **Stored operations.** `tools/learn.rex` follows the guest, translates the paths it takes often to ooRexx and keeps the best 300 in a file.
  `processor paths=FILE` in the configuration uses them. The key of a path is its address and the bytes of its code; changed code is stepped.
- **Stored results.** `S370Jumps.cls` stores what a stretch of code did with given inputs and sets that state when the same inputs come again:
  36 per cent of a settled MVS is jumped over, 43 instructions a jump, 1.33 times the speed. In memory only, no file yet, and not yet joined with the stored operations.
- MVS while it starts gains from the first two only. Its paths do not come again often enough.
- The witness is the machine itself without jumps: the whole states after a run must be equal byte for byte. `tests/test_operations.rex` does it with
  random programs over all 58 translated operation codes, `tests/test_paths.rex` and `tests/test_jumps.rex` with MVS.

### A timeline: whole states in SQLite

`S370Timeline.cls` and `tools/timeline.rex`. The key of a way is made of the configuration, the reply list, the volumes, the start and every input with
the instruction it was given at. The first time a way is stepped, and every 2 million instructions the blocks, tracks and devices that changed go to a
database. When the same way comes again the machine jumps to its end, and what the consoles and printers said is given again. A new input
leads to a new way from there. The states lie in the database, not in the interpreter, so its collection of garbage never sees them.

| A whole IPL of TK5 to "initialization complete", 10 million more, D A,L | |
|---|---|
| Stepped and learned (with other jobs on the same two cores) | 220,000,000 instructions, 2,133 s |
| Again from the database | 0 instructions, 14 s, 7 of them to start |
| Size of the database | 117 MB |

The 389 lines of the console and three printer files (2.8 MB) are equal. A machine that jumped to instruction 208,000,000 and stepped the last 12 million
is equal to the one that jumped all the way in all 20,464,201 bytes of its state. `tests/test_timeline.rex` compares three ways: stepped, learned, jumped.

    rexx tools/timeline.rex tools/tk5.conf VOLUMES 390 tk5.sqlite SCRIPT                      SCRIPT: until TEXT, run N, say TEXT, deck UNIT FILE ...

It needs `oorexx_rexxsql_backend` (its `librexxsql.so` on the library path) and `oorexx_native_database_backends`. Terminals, networks and card folders from outside
come when they like, so a timeline takes them off. A database has pages of the guest's storage in it; its owner's terms hold.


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
- A cold IPL of TK5 with the 11 tracks, from the image files: X75OFFL started by COMMND75, FTPD and HTTPD ready at 10.00.51 without a hand on the console, the start page by curl, an FTP logon.
- Found with the PL/I (F) compiler of TK5, repaired in v0.4-dev18 and v0.4-dev19: TRANSLATE and TRANSLATE AND TEST (TR, TRT) read all 256 bytes of the table.
  The machine reads those it needs, and a table at the end of storage may be shorter. Phase FT of the compiler has one like that, so no PL/I program
  compiled at all (IEM3856I, program check 4). A TR whose table lies in its own operand no longer stores anything before every byte is there, so it can be
  done again after a missing page. `tests/test_table_end.rex` has both; v0.4-dev17 fails it.
  **Do not use v0.4-dev18.** There the quick look at a missing page left a mark behind, and the next interruption could send the program back to an instruction that was already done.
- Found by the screen designer chat (Claude, Opus 5.6) with VSAM and TSO, repaired on 28 December 2026 in v0.4-dev15:
  - Disks 3380 and 3390 did not know READ DEVICE CHARACTERISTICS (X'64'). IDCAMS asks for it four times in each DEFINE CLUSTER ... UNIQUE, and MVS logged an I/O error each time.
    The fields are named after IBM's RDCBK. `tests/witness/diskread.rex` compares size, track, capacity formula, logs and record 0 with the witness: the same for 3380 and 3390, and a 3350 refuses on both.
    The witness names another control unit (2107) and features that are not here; those bytes are ours.
  - A state file (now IBM4361_STATE/4, /3 is still read) did not keep the other side of a device: a panel that is on, half a printed line, commands typed ahead.
  - A saved panel forgot which fields were changed, so ENTER after a load sent nothing.
  Stored paths and timelines of earlier versions have to be learned again, because a disk answers differently now.
- The gateway station gave up a dead connection after ten attempts, closed its socket and still asked the system about it, which ended the whole process ("bit out of range"). Found on 28 December 2026 by `oorexx_cursed_network`, when a
  switch lost its VLAN in the middle of a DB2 transaction. `tests/test_gateway.rex` now has a way back that is dead; with the old order it ends the same way.
- `tests/test_changes.rex`: tracks kept, laid over, forgotten; another volume, another content below, a damaged file and another file are refused.
- The timeline (`S370Timeline.cls`) took what already stood in the printer files as printed by its own run and wrote it out again at every jump: the files of this computer grew to 2.9 GB. Since v0.4-dev13 only what the
  run itself prints counts, `tests/test_timeline.rex` looks for it, and storage is compared in place in place of copying 16 MB at every point. Databases recorded before may still hold old printer text: record them again.
- `tests/test_links.rex`: programs that change their own next instruction in four ways, a watcher who comes later, code beside data. Without the label GONE, or without forgetting the links when somebody watches, it fails.
- Ping: MVS pinged the Linux kernel, 4 of 4 answered. Linux `ping` sent 17 to MVS, 12 of 56, 3 of 1472 and 2 of 1 byte, and all 17 were answered.
  A packet with a wrong checksum was dropped. On a settled system 60 more: median 32 ms, 19 to 241 ms, none lost.
  LANPING keeps itself in storage by a timer tick: MVS swaps out who waits long, then waits for the end of the open read, and STOP was not heard before the next packet.
- X'75': TK5's HTTPD 4.5.1 and FTPD 1.3.4, unchanged, on this machine. curl got the start page, 8,947 bytes. An FTP client logged on, listed 8 data sets, read SYS2.PROCLIB(HTTPD),
  stored 12,000 random bytes and got the same back. Frozen with both running and thawed in another process, both answered again.
  `tests/test_offload.rex` asks the device request by request; `tests/test_x75.rex` runs the handler, as MVS assembled it, on a bare processor: three pages that are no neighbours,
  a page that is not there, storage of another key, another instruction, no device.
- Graphics: the Sample Operating System of TK5's `ctca_demo` draws its logo with programmed symbols in three planes; 0 of 39,168 dots
  differ from the bitmap it was made from.
- A frozen machine goes on exactly as one that was never stopped.
- A settled MVS: 314,000 instructions a second by steps, 372,000 to 414,000 with stored operations, on work after the stretch that was learned.
  dev7 did 70,300 and 74,100 on the same 2,000,000 instructions that dev8 with stored operations ran at 381,300 and 377,200: 5.3 times. At rest, by the clock on the wall, it takes 38 per cent of one processor core.

- Found with KICKS on 28 December 2026, repaired in v0.4-dev16: on a screen without fields nothing could be typed (`type` answered .false), and what was there went out with
  an order in front that a real 3278 does not send. The text of a panel is kept until the screen changes: working it out takes 85 ms.

## Open
- MXR, the product of two extended numbers, is not in the block engine; it is done in ooRexx.

- The codes of the vector drawing orders are GOCA's and not yet checked against an IBM terminal manual. The size of the picture, 720 by 384,
  is IBM's (announcement letters 185-076 and 187-028, found by lane screen-designer).
- Every display has 24 by 80 characters for programs that use the alternate size.
- `changes=` is meant for libraries. Data sets that must fit together over several volumes, and page and spool volumes, are not for it. HTTPD needs 22 to 26 seconds for its 9 KB start page: 9,920,000 instructions, nearly all of it HTTPD's own work, sent in 527 pieces; the idle system would have used 4 per cent of them in that time.
- HTTPD, FTPD and RETR, STOR, LIST were tried. Lua, REXX and mvsMF behind HTTPD, and BREXX with sockets, were not, apart from mvsMF asking for a password. Datagrams (UDP) are refused.
- Tapes have been compiled and not yet used by MVS. Lines answer only as if nobody calls.
- Branches, BXH, BXLE and input-output instructions are tested by the guest, not one by one.
- DIAGNOSE, WRD and RDD are refused; dual address space is an operation exception; PER is not modelled.
- Logs go to a plain file, not yet to oorexx_logging. The digest of a state is a checksum, not yet the estate's crypto.
