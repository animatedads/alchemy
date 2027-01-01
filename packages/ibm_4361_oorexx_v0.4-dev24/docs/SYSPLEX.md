# A sysplex of IBM 4361 machines: the hardware

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6), 29 December 2026.

MVS 3.8j has no sysplex because the machines of its time had no hardware for one. This is that hardware: `src/S370Sysplex.cls`.
The ideas and their names are IBM's of 1994. The orders are a smaller set and our own; they are **not** those of IBM's coupling facility.
The first program of MVS that uses it is `guest/aosxcf.asm`: membership, and takeover when a system dies.

| Part | Here |
|---|---|
| Sysplex timer | One clock. The machines run in turns of 0.2 ms (`quantum`). Whoever comes to the facility or to a shared disk is first brought up to the latest time seen there, so nobody finds something that was written later than his own now. |
| Coupling facility | Structures with a name: locks, lists, cache |
| Coupling links | `DIAGNOSE` (X'83'); the processor waits for the answer |
| Signals | External interruption X'0020', let in by bit 26 of control register 0; only to a system that has asked for it: IDENTIFY with mode 128, LOCK with 64, WATCH |
| Validity bits | One bit for each buffer, in the machine's own storage. The facility puts it out without interrupting anybody. |
| Shared disk | RESERVE and RELEASE keep other machines out: SIO gives condition code 1 with *busy*, and *device end* follows when the disk is free |
| Fencing | A member's channels stop. Its processor may run on; nothing it does reaches a disk or the facility. |

    plex=.S370Sysplex~new; volume=.S370Volume~new("shared.3350")
    do machine over machines; machine~attach("0190",.S370Disk~new(volume)); plex~join(machine); end
    plex~run(10000000)                    /* one second, in tenths of a microsecond */

A disk is shared when several drives are given **the same volume object**. At most 32 members, numbered from 1.
A machine without a sysplex answers IDENTIFY with condition code 3 and reason 4, so one and the same MVS can find out where it is. All other orders it refuses, as it always did.

## The order

`DIAGNOSE R1,0,X'Cnn'`, privileged. Register R1 holds the address of 48 bytes on a doubleword:

| At | Length | What |
|---|---|---|
| 0 | 8 | name of the structure |
| 8 | 4 | address of a name (lock, entry, block) |
| 12 | 2 | its length, 0 to 256 |
| 14 | 1 | mode |
| 15 | 1 | *comes back:* reason: 1 this member is cut off, 2 no such structure or of another kind, 3 full, 4 there is no sysplex (only IDENTIFY, on a machine without one), 5 this owner had the lock already |
| 16 | 4 | address of the data |
| 20 | 4 | length of the data, or the room for them, up to 65536 |
| 24 | 4 | number: a list, a bit, a member, a maximum |
| 28 | 4 | *comes back:* answer |
| 32 | 4 | *comes back:* length of the data there are |
| 36 | 4 | owner of a lock within the member: any word, 0 for the member as a whole |
| 40 | 8 | *comes back:* time of this order, as STORE CLOCK gives it; no two orders have the same |

Members in an answer are bits: member 1 is the last bit of the word, member 2 the one before it.
Condition code 3: not done, see the reason. What cannot reach its storage gives the usual program interruption, and nothing was done.

| nn | Order | Condition code 0 | 1 | 2 |
|---|---|---|---|---|
| 01 | IDENTIFY: number = who am I, answer = who is present, length = news since the last time. Mode 64 I take part from now on, 32 I leave, 128 I take signals | done | | |
| 02 | ALLOCATE: mode 1 locks, 2 lists, 3 cache; number = most entries (0: 1024) | new | was there | is of another kind |
| 03 | VECTOR: address (a **real** one) and number of my validity bits | done | | |
| 04 | SIGNAL member number | done | it is cut off | |
| 05 | FENCE member number | done | it was already | |
| 10 | LOCK: mode 128 alone, else shared; +64 signal me when it is mine; +32 change what this owner has | mine | others have it: answer | left behind by a member that was cut off: answer |
| 11 | UNLOCK, or take back a waiting request | done | had none | |
| 12 | RECOVER: give back what member number left behind; one name, or all without a name | done, answer = how many | nothing there | |
| 13 | NEXT: my first lock behind this name and owner; the name comes to the data, the owner to 36, answer 1 = alone | done | no more | too little room |
| 20 | PUT an entry on list number: at the end; mode 128 in front; mode 64 in place of the entry of that name | done, answer = entries now | | |
| 21 | TAKE the entry of that name, or the first | done | none | too little room, nothing taken |
| 22 | READ it and leave it there | done | none | too little room |
| 23 | DELETE it | done | none | |
| 24 | WATCH list number: signal me when it gets its first entry; mode 128 no longer | entries are there | empty | |
| 30 | READ AND REGISTER a block under bit number: the bit goes on | data came | registered; read the disk | too little room, not registered |
| 31 | WRITE AND INVALIDATE: the bits of all others go out | done, answer = how many | | |
| 32 | FORGET bit number | done | stood for nothing | |

News, added up: 1 a lock is mine now, 2 a watched list has something, 4 a member called me, 8 a member was cut off.

## How it is meant to be used

* **Lock.** LOCK with mode 192. Condition code 1: wait for X'0020', then LOCK again; it is yours already. Whoever comes later does not overtake.
  With owner 0 a lock belongs to the whole member. With other owners several tasks have it side by side; the facility keeps only the members apart. Two members that share a lock and both ask for it alone wait for ever.
* **Messages.** WATCH, then TAKE until condition code 1, then wait for the signal. A message between the last TAKE and the wait is not lost.
* **Buffers.** READ AND REGISTER first, the disk after it: a change in between puts the bit out. TEST UNDER MASK on the bit before each use.
  The writer writes the disk first, then gives WRITE AND INVALIDATE.
* **A dead member.** FENCE, repair what its locks protect, RECOVER. Until then its locks answer condition code 2.
  Nobody is cut off by the hardware itself: to find that somebody is dead is the work of programs.
* A machine that is loaded again comes back as a new member with its old number. Locks it had count as left behind.

## Two MVS systems

Two TK5 systems run on one JES2 spool (`S1 SID=`, `S2 SID=` and `&SYNCTOL=15` in JES2PARM, another SID in SMFPRM00, a cold start). AOSXCF runs on each:

* It puts the time into list 0 of the structure SYSPLEX every second, under the number of the member.
* A member that is silent for 6 units of 1.05 seconds is cut off (FENCE). Only the one who did it goes on: when JES2 believes the silence, it gives `$E SYS,name`, and jobs with `RESTART=Y` run again here.
* A system that finds itself cut off stops in wait state 0A2. In the test MVS was faster and stopped by itself in 02E, because it could no longer read its page data sets.
* `P AOSXCF` is an orderly goodbye: nobody is cut off.

## Locks of MVS for all systems, and the switch

MVS keeps ENQ within one system. AOSXCF can make chosen names hold for all, and it can be switched while MVS runs:

| Command | What it does |
|---|---|
| `S AOSXCF` | membership only, ENQ as ever |
| `S AOSXCF,LOCKS=GLOBAL` | and global locks from the start |
| `F AOSXCF,GLOBAL` | switch on. What is held already is taken as well; when two systems have the same thing it refuses and names it |
| `F AOSXCF,LOCAL` | switch off; not while other systems are present |
| `F AOSXCF,LOCAL,FORCE` | switch off all the same |
| `F AOSXCF,STATUS` | how it is, and counts |
| `P AOSXCF` | switch off and leave |

Off means off: the entries of SVC 56 and 48 are then byte for byte those of MVS. On a machine without a sysplex the same AOSXCF says so (AOSX008I) and ends,
so one MVS serves both ways.

Which names count is said in SYS1.PARMLIB(AOSGRS00), first fit wins: `GLOBAL SYSDSN PLEX.*`, `LOCAL SYSDSN *`. Without a line, scope SYSTEMS is global and all else local.
RESERVE is left alone: it is real hardware here.

How it works. ENQ goes to the facility first, with the task as the owner, and then to the ENQ of MVS in the state it expects. When another system is in the way, the task gives
back what this ENQ has just taken, waits, and begins again, so lists taken crosswise do not lock each other out. DEQ gives the lock back and then goes to MVS (whose code leaves by
an exit of its own, not by register 14: nothing can be done behind it). Whatever a task leaves without DEQ is found by a sweep that compares the facility with the queues of MVS,
twice in a row, about 4 seconds in all. When a system is cut off its locks are free at once.

An ordinary disk for both: TSO002 is one volume object for both systems. MVS knows it as shared and gives RESERVE before it changes the table of contents. Both systems made
120 updates of one record (84 arrive with the locks local, 120 with them global), 60 data sets left of 120 made at the same time, and 16 members in one library. With RESERVE switched off
in the emulator the same test damages the table of contents: tracks given twice, data sets missing. Catalogs, VSAM and the system's own disks are still private to each system.

### VSAM

`F AOSXCF,GLOBAL` also opens a second door. MVS keeps the entry of VSAM (IDA019L1) in its directory of modules in use; that one address leads to AOSXCF while the switch is on, for every file
opened from then on. A file whose name is global by the rules gets an entry of its own in its ACB; any other gets the address of VSAM back and costs nothing. Programs are not changed.

* Reading: one validity bit for each file, in our own storage. While it is on, VSAM answers from its buffers, without a disk and without the facility. When another system has written it is
  off: the buffers are marked empty (bit X'04' in the second byte of a BUFC, found by experiment) and VSAM reads what it needs.
* Writing: the lock of the file, from GET for update until PUT, ERASE or ENDREQ, and around each insert. Then the facility puts out the bits of all others.

| Two systems at the same moment | off | on |
|---|---|---|
| 400 updates of ten records, programs without any lock | 215 (SHAREOPTIONS 3), 274 (4) | 400 |
| the same, programs that lock single records, SHAREOPTIONS 4 | 318 | 400 |
| a reader looks 60 times while the other system writes 6 times | the old value 60 times | every change |
| 600 inserts into one file; every PUT is answered with 0 | 244 are there | 600, in order |

The catalog of such files is one user catalog on the shared disk, connected on both systems (IMPORT CONNECT). RESERVE, given by catalog management itself, protects it.

Limits of this part: one lock for a whole file, not for a record. Asynchronous requests (OPTCD=ASY) go past it. A program that reads for update and then neither writes nor gives ENDREQ keeps the lock until
its step ends. Files that grow by new control areas from two systems are not tested; alternate indexes and paths neither. 16 files and 40 open ACBs in a system at a time. A file that was open before the
switch was turned on is not protected.

Limits. A task that waits looks again every tenth of a second, not in the order of asking, so a stream of sharers could keep one that wants it alone waiting.
RET=CHNG that MVS itself refuses leaves the lock stricter than needed until DEQ. A job that waits for a data set waits inside ENQ, so a CANCEL may take effect only afterwards (not tested).
At most 32 tasks of a system wait in good order, and 16 rules.

`.S370State~savePlex(plex,path)` and `loadPlex` freeze and thaw everything at one moment.

## Tested

`tests/test_sysplex.rex`, stepped and in blocks, with S/370 programs on machines without an operating system. Two and four machines add to one record on one disk:
without a lock updates get lost, with a lock in the facility or with RESERVE none.

## A system that comes back

With MVS, tried on 29 December 2026: a system lost its power, was cut off after 6 seconds and taken over after 25, was loaded again and was a member again, while the other one worked on. What to look at:

* JES2 of the one that comes back must start **WARM**. A COLD start would make the common spool new under the hands of the other system.
* **A system can die with the lock of the JES2 checkpoint in its hands.** The JES2 that lives says `$HASP264 WAITING FOR RELEASE OF JES2 CKPT LOCK BY name`, waits for ever, and drops every `$E SYS,name` without a word.
  Only `$E SYS,RESET=name` helps, and it is heard only while JES2 waits. AOSXCF of v0.4-dev22 says it five times between the cut and the takeover; it may, because who was cut off cannot write any more.
  **AOSXCF of v0.4-dev21 does not: it says AOSX011I and takes over nothing.** Seen side by side from the same state at the same moment.
* Load the dead system only after AOSX011I. Before that a RESET could break a lock that it has rightly taken again.
* `$HASP479 UNABLE TO OBTAIN CKPT DATA SET LOCK` at the start of JES2: the lock was never broken. `$HASP419 REPLY Y OR N TO CONFIRM RESET ON SYSTEM(S) name` after it: **never Y while that system lives**, it would be started anew under its own hands.
* A catalog and the volumes it owns must be shared together. In TK5 SYS1.UCAT.TSO on TSO001 owns TSO001 to TSO003.
* A user must not be logged on at two systems: `GLOBAL SYSIKJUA *` in the rules, and LOGON itself says `USERID ... IN USE`. Without that line the second LOGON fails with `JCL ERROR IN LOGON PROCEDURE`, if SYSDSN of his data sets is GLOBAL, and works if it is not, which is worse.
  Up to v0.4-dev22 a rule for any QNAME but SYSDSN and those with scope SYSTEMS was read and never applied. Now the rules may make four different QNAMEs global; a fifth is refused with AOSX026E.

## Not there yet

The configuration file for it, the master catalog and the system's own disks shared, locks for single VSAM records, a second facility as a spare,
running each machine on a processor core of its own.
