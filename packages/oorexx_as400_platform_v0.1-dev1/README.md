# oorexx_as400_platform 0.1-dev1

The AS/400 platform as ooRexx objects: clean room, from public documentation and the estate's own packages. It runs our
programs. It does not run IBM's operating system, and it does not run compiled programs from a save file.

1. Architecture: Tom Dyer.
2. Code: Claude (Opus 5.6). Under it, unchanged: NoSQLServer and its Db2 personality (ChatGPT), oorexx_asm_machine
   (Claude Opus 5.6 and Fable 5.2), the screen designer's 5250 workstation (Claude Opus 5.6), the Terminal Machine (ChatGPT).
3. This text: Claude (Opus 5.6). The design papers Tom supplied while it was built came from Gemini; the order of the
   authority check was taken from IBM's own description where the two differ (adopted authority is looked at last).

## Use

    rexx as400.rex /tmp/sys attach examples/SHOP
    rexx as400.rex /tmp/sys run "CHGCURLIB SHOP" "CALL STOCKRUN" "DSPSPLF 1" "DSPPFM STOCK"
    rexx as400.rex /tmp/sys
    rexx as400.rex /tmp/sys screen

REXX_PATH needs the folders that integration.json names; the 5250 also needs ESTATE_PACKAGES, the folder of the packages.
The command as400.rex trusts whoever starts it: it is QSECOFR unless --user says otherwise.

## The model

| On the machine | Here |
|---|---|
| an object: library, name, type | a class for each type; a library finds by type and name |
| *LIB | As400Library; it is a schema with its own database root |
| *FILE PF, DSPF, PF-SRC | As400PhysicalFile (a table of the Db2 personality), As400DisplayFile, As400SourceFile |
| *PGM | As400Program: its source; the CPU emulator makes it Machine Interface at the call |
| *DTAARA *DTAQ *MSGQ *MSGF | As400DataArea, As400DataQueue, As400MessageQueue, As400MessageFile |
| *USRPRF *AUTL | As400UserProfile, As400AuthorizationList |
| *JOBD *JOBQ *SBSD *OUTQ | As400JobDescription, As400JobQueue, As400Subsystem, As400OutputQueue |
| *CMD | As400Command; the parameters are data in src/commands.txt |
| a job | As400Job: library list, QTEMP, *LDA, overrides, log, adopted authority |
| an escape message | As400Message, raised as syntax 93.900. CPF and MCH as on the machine, ALC is our own |

## What goes to the CPU emulator

`attach` takes .pf .dspf .clp .clle .rpg .rpgle .mi, alone or as a folder that becomes a library. One file may hold several
objects behind `/* CRTPF: NAME */`, `/* CRTBNDRPG: NAME */` and the like. What does not compile is not created; the message
has the member and line, and the listing is spooled. At a CALL, As400Emulator.cls finds the programs and files that the
source mentions by the library list, puts the rows into the emulator's record state, runs, and takes the difference back
into the database, all files of one library together.

## Authority

Rights are sets: *OBJOPR *OBJMGT *OBJEXIST *READ *ADD *UPD *DLT *EXECUTE. The check: *ALLOBJ, owner, own entry,
authorization list; the same for the group; *PUBLIC; the first found counts, *EXCLUDE too. Then the owners of adopting
programs are added, without their group and without *PUBLIC. LMTCPB(*YES) counts at the command line only. There are no
passwords: the host says who somebody is. QSECOFR, QPGMR, QSYSOPR and QUSER are profiles like any others.

## Tests

`sh run_tests.sh`: 197 checks of the platform, 20 of the 5250 session, on ooRexx 5.3.0 built from the GitHub mirror head
f6990ea (26 December 2026). Not run on r13196 or r13762, not in Autobuild. No comparison with a real IBM i was made.

## Limits

- The program starts new at every CALL from the platform; an RPG program that returns with LR off does not keep its variables.
- A CL program can use the commands that the emulator's CL has (CRTPF DLTF CHKOBJ CHGJOB SNDPGMMSG CALL ..), not yet those of
  this platform: data areas, data queues, overrides. The seam that is wanted is written in the sphere, article as4.next.
- One job runs at a time. Batch jobs run when an interactive job is at rest. No locks, no commitment control, no journal.
  What a program wrote before it failed stays, as without commitment control on the machine.
- Deleted records leave no gap: relative record numbers close up between two runs.
- All rows of a program's files are read at the CALL. That suits thousands of records, not millions. A program needs *READ
  to a file that it only writes.
- Adopted authority is that of the program that is called first; programs it calls inside the emulator add none.
- A VARCHAR column is a field of fixed length for a program. A date or a BLOB is refused.
- One SQL statement uses one library. UPDATE with a calculation (SET X = X + 1) is refused by the database below.
- Not there: logical files, printer files, save files, user spaces, journals, *MENU, writers, form types.
- The message texts are ours. Some CPF numbers were chosen from memory of the documentation and need a check against IBM's list.
