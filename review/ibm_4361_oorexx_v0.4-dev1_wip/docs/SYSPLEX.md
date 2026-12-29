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
A machine without a sysplex refuses `DIAGNOSE`, as it always did.

## The order

`DIAGNOSE R1,0,X'Cnn'`, privileged. Register R1 holds the address of 48 bytes on a doubleword:

| At | Length | What |
|---|---|---|
| 0 | 8 | name of the structure |
| 8 | 4 | address of a name (lock, entry, block) |
| 12 | 2 | its length, 0 to 256 |
| 14 | 1 | mode |
| 15 | 1 | *comes back:* reason: 1 this member is cut off, 2 no such structure or of another kind, 3 full |
| 16 | 4 | address of the data |
| 20 | 4 | length of the data, or the room for them, up to 65536 |
| 24 | 4 | number: a list, a bit, a member, a maximum |
| 28 | 4 | *comes back:* answer |
| 32 | 4 | *comes back:* length of the data there are |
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
| 10 | LOCK: mode 128 alone, else shared; +64 signal me when it is mine | mine | others have it: answer | left behind by a member that was cut off: answer |
| 11 | UNLOCK, or take back a waiting request | done | had none | |
| 12 | RECOVER: give back what member number left behind; one name, or all without a name | done, answer = how many | nothing there | |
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
  A lock belongs to the whole member; its own tasks are its own business. Two members that share a lock and both ask for it alone wait for ever.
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

`.S370State~savePlex(plex,path)` and `loadPlex` freeze and thaw everything at one moment.

## Tested

`tests/test_sysplex.rex`, stepped and in blocks, with S/370 programs on machines without an operating system. Two and four machines add to one record on one disk:
without a lock updates get lost, with a lock in the facility or with RESERVE none.

## Not there yet

The configuration file for it, locks of MVS (ENQ) across systems, a second facility as a spare,
running each machine on a processor core of its own.
