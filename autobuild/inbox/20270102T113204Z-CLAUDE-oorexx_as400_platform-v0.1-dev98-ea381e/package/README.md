# oorexx_as400_platform 0.1-dev98

The AS/400 platform as ooRexx objects: clean room, from public documentation and the estate's own packages. It runs our
programs. It does not run IBM's operating system, and it does not read IBM's save files or run compiled programs.

1. Architecture: Tom Dyer.
2. Code: Claude (Opus 5.6); v0.1-dev64 to dev68 Claude (Sonnet 5.6); from v0.1-dev69 Claude (Opus 5.6). Under it, unchanged: NoSQLServer and its Db2 personality (ChatGPT), oorexx_asm_machine
   (Claude Opus 5.6 and Fable 5.2), the Queue Fabric (ChatGPT), the screen designer's 5250 workstation (Claude Opus 5.6), the Terminal Machine (ChatGPT),
   the Foreign Runtime (ChatGPT); and libcrypto (the OpenSSL Project) for every cipher.
3. This text: Claude (Opus 5.6). The design papers and screen layouts Tom supplied while it was built came from Gemini; the order of the
   authority check was taken from IBM's own description where the two differ (adopted authority is looked at last).

## Use

**Trying it for the first time:** follow [TESTERS.md](TESTERS.md), ten things to type with what should come back (new in v0.1-dev65; `os4env.cmd` is there for Windows, never run on Windows).

**First, in a new shell, from this folder:** `. ./os4env.sh` (a dot, a blank, the name). It sets REXX_PATH, ESTATE_PACKAGES and LD_LIBRARY_PATH from
integration.json, the list that Autobuild itself uses, and names any folder that is missing. It needs the whole repository around this folder and
ooRexx on PATH, and nothing else. `rexx tools/paths.rex check` shows every folder with ok or MISSING. New in v0.1-dev64, for who tries it the first time.
Tried on Linux x64 with ooRexx 5.3.0; not on a Mac, not on Windows (there, set the same three by hand from what `rexx tools/paths.rex` prints).

    rexx as400.rex /tmp/sys attach examples/SHOP
    rexx as400.rex /tmp/sys run "CHGCURLIB SHOP" "CALL STOCKRUN" "DSPSPLF 1" "DSPPFM STOCK"
    rexx as400.rex /tmp/sys
    rexx as400.rex /tmp/sys screen
    rexx as400.rex /tmp/sys serve          then, from any 5250 terminal:  tn5250 127.0.0.1:2323
                                           and from any FTP client:     ftp 127.0.0.1 2121

REXX_PATH needs the folders that integration.json names (23 of them: use os4env.sh, above); the 5250 also needs ESTATE_PACKAGES, the folder of the packages.
The command as400.rex trusts whoever starts it: it is QSECOFR unless --user says otherwise.

## The screens

Four DDS sources in screens/ show everything: the sign on, one frame for every menu, one for every list to work with, one
for lines. Their layouts came from Tom, drawn by Gemini. The texts of menus and options are our own, and every option has a
command behind it.

- A menu is an object *MENU: options with commands (src/menus.txt). GO opens one; a file .menu can be attached.
- A list to work with (src/As400WorkList.cls) is rows and options, and an option is a command. WRKLIB, WRKOBJ, WRKACTJOB,
  WRKUSRJOB, WRKJOBQ, WRKSPLF, WRKOUTQ and DSPMSG give one. In batch and in the shell the same command prints its rows.
- System Request works over any screen, also over a program that waits: end that program, look at the job or at messages, sign off (menu QSYS/SYSREQ). At a
  terminal it is its System Request key; in `screen` type SYSREQ, or SYSREQ 2. A second job (1) and disconnect (80) are not modelled, nor is it there over a picture.
- F4 shows the parameters of a command to fill in, F5 makes a list again, F9 brings back the last command, F12 goes back one step.

## The model

| On the machine | Here |
|---|---|
| an object: library, name, type | a class for each type; a library finds by type and name |
| *LIB | As400Library; it is a schema with its own database root |
| *FILE PF, LF, DSPF, PF-SRC | As400PhysicalFile (a table of the Db2 personality), As400LogicalFile, As400DisplayFile, As400SourceFile |
| *PGM | As400Program: its source; the CPU emulator makes it Machine Interface at the call |
| *DTAARA *DTAQ *MSGQ *MSGF | As400DataArea, As400DataQueue, As400MessageQueue, As400MessageFile |
| *USRPRF *AUTL | As400UserProfile, As400AuthorizationList |
| *MENU | As400Menu |
| *JOBD *JOBQ *SBSD *OUTQ | As400JobDescription, As400JobQueue, As400Subsystem, As400OutputQueue |
| *CMD | As400Command; the parameters are data in src/commands.txt |
| a job | As400Job: library list, QTEMP, *LDA, overrides, log, adopted authority |
| *JRN *JRNRCV | As400Journal, As400JournalReceiver: a file of lines in the library's folder, only added to |
| an escape message | As400Message, raised as syntax 93.900. CPF and MCH as on the machine, ALC is our own |

### The types of the machine

src/object-types.txt has the 102 external object types with their MI type and subtype and default library: `DSPOBJTYP` shows them, `DSPOBJTYP *HERE` the
23 that live here. Codes: IBM, CL Concepts V5R3, the table of external object types; *NWSCFG and *SQLXSR from the same table for IBM i 7.4. Gemini's
list, which Tom supplied, agrees with it in every code. The 7.5 page could not be loaded, so a type that is new in 7.5 would be missing.
A type that is known and not here (*PNLGRP) is refused by its name and code; one that nobody knows (*FOO) as no type. A mapping into rexxos_micro_mi can read the file.

A printed sheet of everyday commands for IBM i 7.5 and 7.6 (IT Management 101) names 105: 80 are here. The other 25 are in src/other-commands.txt with
the reason, or with what to use, and that is what they answer.

## What goes to the CPU emulator

`attach` takes .pf .lf .dspf .clp .clle .rpg .rpgle .mi, alone or as a folder that becomes a library. One file may hold several
objects behind `/* CRTPF: NAME */`, `/* CRTLF: NAME */`, `/* CRTBNDRPG: NAME */` and the like. What does not compile is not created; the message
has the member and line, and the listing is spooled. At a CALL, As400Emulator.cls finds the programs and files that the
source mentions by the library list, puts the rows into the emulator's record state, runs, and takes the difference back
into the database, all files of one library together.

## LR off

A program that returns with LR off stays active in the job, as on the machine (Tom Dyer's decision). Its next call goes on with what it had:

- its fields, arrays, data structures and indicators; its open files, each at its place; its subfiles; its open spooled file (status OPN).
- There is one storage for a program in a job. It does not matter who calls: a command line, a CL program, or two different RPG programs.
- LR on begins anew. So does a program that ended with an error, one that was compiled again, and all of them after RCLRSC or the end of the job.
- An open file keeps its locks between two calls, and a record that was read for update stays locked. Its own job cannot delete it either (CPF3202).
- An open file stays the one it is when the library list changes. A record that another job changes keeps its number, so reading goes on at the right place.
- DSPJOB shows the active programs and their open files.

Every CALL from the platform is a new emulator machine. What a program has is taken out by the names and places of its variables and laid into the
next one (As400Run~leaveActive, awaken). The emulator (dev43, Claude Fable 5.2) says how each call ended. Not carried over: pointers in the static
storage of a Machine Interface program. RCLRSC in a program is refused.

## Office

`STROFC` opens the office: calendar, mail, messages, notes, documents and folders, letters, directory. Design notes and screens: Gemini, given by Tom. The
order of the menu follows a contemporary book on OfficeVision/400 as far as its table of contents shows it. The texts are our own.

| | |
|---|---|
| directory | WRKDIRE ADDDIRE CHGDIRE RMVDIRE. Everybody signed on here is NAME SYSTEM without being entered |
| mail | WRKMAI SNDNOTE DSPMAI PRTMAI DLTMAI, SNDDST, SNDSMTPEMM |
| calendar | WRKCAL ADDCALITM RMVCALITM. WITH() enters a meeting for others too; when one of them has no time, nobody gets it |
| documents | CRTFLR WRKFLR WRKDOC CRTDOC EDTDOC DSPDOC PRTDOC DLTDLO; objects *FLR and *DOC in library QDOC |
| letters | MRGDOC: a document with &FIELD, and the records of a file or a document with commas |

WRKMAI, DSPMAI, PRTMAI, DLTMAI, SNDNOTE, WRKCAL, ADDCALITM, RMVCALITM, EDTDOC, DSPDOC, PRTDOC and the parameters of MRGDOC are names of ours or of the notes, not checked
against IBM's.

**Mail has two worlds** (Tom's rule for the estate's mail). What somebody signed on here writes is SIGNED. What comes from outside is what the host's gateway says, SIGNED or
UNSIGNED, once, when it hands it over (system~office~receive). Unsigned mail stands in a list of its own, sends no message, and says at the top that nobody
here vouches for the sender.

**Mail programs** read it over IMAP: `STRTCPSVR *IMAP`, then TLS at 127.0.0.1:1993 (the fourth PORT of `serve`; in the lab and in the cloud port 993 of the line).
The protocol is oorexx_imap v0.1-dev23, TLS is oorexx_smtp_secure_stack v0.1-dev9.2; src/As400Imap.cls has the mailboxes and a driver that never waits. Without these two packages in REXX_PATH there is no such server.

- INBOX is the signed mail, INBOX-UNSIGNED the mail from outside that nobody vouches for; Sent and Drafts are there, too. A mail has a header X-AlchemyOS4-Trust with SIGNED or UNSIGNED.
- What is read there is Opened in WRKMAI, and the other way round; a sender who asked for it hears of it. What is deleted there is deleted. A program that waits (IDLE) hears of new mail at once.
- No command puts a mail into a mailbox, and there are no folders of one's own: APPEND, COPY, MOVE and CREATE are refused. A mail program must be told not to keep copies of sent mail here.
- Only \Seen is kept. \Deleted, \Flagged and \Answered live as long as the connection. Drafts can be read, not changed.
- Sign on is by profile name or by the internet address in the directory, and only inside of TLS. The certificate is made at the first start, in FOLDER/tls; give the mail program cert.pem as a trusted certificate, or give the server
  your own with AS400_TLS_CERT and AS400_TLS_KEY.
- A user without an internet address is written as `<tom@alchemy4>`. The time zone of a mail is that of today. Mail cannot be sent this way: that is SMTP, and see the next lines.
- STRTCPSVR *IMAP is ours; IBM's list of commands has nothing with IMAP. Used by hand on 28 December 2026 with Python's imaplib and with mbsync.

**Nothing leaves by itself.** SNDSMTPEMM and entries with an internet address go to system~office~carrier, an object that the host gives. None is connected yet, so mail for
outside is refused. The notes proposed a raw SMTP connection; that is not here, because the estate's mail server
(oorexx_smtp_secure_stack) lets only mail out that its writer has signed. Everybody is looked up, and the carrier is asked, before anybody gets anything.

Not there: SNADS between systems, attachments, distribution lists, QRYDST and RCVDST, blind copies, week and month views, text formatting, spelling.

## Cryptographic Support/400

The sixteen commands of IBM's manual SC41-3342-00 (1994, given by Tom): master key SETMSTK CHGMSTK VFYMSTK; cross-domain keys ADDCRSDMNK CHGCRSDMNK RMVCRSDMNK GENCRSDMNK;
data and keys CPHDTA ENCCPHK ENCFRMMSTK ENCTOMSTK GENCPHK GENMAC; PINs GENPIN VFYPIN TRNPIN. The parameters and CRP identifiers are the manual's.

**It is DES with one key of 56 bits, as in 1994. It protects nothing today.** For real secrets the estate has its own packages.

- **There is no cipher in this package.** Every cipher and every random byte comes from libcrypto through the estate's Foreign Runtime (`native/openssl_des.bridge.json`,
  `src/As400Des.cls`). It asks for triple DES with the same key three times, which is DES, because plain DES is in OpenSSL's "legacy" module and many machines are without it.
  The runtime is loaded at the first cryptographic command. Without it that command ends with ALC0064, nothing else is touched, and there is no substitute in Rexx.
  0.1-dev11 had a DES of its own in ooRexx: do not use that version. Short last pieces follow the manual's rule.
- The master key lies in the file CRPMSTK of the system's folder, in the clear: that is so on the machine too, below the Machine Interface. Two people can each type a part.
  What is typed on these screens stands in no log and no history. The key table QUSRSYS/QACRKTBL is encrypted under the variants of the master key.
- The commands come with *PUBLIC *EXCLUDE. SETMSTK and CHGMSTK want every subsystem ended and no other job active.
- **The variants** of the master key are not described in the manual. They follow from its list of weak keys (page 3-5): each is a weak key of DES with every byte
  changed by 88, 22 or 44. That list has misprints: 1F1F1F1F1E1E1E1E is 1F1F1F1F0E0E0E0E, 9797979797979797 is 9797979786868686, and 4A4A4A4B5B5B5B5B is A4A4A4A4B5B5B5B5.
- Not in the manual, and so ours: how the verification code is made, and the message ALC0061 for a key that is there already.
- FORMAT(*HEX) is ours: keys and data as hexadecimal characters. In a CL program both ways work: since dev41 the emulator hands a command over with its bytes
  (As400Commander~commandBytes). With an older one, bytes that would be lost are refused (ALC0060).
- **Use 0.1-dev19 or later for that.** From 0.1-dev15 to 0.1-dev18 a key or data as bytes went wrong when a byte looked like a quote, a bracket, a blank or a small letter; random keys hit that often,
  and it could encipher with another key than the one given, without a message. The emulator puts a variable's value into the command as it is. Now the platform looks into the CL source where the
  variables stand, cuts the values out there and puts them in quotes. All 256 values of a byte in a key were tried. If a command can be read in two ways it is refused (ALC0077).
  The same fault made small letters large in a variable of up to 10 characters, and broke texts with an apostrophe, in every command that the emulator hands to the platform.
- Not there: the programs QCRCIPHR and so on for CALL, SUBR30 and SUBR31.

## Screens to fill in

F4 behind a command, or ? before it, shows its parameters to type in, with their defaults; a refusal leaves them there to correct. SNDNOTE and EDTDOC are such screens too (src/As400Form.cls). A ; can be
typed at a terminal now, and blanks before a line are kept in notes and documents. What a 5250 cannot show is shown as a dot: before, one control character in a message
ended the reader's screen.

## Locks

src/As400Locks.cls. The five states *SHRRD *SHRUPD *SHRNUP *EXCLRD *EXCL go together as IBM's CL documentation says. A job is never in its
own way.

- ALCOBJ takes all of its objects or none, DLCOBJ gives back one lock at a time, the end of a job gives back all. WRKOBJLCK shows them.
- A program holds itself and its display files *SHRRD, a file for input *SHRRD, for update or output *SHRUPD, as long as it runs or waits.
  Commands need for their moment what they do: to delete, move, rename, restore or change the level check *EXCL; to clear or replace
  *EXCLRD; to change *SHRUPD; to save *SHRNUP; to read *SHRRD. What is in use is CPF3202 (files) or CPF1002, with the job that has it.
- A record is locked while the program that read it for update waits at its screen; its UPDATE or its next READ lets it go. The CPU
  emulator says which one it is. DSPRCDLCK shows them. SQL that would change a locked record changes nothing (CPF5027).
- A second program that wants the same record for update ends with CPF5027 when it comes to its screen, before its person types. On the
  machine it ends at the READ, after a wait. What it wrote before that stays.
- What a program wrote is in the database when it stops at a screen or a data queue, and when it goes on it has what others changed.
  Programs take turns only at such a stop, so nobody sees half of anything. Up to dev33 the records went to the database at the end of
  the whole program: two desks could sell the last seat twice. FlyLo's screens, by Muse, showed it.
- ENDJOB ends a program that waits at its screen, and with it its locks.
- Nothing waits for a lock: WAIT is accepted and has no effect, because with one thread nobody could let go in the meantime.

## What never ends

One call of a program gets 5,000,000 instructions, which can take minutes. A host that lends the machine to somebody who may write an endless loop, a model for instance, sets less:

    AS400_SECONDS=5 AS400_STEPS=100000 rexx as400.rex FOLDER run "CALL X"

In ooRexx: `system~callSeconds = 5`, `system~callSteps = 100000`. The call ends with ALC0003, the job and the system go on. No command and no system value changes the limits. They count
what programs of the emulator do; one SQL statement is not interrupted.

## Commitment control

    CRTJRNRCV SHOP/RCV0001
    CRTJRN SHOP/JRN SHOP/RCV0001
    STRJRNPF STOCK JRN
    STRCMTCTL *CHG
    CALL ORDERS                 what it changes in STOCK, and its MQ messages with SYNCPOINT(*YES) ..
    COMMIT                      .. are final together, or with ROLLBACK are gone together
    ENDCMTCTL

- Every change of a record of a journaled file is an entry, by whomever: program, SQL, CPYF, CLRPFM, FTP. DSPJRN shows them; the letters are IBM's
  (PT, UB, UP, DL; BR, UR, DR of a rollback; SC, CM, RB).
- Changes are in the database at once and everybody sees them. Until COMMIT or ROLLBACK the records are locked (CPF5027) and the file cannot be
  cleared, moved or deleted (CPF3202).
- A program gives COMMIT and ROLLBACK as commands, CL directly, RPG by QCMDEXC. What it changed since its CALL goes to the database first, and it gets the
  records as they are afterwards. The same now holds for RUNSQL, RUNSQLSTM, CPYF, CLRPFM and DSPPFM in a program.
- ENDCMTCTL and the end of a job roll back what is open. When the system was not shut down, its next start does: tested with kill -9.
- The database and the journal cannot come apart: a file INFLIGHT holds what the next start needs to finish a change or to undo it. Not covered: a
  power failure that loses what the operating system had not yet written to the disk.
- MQ is committed first. If it refuses, all is rolled back. A power failure between the two commits, a moment, leaves the messages sent and the records rolled back.
- A file that is not journaled is changed at once and for good, also under commitment control; the job log says so. On the machine a program that opens it
  under commitment control is refused.
- Only LCKLVL(*CHG) and CMTSCOPE(*JOB). Not there: notify objects, savepoints, entries for the creation or deletion of a file.
- *JRN and *JRNRCV are not saved in a save file. A journaled file that was deleted and is restored where it was is journaled again, since v0.1-dev81, when its journal is there; restored into another library it is not. To restore over a journaled file that is there stays refused (CPF3283).

### Savepoints of SQL, since v0.1-dev83

    STRCMTCTL *CHG
    RUNSQL SQL('SAVEPOINT A ON ROLLBACK RETAIN CURSORS')
    RUNSQL SQL('ROLLBACK TO SAVEPOINT A')        what came after A is gone, what came before it is still open
    RUNSQL SQL('RELEASE SAVEPOINT A')            A, and the savepoints set after it, are forgotten; no record changes

- COMMIT and ROLLBACK (WORK) are statements of RUNSQL and RUNSQLSTM too. All of this also goes through `As400SqlSession`, the database host server and REXX procedures.
- A name that is set again moves. With UNIQUE, on the first or on the second statement, it is SQL0881 (3B501). No such savepoint: SQL0880 (3B001); none at all: SQL0882 (3B502). ON ROLLBACK RETAIN CURSORS must be there. A name in quotes has no blanks here.
- ROLLBACK TO SAVEPOINT keeps the savepoint and every record lock. It is about files only: MQ messages wait for COMMIT or ROLLBACK as before.
- The journal has C SB (set), C SU (gone back to) and C SQ (released), with the name as the program. **The three letters are from memory and not checked with IBM's list of journal codes.** When the power goes, the next start takes the rest of the cycle back.
- Without commitment control these statements are refused with CPF8350. IBM's message number for SQL was not found.
- **RUNSQLSTM with COMMIT(*CHG) and without STRCMTCTL is one cycle now**, final at its end, as IBM describes it. Until v0.1-dev82 each statement was final by itself. An error takes all of it back; that part is ours.

### Forward from the save, or bad changes out: APYJRNCHG and RMVJRNCHG, since v0.1-dev81

    SAVOBJ STOCK SHOP SAVF(SHOP/SV)          the journal notes it (F MS)
    ...                                      work; then STOCK is lost
    DLTF STOCK
    RSTOBJ STOCK SHOP SAVF(SHOP/SV)          as it was saved (F MR)
    APYJRNCHG JRN STOCK                      every change since the save, up to the restore (F AY)
    APYJRNCHG JRN STOCK TOTIME(010127 140000)   or up to a moment
    RMVJRNCHG JRN STOCK TOENT(120)           the newest entry first, back to 120 and with it (F RC)

- FILE takes one file, several, LIB/*ALL or *ALLJRNOBJ. FROMENT: a number, *LASTSAVE, *FIRST; of RMVJRNCHG a number or *LAST. TOENT: a number, *LASTRST, *LAST; of RMVJRNCHG a number, *FIRST or *LASTSAVE, and it must be given (ours). FROMENTLRG and TOENTLRG are the same.
- **All or nothing, and nothing by guess** (ours): each record must be as the journal has it at that entry, else ALC0048 names the entry and no file is changed. IBM stops where it cannot go on and keeps what it did. So a change in the middle cannot be taken out while later ones to the same records stay.
- **It does not go over** a restore, an earlier APYJRNCHG or RMVJRNCHG, the end (apply) or begin (remove) of the journaling: IBM's table of actions by journal code. The message names the entry; give a range on one side of it.
- CMTBDY(*YES), the rule: a commit cycle counts whole or not at all. One that the far end of the range cuts is left alone; a range that begins inside of one is refused. What a rollback did is applied and removed like any change.
- Needed: *OBJOPR and *READ to the journal; *OBJOPR, *OBJMGT, *READ, *ADD, *UPD and *DLT to the files, which nobody else may use (CPF3202).
- RCVRNG, since v0.1-dev86: *CURRENT, the attached receiver only; or two receivers, the first and the last of a range. Without it all receivers of the journal count, also for RMVJRNCHG, where IBM takes the attached one. An entry of the range that is in no receiver (one was deleted) is refused, and nothing is changed; before, that was not looked at.
- Not there: TOJOBO and TOJOBC (at IBM they need entries of opened and closed files, and this machine writes none), OBJERROPT, OUTPUT, OBJ and OBJPATH; other objects than physical files.
- Repaired with it: CHGJRN with the name of a receiver failed (ALC9999).

Check: `rexx tests/test_recovery.rex` (116 checks).

## Save files

    SAVLIB LIB(SHOP) SAVF(QGPL/A)          after CRTSAVF QGPL/A
    RSTLIB SAVLIB(SHOP) SAVF(QGPL/A) RSTLIB(COPY)
    rexx as400.rex /tmp/sys export QGPL/A /tmp/shop          there: rexx as400.rex /tmp/other attach /tmp/shop.as4sav SAVES

src/As400Save.cls. The form is our own text, not IBM's, and IBM's .savf is refused. Also SAVOBJ, RSTOBJ, DSPSAVF, CLRSAVF, and options 9
and 10 of WRKLIB, 9 of WRKOBJ, with SAVF(LIB/NAME) typed on the command line. A sum finds damage; it does not prove who
made the file, so a restore gives no power away:

- The owner is the saved one if that profile is here, else QDFTOWN. An object that is here keeps its owner and authorities.
- Private authorities do not travel, and the profiles are not saved: grant again after a move to another system.
- A program that ran with its owner's authority does so again only if who restores has *ALLOBJ and *SECADM. If its owner is
  not here, *PUBLIC is excluded from it.
- A file that is here is refilled only if it has the same format. If the database refuses a record, the old records come back.
- Physical files come before logical ones; a logical file goes over the restored physical file when both were in one library.
- Of a message queue only the description is saved, of a job queue no jobs. Each object is restored by itself; what fails is
  named, and CPF3773 follows.

## Network

WRKNET shows lines, interfaces and the 5250 server; F11 the routes, F15 the host table, NETSTAT *CNN the terminals.

| On the machine | Here |
|---|---|
| *LIND *CTLD *DEVD | As400LineDescription, As400ControllerDescription, As400DeviceDescription, in QSYS; VRYCFG |
| interfaces, routes, host names | records of QUSRSYS/QATOCIFC, QATOCRTE, QATOCHOST: SQL reads them, the commands change them |
| the telnet server | As400TelnetServer (src/As400Telnet.cls): RFC 1205 records over a socket of the host |

- ACTIVE is found out, not written down. An interface is active when the host let us bind to its address, a server when it listens.
- To make and change needs *IOSYSCFG, to start and end *IOSYSCFG or *JOBCTL. ENDTCPIFC, and VRYCFG of a line, controller or device,
  close the sockets above it and end the jobs of its terminals.
- The server listens at the loopback only and needs an authenticator; `serve` makes one password for each run. Telnet is not secret: from
  another machine come through ssh or XTP. A host that wants more sets network~reach to *ANY.
- An address of XTP is a service, not a machine. So an interface on an XTP line has a name (tn5250.alchemy4), and 10.36.0.1 is refused.
  The carrier is an object of the host with open(service) and close(service): network~carrier("XTP", object). None comes with this
  package, and without one the line says FAILED. The daemon oorexx_xtpd is the one it is meant for: its exec hook can join a session to
  the loopback port. That joining is not written and not tested.
- Of what a terminal sends nothing is trusted: a record that is wrong, too long or for a field that is not shown costs that terminal only.

## A 3270

`serve` takes a 3270 at the same port: a 3277, 3278 or 3279, with or without -E. No program and no display file knows of it. src/As400Display3270.cls reads our 5250 data stream
cell by cell and says it again in 3270 orders, and the screens change where IBM says that they do (IBM i 7.2, "DDS for Display files", page 245, given by Tom):

- Column separators become underscores. The 5250 colours turquoise, yellow, pink and blue contain that bit, so they are underscored too.
- BL blinks on a 3278 and is red on a 3279. A field has one of reverse, underscore and blink; reverse comes first.
- 24 by 80 on every model. A Model 4 shows its 43 rows, and messages stand in the last. While a message stands there Enter is Reset, and nothing typed is lost.
- (On a 5250 a signed number comes with blanks before it and its minus in the zone of the last digit; until 0.1-dev13 the server refused that.)
- Lower case comes as the terminal sends it. A number may stand anywhere in its field, with its sign before or behind: there is no Field Exit.

The keys are IBM's default table ("3270 keyboard mapping for Telnet servers"). **PF3 is Clear; F3 is PA1, then PF3.**

| 5250 | 3270 |
|---|---|
| Help, display of the keys, Clear, Print | PF1, PF2, PF3, PF4 |
| Roll Down (page up), Roll Up (page down) | PF7, PF8 |
| Error Reset, System Request | PF10 or Enter, PF11 |
| F1 to F12 | PA1, then PF1 to PF12 |
| F13 to F24 | PF13 to PF24; or PA2, then PF1 to PF12 |

DSPKBDMAP shows them. `CHGKBDMAP PF3(*F3) PF12(*F12)` changes them until the sign off; the names of the functions there are ours. The Print key spools the screen, without what is hidden.
Not there: TN3270E, Test Request, Display Embedded Attributes, Record Backspace, Attention, pictures. `examples/DISPLAY` is a program that shows every attribute.
Tried with x3270 and s3270 4.1, which are neither ours nor the estate's; tests/test_3270.rex uses the Terminal Machine's client. Never with a real 3270.

## FTP

src/As400Ftp.cls. A connection is a job of the user who signed on, with his library list and his authority. It sees /QSYS.LIB and no
file of the host.

- Names: LIB/FILE.MBR, or after SITE NAMEFMT 1 /QSYS.LIB/LIB.LIB/FILE.FILE/MBR.MBR. PWD CWD LIST NLST RETR STOR APPE DELE.
- TYPE I brings the bytes of the records: EBCDIC, zoned, packed, no line ends. TYPE A brings text, and refuses a file with packed or
  binary fields instead of sending what looks like damage. A save file goes by TYPE I.
- What comes in replaces a file whole or not at all: it is judged to its end before a record is touched. If a connection breaks, FTP itself
  cannot tell that from the end of a file; a save file finds it out by its sum, a data file only when the last record is cut.
- RCMD runs a command with the user's authority; limited capabilities count. A program that wants a screen ends the connection.
- A reply has the message of the platform: 550 CPF9802: User ANN is not authorized .. A refused sign on says 530 and not why; the
  operator is told.
- Passive only. PORT and EPRT are refused: they would let a client send this machine to others.

## MQ

src/As400Mq.cls. There is no queue manager here: STRMQM opens the estate's Queue Fabric, and the calls go through to it. The Fabric has the
queues, messages, authorities, units of work and the journal; here are the connection of a job, its handles, the descriptor and the reason codes.

    STRMQM
    CRTMQMQ QNAME('ORDERS.IN')
    CALL AMQSPUT4 PARM('ORDERS.IN' 'first order')
    CALL AMQSGET4 PARM('ORDERS.IN')

- From ooRexx: job~mqConnect, then open, put, get, depth, commit, back, close, disconnect. Each returns an As400MqAnswer (cc, reason, value).
- WRKMQM WRKMQMQ WRKMQMMSG CRTMQMQ DLTMQMQ GRTMQMAUT RVKMQMAUT. Only *ALLOBJ starts, ends and creates.
- A host gives its own Fabric with system~mq~give(manager, name); its administrator must be *SYSTEM. Remote queues and channels are then
  the Fabric's, and this package adds nothing to them. That was not tested over a channel.
- PUTUSER of a message is who put it, whatever the program says. MQDISC and the end of a job take back what was not committed.
- MQGET does not wait: 2033 comes at once. To choose by correlation or message id gives 2247, because the Fabric hands out the next message.
- A CL program uses PUTMQMSG, GETMQMSG, MQCMIT and MQBACK (names of ours); a failure is the message AMQ and the reason, such as AMQ2033, and MONMSG
  takes it. RPG has them by QCMDEXC, without a value coming back.

## Pictures

src/As400Picture.cls draws the screen of a session as SVG from its cells. `rexx examples/tour.rex FOLDER` runs a session and
writes a picture of each step, with the log.

## Commands of the platform in programs

A CL program can use every command here except SIGNOFF and GO; RPG by QCMDEXC. The emulator hands them over (machine~environment~commander, Claude
Fable 5.2, lane rexxmas-asm). They run with the authority of the job and of the program's owner when it adopts.

- RTVDTAARA, RTVSYSVAL, RTVJOBA, RCVDTAQ and GETMQMSG give values to variables: RTNVAR(&X).
- A refusal is an escape message with the platform's identifier; MONMSG takes it.
- A word that is no command is still refused when the program is made, with its line.
- RUNSQL and RUNSQLSTM take COMMIT. *NONE and *NC make a change final at once, also under commitment control. Another level asks for a journaled file (SQL7008). Without the parameter the job decides, as before: *JOB. That is ours, IBM's default is *CHG.
- The commands about records (COMMIT ROLLBACK ENDCMTCTL RUNSQL RUNSQLSTM CPYF CLRPFM DSPPFM) see what the program has changed, and it sees what they did.
  Any other sees the database as the program has not yet given its changes back.

## Graphics

CALL 'GDDM' in RPG draws on an IBM 5292 Model 2: `rexx examples/growth.rex FILE.svg`. src/As400Graphics.cls, the changes to session and telnet that
belong to it, tests/test_graphics.rex and examples/CHART are the patch of lane screen-designer (Claude Opus 5.6) against 0.1-dev5, taken over in
0.1-dev7. The routines are its Gddm400, the terminal is the Terminal Machine's.

- A session shows the picture; its port~svg writes it. Over telnet only a terminal that says it is an IBM-5292-2 is sent one; any other, such as
  tn5250, is told that GDDM is not there.
- Not known: which bytes a 5292 sends over TN5250 for its graphic keys. No real 5292 has shown it.
- examples/GROWTH: a CL program fills a file by SQL, an RPG IV program draws it: what this platform is made of, version by version.

## The system as SQL, and IBM's own driver

`RUNSQL` and every program outside can ask the system itself, with the names of IBM's "IBM i Services" in QSYS2:

- Views: MESSAGE_QUEUE_INFO, USER_INFO, USER_INFO_BASIC, OUTPUT_QUEUE_ENTRIES, OUTPUT_QUEUE_ENTRIES_BASIC, SUBSYSTEM_INFO, NETSTAT_INTERFACE_INFO, LIBRARY_LIST_INFO, SYSTABLES, SYSCOLUMNS, SYSSCHEMAS; since v0.1-dev77 DATA_AREA_INFO and DATA_QUEUE_INFO.
- Table functions, in TABLE( ): ACTIVE_JOB_INFO, JOBLOG_INFO, OBJECT_STATISTICS; since v0.1-dev77 DATA_AREA_INFO and DATA_QUEUE_ENTRIES, which reads a queue and leaves it as it is: SELECTION_TYPE ALL, FIRST, LAST, REVERSE, or KEY with KEY_DATA and KEY_ORDER. The names of these five are as we understood them from IBM's page. Not there: IGNORE_ERRORS, the columns with UTF-8 and binary data.
- Since v0.1-dev78 `TABLE(QSYS2.RECEIVE_DATA_QUEUE('QUEUE', 'LIB', REMOVE => 'NO', WAIT_TIME => 0, KEY_DATA => '456', KEY_ORDER => 'EQ'))`, and the procedures `CALL QSYS2.SEND_DATA_QUEUE('data', 'QUEUE', 'LIB', 'key')` and `CALL QSYS2.CLEAR_DATA_QUEUE('QUEUE', 'LIB', 'key', 'order')`. An entry is removed when the statement has worked: one that is refused takes nothing, one whose WHERE does not show the entry takes it. **SQL does not wait here**: with a WAIT_TIME and no entry it is refused (ALC0079); QRCVDTAQ waits. Not there: the forms _UTF8 and _BINARY, and ASYNCHRONOUS => 'YES', which IBM has for queues of another system only. The order of the two key arguments of CLEAR_DATA_QUEUE is our reading.
- `CALL QSYS2.QCMDEXC('command')`. A refusal comes back with its CPF number.

Each has the columns that this system can fill, not all of IBM's. A service shows its caller what the command of the same matter shows him. They cannot be joined with files. Ours, and not IBM's: CPU_TIME counts the steps of the emulated processor; SEVERITY follows from the kind of message; SIGN_ON_ATTEMPTS_NOT_VALID is null; TABLE_TYPE is P for a file made with SQL, too.

`As400SqlSession` (src/As400Services.cls) is this for a program: `execute(sql, values)` gives columns, rows as objects or a count; `describe` and `parameters` give types without running anything; `autoCommit`, `commit`, `rollback`. Each statement is a RUNSQL of its job. Under commitment control a file without a journal is refused (SQL7008). No column takes NULL.

**The host servers.** `STRHOSTSVR` starts the port mapper (449), the sign on server (8476) and the database server (8471). IBM's JDBC driver jt400 connects to them as it is:

    jdbc:as400://HOST;naming=sql;prompt=false

- Seen with JTOpen v21.0.7, built from IBM's source: queries, prepared statements, batches, scrolling, commit and rollback, getTables, getColumns, getPrimaryKeys, SQLSTATE and codes, QCMDEXC. It was also run from ooRexx over Rene G. Flatscher's BSF4ooRexx: examples/jt400.rex. jt400 itself is not in this package; the tests replay what it sent (tests/jt400-messages.txt).
- The server says V7R1M0, so that the client asks in the way that is answered here. No release is meant.
- The password does not come over the line, only a proof (password level 2, SHA-1). So the door must know the password: the password of the run does; a directory (LDAP) does not, and the operator is told. The statements and rows are not encrypted: the TLS ports are not there.
- On the host, port 449 needs the right to open it. Without it, tell the client the ports: AS400.setServicePort (examples/jt400.rex, AS400_OWN_PORTS).
- In the laboratory `desk D1 10.0.10.7 4 8471 10.0.10.10 8471` leads a port of the host over the switch. A client that varies off its own line gets 08S01, and its job ends.
- Not there: other functions of jt400 (record access, programs, IFS, remote commands on 8475), LOBs, savepoints, two result sets of one CALL.

The layout of the messages was read from JTOpen, which has the IBM Public License. No code of it is here.

A message is believed only as far as it goes: a number of rows, fields or bytes that is larger than the message itself is refused with SQL0084. Up to dev34 a batch
that claimed 22 million rows filled the memory of the whole process; the random part of tests/test_host.rex met it now and then, and the author of the System/36 patch found it, too.

## NOT X IN

Up to dev32 `DELETE FROM T WHERE NOT N IN (SELECT K FROM PICK)` deleted every record, and the same condition in a SELECT found every record: the database takes "NOT N" for the name. The front door (as400InLists in src/As400Database.cls) now gives it `N NOT IN (SELECT ...)`, which is the same question. Lists of values were right since dev32 and refused before. NULL in a list is refused. 1,221 random conditions were compared with SQLite: apart from that NULL case, whatever was answered was right; about one in six is refused, mostly several IN with brackets.

## Blanks in values

Up to dev30 two blanks in a row became one in everything that was written to a file, and a tab became a blank. The Db2 personality (nosqlserver v0.94-dev1, the same in dev5) takes `~space` over the whole statement, quoted values too; dev6 has it right. As400Db2 in src/As400Database.cls takes its place at that one step and leaves alone what stands in quotes. What was stored before cannot be brought back. It also looks for FETCH FIRST and OPTIMIZE FOR in quoted values; As400Db2 gives it only what stands behind the last quote. Still refused: a WHERE with a quoted text that has the word IN in it.

## DDS

    rexx as400.rex check FILE.pf FILE.lf FILE.dspf

The referee (src/As400Dds.cls) reads the whole source and says everything that is wrong, with line and position. It repairs
nothing. It tells a shifted line from a wrong one, an invented keyword from one that belongs to another kind of file, and
both from one that is right and not modelled here. The keyword names are those of IBM's DDS manuals (src/dds-keywords.txt).
A source is judged before CRTPF, CRTLF, CRTDSPF and attach make anything.

- References: REF, REFFLD, *SRC, relative lengths.
- CCSID of a file, format or field: 37, or 1208, UTF-8, with its length in bytes. **Text in the database is UTF-8; a program gets EBCDIC of code page 037** (src/As400Characters.cls), so the pound sign, accents and umlauts go both ways, also over FTP and
  from stream files. A character that 037 does not have, the euro for one, is X'3F' for a program. A field that the program does not touch keeps it; a change of the field itself would lose it and is refused (CPF5035). A control character is no text (CPF5035).
  Screens, printed files and what a program shows with DSPLY still have a dot for such a letter. A job is always EBCDIC, as IBM says, so CHGJOB CCSID(1208) is refused (ALC0093). Other pages are not here.
- Logical files: other keys, fewer fields, select and omit with COMP, RANGE, VALUES and ALL. They have no records of their
  own; what a program writes goes into the physical file, and only the fields it has are changed.
- Level check: a program keeps the format identifiers of its files from when it was compiled. When a file has another one at
  the CALL, CPF4131 comes, unless LVLCHK(*NO) of the file or of OVRDBF. DSPFD and DSPPGMREF show both. Format name, length
  and the fields count; keys, select and omit, texts and edit codes do not, as IBM says. The 13 digits themselves are ours:
  how IBM makes them is not public.

### Logical files

The rules and the test examples are those of IBM i 7.2, "DDS for Physical and Logical files" (given by Tom); `tests/test_logical.rex` names the page of each.

- **Join** (JFILE, J, JOIN, JFLD, JREF, JDUPSEQ, JDFTVAL): up to 256 files, a file with itself, texts of different length, fields with usage N. Only for reading.
- **Several formats or files** (PFILE with several names, several R): merged by their keys, with *NONE, as the tables on pages 14 to 16. Only for reading, by the platform: DSPPFM shows
  each record under the name of its format. A program cannot open such a file (ALC0063): the emulator takes a file with one format.
- **Fields** made with RENAME, CONCAT and SST, and with another length, type or decimals. What does not fit is a mapping error, CPF5035, and no wrong value. Writing goes back by the same way,
  one field after the other: with one physical field named twice, the last wins.
- **Order**: DESCEND ABSVAL SIGNED UNSIGNED DIGIT ZONE, FIFO LIFO, also in physical files. A program reads by keys that go up or down (DESCEND, since emulator dev43). One that
  wants to read by ABSVAL, UNSIGNED numbers, DIGIT, ZONE or LIFO is refused when it is made, and is told why; without K it reads the records as they came. CPYF and DSPPFM use the order.
- **UNIQUE** also holds for records that come by SQL or through another file; double ones are taken back, CPF5009.
- **CPYF**: TOFILE(*PRINT) writes the records of a file, or of a source member (FROMMBR), with their numbers into the spooled file QSYSPRT; OUTFMT(*HEX) shows the bytes, one half above the other. The layout is ours. FROMRCD and TORCD or NBRRCDS choose
  records, counted as they were written. **CHKOBJ** has MBR; a data file has one member, of its own name (tests/test_copy.rex, 66 checks).
- **REFACCPTH, FORMAT, DFT** (also over several lines and as X'..'), CPYF FMTOPT(*MAP *DROP), INZPFM, CHGLF.
- Stricter than 0.1-dev11, as the manual is: select and omit need a key or DYNSLT, and they speak only of fields of the format.
- Known and refused by name: FCFO, ALTSEQ, NOALTSEQ, TRNTBL, CCSID, VARLEN of a logical file, REFSHIFT's effect on screens, date, time, floating point and double-byte fields.

### Printer files

    rexx as400.rex FOLDER attach examples/PRINTER
    rexx as400.rex FOLDER run "CHGCURLIB PRINTER" "CALL STOCKP"
    rexx as400.rex FOLDER paper 1 stock.svg

After IBM i 7.2 "DDS for printer files" (given by Tom). CRTPRTF, CHGPRTF, OVRPRTF, and .prtf files with attach. A program writes a record; its DDS says where it stands and how it looks.

- Places: lines and positions, +n, SKIPB SKIPA SPACEB SPACEA at each level, indicators over several lines (A and O). A line above the present one, or past the end, is a new page.
  Without spacing it prints one over the other, as the manual warns. What is wider than the page is cut (FOLD(*NO)).
- Editing: the edit codes 1-4 A-D J-Q W Y Z, asterisk fill, floating sign, and edit words. Tested with table 6 (page 75) and figure 18 (page 77) of the manual. One line of that figure
  ('&' with '*' and '0' together, printed as **130,579) I could not read well enough in the picture; it is not tested. The user's edit codes 5 to 9 are refused.
- DATE TIME PAGNBR DFT MSGCON DLTEDT REF REFFLD HIGHLIGHT UNDERLINE. Font, colour, drawer and the like are accepted and do nothing. What needs an AFP printer (BARCODE, OVERLAY, LINE,
  GDF, POSITION ...) is refused by name.
- The spooled file goes to the file's OUTQ at the first record and stays open while its program is active with LR off. DSPSPLF shows the text; `paper` draws the pages, bold and underlined too.
- Overflow: OFLIND(*IN01 to *IN99), or 33-34 in RPG III. It goes on when a record reaches the overflow line, and the program puts it off.
- **How it is joined to the emulator.** The emulator has no printer files with DDS. It gets the record formats as those of a display file, and what the program writes comes back by the way
  that a display's records take (As400CallUnit~adapted, As400Stations). The program's source object is not changed, and nothing of the emulator is.
  So O-specifications that name such a record format are refused by the emulator; WRITE is the way.

## Text Extender

DB2 Text Extender, after IBM's manual SH12-6720-01. The search is the estate's `oorexx_text_extender`, used as it is; here are the library QDB2TX, its programs, and the way into SQL.

    CALL QDB2TX/TXICRT
    CALL QDB2TX/TXSTART
    CALL PGM(QDB2TX/DB2TX) PARM('ENABLE SERVER FOR DB2TEXT')
    CALL QDB2TX/TXSAMPLE
    RUNSQL SQL('SELECT SUBJECT FROM DB2TX.SAMPLE WHERE CONTAINS(COMMENTHANDLE, ''"mouse"'') = 1')

The last one finds the text that says "mice". For a table of your own: `PARM('ENABLE TEXT COLUMN LIB.TABLE COLUMN HANDLE NAME')`.

- Commands of DB2TX: ENABLE and DISABLE SERVER FOR DB2TEXT, ENABLE and DISABLE TEXT COLUMN, UPDATE INDEX, REORGANIZE INDEX, GET STATUS, GET INDEX STATUS, GET INDEX SETTINGS,
  GET TEXT INFO, GET TEXT CONFIGURATION, CHANGE INDEX SETTINGS, CHANGE TEXT CONFIGURATION, RESET INDEX STATUS, DELETE INDEX EVENTS. A CALL is one command; CONNECT and QUIT are refused.
- In SQL: CONTAINS, NO_OF_MATCHES, RANK, REFINE, and HIGHLIGHT (ours), also with DB2TX. before them. The search arguments are those of `oorexx_text_extender` (README there).
- **The handle** is a name and no column: as the first argument of a text function it stands for its text column, and the column itself works too. SELECT * does not show it.
- A changed row is answered from what it says now. UPDATE INDEX brings new texts into the word weights that RANK uses. So UPDATEFREQ is kept and shown, and nothing runs by it.
- Every table's index is its own: two libraries with the same names of file and column do not touch each other.
- The indexes are in memory. After a start the first search of a column reads all its texts, about 100 KB a second (measured by the author of the package).
- TXICRT, TXIDROP, TXSTART and TXSTOP come with *PUBLIC *EXCLUDE. The profiles QDESADM and QDESUSR are not there. To enable a column one needs *OBJMGT and *CHANGE to the table
  (the manual says *OBJALTER, which this platform does not have); to search, *READ.
- Refused by name: a common index (ENABLE TEXT TABLE), external files, NGRAM, FUNCTION, sections of documents, other languages than English, formats other than plain text.
- The message numbers ALC0067 to ALC0074 are ours.

## Hardware resources

WRKHDWRSC (*CMN *CRP *CSA *LWS *PRC *STG, option 7 for the detail), DSPHDWRSC, WRKDSKSTS. After a screen that Tom sent.

**Nothing is made up.** A resource is something that is there:

- *STG: the storage pools of the estate's Storage Fabric. Without anything from the host it is the disk under the system's folder, measured by the fabric's own probe when the screen is made.
  A host gives others: `system~hardware~storage(workspaceManager, .array~of("NODE1", "NODE2"))`; a pool that was never measured is "Not detected".
- *CMN lines, *LWS controllers and displays of this system; *PRC the CPU emulator and the interpreter with their versions; *CRP libcrypto; *CSA none.
- How safe a pool is and for what it may be used is shown when the host has said it, and not for the disk under the system (0.1-dev17 showed the defaults of the fabric there: do not use that version).
- Serial and part numbers stay blank. There are no type numbers of IBM, and no world wide port name: the Storage Fabric has none. How busy something is, is not measured.
- The path of the system's folder on the host is not shown to its users.
- RSCNAME of DSPHDWRSC is ours: option 7 needs a command.

**A program finds its files by the library list, not in its own library.** CALL SCRATCH/POSTORD posts the orders of the library that comes first on the list. ADDLIBLE does not help
when the live library is the current one, because the current library comes before the user part; CHGCURLIB or OVRDBF does. As on the machine, and tested here since a model posted live orders.

## Who comes in: service accounts and a directory

**The platform keeps no passwords.** It asks the host, and the host may ask a directory over LDAP (src/As400Directory.cls, over the estate's oorexx_ldap_identity).

    AS400_LDAP_URL=ldaps://ldap.example.org AS400_LDAP_USER='uid=&USER,ou=people,dc=example,dc=org' rexx as400.rex FOLDER serve

- Instead of _USER: _BASE and _FILTER look for the entry, as a service account with _BINDDN and _BINDFILE, a file with its secret. _CA names the trusted certificates, _STARTTLS=1 turns a plain connection to TLS.
- ldap:// without TLS is refused for every host but this one. The certificate and its name are always checked.
- An entry there is not enough: a user profile of that name has to be here, enabled, and not PASSWORD(*NONE). It is looked at first, so the password of somebody who cannot come in is not sent anywhere.
- An empty password is a no without asking, because directories say yes to an anonymous bind. Two entries of one name let nobody in.
- A directory that is away, slow (10 seconds) or refuses the service account is ALC0085 and goes to the operator; it does not count as a wrong password.
- Password fields take small letters and 28 characters; before 0.1-dev22 the sign on turned them into capitals. While one is checked the server does nothing else.

**A service account** is a user profile like others:

    CRTUSRPRF USRPRF(SVC) PASSWORD(*NONE) INLPGM(*NONE) INLMNU(*SIGNOFF) LMTCPB(*YES) USRCLS(*USER) SPCAUT(*NONE) JOBD(QGPL/SVCJOB)

- With QEMURLS V7R5M0 and later, which is how a new system is, the sign on screen says CPF1120 "The user does not exist, or the password is not correct." for both, since v0.1-dev80: who guesses learns nothing. Before V7R5M0 it is CPF1120 or CPF1107, as it was. That a profile is disabled (CPF1394) or has no password (CPF1118) is said as before.
- PASSWORD(*NONE): nobody signs on with it (CPF1118), at a display or by FTP. PASSWORD(*HOST), ours, is the default: the host checks it. Another value, and PWDEXPITV, are refused (ALC0083), and the value stands in no log, history or F9.
- SBMJOB USER(SVC) needs *USE to the profile. The account must be allowed to use the libraries of the list (ALC0086), or INLLIBL(*JOBD) CURLIB(*USRPRF) gives it its own. Who submitted the job hears that it is over. A disabled profile still runs batch jobs, as on the machine.
- USRCLS gives the special authorities when SPCAUT says nothing, as IBM's table for security level 30 and above. CHGUSRPRF changes everything that CRTUSRPRF sets.
- PRTUSRPRF lists profiles and says what is worth a look: *ALLOBJ, *SECADM or *SERVICE held at all times by anybody but QSECOFR, and profiles that *PUBLIC may use.
- LMTCPB(*YES) also counts for FTP RCMD here. That is how IBM's FTP server has done it since about V4R2; the well known gap is the remote command server and DDM, which are not here.

QUSER, QPGMR and QSYSOPR come here with PASSWORD(*HOST); IBM ships its own with *NONE. CHGUSRPRF changes it.

**A directory for each instance**, for tests: nobody shares a password with another system, and none is a real one.

    rexx as400.rex FOLDER serve 2323 2121 directory

FOLDER/directory/people gets a name and a random password for each profile that may sign on, readable by its owner only, and in plain text: it is for tests. They stay the same from run to run. The directory
(directory.rex, the server of oorexx_ldap_identity) runs as a process of its own at 127.0.0.1 with a certificate of its own, and ends with the server. A profile made while it runs gets its password at the next start.
It also ends by itself, within about a second, when the server is killed.

## A line in a switch

An Ethernet line can be plugged into the Cisco switch emulator (oorexx_cisco_switch v3.6.2, Tom Dyer / Muse) instead of the host's network. src/As400Wire.cls is the neighbour of its ADAPTER.md.

    rexx as400.rex FOLDER lab "CRTLINETH ETHLINE" "ADDTCPIFC '10.0.10.10' ETHLINE" "plug ETHLINE 1" "host PRINTER 10.0.10.20 2" "VRYCFG ETHLINE *LIN *ON" "PING '10.0.10.20'"

- `switch ...` is a line for the switch, `plug LINE PORT [copper fibre]`, `unplug LINE`, `host NAME ADDRESS PORT` a station to talk to; everything else is a command of the system. FOLDER/lab keeps the cables;
  the switch keeps what `switch write memory` saved. A host in ooRexx: system~network~plug("ETHLINE", switch~port(1)).
- VRYCFG *OFF drops the port of the switch. The other way round, a shutdown, a fault or a pulled cable makes the line and its interfaces RCYPND, the operator gets a message, and all goes on when the link is back.
- Frames have no VLAN tag; the port says which VLAN they are in. The address of the adapter is made of the names of system and line. An interface does not start when another station has its address.
- PING works over such a line, by a next hop too, and to this system itself. **Into the network of the host it does not** (ALC0088): that needs a right that the platform has not. ALC0088 is ours; IBM's messages of PING are others.
- Telnet and FTP work over it: `STRTCPSVR *TELNET` in the lab listens at the line, port 23, and `*FTP` at port 21, with data at 61001 to 65000. The TCP is Muse's (src/Tcp.cls of the switch): segments, sequence numbers, sending again.
  In the lab the system is at no address of the host. `password` shows the password of this run.
- `desk NAME ADDRESS PORT HOSTPORT TO TOPORT [GATEWAY]` is a station with a door: a real terminal that connects to 127.0.0.1:HOSTPORT comes to TO:TOPORT through the switch. `run` serves until Ctrl-C.
- An access list, another VLAN, a shutdown or a cut cable stops a session as it would there. After a short cut it goes on; after about 18 seconds without an answer it is lost.

## An IBM i from the cloud

One can order an IBM i in the emulated IBM Cloud (oorexx_cloud_emulator v1.2.0, Tom Dyer / Muse), and a system of this platform comes up. Nothing goes to IBM: there is no account, no price, no real machine and no image of IBM.
Put `src` of the cloud emulator into REXX_PATH; without it the lab says so and all else works.

    rexx as400.rex FOLDER lab
    switch configure terminal
    switch interface range Gi0/1-2
    switch switchport access vlan 1
    switch end
    edge 192.168.10.1 1
    ibmcloud pi workspace create ws1 --datacenter lon06 --group g1 --plan public
    ibmcloud pi subnet create net1 --cidr-block 10.3.1.0/24 --net-type private
    ibmcloud is security-group-create sg1 --vpc ws1
    ibmcloud is security-group-rule-add sg1 --protocol tcp --port 23 --remote 192.168.10.0/24
    ibmcloud pi instance create PROD-I --image AlchemyOS4 --subnets "net1 10.3.1.10 sg1"
    on PROD-I STRTCPSVR *TELNET
    ibmcloud pi instance console get PROD-I
    desk PC1 192.168.10.5 2 2323 10.3.1.10 23
    run

Then `tn5250 127.0.0.1:2323` is a terminal at the desk PC1, and what it sends goes through the switch, the edge and the security group.

- The new system has its line, its address and its default route. No server is started: `on INSTANCE COMMAND` is its console, as QSECOFR. Each instance is a system of its own, in FOLDER/lab/cloud, with a password of its own for each start.
- `ibmcloud pi`: workspace create, subnet create and list, image list and list-catalog, instance create, list, get, action (start stop immediate-shutdown soft-reboot hard-reboot) and console get, with the names and options of IBM's command line. `ibmcloud is` is the cloud emulator's.
- The cloud judges each packet. A security group knows its connections: when a rule goes, who is in stays. A deny of the network ACL cuts everybody. What is refused gets no answer; `seen` tells the last verdicts.
- FTP needs a rule for 61001-65000 as well as for 21; with 21 alone one can sign on, and a list never comes.
- Different from the real service: memory and processors are noted and have no effect; an instance is there at once; a subnet is a /24 inside 10.0.0.0/8; security groups are those of `ibmcloud is`; there is no QSECOFR/QSECOFR to change at the first sign on, because the platform keeps no passwords.
- The orders are in FOLDER/lab/orders and are given again at the next start. Servers that ran start again.

## SNMP

A network manager can ask the system with SNMP version 1 or 2c. The messages as bytes are oorexx_snmp_wire v0.1-dev1, which was in this package up to dev29;
src/As400Snmp.cls is the agent.

    ADDCOMSNMP COM('alchemy')
    ADDCOMSNMP COM('boss') INTNETADR('127.0.0.1') OBJACC(*WRITE)
    CHGSNMPA SYSCONTACT('Tom Dyer') SYSLOC('Paisley') TRPMGR(('127.0.0.1' '255.255.255.255' 'traps'))
    STRTCPSVR *SNMP

Then `snmpwalk -v2c -c alchemy 127.0.0.1:1161 .1`, or `rexx examples/network_manager.rex 127.0.0.1 1161 alchemy`, which lets the objects of oorexx_snmp look: `do line over router~interfaces`.

- `serve` has the agent ready at 127.0.0.1:1161 (the third PORT) and does not start it; in the lab and in the cloud it is at the line, port 161.
- Readable: system, interfaces, addresses, routes, TCP connections, the agent's own counters, and jobs by name (without their users). What is not known is absent, not 0: speeds, octets, processor load. sysObjectID is 0.0: there is no enterprise number.
- A community with *WRITE may set sysContact, sysLocation, snmpEnableAuthenTraps and ifAdminStatus. The last one is VRYCFG: a manager that varies off the line he came by gets no answer. Each change is told to the operator with the word "manager".
- Traps, of version 1, to each TRPMGR: coldStart, linkDown, linkUp, authenticationFailure (at most once a minute for each address). Nobody knows whether they arrive.
- **A community is a password that everybody on the way can read.** It stands in no job log and no F9; the three files in QUSRSYS are for those with all authority. The host allows the loopback only, as for Telnet.
- CFGTCPSNMP lists the communities. ALC0091 is ours.
- Different from IBM: there is no community `public` when the system is new, so the agent answers nobody at first; 2c is answered (IBM's agent has 1 and 3); version 3 with its users is not here; a trap manager is one machine (mask 255.255.255.255).
- An interface has its number as long as the agent runs. The table is at most a second old.
- Checked with Net-SNMP 5.9.4 on 28 December 2026: snmpget, snmpwalk (1 and 2c), snmpbulkwalk, snmpset, snmptrapd.

## Sources: members, an editor, compile and run

STRPDM opens a menu, WRKMBRPDM the source files or the members of one, STRSEU the editor. The commands have the names that people and programs know; the panels are our own.

- A member has a type (CLP CLLE RPG RPGLE PF LF DSPF PRTF SQL REXX TXT), a text and the time of its last change. Option 14 makes the object into the library of the source file, 16 runs it.
  ADDPFM CHGPFM RMVM RNMM CPYSRCF FNDSTRPDM do the same without a screen. `as400.rex source` takes the type from the end of the file's name.
- **The editor shows what stands in which columns**: the names of the fields of an RPG or DDS line stand over the lines. `P` before a line asks for its fields one by one and puts each into its columns;
  PH PF PD PC PO PA say which kind a new line is.
- Before a line: I D RP C M with a number, DD CC MM in pairs, A or B for where to. All of them are done, or none, and they stay where they are until the other end or the target is there.
- On its command line: FIND, CHANGE /x/y/ ALL, TOP, BOT, a line number, LEFT, RIGHT, UNDO, SAVE, COMPILE, CANCEL.
- F14 or COMPILE saves, makes the object, and brings the line that is wrong to the top.
- Leaving with changes asks once. When somebody else has changed the member meanwhile, the first SAVE is refused and says so.

EDTLIBL edits the library list and shows the whole order in which libraries are looked at. WRKOUTQ without a name lists the queues, WRKMSGQ the message queues. WRKACTJOB lists only active jobs, by subsystem, with
IBM's codes for what they wait for (DSPW DEQW MSGW HLD RUN) and the number of instructions that the CPU emulator counted; processor time is not measured and not shown. There is no *SBSD QINTER: jobs at a display are put under that name.

**A command that is not here says so.** Tom's lists of 28 December 2026 have 246 names that IBM's list of commands for IBM i 7.1 or MQ has too: 184 are here, 62 answer ALC0040 with the reason or what to use. CPD0030, "there is no
command", is for names that are in no such list, as ADDSNMPCMY (IBM: ADDCOMSNMP).

## REXX/400, since v0.1-dev71

    rexx as400.rex /tmp/sys run "CRTLIB MYLIB" "CRTSRCPF MYLIB/QREXSRC"
    rexx as400.rex /tmp/sys source examples/REXX/PAYLIST.rexx MYLIB/QREXSRC
    rexx as400.rex /tmp/sys run "STRREXPRC SRCMBR(PAYLIST) SRCFILE(MYLIB/QREXSRC) PARM('100')"

STRREXPRC runs a member of a source file; nothing is compiled. Tom Dyer's design: ooRexx itself is the interpreter, its Security Manager is the lock, and the host environments are added commands (src/As400Rexx.cls).

| Here | How |
|---|---|
| SRCMBR SRCFILE PARM CMDENV | IBM's parameters. SRCFILE is QREXSRC in the library list when it is not given; a member of QREXSRC has the type REXX; option 16 of WRKMBRPDM runs it |
| `ADDRESS '*COMMAND'` | a CL command. RC is 0, or the identifier of the message (CPF9801): ERROR. A command that is none, or is written wrongly, is CPF0001: FAILURE |
| `&NAME` in a command | the variable NAME of the procedure, in and, for RTNVAR and the like, out: `'RTVSYSVAL SYSVAL(QDATE) RTNVAR(&D)'` |
| `ADDRESS '*EXECSQL'` | PREPARE, DECLARE CURSOR, OPEN, FETCH, CLOSE, EXECUTE, EXECUTE IMMEDIATE, DESCRIBE, COMMIT, ROLLBACK, and statements without host variables. SQLCODE, SQLSTATE, SQLERRMC, SQLERRD.n, SQLWARN.n; RC 0, 10 for a warning (also SQLCODE 100), -10 for an error, as IBM's book says |
| PULL at a display | the procedure waits for the line; F3 ends it. `TRACE ?R` steps through it |
| PULL and SAY without a person | the input is at its end; a batch job prints |
| OVRDBF FILE(STDIN), (STDOUT), (STDERR) | a file of character fields, record by record; OVRPRTF a printer file |
| another member of the same source file | a function or a CALL, as an external routine |
| the data queue (PUSH QUEUE PULL) | belongs to the job: the next procedure finds what is left |
| EXIT n | not 0: CPF7CFF with the code. An error that nobody takes: CPF7CFD with the line. No such member: CPF7CF2 |

- **Nothing of the host can be reached.** The source is read first: objects (`~`, `.name`), directives, and the instructions that only ooRexx has are refused, and a function that REXX/400 has not is not found. The text of an INTERPRET is read in the same way when it runs. Every command, external call and stream then comes to the Security Manager. The Security Manager alone would not do: measured on ooRexx 5.3, `.stream~new` and `DIRECTORY()` pass it by.
- The rights are those of the user: for the source file, for each command and each statement.
- A loop without an end is stopped after `callSteps` turns (5,000,000), ALC0003.

Limits:
- **Characters are ASCII inside a procedure.** C2X('A') is 41 and not C1, and small letters sort behind large ones.
- *CPICOMM, EXITPGM, a program of one's own as CMDENV, SETMSGRC, ADDREXBUF and RMVREXBUF, and CALL 'QREXX' are not there. FETCH goes forward only.
- PULL in a procedure that a program started: nobody is asked, the input is at its end.
- PARSE VERSION says what runs: ooRexx. Nothing was compared with a real IBM i; the rules are from IBM's REXX/400 Programmer's Guide and Embedded SQL programming.

Check: `rexx tests/test_rexx.rex` (135 checks).

## HTTP server and web console, since v0.1-dev72

    rexx as400.rex /tmp/sys serve                      # prints the password of this run
    STRTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN)            at a terminal; then http://127.0.0.1:2001 in a browser
    STRTCPSVR SERVER(*HTTP) HTTPSVR(SHOP)              an instance of one's own

**The console** at port 2001 has /Navigator (jobs and their logs, output as text and as paper, messages and replies, libraries, users, stream files, the job schedule, network, SQL, a command line) and /HTTPAdmin (HTTP servers: create, start, stop, configuration). Whoever signs on gets a job, QPADMIN in the subsystem QHTTPSVR, and each page is made with the authority of that job. No script runs in its pages. A session ends after 30 minutes without a request.

**An instance** is a member of QUSRSYS/QATMHINSTC (`-apache -d /www/shop -f conf/httpd.conf`), its configuration a stream file with Apache's directives. The console makes both, with a first page. APACHEDFT is there from the beginning; it wants port 80, which the host gives to root only.

| Directive | Here |
|---|---|
| Listen DocumentRoot DirectoryIndex Alias ScriptAlias AddType SetEnv Timeout ServerUserID | as Apache has them; one Listen |
| `<Directory /path>` with Require, Order/Allow/Deny, Options Indexes | the longer path counts. Without a word that opens it, nothing is open |
| AuthType Basic, AuthName, PasswdFile %%SYSTEM%%, Require user, Require valid-user | the user profiles of the system |
| UserID %%CLIENT%% or a profile | whose authority counts; else QTMHHTTP for files and QTMHHTP1 for programs |
| CGIConvMode | %%EBCDIC/MIXED%% (as shipped), EBCDIC, MIXED and BINARY |
| CustomLog ErrorLog | stream files; why a page failed stands in the error log and not in the page |
| LoadModule, KeepAlive, MaxCGIJobs, LogFormat and the like | taken, without effect |
| anything else | the server does not start, and says which line: nobody is to believe in a protection that is not there |

**Programs make pages** (CGI). `ScriptAlias /cgi-bin/ /QSYS.LIB/WEB.LIB/` makes /cgi-bin/STOCKWEB.PGM a program, `ScriptAlias /rexx/ /QSYS.LIB/WEB.LIB/QREXSRC.FILE/` makes /rexx/HELLO.MBR a REXX procedure. Each request has a job of its own.

- ILE RPG: the procedures QtmhGetEnv, QtmhRdStin and QtmhWrStout with EXTPROC and POINTER VALUE (examples/WEB/STOCKWEB.rpgle). The CPU emulator takes %ADDR of a character field only, so a length that comes back is CHAR(4).
- QtmhCvtDb makes a record of a form, with the fields of a database file and IBM's response codes 0 to -6 (examples/WEB/ORDERWEB.rpgle; since v0.1-dev75). Of two values with one name the first counts, which is ours. In the mode EBCDIC a letter outside of ASCII is taken wrongly, because its %XX cannot be told from one of EBCDIC: take %%MIXED/MIXED%%.
- QzhbCgiParse (since v0.1-dev76): -keywords, -form, -value, -read, -init, -POST, -sep, -prefix, -count, -N, and -again with the format CGII0200; not -Fsccsid and -Netccsid. In the format CGII0100 -form gives `FORM_name=value`, one a line: IBM's page does not say how it looks, this is ours.
- **Scripts and programs in PASE** (since v0.1-dev76): a ScriptAlias to a directory that is not under /QSYS.LIB, `ScriptAlias /pase/ /www/shop/cgi/`. The file needs read and execute for QTMHHTP1, or for the profile that UserID names (chmod 755). What it writes is the page, as it is; its errors go to the error log. Values of a request are variables of the shell and never part of a command, but a script that gives them to `eval` or leaves the quotes out undoes that. Korn shell scripts, and ELF programs for Power as the section on PASE has them.
- REXX: SAY writes, PARSE LINEIN reads the form, `getenv('QUERY_STRING')` the environment. GETENV is ours: no document was found that says how REXX/400 reads it.
- In the mode EBCDIC a %41 of the browser comes to an RPG program as %C1, as IBM describes it. REXX gets it as it was sent, because its characters are ASCII here.
- The headers Authorization and Proxy are not given to programs.

Limits:
- **Nothing is encrypted.** From another machine come through ssh or a proxy with TLS. The servers listen at the loopback unless the host allows more.
- One thread: a program that computes keeps the other readers waiting. A program that waits for a person or a data queue is ended.
- A request has 16 KB of headers and 1 MB of body; no chunked requests, no ranges, no HTTP/2, no .htaccess, `<Location>`, rewriting or proxy.
- Persistent CGI, FastCGI (and so PHP), Net.Data and server-side includes are not there. Ports 2002 and 2003, and Navigator's own look, are not imitated.
- Nothing was compared with a real IBM i; directives, APIs and messages are from IBM's documentation. The HTP messages have IBM's prefix, and their texts are ours.

Check: `rexx tests/test_http.rex` (220 checks).

## Web services and a 5250 in the browser, since v0.1-dev73

**A program or an SQL statement as a web service**, with JSON, after the idea of IBM's Integrated Web Services. The console deploys one at /HTTPAdmin, Web services; it is a text file, `/www/SHOP/webservices/services/price.service`, and the server has it at /web/services/price:

    GET /{item}                          GET, POST, PUT or DELETE, and a path; {item} is a value
      PROGRAM WEB/PRICE                  or SQL SELECT ... with ? for the values, or ROW SELECT ... for one row (none: 404)
      INPUT ITEM QTY                     from the path, the query or the JSON that was sent; without the line what the path has
      OUTPUT PRICE TEXT                  without the line every parameter that is no input
      STATUS RC                          the parameter with the status of HTTP

    curl http://127.0.0.1:8080/web/services/price/HAMMER?qty=3        {"price":4.50,"text":"You want HAMMER"}

- The program says itself which parameters it has: CHAR, packed, zoned and integer, of ILE and OPM programs and of PL/I. An array (DIM) is a list in JSON, since v0.1-dev75: what is not sent is blank or 0. A data structure is refused when the service is deployed; the RPG compiler here has no LIKEDS for a parameter.
- A value that does not fit is 400 with the reason. Why a program failed stands in the error log; the caller gets 500, or 403 without authority. Each request has a job of its own, under QTMHHTP1 or whoever `UserID` names.
- A body is taken as application/json only. In SQL a value is a parameter and never part of the statement; `INPUT QTY:NUMBER` makes it a number.
- `<Directory /www/SHOP/webservices/services>` says who may come, with the directives above. The console opens it to everyone, and says so.
- The file is ours. IBM keeps PCML and property files, which are not read: the program itself says what its parameters are. No XML, SOAP, or service programs.
- `GET /web/services/price?openapi` gives the description of the service as OpenAPI 3.0, to whoever may call it. What an SQL statement gives is not described there.

**A 5250 in the browser**: http://127.0.0.1:2001/5250, with the screens that Telnet has. It has its own sign on, a device QPADEVnnnn and an interactive job; 20 at most, and one without a turn for an hour is ended (before the sign on five minutes). Enter, F1 to F12, Shift for F13 to F24 and the page keys work; without a script the buttons do. While a program waits for a data queue the page looks again every two seconds. Limits: 24 by 80, the characters from blank to ~, no pictures; colours are not those of a 5250. Five wrong passwords shut the address out for a minute, together with those of the console.

Corrected with it: a CHAR parameter of more than 29 bytes that came back from an emulated program to a PL/I caller failed (93.936). COALESCE, NULLIF, CASE, ROUND and the like have the type of their values in a result now; they were VARCHAR.

Check: `rexx tests/test_rest.rex` (147 checks).

## Job schedule, Qshell, and which release this is, since v0.1-dev74

**The job schedule** (QUSRSYS/QDFTJOBSCD, *JOBSCD). `ADDJOBSCDE JOB(NIGHT) CMD(CALL SHOP/CLOSE) FRQ(*WEEKLY) SCDDAY(*ALL) SCDTIME(230000)`, and CHG, HLD, RLS, RMV and WRKJOBSCDE; SQL: QSYS2.SCHEDULED_JOB_INFO.

- FRQ(*ONCE *WEEKLY *MONTHLY), SCDDATE (a date, *CURRENT, *MONTHSTR, *MONTHEND) or SCDDAY, RELDAYMON(1 to 5, *LAST), OMITDATE, SAVE, RCYACN(*SBMRLS *SBMHLD *NOSBM) for a time that passed while the system was down: one job, however many times passed. A month without the 31st is left out. Dates are in the format of QDATFMT, or eight digits with the year first.
- The system looks at the schedule at each turn: with `serve` every second, in a shell at its next command. Nothing runs while nobody runs the platform.
- A job is submitted with the authority that the maker of the entry has then. *JOBCTL holds, releases and removes entries of others; what they do, and as whom, only the maker changes, or who has *ALLOBJ. An entry that could not be submitted is told to QSYSOPR (ALC0114, ours).
- SBMJOB has SCDDATE, SCDTIME, JOBD and CPYENVVAR. A job that waits in a queue is gone after a power down, as all submitted jobs here; an entry of the schedule is not.
- Not there: FRQ(*YEARLY), MSGQ other than *USRPRF, USER(*JOBD), option 10 of WRKJOBSCDE. ADDJOBSCDE refuses a date and time that have passed; what IBM i does there was not found.

**Qshell.** `STRQSH` (or `QSH`) is a terminal that keeps its state beside that of QP2TERM; `QSH CMD('...')` runs a line and ends with QSH0005 and the exit status. ADDENVVAR, CHGENVVAR, RMVENVVAR and WRKENVVAR are for the variables of a job, which Qshell and PASE get.

| Variable | Meaning, as IBM has it |
|---|---|
| QIBM_QSH_CMD_OUTPUT | STDOUT, NONE, FILE=path, FILEAPPEND=path |
| QIBM_QSH_CMD_ESCAPE_MSG | Y: an exit status above 0 is an escape message, for MONMSG QSH0005 |

- `db2 "SELECT ..."`, `db2 -f file [library]`, or statements from a pipe; -t ends them at a semicolon, -d at !, -T at a character; -v shows the statement, -S leaves the blanks out. In a file: `--`, `!shell`, `@CL command`, `echo`, `exit`, `quit`, and a backslash at the end of a line.
- `Rfile -r | -w [-ablqQs] [-c CL] [-C CL] file ...` (since v0.1-dev75): members of source files, and physical files with character and zoned fields, as lines. Save files and devices are refused. *FIRST and *LAST go by the name of a member here, not by when it was added.
- `datarea -r | -w [-l] [-s first-last] data-area [data ...]` and `dataq -c | -r | -w [-lp] [-n number] [-t seconds] queue [data ...]` (since v0.1-dev76), after IBM's "iSeries: Qshell" of V5R4. A path is /QSYS.LIB/SHOP.LIB/AREA.DTAARA; with -l a name for the library list. **dataq -r does not wait here**: when the queue is empty it ends with status 1, with -t or without. A queue with keys is refused.
- `sysval [-p] systemValue ...`, `sysval -n SYSNAME`, and `catsplf -j number/user/name | -p pid [-aen] [splfname splfnum]` (since v0.1-dev78), after the same book. pid is the number of the job, as getjobid says it; the number of a spooled file is that of its output queue here. Another user's output needs *SPLCTL. `logger [-is] [-f file] [-t tag] [message ...]` (since v0.1-dev79) writes to QHST; the form `tag[job]: text` is ours. Not there: setccsid (every stream file is UTF-8), attr, ipcs.
- `gencat [-m mode] catfile msgfile ...` and `dspmsg [-n] [-s set] catalog msgid [default [arguments ...]]` (since v0.1-dev80). Sources have $set, $delset, $quote, comments, a backslash at the end of a line, and \n \t \v \b \r \f \\ \041: this is the syntax of X/Open as we know it; IBM's book of V5R4 does not have it. A relative name is looked for in the directory and then in NLSPATH (%N only). The catalog is a text of ours and not IBM's format. A source with an error changes nothing.
- `system "CL command"`, `liblist [-acdfl]`, `getjobid`.
- **It is the shell of PASE under another name**: IBM's qsh is a program of its own with utilities that are not here (setccsid, ajar ...). `db2` does not ask for statements at a terminal, widths are those of the data, its exit status 1 is ours, and there is no remote database. QSH0006 and QSH0007 are not there. LEVEL(*SYS) is for jobs that begin later, needs *JOBCTL, and outlives a power down (since v0.1-dev75). Nothing was compared with a real IBM i.

**Which release?** The system value QEMURLS, ours: V5R4M0 to V7R6M0, V7R6M0 when nothing is said. `CHGSYSVAL QEMURLS V7R3M0` changes what programs find in QGPL/QSS1MRI and QUSRSYS/QSS1MRI, `uname -v -r`, SYSIBMADM.ENV_SYS_INFO and WRKSYSSTS. **It takes no function away**: what is newer than that release works all the same. The host servers go on telling the JDBC driver V7R1M0, because they answer in the way of that release.

Check: `rexx tests/test_schedule.rex` (138 checks), `rexx tests/test_qsh.rex` (195 checks).

## The history log, since v0.1-dev79

QHST says what happened to the system, and is there after a power down and after a loss of power: the file QHST.log in the root folder, one message a line.

- **In it**: the begin and end of a job (CPF1124, CPF1164), a changed system value (CPF1806), an abnormal end (CPI091D), what the network, the cluster, CICS and a web server without an error log say, and what anybody sends: `SNDMSG 'text' TOMSGQ(QSYS/QHST)`, `logger` in Qshell. What a job says to itself is in its job log, and no longer in DSPLOG.
- `DSPLOG PERIOD((0800 *CURRENT) (*AVAIL *END)) JOB(NUMBER/USER/NAME*) MSGID(CPF1100) MSGIDSLT(*OMIT) OUTPUT(*PRINT)`: today is the rule. CPF1100 stands for all CPF11nn, CPF0000 for all CPF.
- SQL: `TABLE(QSYS2.HISTORY_LOG_INFO('2027-01-01-08.00.00', CURRENT TIMESTAMP))`, or START_TIME => CURRENT TIMESTAMP - 2 HOURS; without them since yesterday. No syslog columns, and it does not wait (EOF_DELAY).
- **Who was not let in**, since v0.1-dev80: CPF2234 with the user and the device of a 5250, CPF1107 from a server. **A name that is no user of this system is not written**, because people type a password where the user belongs. v0.1-dev79 wrote the names that servers were given; whoever ran it with a server open should look at QHST.log and remove such lines. QSYSOPR still gets the name.
- **Anybody may read it now**, as on IBM i; DSPLOG needed *ALLOBJ before. `GRTOBJAUT QSYS/DSPLOG *CMD *PUBLIC *EXCLUDE` shuts the command, and not the SQL service.
- 10,000 messages are kept; IBM i has log versions as files, and they are not here. The start and end of each request to a web server is not in it. The words of CPF1124 and CPF1164 are ours, and so is the absence of the processor time.

Check: `rexx tests/test_history.rex` (90 checks).

## User spaces, and data queues out of programs

A program calls these like any other program; for a person at the command line they are refused (ALC0080), but QSNDDTAQ and QCLRDTAQ work there too.

| Program | What it does |
|---|---|
| QUSCRTUS QUSCHGUS QUSRTVUS QUSDLTUS | a user space (*USRSPC): create, change, retrieve, delete. Up to 16,773,120 bytes |
| QUSLOBJ | the list of objects into a user space, OBJL0100 and OBJL0200 |
| QSNDDTAQ QRCVDTAQ QCLRDTAQ | send to, receive from, clear a data queue; by key too, with EQ GT LT NE GE LE |
| QMHQRDQD QMHRDQM | since v0.1-dev79: the description of a data queue (RDQD0100), and its messages, which stay in it (RDQM0100, RDQM0200; RDQS0100 first, last, all, reverse; RDQS0200 by key) |
| QWCRDTAA | a data area, or a part of it, into a variable, with its type, library, length and decimal positions; *LDA too (since v0.1-dev77) |

- For people: DSPOBJD, WRKOBJ, DLTUSRSPC, DMPOBJ of a user space. Spaces are saved, restored and kept over a power down.
- The error code parameter works as documented: with bytes provided 0 or without it the program gets an escape message, else the message id stands in the structure.
- **A program that waits at a data queue really waits.** The job sleeps, others go on, and the entry wakes it: another job at its terminal, or a batch job. `system~turn` wakes those whose time is over;
  the servers call it by themselves. WRKUSRJOB shows "waits: *DTAQ name", WRKACTJOB DEQW. ENDJOB and System Request 2 end the wait.
- With `run` there is nobody at another terminal. A wait without an end that no other job here could end is ALC0078, and AS400_SECONDS (ALC0003) counts waiting too.
- **All documented parameters since v0.1-dev77**, after IBM's pages. QRCVDTAQ: remove message (*NO leaves the entry where it is), size of the data receiver (the data is cut, the length says how long it was), error code. QCLRDTAQ: with order, key length and key it removes only the entries that fit; error code. QSNDDTAQ: the asynchronous request is taken and changes nothing, for a queue of this system; data from a journal entry is refused (ALC0079).
- **The sender**: CRTDTAQ SENDERID(*YES) keeps with each entry the job and the current user that sent it. QRCVDTAQ gives them as the 44 bytes of sender information, and DATA_QUEUE_ENTRIES as columns. An entry from before v0.1-dev77 has none.
- **Changed in v0.1-dev77**: to receive from or clear a queue needs *OBJOPR and *READ, as IBM says, and no longer *CHANGE. The messages are IBM's now: CPF9501 (the queue needs a key), CPF9502 (it has none), CPF9504 (order), CPF9506 (key length), CPF9508, CPF9514, CPF9515. Before, the first and the third were CPF9506. A program that monitors them must be changed.
- **QMHRDQM** is after IBM's page of 7.3. At most 4,096 bytes come back: what does not fit is counted in the header. The sender is not put into the text of a message. **QMHQRDQD**: IBM's page could not be read; the message length, the key length and the two numbers of entries stand where public programs read them, the other fields where we know them from the include files. Compare that before you rely on it.
- examples/QUEUES: ECHO is a batch job that answers, ASKS asks it.

Limits, all of them said by a message and not passed over (ALC0079): one call hands over at most 4,096 bytes of data and 256 of a key, because the emulator's parameters end there; a longer space is read
in pieces. **QUSPTRUS is not there**: a pointer into a space of this machine cannot be handed to a program. QUSLOBJ does not extend a space that is too small: CPF3CAA.
Offsets of the header are IBM's documented ones. What the header section itself holds is our reading. Nothing was compared with a real IBM i.

## The System/36 environment

    rexx as400.rex /tmp/sys attach examples/S36/LISTCUST.rpg QGPL
    rexx as400.rex /tmp/sys run "CRTSRCPF QS36PRC"
    rexx as400.rex /tmp/sys source examples/S36/DAILY.ocl QGPL/QS36PRC
    rexx as400.rex /tmp/sys run "STRS36" "CRTPF FILE(QS36F/CUSTMAST) RCDLEN(32)" "RUNSQL SQL('INSERT INTO QS36F/CUSTMAST VALUES (''ASMITH 00010'')')" "DAILY" "DSPSPLF 1"

STRS36 starts it for the job, and then a procedure is called by its name and OCL can be typed line by line; ENDS36 ends it. STRS36PRC runs one procedure without that, also in SBMJOB.
Nobody meets it who does not ask: the libraries #LIBRARY and QS36F are made at the first use. It is no second machine and no emulator of one (src/As400S36.cls):

| System/36 | Here |
|---|---|
| a procedure | a member of QS36PRC in the current library, #LIBRARY or the library list |
| `// FILE NAME-A,LABEL-B` | an override of A for one step, and a lock as DISP says; without DISP nobody else has the file |
| `// LOAD` and `// RUN` | a CALL. The step begins anew, and no program of it stays active |
| `// LOCAL`, `?L'1,8'?` | the first 512 characters of *LDA |
| `// SWITCH`, `IF SWITCH1-1` | eight switches of the job. That is not the *LDA |
| a CL command in a procedure | that command. When it fails the procedure ends |

- **Files are looked for in the files library only** (QS36F, `?FLIB?`), and not on the library list, until `// FILELIB LIBL-YES` says so: that is IBM's default.
- **What is not modelled stops the procedure**, with the member, the line and the statement in the message; ALC0360 names it. Nothing is passed over, because a FILE statement that does not count could post to
  the wrong file. ALC0361 is a statement that is wrong, ALC0362 no such procedure or program, ALC0363 a file, ALC0364 a value that somebody would have to be asked for, ALC0365 `// CANCEL`, ALC0366 not at
  this place, ALC0367 a program that does not go with its FILE statement, ALC0368 a loop.
- Before a step runs, the F lines of its RPG program are looked at. A disk file without a FILE statement is refused. So is a program that writes from the beginning of a file that has records:
  on the System/36 only DISP-OLD let it write them over, and here it would write behind them.
- A program that waits at its screen, at a data queue, or for the operator holds the procedure behind its RUN. Ended from outside, it takes the procedure with it.
- Modelled: `?n? ?n'v'? ?nT'v'? ?nF'v'? ?Cn? ?C'v'? ?CD? ?CLIB? ?SLIB? ?FLIB? ?SFLIB? ?DATE? ?DATEFMT? ?TIME? ?USER? ?PROC? ?L'p,n'? ?F'A,name'?`; IF IFT IFF ELSE with `=`, `/`, `>`, SWITCH, DATAF1, PROC, SOURCE,
  LOAD, SUBR, JOBQ, EVOKED, FILELIBL; `*` EVALUATE GOTO TAG RETURN CANCEL RESET INCLUDE LOAD FILE RUN RUN400 LOCAL SWITCH LIBRARY FILELIB.
- **Not there, and refused by name**: DISP-OLD and DISP-NEW, job and scratch files, files with several dates, PRINTER, PROMPT, WORKSTN, MEMBER, JOBQ, EVOKE, PAUSE, `?WS?`, `?MSGID?`, `?R?` without a value, MRT programs,
  the procedures and utility programs that IBM supplied ($MAINT, $COPY, #GSORT), screens in S and D specifications, COBOL, assembler.
- **RPG II as such has no compiler.** A program goes to the CPU emulator as RPG III; the cycle, flat files and record types are there. U1 to U8 and the *LDA as a data structure are refused by the emulator, so
  only OCL and CL see them. Every record type needs the name of its file in the I line: the emulator refuses a blank there, which System/36 sources often have. A record is one field of characters: packed and binary fields in a flat file are refused by the database, not changed.
- Ours, where the books leave it open: CURLIB of STRS36PRC counts for that procedure; a comment line between IF and ELSE does not part them; a value that comes in is not looked through for further `?`.
- Rules and examples: IBM, System/36 Environment Reference SC41-4731-00 and Programming SC41-4730-00. tests/test_s36.rex names the page where the result is the book's. Nothing was compared with a real machine.

## Authority

Rights are sets: *OBJOPR *OBJMGT *OBJEXIST *READ *ADD *UPD *DLT *EXECUTE. The check: *ALLOBJ, owner, own entry,
authorization list; the same for the group; *PUBLIC; the first found counts, *EXCLUDE too. Then the owners of adopting
programs are added, without their group and without *PUBLIC. LMTCPB(*YES) counts at the command line only. There are no
passwords here: the host says who somebody is, or gives the session an authenticator with check(user, password). QSECOFR, QPGMR, QSYSOPR and QUSER are
profiles like any others; QDFTOWN only owns.

## Modules: CRTRPGMOD and CRTPGM

    CRTRPGMOD FLYLO/FLUTIL SRCFILE(FLYLO/QRPGLESRC)
    CRTPGM FLYLO/FLMENU MODULE(FLYLO/FLMENU FLYLO/FLUTIL)

A *MODULE is a checked source (src/As400Modules.cls). The CPU emulator takes one source, so CRTPGM puts the exported procedures of the other modules behind the module with the program entry and compiles that. DSPMOD shows what a module
exports and imports, DLTMOD deletes it; a program does not need its modules afterwards.

- Only RPG IV that begins with **FREE. Names of procedures are compared letter by letter, as the binder does: EXTPROC('twice') does not find TWICE.
- Refused, because joining would change what it means: storage outside of procedures in a module that is not the entry module, two procedures of one name, a program prototype in another module than the entry module.
- DFTACTGRP and ACTGRP belong to CRTPGM or CRTBNDRPG: RNF1324. A symbol that nobody exports: CPD5D02. Of the C runtime library only open, read, write, lseek and close are here. Service programs, binding directories, UPDPGM and modules of CL are not modelled.

**One session, one set of files** (since dev45): a CL command inside of PASE (`system`) finds the stream files and members that the shell has written so far, the shell finds what the command made, and batch jobs that it
submitted get their turn. From dev42 to dev44 both saw the changes of the other only when the session was over. CPYFRMSTMF and CPYTOSTMF take STMFCCSID(1208), which is what is always done here.

## Against a real IBM i

`tests/pub400` holds seven small programs of ours, 22 wrong commands and one script. The script runs in PASE of a real machine (PUB400.COM, a free IBM i) and in PASE here, unchanged. `TODO.md` is the list for who runs it.
`tests/test_pub400.rex` runs it here (24 checks). **Until the answers of the real machine are in, nothing of this platform was compared with one.** Where the two differ, the real machine is right.

## Job streams: a deck of cards

`SBMDBJOB FILE(LIB/FILE) MBR(MEMBER)` reads a member of a source file and submits the jobs in it. Asked for by the lane screen-designer, whose button Punch writes such decks. `src/As400JobStream.cls`.

    //BCHJOB JOB(WAGES4) CURLIB(SHOP)
    //DATA FILETYPE(*SRC)
    ...the source...
    //
    CRTCBLPGM PGM(WTAX4) SRCFILE(QINLINE)
    CALL PGM(WTAX4)
    //ENDBCHJOB

The rules are those of IBM's CL reference (SBMDBJOB: V5R2 volume 21; BCHJOB: 7.2; DATA: 7.3) and of "Spooled files". Nothing was compared with a machine.

- **The job** is a batch job like that of SBMJOB, with its own log (QPJOBLOG) and spooled files, under the user who submits. **Its libraries do not come from the submitter**: CURLIB is that of the user profile (here QGPL) and
  INLLIBL that of the job description (QGPL/QBATCH), so a deck names them on //BCHJOB. Parameters: JOB JOBD JOBQ JOBPTY CURLIB INLLIBL HOLD ENDSEV INQMSGRPY SYNTAX. JOBQ(*RDR), the default, is the queue of SBMDBJOB, QBATCH.
- **An escape message ends the job**: it has severity 40, and ENDSEV is 30. The log says how many commands were not done. ENDSEV(50) goes on.
- **Inline files** are found before the library list and are gone with the job. `//DATA FILE(NAME)` can be read again and again; without a name the file is QINLINE and is there once, the next one after it.
  *SRC is a source file, and any name of a member finds it; *DATA, the default, is a file of one field, 80 characters or as long as the longest line. OVRDBF TOFILE(QINLINE) works.
- **The end of the data**: any line with // in places 1 and 2, or the characters of ENDCHAR; with ENDCHAR reader commands are data. A line //BCHJOB that ends data is read as what it is.
- A command goes on in the next line after + or -. Remarks are left out. A new //BCHJOB, //ENDINP and the end of the member end a job as //ENDBCHJOB does.
- A job with a fault is not submitted, a message names its line, and the other jobs go on.
- Ours: one command uses one unnamed file. On the machine each opening takes the next, so a program that opens QINLINE twice would get two; here it reads the same one.
- `STRDBRDR FILE(LIB/FILE) MBR(MEMBER) RDR(NAME) MSGQ(QUEUE)` does the same in a job of its own, with the user who starts it (V5R2, volume 20). What the reader has to say goes to MSGQ, QSYSOPR if none is named; the command itself only says that
  the reader is started. The reader is done at once here, so HLDRDR, RLSRDR and ENDRDR have nothing to do and are not there.
- Not here: diskette and network jobs, IGCDTA, OUTQ, LOG, MSGQ and the other parameters of BCHJOB: refused by name.
- Checked by `tests/test_jobstream.rex`, 40 checks. The deck of oorexx_screen_designer v0.1-dev14 (a payroll in COBOL with a subprogram) went in unchanged and printed the right four lines.

## COBOL/400

Code of this part: Claude (Fable 5.2). It needs oorexx_asm_machine v0.1-dev49 or later, which has `IbmCobol.cls`; with an older one CRTCBLPGM answers that the chip `ibm-cobol` is not known.

`CRTCBLPGM PGM(X)` compiles the member X of QLBLSRC (SRCFILE and SRCMBR name another). CRTBNDCBL is the same compiler with QCBLLESRC: the rules of ILE COBOL that differ are not modelled. The emulator translates COBOL to Machine Interface instructions, as it does CL and RPG;
its README says which statements are modelled and which are refused. `DSPOBJD` shows the attribute CBL. `CRTCICSCBL` is the same command by IBM's name for programs of CICS.

What the platform adds:

- **Files.** `SELECT F ASSIGN TO DATABASE-ACCT` names the physical or logical file ACCT of the library list. `COPY DDS-ALL-FORMATS OF ACCT.` under a level 01 gives the fields of its record,
  as the emulator has it. OPEN INPUT reads; I-O and OUTPUT also write, under the locks and the commitment control of the job. A file error that no clause and no FILE STATUS takes is escape CPF9898.
- **COPY.** `COPY MEMBER.` takes the member from QLBLSRC of the library list, `COPY MEMBER OF FILE.` from that source file. REPLACING is refused.
- **The run unit.** A CALL by command begins with the storage as the program was made (VALUE clauses). A program that another program calls keeps its storage while the job lasts: CANCEL is not modelled.
- **CICS.** `EXEC CICS ... END-EXEC` with the commands of the table above. Arguments are data items, literals and numbers; the length of an area is the length of its item, so LENGTH is not needed.
  The EIB fields are items of the program without a declaration (EIBCALEN, EIBAID, EIBRESP, EIBTRNID ...). `DFHCOMMAREA` in the LINKAGE SECTION is the communication area;
  USING is added. `DFHRESP(NOTFND)`, `DFHENTER`, `DFHPF3`, `DFHCLEAR` and the attribute bytes of DFHBMSCA (`DFHBMBRY`, `DFHBMPRO` ...) are replaced by their values, so `COPY DFHAID.` and `COPY DFHBMSCA.` are taken out.
  `CRTCICSMAP` with LANG=COBOL writes the symbolic map to QLBLSRC as IBM makes it (since v0.1-dev56): `01 <map>I` with, per field,
  `nameL` (length), `nameF` and `nameA` (flag and attribute, one byte) and `nameI` (the data); and `01 <map>O REDEFINES <map>I` with
  `nameO` for the same data. `FROM(<map>O)` and `FROM(<map>I)` both work. Until v0.1-dev55 it was one record, `<map>I`, with both names,
  because the COBOL here had no REDEFINES on level 01; oorexx_asm_machine has it from v0.1-dev67 (asked for by the screen designer,
  REQ-00017133, for programs that come from MVS). A symbolic map made before must be made again: CRTCICSMAP once more.
  Each task begins with the storage as the program was made. LINK names its program in quotes.

Not here: ILE COBOL (CRTBNDCBL, CRTCBLMOD), the COBOL of the System/36 (CRTS36CBL), display files and printer files in COBOL (use DISPLAY, or CICS maps), SORT and MERGE, the Report Writer, EXEC SQL, HANDLE CONDITION with paragraph names.
No program was compared with IBM's compiler: the rules come from IBM's COBOL/400 reference.

**What was compared (29 December 2026).** 191 cases of the emulator's own test went through GnuCOBOL 3.1.2 with `-std=ibm`: 144 give the same, 18 are refused by both, 17 only by ours (what is not modelled), 1 only by GnuCOBOL, 11 differ.
Ten of the 11 are how DISPLAY writes a signed, packed or binary number, EBCDIC against ASCII, and division by zero without ON SIZE ERROR (here MCH1211). One was a value: `COMPUTE Q = (B + 2) * 4 - 10 / 4` into PIC 9(3) was 017 here and 018 there;
with its default setting GnuCOBOL gives 017 as well. It depends on how many decimal places a quotient inside an expression keeps. What COBOL/400 gives was not settled.

**A record that another job holds.** A file that is open for update cannot take it. COBOL with FILE STATUS gets 9D and goes on; without it the program ends with CPF5027. RPG has status 1218. A file open for input reads it.
The platform is one thread: the other job cannot let go while the program runs, so a loop on 9D ends only at the limits of a call. That FILE STATUS is 9D is from a published AS/400 program; RPG 1218 from the emulator's lane.


## PASE, and the integrated file system

It uses oorexx_steel_cage_machines v0.1-dev59 (`ShellAix.cls`) and oorexx_asm_machine v0.1-dev56 (the door for files, and a started process).

Code of this part: Claude (Fable 5.2), 29 December 2026. It pulls together three things of the estate: the virtual AIX machine of oorexx_steel_cage_machines (`ShellAix.cls`, its system `PaseForI`),
the `ppc64` chip of oorexx_asm_machine with its door for files, and this platform. `src/As400Pase.cls` is the join. Both packages must be in the path of ooRexx; a system that never enters PASE
does not load them, and where they are absent a command of PASE answers ALC0395.

**Ours, and a customer must know it: a program of IBM's PASE is XCOFF for AIX. Here a program for the processor is ELF for Power (64-bit, big-endian, ELF V2) with the system calls of Linux,
because that is what the chip has.** So a customer's binary is not moved over; an XCOFF file is refused by name. Scripts and source are. No IBM i was at hand: nothing was compared.

- **Into PASE**: `CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'command')`, or the path of a program and its arguments; `QP2SHELL2` is the same. What the command prints is shown,
  standard output first and then standard error. An exit status that is not 0 is escape CPFB9C0.
- **The console**: `CALL QP2TERM` at a 5250. The Korn shell with its prompt (`$`, `#` for QSECOFR, or PS1); what is typed stands behind `>`, its output below. Variables, directory and last status stay from one command to the next, and a command that is
  not finished (`if` without `fi`, an open quote, `|` at the end) goes on in the next line. The keys are those of IBM's generic terminal: F3 ends the shell, F12 leaves it waiting for the next CALL QP2TERM, F6 prints, F7 and F8 roll, F9 brings back
  commands, F11 wraps long lines, F13 clears, F17 and F18 go to the top and the bottom. The look is ours. Until v0.1-dev56 a program got no input from the keys: it found the end of its input at once (now it reads the keyboard, see below). Only the shell runs there. src/As400Terminal.cls, tests/test_terminal.rex (121 checks).
- **Each call of QP2SHELL is a new shell**: until v0.1-dev48 its variables were still there in the next call, also for another user. The directory of each user stays, which is ours. What the shell cannot read is status 2 and a line that begins with `ksh:`.
- **`system` has no display**: a command that wants a person at a screen is refused with ALC0050, SIGNOFF and GO too.
- **The shell** is the Korn shell of the virtual machine, with its commands (`ls cat sed awk grep find sort ...`). Each user has a home `/home/NAME` and comes back to the directory where that user was.
  QSECOFR is root.
- **The stream files are those of the section "Stream files"**: RPG, CL and PASE see the same ones, on the disk of the host under FOLDER/IFS (this join: Claude (Opus 5.6)). They are put into the machine before each entry, and what a command
  changed is written back after it, so a crash loses nothing. Owner and mode (`chmod`) are kept in FOLDER/IFS.owners; links (`ln -s`) in FOLDER/ifs.txt, and only PASE follows them. What the machine is delivered with (`/etc`, `/usr`) is made anew
  each time; what is added or changed there is kept.
- **Who may**: a file that a user may not read is not there for that user. A change or a removal that is not allowed is taken back, with a line that says so. *ALLOBJ may everything. Since v0.1-dev82 the rights of the directories count too.
- **Directories, since v0.1-dev82**, in PASE, for CL (CRTDIR, RMVDIR, RMVLNK, DSPF, CPYTOSTMF, WRKLNK), for open in RPG and C, and for the web server (403). To reach a file, every directory on the way needs execute for the user; to make or remove a name in a directory, write and execute there; to list it, read. The owner goes by the second digit of the mode, everybody else by the last. *ALLOBJ may everything.
  To remove a file the user needs write to the file as well, as before: stricter than Unix, and near to the *OBJEXIST that IBM i asks for.
  `/`, `/home` and `/tmp` are 0777 until somebody changes them, as we know the machine to be delivered; **`chmod 755 /home` is a good idea**, the system makes the home of a user all the same. CRTDIR and mkdir make 0755: **other users can no longer make files in such a directory. Until v0.1-dev81 they could.** Where users share one, `chmod 777` it.
  Limits: the mode of `/` itself cannot be changed from PASE. In PASE a directory without read but with execute is listed all the same. A link (`ln -s`) may be made anywhere, and its name is seen; what it points to is not reached without the rights. The group digit is not used. The log files that a configuration of the web server names are written whatever the directory says.
- A name with `\\`, `*`, `?` or `"` in it cannot be kept, and a line says so. PASE tells `A` from `a`; the disk side does not: two files whose names differ only in that way are one.
- **/QSYS.LIB** is a view of the libraries: `LIB.LIB/FILE.FILE/MBR.MBR`. A member of a source file is a text file, and what PASE writes to it, makes or removes there is done to the member,
  with the authority of the user (`*READ`, `*ADD *UPD`, `*DLT`). Every other object is a name only: it cannot be read or written as bytes, and writing a new file there keeps nothing and says so.
  The records of a database file are not there as a stream: use SQL, or `system`.
- **From PASE to CL**: `system 'CL command'` (`-q` shows nothing). The lines and messages of the command go to standard output, an escape message to standard error with status 255.
  It runs in the job, with its library list and authority. PASE cannot be started again from inside (ALC0396).
- **A program for the processor**: a file with ELF bytes and an x in its mode runs on the chip. Standard input and output are the shell's (pipes work); `open`, `close`, `read`, `write`, `lseek`
  and `unlink` go to the integrated file system, /QSYS.LIB included. **A C program gets its arguments and environment, and `malloc`, since oorexx_asm_machine v0.1-dev56; floating point needs a later one: the chip says so.**
  With a later version that has the patches for processes and for the C library (code: Claude (Fable 5.2)) the platform uses them by itself: the program gets its arguments and the environment of the shell, `brk` and `mmap`,
  and **a C program with its library runs** (musl, statically linked, built for Power without AltiVec: printf, malloc, getenv, fopen, fgets, qsort). With the patch for floating point after that (also Claude (Fable 5.2)) arithmetic on float and double and printf with `%f` run too: a program of 40 pairs of random numbers, sine, logarithm and power printed the same 43 lines as on x86-64. It took 3 minutes. `stat`, directories, threads and sockets are refused by name.
  **Not for keys: `getrandom` gives the same bytes in every run, and the clock is 21 June 1988** until the chip asks its host. This was reported to its lane.
  A fault of the chip is a line on standard error and status 132; the limit of instructions is that of a call (ALC0003 for programs, status 137 here).
- Not here: `Qp2CallPase` and `_ILECALL` (calls between ILE programs and PASE), Java, `rpm` and `yum`, sockets, CCSID conversion
  in the shell: a stream file is bytes there.
- **A real program: Lua 5.4.7** (Lua.org, MIT licence), 29,000 lines of C that were not written for us. It is compiled for Power and linked statically with musl, because there are no libraries of AIX here; it reads a script, sorts, matches patterns, computes,
  writes and reads a file, and catches errors. tests/witness/wages.lua prints what the same source prints on x86-64, but for the address of a table (29 December 2026, oorexx_asm_machine v0.1-dev57). `sh tests/witness/pase_lua.sh LUASRC` builds it; the program itself is not in the package.
  **Slow**: some 6,000 instructions in a second. `print(6*7)` takes half a minute, the script two minutes, and a call may have 5 million instructions (`callSteps`).
- setjmp and longjmp: a finished program may return to where nobody called it from; the chip's lint for that is off in PASE. musl saves vector registers there, which the chip has not: the build leaves those lines out.
- **A program reads the keyboard** (since v0.1-dev57; code Claude (Fable 5.2); the read that waits is in oorexx_asm_machine from
  v0.1-dev64): at `CALL QP2TERM` a C program that reads its standard input and finds nothing waits. The console shows what it
  printed, no prompt, and the message "The program waits for a line". The next line that is typed is its input and stands behind
  what the program asked. F16 is the end of the input, F3 ends the program with status 130 and leaves the shell, F12 leaves the
  console with the program still waiting. The program keeps its storage between the lines; each console has its own.
  Limits, and they are ours: only a program that is alone on its line gets the keyboard. A line with `|` or `<` gives its
  programs no keyboard, as before. What follows the program on the same line (`prog; echo done`) is not run. A shell built-in
  (`read`) still finds no input. A program that waits is lost when the system ends. One line is one read: there are no single keys.
  tests/witness/talk.c is the program of the test. Zig's `-mcpu=ppc64-altivec` means without the vector unit, and it is needed:
  musl uses vector instructions otherwise, and the chip has only STVX and LVX of them.
- **What a file is, and directories**, by Claude (Fable 5.2), 29 December 2026: with an oorexx_asm_machine that has the patch for them (after v0.1-dev59) a C program can use `stat`, `fstat`, `opendir` and `readdir`,
  `getcwd`, `chdir`, `access`, `mkdir`, `rmdir`, `rename` and `readlink` in the integrated file system. A library is a directory to read, and nothing is made, renamed or removed in /QSYS.LIB this way
  (EACCES: that is CRTLIB, RNMOBJ, RNMM). A program that changes its directory does not move the shell. The user of a file is a number that is made from the name of its owner (0 for QSECOFR);
  the time of a file is that of the file on the disk, and now when the program has just changed it; `ls -l` of the shell still says December 21. **Only the owner changes the rights of a file**, or who has *ALLOBJ. Links on the way are followed before it is decided where a name is, so a link into /QSYS.LIB is no way in; the root is not renamed (tests/test_pasefiles.rex, 101 checks: they ask
  the door directly and need no C program).
- **v0.1-dev48 to v0.1-dev51 are not in the estate**: one check failed in Autobuild (5,229 of 5,230 for dev51). The random bytes
  for a program were read from /dev/urandom as a stream, and the ooRexx of the build machine reads nothing from a device
  that way. Since v0.1-dev52 the tool `od` reads them where the stream gives too few. What those versions added is all here.
- **What only the host knows**: an oorexx_asm_machine after v0.1-dev57 asks for the user (0 for QSECOFR, else the same number as the user of that user's files), the number of the process (the job number), the time, and random bytes (/dev/urandom).
  Before, every program was user 1000 on 21 June 1988 and got the same "random" bytes in each run.
- **Everyday calls**, by Claude (Fable 5.2), 29 December 2026, with an oorexx_asm_machine that has the patch for them: `uname` says OS400 and the names that the `uname` command says; `chmod` and `fchmod`,
  `truncate` and `ftruncate`, `dup` and `dup2` (not with standard input, output or error), `pread` and `pwrite`, `fsync`, `symlink`; `umask`, `sleep` (it takes no time, and the clock of the program moves on), `getrlimit`.
  The rights of an object in /QSYS.LIB are not changed this way (EPERM: GRTOBJAUT), and no link is made there.
- Checked by `tests/test_pase.rex`, 84 checks, 90 with an emulator that has processes and floating point, 93 with one that has directories, and 95 with one that has the everyday calls; it is not run where the two packages are absent.

## Stream files

Directories and files with names, kept under FOLDER/IFS of the host (src/As400Ifs.cls). A new system has `/home` and `/tmp`.

| Way | What |
|---|---|
| ILE RPG | `DCL-PR ... INT(10) EXTPROC('open')` and `read`, `write`, `lseek`, `close`, with the prototypes that everybody has: `POINTER VALUE OPTIONS(*STRING)`, `%ADDR(field)` |
| commands | CRTDIR (MKDIR) RMVDIR WRKLNK (DSPLNK) RMVLNK DSPF, CPYFRMSTMF and CPYTOSTMF for source members (`/QSYS.LIB/LIB.LIB/FILE.FILE/MBR.MBR`) |
| the host | `rexx as400.rex FOLDER stmf passengers.csv /home/flylo/passengers.csv` |

- **Without O_TEXTDATA a program gets the bytes as they stand**, and they are ASCII. A comma in them is X'2C' and is not `','`, which is X'6B'; the end of a line is X'0A'. With O_TEXTDATA (16777216) they come in EBCDIC, and the end of a line is X'25'.
- Every file is taken for UTF-8. A character that code page 037 does not have becomes X'3F'. O_CCSID, O_CODEPAGE and O_TEXT_CREAT are refused. The numbers of the flags are IBM's.
- What goes wrong is -1, and the reason is in the job log (CPFA0A9 not there, CPFA0A0 there already, CPFA09C no authority, CPFA0D4 no such number). `errno` is not here.
- A path cannot leave FOLDER/IFS. A link that somebody makes there on the host is followed. Upper and lower case are one name. /QSYS.LIB, /QDLS and the others cannot be opened (ALC0099).
- A new file has mode 0644: everybody may read, its owner may change it, *ALLOBJ may everything. The mode of `open` is kept. FTP, SAVLIB and the cluster do not see stream files.
- Not here: stat, opendir, unlink and the rest of the C library; CPYFRMIMPF.

## PL/I: CRTPLIPGM

    CRTSRCPF QPLISRC
    CRTPLIPGM SHOP/KIDS
    CALL SHOP/KIDS

The language is oorexx_pl1_interpreter v0.26 since v0.1-dev56 (v0.10 before; Claude, Fable 5.2), used unchanged: a second engine beside the CPU emulator. src/As400Pli.cls gives it files, programs, a printer, a clock and parameters.

| Here | How |
|---|---|
| FLAVOUR(*AS400) | what IBM's manual SC09-1156-00 of 1988 allows: every name declared, only PUT EDIT, no ON ZERODIVIDE |
| FLAVOUR(*ZOS), FLAVOUR(*F) | ours: for old programs of the mainframe, with the records in EBCDIC all the same |
| %INCLUDE NAME; %INCLUDE FILE(NAME); %INCLUDE A, SYSLIB(B); | a member of the source file, or of another one. A message names the member and its line |
| a card image | numbers in columns 73 to 80 of more than half of the lines: columns 2 to 72 count. *PROCESS MARGINS says so itself |
| DCL F FILE RECORD | the database file F, also a logical one, through the library list and OVRDBF. INPUT, OUTPUT, UPDATE, KEYED |
| SYSPRINT, and a STREAM file that is no database file | a spooled file. SYSIN is the file of that name, if there is one |
| CALL X | a program of CL, RPG or PL/I, or QCMDEXC. PLICOMMIT and PLIROLLBACK are COMMIT and ROLLBACK |
| CALL from CL and RPG | characters, packed and binary numbers, by reference |
| what ends it | ALC0097 for a condition, with ONCODE; ALC0098 for what the engine refuses; ALC0095 when it is compiled. MONMSG catches them |

- A program of PL/I is one step of the machine. It has no display file, and a program that it calls cannot wait for a person or an entry.
- **The order of the records** is said by ENVIRONMENT, not by KEYED (manual, page 7-2): without it, or with CONSECUTIVE, they come as they were written; with ENVIRONMENT(INDEXED) by the key. KEY and the POSITIONs that need a key are refused without INDEXED.
  **Before v0.1-dev47 a file with a key always came by its key: add ENVIRONMENT(INDEXED) to such programs.** *ZOS and *F read a file with a key by its key. The fields of the key need not stand side by side in the record.
- **A program that fails** when PL/I calls it raises ERROR with ONCODE 9000, the code of a function check. ON ERROR can go on; without it the caller of the PL/I program gets the message of the program that failed.
- **OPTIONS** of READ, from IBM's manual SC09-1156-00, pages 7-14 to 7-20: KEYSEARCH (EQUAL EQL, AFTER AFT, BEFORE BFR, EQLAFT, EQLBFR), NBRKEYFLDS(n), POSITION (NEXT PREVIOUS FIRST LAST NXTUNQ PRVUNQ NXTEQL PRVEQL), RECORD(format).
  A KEY that is shorter than the key of the file is a generic one. INDICATORS and MODIFIED are for display files and are refused. When NXTEQL or PRVEQL finds no equal key, KEY is raised with ONCODE 51.
- **%INCLUDE FILE(FORMAT, TYPE, PREFIX, COMMA);** writes the fields of a data base file as elements of level 15 (pages 8-73 to 8-82). TYPE is RECORD, INPUT, OUTPUT or KEY: `DECLARE 1 PAX,` and in the next line `%INCLUDE PASSENGERS(PAXR,RECORD,PAX_);`.
  INPUT, OUTPUT and RECORD are the same here. INDICATORS is refused. A zoned field becomes a PICTURE with R in the last place, which carries the sign, as the manual has it.
- Structures, VARYING strings and floating point are no parameters from outside.
- No compiler of IBM judged this. The messages ALC0095 to ALC0099 are ours.

## PowerHA: a cluster of two systems

    rexx as400.rex /tmp/sys lab

starts the switch. `twin NODEB 10.0.10.20 2` puts a second system of the platform into port 2, `on NODEB COMMAND` is its console, `twin NODEB off`, `on` and `crash` are its power. The commands below are typed at the
first system; tests/test_powerha.rex has the whole sequence (src/As400PowerHa.cls).

A second system has servers of its own: Telnet, FTP, mail, SNMP and the host servers. `on NODEB STRHOSTSVR *ALL` starts them, and they answer at NODEB's address and at the takeover address while NODEB has it.
A program on a PC that uses the takeover address reads the same rows before and after CHGCRGPRI, but its connection is lost: it must connect again, as on the real machine. After `twin NODEB on` the servers wait to be started. After a
crash nobody answers at the takeover address until an operator has said CHGCLUNODE and started it with STRTCPIFC. The password of the run opens both systems (tests/test_twinservers.rex; asked for by Claude (Fable 5.2)).

| IBM i | Here |
|---|---|
| cluster node | a system in the same laboratory. It is reached only when a PING over the lines gets an answer: a cable, a port or a VLAN that is wrong is a real partition |
| independent ASP | the folder NAME.ASP of a system: CRTDEVASP, VRYCFG, CRTLIB ASPDEV(NAME). Its libraries are there while it is varied on, for every job |
| geographic mirroring | CFGGEOMIR, CHGASPSSN, DSPASPSSN: the changed libraries are copied to the folder of the other node, *SYNC when a command is over, *ASYNC a second later |
| cluster resource group *DEV | CRTCRG, ADDCRGDEVE, STRCRG, CHGCRGPRI (switchover), with a takeover address |
| administrative domain | CRTCAD, ADDCADMRE, WRKCADMRE for *USRPRF and *SYSVAL |

- **A planned end is a failover, a silence is not.** A node that is ended or powered down says so, and the backup takes over, or asks first (CPABB02, G or C) when CLUMSGQ and FLVWAITTIM say so. A node that does not
  answer is PARTITION: nobody knows whether it works, and nothing happens until it is back, or CHGCLUNODE OPTION(*CHGSTS) says that it has failed. Then VRYCFG and the takeover address are for a person.
- When that was wrong, and the old primary node still worked, it is varied off as soon as it hears of the others, and the operator is told that its last changes exist only there.
- **Before each copy the source asks the other node whether it still counts as the source.** The wire may have been cut and mended with nobody here noticing; without the question the first command of an old primary node wrote its
  copy over the data of the new one. tests/test_splitbrain.rex has the sequences.
- There is no switchover while mirroring is suspended (ALC0378). After a failover everything is copied again; after a suspend with TRACK(*YES) only what was changed.
- An open transaction of the lost node is taken back by the journal when the ASP is varied on at the other one; journal and file have to be in the ASP.
- Ours: a copy is right at the end of a command, not at each write to a disk page. A run that is mirrored waits for nothing, so the suspend timeout is kept and never used. Heartbeats go with the commands and turns of a
  system; a system where nobody does anything hears nothing. A program that waits in a job with a library of the ASP on its list is ended when the ASP goes. The ASP belongs to all jobs: there is no SETASPGRP.
- Not here, and refused by name: more than two nodes in a mirrored group, CRG types *DATA *APP *PEER, exit programs, disk units, FlashCopy, Metro and Global Mirror, switched disks. In the administrative domain, when both
  sides of a partition changed the same resource, the node that looks first wins, and that need not be the last change.
- Sources: IBM's CL reference for IBM i 7.2 and 7.3; Redbook SG24-8401, whose pages the source names. Nothing was compared with a real cluster. The messages ALC0370 to ALC0381 are ours.

## CICS/400

    sh examples/CICS/make.sh /tmp/sys
    printf 'USER=QSECOFR\nCMDLINE=STRCICS SAMP\nCMDLINE=STRCICSUSR SAMP\nTRAN=ACCT\nID=10001\nF3\nTRAN=CESF\nF3\n' | rexx as400.rex /tmp/sys screen

**IBM's CICS/400 takes COBOL and C. COBOL is here (see "COBOL/400" below), C is not.** Transactions can also be written in RPG III and CL. That is ours, and IBM did not offer it. In RPG a command stands in `C/EXEC CICS`, `C+`,
`C/END-EXEC`; in CL it is a statement `EXEC CICS ... END-EXEC`. CRTRPGPGM and CRTCLPGM translate it. (src/As400Cics.cls, src/As400CicsText.cls)

| CICS/400 | Here |
|---|---|
| group of resource definitions | an object *USRSPC of the attribute CICSGRP (IBM has members of files AAEG...): CRTCICSGRP, ADDCICSPCT PPT FCT DCT TST GLT SIT and RMVCICS..., DSPCICSGRP |
| map set | a *USRSPC, as IBM has it, from DFHMSD, DFHMDI and DFHMDF: CRTCICSMAP. Its symbolic map is a member for `/COPY` (LANG=RPG) or a DCL and a table of places (LANG=CL) |
| control region, user shell | STRCICS, ENDCICS, WRKCICS; STRCICSUSR, ENDCICSUSR |
| terminal | fields with attribute bytes as on a 3270, shown on any 5250 of the platform; only what was typed comes back |
| commands | SEND and RECEIVE (MAP, TEXT, CONTROL), RETURN, LINK, XCTL, ABEND, SYNCPOINT, READ WRITE REWRITE DELETE UNLOCK and browsing, TS and TD queues with trigger levels, START RETRIEVE CANCEL, ASKTIME FORMATTIME ASSIGN, ENQ DEQ, IGNORE CONDITION |
| conditions | RESP, RESP2, NOHANDLE, DFHRESP(NAME) in CL; else the abend that IBM gives for the condition |
| supplied transactions | CESF, CEMT INQUIRE SET PERFORM SHUTDOWN, CECI, CECS, CEBR |

- The COMMAREA is the one parameter of a program. The EIB is not a parameter: a field that the source names is there, `&EIBCALEN` in CL, and in RPG by six letters: EIBAID EIBTRN EIBTRM EIBCAL EIBRSP EIBRS2 EIBDAT EIBTIM EIBCPS EIBTSK EIBDS EIBSRC.
- The length of every variable has to be known at the translation. A field of a file that is described externally is refused; move it to a data structure. 4,096 bytes go over at most.
- **RECOVER(*YES), IBM's default, needs a journaled file** (ALC0395). Then SYNCPOINT, the end of a task and an abend do what they should, also for a recoverable queue.
- **Nobody waits for another task.** Where CICS would wait for a record or an ENQ, the task ends with ALC0394, unless NOSUSPEND is said. DELAY and SUSPEND are not here.
- Tasks of START and of a trigger level run in the next shell of the region that is between two transactions, not in a batch shell of their own. Queues live as long as the region: STRTYPE(*COLD) is the only start.
- A 5250 of the platform has no Clear key. Between two transactions a function key with nothing typed clears the screen. EIBCPOSN is the field that was typed last, not the exact place of the cursor.
- A field that goes on in the next line, GRPNAME, OCCURS, PICIN and DSATTS are refused in a map. Not here: HANDLE CONDITION with labels, HANDLE AID, GETMAIN, ADDRESS, RBA and RRN, other CICS systems, CEDA, CEDF, security of single resources.
- An RPG or CL error is ASRA. Sources: IBM, CICS for iSeries Administration and Operations Guide SC41-5455 and Application Programming Guide SC41-5454. The messages ALC0385 to ALC0396 are ours. A group and a map set in one library have different names. Nothing was compared with CICS/400.

## Tests

`sh run_tests.sh`: 197 checks of the platform, 9 of the path helper for a first try, 80 of DDS and files, 80 of the SQL services and sessions, 61 of the host servers, 233 of logical files, 194 of the System/36 environment, 270 of the cluster and 60 of a node that comes back when another one is primary, 240 of CICS, 43 of modules, 140 of PL/I, 103 of stream files, 31 of characters, 24 of the programs for the comparison, 40 of job streams, 84 of PASE (not run where the virtual AIX machine is absent), 75 of COBOL/400, 226 of printer files, 92 of the Text Extender, 60 of hardware resources and library lists, 169 of user spaces, data queues, data areas and waiting jobs, 152 of source members, the editor and the lists of queues and jobs, 130 of service accounts, jobs for other users and directories, 54 of the line in a switch and PING, 49 of 5250 and FTP over that line, 77 of the instance from the cloud (not run where the cloud emulator is absent), 114 of SNMP, 74 of the mail over IMAP (not run where its packages are absent), 53 of the 3270, 83 of save files, 104 of the 5250 session, 90 of the network, 5 of the limits, 120 of FTP, 71 of MQ, 106 of locks and code pages, 52 of commands in programs, 24 of graphics, 122 of journals and commitment control, 607 of types, everyday commands and System Request, 73 of LR off, 141 of the office, 167 of cryptography, and the command itself, on ooRexx 5.3.0 built from the GitHub mirror head
f6990ea (26 December 2026). Earlier versions passed in Autobuild (r13762) on 27 December 2026. Not run on r13196. No comparison with a real IBM i was made.
The server was also used by hand with the open source terminal tn5250 (github.com/tn5250/tn5250, built from its source on 27 December 2026):
sign on, menu, WRKNET, an RPG IV program with a display file. The FTP server was also used with Python's ftplib and with curl.

## After a loss of power, and what SQL refuses

Since v0.1-dev51. Found at the screens by two models that had no source (Haiku 5.5 and Sonnet 5.6, who wrote a user manual
from what they saw), reported by Claude (Opus 5.6) from the Steel Cage (REQ-00017007, REQ-00017051). The measure for the
correction is what an AS/400 does, not what the manual says.

- **A system that was not powered down starts again.** Before, the objects of a library were written at the start and at
  PWRDWNSYS only, and records at once: after a loss of power the second start found tables without their files and failed
  (SQL9010 ALREADYEXISTS, QATOCIFC). Now the objects of every library are on the disk behind each command of a job
  (`system~harden`; about 7 ms when something changed, nothing when not), and the objects of a library are written before a
  table of it is made.
- **What is mended at the start**: a file whose table is not there (the power went in the middle of CRTPF) gets an empty
  table, and QSYSOPR and the history get ALC0011 with its name. The system's own files in QUSRSYS take up a table that is
  there already, with its records; that mends a folder written by an earlier version.
- **The system says how it ended**: system value QABNORMSW is 1 after an abnormal end and 0 after PWRDWNSYS, and it cannot
  be changed (CPF1030). The history has CPI091D. The mark is the file `running` in the root folder.
- **Not kept over a start**: the jobs (the history log is, since v0.1-dev79). A job that ran when the power went is gone.
- **A text longer than its column is refused**: SQL0404, for CHAR and VARCHAR, in INSERT and UPDATE, before the statement
  runs. Blanks at the end do not count. Before, CHAR(10) took 11 letters. The same through RUNSQL, the host servers, ODBC
  and JDBC (SQLSTATE 22001).
- **A text that is computed is computed** (since v0.1-dev58): `SET A = A || 'X'`, `UPPER('x')`, `CONCAT`, `TRIM`, `LEFT`, `RIGHT`,
  `SET A = B`, and USER, CURRENT USER, CURRENT DATE, CURRENT TIME and CURRENT TIMESTAMP in INSERT and UPDATE. USER is the user
  of the job. A file needs no key for it. The database below kept the words of such an expression as the value up to
  nosqlserver v0.94-dev13; Tom Dyer ordered the repair there, and it is in v0.94-dev14 (Claude (Fable 5.2), REQ-00017061), which
  this package names. v0.1-dev51 to v0.1-dev57 refused such a statement with SQL9010. What is computed is measured after the
  statement: too long is SQL0404 and the file is as it was. What the database cannot compute (a function it does not know) is
  SQL9010, and nothing is kept. Until v0.1-dev59 a CHAR column was not filled with blanks when it was part of an
  expression; since v0.1-dev60 it is (`NAME || 'X'` with NAME `AB` in CHAR(5) is `AB   X`). Rows of a file without a key that
  take each other's content (`SET A = B, B = A`) were refused in v0.1-dev58 and work since v0.1-dev59.
- **Db2's numbers** for what the database below refuses: SQL0117 (the number of values is not the number of columns),
  SQL0407 (no value where one must be), SQL0408 (the value does not suit the column), SQL0803 (the same key twice). The
  words are ours. SQL9010 stays for a refusal that has no number here. An unknown column is SQL0206 since v0.1-dev79.
- Check: `rexx tests/test_powerloss.rex` (103 checks).

### STRSQL (since v0.1-dev53)

The two models that wrote the manual looked for STRSQL and were told it is not here. Now it is: `STRSQL` at a display
opens "Enter SQL Statements". A statement is typed in the two rows at the bottom (a semicolon at the end is allowed), Enter
runs it, and what it gives is listed above: the rows of a SELECT, the completion message, or the refusal with its number.
It runs as RUNSQL runs it, so rights, journal, commitment control and refusals are the same. F3 and F12 end it, F6 prints
the list to QPRINT, F7 and F8 roll, F9 brings the last statements back, F11 wraps long lines, F13 clears. In a job without
a display it is refused (ALC0050). Screen: screens/QSQFRAME.dspf. Ours, not IBM's: a SELECT is listed in the same display,
where IBM's program shows it on a display of its own; no session is saved at the end; NAMING is taken and both ways of
naming (SHOP/STOCK and SHOP.STOCK) work as in RUNSQL. A file that is not there is CPF9801 here, where Db2 says SQL0204.
A table that is not there or is there already, said by the database below, has Db2's number (SQL0204, SQL0601).
Check: `rexx tests/test_strsql.rex` (37 checks).

### What a program keeps between two calls (since v0.1-dev54)

A program that stays active keeps its static storage in the job. Until v0.1-dev53 the whole segment was read from the chip
at the end of every call: 5 MB for a COBOL program and for each stand-in of an EXEC CICS command, of which a few hundred
bytes were in use. The screen designer measured 4.5 to 5.5 of the 7 seconds of a CICS turn there (REQ-00017133). Now only
the pages of 256 bytes that were ever written are kept (the memory of oorexx_asm_machine says which: `pagesInUse`); the rest
is as the loader left it, and the next machine has that too. A stand-in keeps 208 bytes. tests/test_cobol.rex ran in 43
seconds before and runs in 19. A memory that cannot say which pages are in use is read whole, as before.

### A program is assembled once (since v0.1-dev55)

Before a program runs, its Machine Interface text is assembled for the chip. That was nine tenths of the time of a build:
a second and more for a COBOL program in CICS, done again for every task of a transaction. Now the assembled program is
kept, by its text, for the 24 programs used last (in the process, for all systems in it). Each run still gets a processor
and a memory of its own, so nothing of one run is in the next: tests/test_cobol.rex checks that, also for a second system
with the same source. tests/test_cics.rex ran in 108 seconds before and runs in 50.

### The packages below, since v0.1-dev56

Since v0.1-dev77 the emulator is oorexx_asm_machine v0.1-dev91. Programs in PASE that a compiler of today makes for POWER8 run with it: the chat of the emulator's patches
built eight C programs (-mcpu=pwr8 -O2, static musl), of which dev67 ran none and dev91 all eight. With AIX programs this has nothing to do: they are XCOFF.

From v0.1-dev59 to v0.1-dev76: oorexx_asm_machine v0.1-dev67 (v0.1-dev59 before) and oorexx_pl1_interpreter v0.26 (v0.10 before). All suites pass on them
unchanged. tests/test_pase.rex has 95 checks with them (the everyday calls of a C program are in the compiler now). What they
bring: a read that waits for the keyboard (used from v0.1-dev57 for a program at QP2TERM), STVX and LVX.

### A value with blanks without its keyword; repaired in v0.1-dev77

`CHGDTAARA SHOP/A &TEXT` in a CL program was refused (CPD0044) when the value had blanks in it: the emulator puts values into a command as they are, and
only those behind a keyword were put in quotes here. Now both are. With VALUE(&TEXT) it always worked.

### Arithmetic in WHERE; since v0.1-dev63

No line of this package changed but in a test. It names nosqlserver v0.94-dev19 (Claude (Fable 5.2), on Tom Dyer's
order): `WHERE N * 2 = 4`, `WHERE AMT - 100 < 1`, `WHERE (N + 1) * 2 = 6` work in SELECT, UPDATE and DELETE.
Until v0.1-dev62 they were refused ("Unsupported predicate operator"). No index is used for such a comparison.
All 49 suites pass unchanged. Check: `rexx tests/test_powerloss.rex` (137 checks).

### The shells of oorexx_steel_cage_machines v0.1-dev59; since v0.1-dev83

Until v0.1-dev82 it was v0.1-dev5. What a script can do in `CALL QP2TERM`, `QP2SHELL` and `QSH` that it could not: `case`, `[[ ]]`, `(( ))`,
`for ((;;))`, `break`, `continue`, `shift`, `let`, `eval`, `. file`, `read` with IFS, groups and back references in `grep -E` and `sed`, numbers of 64 bits.
Commands share one standard input, and `$0` is the path of the script. A script of the HTTP server is started as a file now; before, its text was run here.
Not there: `$(cat)` in a script gets nothing of its standard input (reported to lane steel-cage-machines). That package compared bash with a real one; for `ksh` and Qshell nobody has compared this with an IBM i.
Check: the last lines of `rexx tests/test_qsh.rex`.

### Columns without a name keep their places; NoSQLServer v0.94-dev22; since v0.1-dev98

Wrong without an error in every version before, and repaired:

- **Two columns of an answer could be in each other's place** when neither had a name by AS and a text of them was written another way for the database:
  `SELECT CASE WHEN M NOT IN (4, 7) THEN 10 ELSE 0 END, CASE WHEN ID NOT IN (7, 2) THEN 20 ELSE 0 END FROM A` gave 20 and 10. A row of the
  database has names and no order, and what was not found by its name was taken by the alphabet. Columns with AS were right, and so were plain columns.
  The database says the order now (`columnNames`).

This version stands on nosqlserver v0.94-dev22 (Claude (Opus 5.6), on Tom Dyer's word of 2 January 2027), which reads a whole query as a tree. What this package does
around the faults of older versions of it (`hidden`, `outerSum`, `blanks` in src/As400SqlWork.cls) is still there and does no harm.
MAX(X.PAY - E.PAY) in a subquery has the two digits behind the point that its columns have; it had four.

### Date minus date, the moment as a default, a table read twice; since v0.1-dev97

Wrong without an error in every version before, and repaired:

- A subquery that reads a table a second time under another name, while the table outside keeps its plain name:
  `SELECT E.ID, (SELECT MAX(X.PAY - E.PAY) FROM E X) FROM E`. The database took E.PAY from the row of X, so the difference was always 0; the same in
  UPDATE and DELETE, and when the table outside has the plain name of the inner one as its alias. The table outside now gets a name of its own first (`hidden` in src/As400SqlWork.cls).
- SUM or AVG over a name from outside in a condition: `WHERE B.N < (SELECT SUM(X.N * B.K) FROM A X)` found no row at all. Such a subquery is now asked
  for each row (`outerSum`).
- `SELECT YEAR(ADD_MONTHS(CURRENT DATE, 12)), ADD_MONTHS(CURRENT DATE, 12)` gave the two columns in each other's place.

The first two are faults of NoSQLServer, which is not changed here. They were looked for with a generator of its own, compared with SQLite: six seeds on
this code, 445 statements, no difference (SQLite's UPDATE reads rows that it has changed already, so there the values were asked for first).

New: `DATE - DATE` is a number yyyymmdd, DECIMAL(8,0); `TIME - TIME` hhmmss, DECIMAL(6,0); `TIMESTAMP - TIMESTAMP` yyyymmddhhmmss.ffffff, DECIMAL(20,6), by
the rules of IBM's page "Datetime arithmetic": a borrowed month has the days of the earlier date's month. YEAR, MONTH, DAY, HOUR, MINUTE and SECOND take
such a number: `YEAR(CURRENT DATE - BIRTH)` is an age. TIMESTAMPDIFF(n, CHAR(a - b)) counts a year as 365 days and a month as 30, as IBM says.
DEFAULT CURRENT DATE, CURRENT TIME and CURRENT TIMESTAMP for a column of that type; another type is SQL0574. A DATE beside a TIMESTAMP in a comparison is
midnight of that day.

Also repaired: a whole number of ten digits given to a service or as a parameter of SQL in REXX became 2.14748365E+9.

Not there and refused: UPDATE ... SET (A, B) = (SELECT ...); CPYF with INCREL or FROMKEY; OPNQRYF; RUNQRY; UPDDTA. Not run on IBM i.

### DATE, TIME and TIMESTAMP columns, and whole numbers up to their limits; since v0.1-dev96

    CREATE TABLE ORDERS (ID INTEGER NOT NULL, DAY DATE, AT TIME, STAMP TIMESTAMP, PRIMARY KEY (ID))
    INSERT INTO ORDERS VALUES (1, '01/31/2027', '8:30 AM', '2027-01-31-08.30.00')
    SELECT ID, DAY + 1 MONTH FROM ORDERS WHERE DAY BETWEEN '01.01.2027' AND '2027-01-31'

- **DATE, TIME, TIMESTAMP** in CREATE TABLE and ALTER TABLE, and the types L, T and Z in the DDS of a physical file. SQL takes the forms of *ISO, *USA, *EUR and *JIS in INSERT, UPDATE, MERGE, DEFAULT and in comparisons with =, <>, <, >, BETWEEN and IN. The file keeps one form: 2027-01-31, 08:30:00, 2027-01-31-08.30.00.000000. A date that there is not is SQL0181, a text that is none SQL0180, a number SQL0408.
- **A program sees characters:** 10, 8 and 26 of them, also in RPG, where a real machine has a date field. What it writes must be a date, or the record is refused. Dates of a job in another form (DATFMT) are not modelled, and a TIME has colons where *ISO has points.
- When two files of a statement have a column of one name and only one of them is a date, write it with the name of its file; without, and with a text that looks like a date, it is SQL0084.
- Not there: DATE minus DATE, CURRENT DATE as a DEFAULT, a date compared with a timestamp.
- **INTEGER goes to 2147483647 and SMALLINT to 32767**, in SQL and in binary fields of DDS; more is SQL0406. A file made by an older version keeps its narrower column until it is made again.
- **Repaired, wrong without an error in every version before: numbers of more than nine digits.** CPYF with FMTOPT(*MAP) put zeros behind the ninth digit: 1234567890123.45 became 1234567890000.00. PARTITION BY and LISTAGG took 1234567890123.45 and 1234567890123.46 for one group. CPYF without *MAP, CRTDUPOBJ and sums were right.

Check: `rexx tests/test_dates.rex` (103 checks). The measure is IBM's SQL and DDS reference; no real IBM i was asked. 946 random statements without dates were put to it and to SQLite: all gave the same, none was refused.

### 'ab' and 'ab ' are one group; since v0.1-dev95

- **Repaired, wrong without an error in every version before:** two values of a VARCHAR column that differ only in the blanks at their end are equal for Db2, and were two groups here in GROUP BY, DISTINCT, COUNT(DISTINCT ...) and HAVING. Where a file holds such values, the query reads a copy of it in QTEMP without these blanks; the file stays as it is. Which of the equal values is shown is open in Db2, too.
- Not done in a query with a concatenation or LENGTH: there the blanks count, and its groups still go by the characters.
- An INTEGER column took nine digits and a SMALLINT four until v0.1-dev96.

Check: the last lines of `rexx tests/test_sqlscalar.rex` (72 checks). 1,246 random statements, now also over such texts, were put to it and to SQLite: 1,245 gave the same, none was refused. One differs, and SQLite is the one that is off: it divides a CASE of a packed and an integer column by the type of the single value.

### Numbers of two types in UNION and CASE; since v0.1-dev94

- **Repaired, wrong without an error in every version before:** `SELECT D FROM A UNION SELECT N FROM A`, D a DEC(9,2) and N an INTEGER, kept 1.00 and 1 as two records; INTERSECT found none of them and EXCEPT took none away. They are one value.
- **Repaired, wrong without an error in v0.1-dev92 and v0.1-dev93:** `CASE ... END / 2` of integers kept its fraction; so did 7 divided by such a CASE.
- **Repaired:** VARCHAR and CHAR of a number that comes from several types, as in `VARCHAR(COALESCE(D, 10))`, have the decimals of the type: 10.00.
- Tables and DDS had no DATE, TIME or TIMESTAMP column until v0.1-dev96.

Check: the last lines of `rexx tests/test_sqlscalar.rex` (63 checks). 1,287 random statements, now also with two packed columns, were put to it and to SQLite: all gave the same, none was refused.

### Scalar functions, the arithmetic of dates, LATERAL; since v0.1-dev93

    SELECT ID, CAST(QTY AS DEC(7, 2)), REPLACE(NAME, 'A', 'E'), CURRENT DATE + 1 MONTH - 3 DAYS FROM ITEM
    SELECT A.ID, L.S FROM A, LATERAL (SELECT SUM(K) AS S FROM B WHERE B.ID = A.ID) AS L

- **Repaired, a statement that never ended in v0.1-dev92:** `MAX(N, 4)`, the larger of two values, in WHERE.
- **Repaired, wrong without an error in every version before:** CURRENT TIMESTAMP, CURRENT TIME and CURRENT DATE in one list came in the wrong order; a timestamp had colons (`2027-01-02-03.44.10.000000` is right); LENGTH of a number gave the number of its characters and now gives its bytes, 4 for an INTEGER.
- **Texts:** CAST, CHAR, VARCHAR, CONCAT, DIGITS, HEX, IFNULL, INSERT, LCASE, LEFT, LOCATE, LPAD, POSSTR, REPEAT, REPLACE, RIGHT, RPAD, SPACE, STRIP, SUBSTRING (also FROM ... FOR), TRANSLATE, TRIM (also BOTH, LEADING, TRAILING), UCASE, VALUE, VARCHAR_FORMAT of a timestamp.
- **Numbers:** ABS, CEILING, DEC, DOUBLE, EXP, FLOAT, FLOOR, GREATEST, INT, LEAST, LN, LOG10, MAX and MIN of several values, MOD, POWER, ROUND, SIGN, SQRT, TRUNCATE.
- **Dates:** ADD_MONTHS, DATE, DAY, DAYNAME, DAYOFWEEK, DAYOFWEEK_ISO, DAYOFYEAR, DAYS, EXTRACT, HOUR, LAST_DAY, MIDNIGHT_SECONDS, MINUTE, MONTH, MONTHNAME, QUARTER, SECOND, TIME, TIMESTAMP, WEEK, WEEK_ISO, YEAR, and + and - with YEARS, MONTHS, DAYS, HOURS, MINUTES, SECONDS, MICROSECONDS. Columns of type DATE came with v0.1-dev96.
- **LATERAL** and a subquery without names of the outer row beside sums.
- Not there, and refused: VARCHAR_FORMAT of a number, HEX of a text.

The measure is IBM's SQL reference for IBM i; no real IBM i was asked. Check: `rexx tests/test_sqlscalar.rex` (55 checks). 1,185 random statements, now with these functions, were put to it and to SQLite: all gave the same, none was refused. For functions that SQLite does not have, its answer came from a second implementation in Python.

### Whole numbers, window functions, GROUP BY of an expression; since v0.1-dev92

    SELECT ID, ROW_NUMBER() OVER (PARTITION BY SHOP ORDER BY QTY DESC) AS PLACE FROM ITEM

- **Repaired, wrong without an error in every version before: an integer by an integer is an integer.** `7 / 2` is 3, and was 3.5 here; AVG of an INTEGER column loses its fraction, too. So say IBM's pages "Two integer operands" and "AVG" for IBM i 7.3. A packed or zoned field without decimals, DEC(7,0), is no integer for SQL: its division has decimals, as before. What is not known to be an integer is divided as before.
- **Repaired, wrong without an error in every version before: GROUP BY of an expression.** `SELECT N + 1, COUNT(*) FROM A GROUP BY N + 1` gave the text "N + 1" in each row, and so did `SELECT N, N + 1 ... GROUP BY N`.
- **Repaired: RANK() put NULL first.** NULL is the highest value of Db2.
- **Window functions:** ROW_NUMBER, RANK, DENSE_RANK, NTILE, LAG, LEAD, FIRST_VALUE, LAST_VALUE, SUM, COUNT, AVG, MIN, MAX with PARTITION BY, ORDER BY and frames of ROWS and RANGE; in an expression, in ORDER BY and over a join. Refused: a window beside GROUP BY in one query (put the one with GROUP BY in brackets behind FROM), DISTINCT, NULLS FIRST and NULLS LAST in a window.
- Expressions around sums: `5 + COUNT(*)`, `MIN(T) || MAX(T)`, HAVING with IN, BETWEEN, LIKE and IS NULL. Division by zero is SQL0802.

Check: `rexx tests/test_sqlwindows.rex` (41 checks). 1,416 random statements, now also with windows, divisions and grouped expressions, were put to it and to SQLite: all gave the same, none was refused. AVG is not among them: SQLite gives a fraction there.

### A misspelt column in a query with GROUP BY or a sum; since v0.1-dev91

- **Repaired, wrong without an error in every version before:** `SELECT SUM(QTTY) FROM ITEM GROUP BY ID` gave NULL for a column that is not there, and `SELECT ID, QTTY ... GROUP BY ID` gave the text QTTY. NoSQLServer up to v0.94-dev21 does so. Now the names in the sums, the terms of GROUP BY and the bare names of the list are looked at before: SQL0206. Elsewhere a misspelt name was refused already.

Check: the lines "misspelt" of `rexx tests/test_sqlrows.rex` (60 checks). 1,180 random statements were put to it and to SQLite: all gave the same, none was refused.

### Subqueries that need the row around them, and two wrong answers mended; since v0.1-dev90

    SELECT ID FROM ITEM WHERE QTY < (SELECT SUM(NUM) FROM ORDS WHERE ORDS.ID = ITEM.ID)
    DELETE FROM ITEM WHERE NOT EXISTS (SELECT 1 FROM ORDS WHERE ORDS.ID = ITEM.ID)

- **Repaired, wrong without an error in every version before that has IN with a list: NOT IN with something worked out on its left gave the opposite records.** `UPPER(NAME) NOT IN ('A')`, `COALESCE(QTY, 0) NOT IN (1, 2)`, `(QTY) NOT IN (1, 2)`: NOT was lost. In SELECT, CASE, UPDATE and DELETE: **a DELETE took the wrong records.** With the bare name of a column on the left it was right.
- **Repaired, wrong in every version before: `SELECT *` with a subquery in its WHERE** also showed the columns of the file of the subquery.
- **A subquery that needs the row around it** works as one value, with EXISTS, IN, ANY, SOME and ALL, in the list, WHERE, HAVING and ORDER BY, over a join, in UPDATE, DELETE and INSERT ... SELECT. Before, the database had only some forms of it. What the database can do it still does. For the rest the rows of FROM go into a file of QTEMP, and the subquery is asked once for each different set of values from them, so a large file with many different values is slow. SQL0811 when a subquery for one value gives two.
- **A CASE in the condition of a CASE.** `ORDER BY ID` beside `SELECT P.*` over a join. SYSTABLES and SYSCOLUMNS of QSYS2 have the views of SQL, and SYSVIEWS is new.
- UPDATE and DELETE may read files of another library in a subquery (SQL7010 before).
- LATERAL was refused (SQL0084) until v0.1-dev93.

Check: `rexx tests/test_sqlrows.rex`. 1,758 random statements, now also with these subqueries, `SELECT *` and NOT IN over what is worked out, were put to it and to SQLite: all gave the same, none was refused. ANY, SOME and ALL are not in SQLite and were compared by hand only.

### Views, ALTER TABLE, MERGE, LISTAGG, DEFAULT; since v0.1-dev89

    CREATE VIEW BIG (ID, TOTAL) AS SELECT ID, SUM(QTY) FROM ITEM GROUP BY ID
    ALTER TABLE ITEM ADD COLUMN PRICE DECIMAL(7, 2) NOT NULL DEFAULT 1.5 DROP COLUMN OLD
    MERGE INTO ITEM T USING NEWS S ON T.ID = S.ID WHEN MATCHED THEN UPDATE SET QTY = S.QTY WHEN NOT MATCHED THEN INSERT (ID, QTY) VALUES (S.ID, S.QTY)

- **Repaired: words of SQL inside of quotes** (`WHERE T = '(SELECT'`, `T = 'END'`) could be read as SQL in v0.1-dev86 to dev88: such a statement was refused, or did not come to an end. Random statements with such texts gave no wrong answer there.
- **Repaired: DEFAULT in CREATE TABLE was passed over without a word** in every version before, so an INSERT that left the column out gave NULL, or SQL0407. Now the value counts: a number, a text in quotes or NULL; another one is refused (SQL0084). It is kept as DFT in the DDS, and DFT of a file that was made from DDS counts for INSERT, too. A table that was made before has no default: ALTER TABLE or make it again. DEFAULT can stand in VALUES and SET.
- **CREATE [OR REPLACE] VIEW, DROP VIEW.** A view is a *FILE with the attribute LF. A SELECT that reads it asks its query first, and the answer is a file of QTEMP while the statement runs. Nothing is changed through a view. RPG, COBOL and CL programs cannot open one here; on an IBM i they can. Who reads it needs rights to it and to its tables. DROP TABLE takes the views over the table with it, DLTF is refused while there is one. QSYS2.SYSTABLES does not list them yet.
- **SELECT over a logical file** with one format, which was refused before (SQL7001); its select and omit count.
- **ALTER TABLE**: ADD and DROP COLUMN, several in one, and ALTER COLUMN C SET DATA TYPE. The DDS of the file is changed and the records are copied; the level identifier is another one then. Refused: a column of the key, a file with logical files over it, and a journaled file (ENDJRNPF first), which IBM allows.
- **MERGE** with AND conditions, UPDATE, DELETE, INSERT and ELSE IGNORE, as one change for the journal and commitment control. SIGNAL is refused. SQL0788 when a record would be changed twice.
- LISTAGG with DISTINCT and WITHIN GROUP; `(VALUES (1, 'a'), (2, 'b')) AS V (X, Y)` behind FROM; TRUNCATE TABLE.

Check: `rexx tests/test_sqltables.rex` (101 checks). 2,142 random statements, now with views, LISTAGG and words of SQL in quotes, were put to it and to SQLite: 2,135 gave the same, none another answer, 7 were refused.

### Subqueries; since v0.1-dev88.  Do not use v0.1-dev86 and v0.1-dev87 for SQL

- **Repaired: a SELECT with a sum of something computed inside of a subquery (`WHERE QTY = (SELECT MAX(NUM * 1) FROM ORDS)`) never came to an end in v0.1-dev86 and v0.1-dev87**, and made files in QTEMP without end. Older versions refused it. A statement that is done in steps is now refused after 60 of them (SQL0101).
- New in a subquery: UNION, EXCEPT and INTERSECT, WITH, CASE in its WHERE, sums of what is computed; and a subquery in the SET of an UPDATE. Such a subquery is worked out first when it needs nothing of the query around it. One that does need it is left to the database, and refused as before.

Check: the lines "subqueries" of `rexx tests/test_sqlwork.rex` (89 checks). 2,151 random statements were put to it and to SQLite: 2,145 gave the same, none another answer, 6 were refused.

### UPDATE, DELETE and INSERT with CASE, WITH and UNION; since v0.1-dev87

    UPDATE ITEM SET QTY = CASE WHEN QTY < 5 THEN 5 ELSE QTY END WHERE CASE WHEN ID = 1 THEN 1 END = 1
    INSERT INTO ORDS (ID, NUM) WITH C AS (SELECT ID, SUM(QTY) AS S FROM ITEM GROUP BY ID) SELECT ID, S FROM C

- CASE in the SET and the WHERE of UPDATE and DELETE. The platform finds the records by a numbered copy in QTEMP and writes them itself; journal, commitment control, locks and rights are those of any other change. Over a logical file it is refused. Before, such a statement was SQL0408 or SQL9010, and nothing was changed.
- INSERT INTO with WITH, UNION and its sisters, a query that is done in steps, or files of another library. The answer of the query goes in as VALUES.
- CASE beside a sign (`CASE ... END * 2`), and COALESCE, VALUE, IFNULL and NULLIF in the condition of a CASE.
- A correlation name that is the name of the library.
- Still refused: a CASE inside of the condition of a CASE (until v0.1-dev89).

Check: `rexx tests/test_sqlwork.rex` (79 checks). 2,153 random statements were put to it and to SQLite: 2,143 gave the same, none another answer, 10 were refused.

### Queries that are done in steps: WITH, tables in brackets, sums of what is computed; since v0.1-dev86

    WITH C (ID, TOTAL) AS (SELECT ID, SUM(QTY) FROM ITEM GROUP BY ID) SELECT I.NAME, C.TOTAL FROM C JOIN ITEM I ON I.ID = C.ID
    WITH R (N) AS (SELECT 1 FROM ITEM WHERE ID = 1 UNION ALL SELECT N + 1 FROM R WHERE N < 5) SELECT N FROM R
    SELECT ID, MAX(QTY * 2) FROM ITEM GROUP BY ID HAVING NOT (COUNT(*) = 2)
    SELECT I.NAME, P.COST FROM SHOP/ITEM I JOIN OTHER/PRICE P ON P.ID = I.ID

- **Repaired: v0.1-dev85 refused ORDER BY over a join** when a column of the files can be NULL (SQL9010, "ORDER BY expression is not implemented"). A fault of that version; v0.1-dev84 and older did it, with NULL at the wrong end.
- **Repaired: `FROM ITEM A, ITEM B WHERE A.ID = B.ID`, one file twice behind a comma, gave wrong rows without an error** in every version before (the WHERE counted as if both were one; a fault of NoSQLServer, which gets a JOIN from us now). With JOIN it was always right.
- New: WITH, several in one, with names of columns, and one that reads itself by UNION ALL; a SELECT in brackets behind FROM, JOIN, a comma or TABLE, with names of its columns; MIN, MAX and COUNT of an expression; HAVING with NOT; CASE in the WHERE of a SELECT, and over a join; EXISTS and NOT EXISTS beside AND and OR; files of several libraries in one query; sums over `FROM A, B`; CROSS JOIN.
- How: the parts are written to files of QTEMP (ZQT1, ZQT2, ...), which are gone when the statement ends, also after an error. A job that looks into QTEMP from another side while the statement runs would see them. Rights and locks of the real files count as before. This costs time with large files: nothing of a step uses an index of the file it came from.
- Limits, ours: a WITH that reads itself ends after 1,000 rounds (SQL0084); a column of a step has a name of at most 10 characters; a number in it has 31 digits.
- Not there, and refused: EXISTS with more than one comparison with the outer file, beside AND or OR.
- RCVRNG of APYJRNCHG and RMVJRNCHG: see there.

Check: `rexx tests/test_sqlwork.rex` (55 checks). 2,144 random queries were put to it and to SQLite: 2,099 gave the same, none another answer, 45 were refused.

### Fields without a value (NULL); since v0.1-dev85

- **A column of CREATE TABLE without NOT NULL can be NULL**, as on an IBM i; one of the primary key cannot. In DDS of a physical file it is ALWNULL, and DFT(*NULL) makes it the first value. A table that was made before v0.1-dev85 keeps its NOT NULL.
- An INSERT that leaves such a column out gives it no value. Before, that was refused with SQL0407.
- **A program (RPG, COBOL, PL/I, CL, CICS) and a key see the first value of the type: blank or 0.** A program that changes the record and leaves that field alone keeps the NULL; one that writes to the field gives it a value. This is ours: on the machine a program that is not compiled for null values (ALWNULL) gets a data mapping error for such a record. %NULLIND is not modelled.
- NULL is the highest value in ORDER BY, as in Db2; NULLS FIRST and NULLS LAST are taken.
- Journal, ROLLBACK, savepoints, APYJRNCHG and RMVJRNCHG, save and restore, CPYF, CRTDUPOBJ and a start after loss of power keep the difference between NULL and 0 or blank. DSPFFD, QSYS2.SYSCOLUMNS and SQLCOLUMNS tell which columns can be NULL. DSPPFM shows the first value.
- VARLEN in DDS of a physical file is taken: the column is VARCHAR. CPYF CRTFILE(*YES), RNMOBJ and MOVOBJ of a table with a VARCHAR column were refused until v0.1-dev84 (CPF7302), and work.
- ORDER BY a column or a calculation that is not in the list, also beside one that is.

Check: `rexx tests/test_null.rex` (71 checks). 1,600 random queries over data with NULL were compared with SQLite, none different.

### Queries: wrong answers mended, and UNION; since v0.1-dev84

**In every version before, these gave a wrong answer without an error.** They were found by 2,000 random queries that were also given to SQLite
(the data had no NULL, see below); after the repair none of the answers was different.

- **Small letters.** `select id from item where id in (select id from ords)` found nothing, and with NOT IN nothing either. Names are turned into capitals now, as Db2 does; texts in quotes stay.
- **Two columns of one name**, as in `select i.name, o.name`: the second was NULL. `select *` of a join mixed the values of columns with one name.
- **UNION** with columns of different names or with something computed gave NULL or lost rows, and UNION ALL dropped doubles.
- **`HAVING ID = 1`**, a column without a sum, gave no row; `SUM(QTY) + ID` gave NULL; also in a subquery, where NOT IN then found everything. The cause is in NoSQLServer v0.94-dev20 and is still there; the platform asks it in another way.

New: UNION, EXCEPT and INTERSECT are put together by the platform (src/As400Query.cls), with ORDER BY, OFFSET and FETCH FIRST for the whole. ORDER BY a number.
ABS, MOD, SIGN, CEILING, FLOOR, POWER, SQRT, INTEGER; COALESCE, IFNULL, VALUE and NULLIF in WHERE. A query without a record shows its own columns as heading.

Not there, and refused: EXCEPT ALL. WITH, CASE in WHERE and MIN, MAX or COUNT of an expression came with v0.1-dev86.
(Until v0.1-dev84 no column of a file could be NULL; see below.)

Check: `rexx tests/test_query.rex` (57 checks).

### The order of arithmetic; since v0.1-dev82

It names nosqlserver v0.94-dev20 (Claude (Opus 5.6), on Tom Dyer's yes of 1 January 2027). **Until v0.1-dev81 an SQL expression with two or more operators
was worked out in the wrong order in SELECT and in UPDATE ... SET and INSERT**: 2 * C + 1 with C = 3 gave 8, and 8 was stored, without a message. WHERE was right
since v0.1-dev63. Numbers that were stored so are not mended: work such columns out again. RPG, COBOL, CL and PL/I do their own arithmetic and were not touched by it.

### QTIME and QDATE; since v0.1-dev70

RTVSYSVAL gives QTIME as HHMMSS with the thousandths behind it (nine digits; a variable of six holds HHMMSS), and QDATE
as the system value QDATFMT says: MDY, DMY or YMD with six digits, JUL with five. Before, they were hh:mm:ss and
yyyymmdd, which a CL program written for OS/400 reads wrongly. Found by lane plan42-harvest (REQ-00018425). A program
written for the old form must be changed. DSPSYSVAL and WRKSYSVAL show the same digits, without the signs between them
that OS/400 puts there. Check: `rexx tests/test_commander.rex`.

### PL/I v0.61; since v0.1-dev69

No line of this package changed but in integration.json. It names oorexx_pl1_interpreter v0.61 (lane rexxmas-pl1;
v0.47 before). That lane reports silent wrong values in earlier versions, mended since: F(w,d,p) and E(w,d,s) in EDIT
ignored their third value (v0.50), DATETIME ignored its pattern (v0.52), a BYVALUE parameter changed the caller's
variable (v0.55). A program may now stop where it ran before: from v0.56 an array or structure that does not fit the
declaration of the parameter is refused, from v0.54 a byte-order attribute against the machine's own, from v0.59 a
REGIONAL file. All 50 suites here pass unchanged. Check: `rexx tests/test_pli.rex` (164 checks).

### PL/I v0.47; since v0.1-dev68

No line of this package changed but in integration.json. It names oorexx_pl1_interpreter v0.47 (lane rexxmas-pl1;
v0.34 before). That lane reports wrong values in earlier versions, mended since: LINENO(f) and PAGENO(f) answered for
SYSPRINT (v0.38), a pointer to ended AUTOMATIC storage still gave the old value (v0.39), and a view of a structure
member behind alignment padding read the padding (v0.44). From v0.46 a store that would put data into padding is
refused (PADDING_WRITTEN), so a program that did that now stops.
Check: `rexx tests/test_pli.rex` (164 checks).

### Exact numbers, and PL/I v0.34; since v0.1-dev62

No line of this package changed but in a test. It names two newer packages:
- nosqlserver v0.94-dev18 (Claude (Fable 5.2), on Tom Dyer's order). Numbers are worked out with 40 digits, not nine:
  `SUM` over 99999999.99 gave 100000000, and `AMT = 100000000000000.02` found a row with `.01`. Both are right now.
  A text with SQL words in it is a text (`WHERE NAME = 'a LEFT JOIN b'` was refused). A subquery for one value works
  in the WHERE of a SELECT (`WHERE N = (SELECT MAX(N) FROM f)`). A file made from this version on keeps a carriage
  return inside a text; an older file loses it as before.
- oorexx_pl1_interpreter v0.34 (Claude (Fable 5.2), lane rexxmas-pl1; v0.26 before). Up to v0.33 the INITIAL list of a
  member of an array of structures gave every element the first value, without a word:
  `DCL 1 RATE(8), 2 CODE CHAR(3) INIT('AUD', 'CAD', ...)`. A PL/I program here that has such a table ran with a wrong one.
All 49 suites pass on both unchanged. Check: `rexx tests/test_powerloss.rex` (127 checks).

### As Db2: VARCHAR compares, a number must fit, VALUES; since v0.1-dev61

The package names nosqlserver v0.94-dev17 (Claude (Fable 5.2), on Tom Dyer's order). One line of this package changed
(as400SqlRefused knows the new refusal). What it brings here:
- A VARCHAR (a field with VARLEN) compares without the blanks at its end: `V = 'AB'` finds `AB  `, two VARCHAR compare
  so, and a join takes them as one key. The blanks are kept (`LENGTH(V)` is 4). Until v0.1-dev60 it compared exactly.
- A number must fit its field. `1000` in DEC(5,2) is refused with SQL0406, in INSERT and in UPDATE, written or computed;
  nothing is kept. Digits beyond the decimal positions are cut off without an error (`1.239` is `1.23`), as Db2 does on
  assignment. A DEC(5,2) is shown with its two positions (`1.50`). Until v0.1-dev60 any number was kept.
- `VALUES 1 + 2` and `VALUES (USER, 'A' || 'B')` are statements, at RUNSQL.
A file made by an earlier version is not changed by this: make it again to get it. For a program nothing changes.
Not as in Db2: DISTINCT, GROUP BY and UNION take `AB` and `AB  ` in a VARCHAR as two values; the two bytes of length
that a program sees before a VARLEN field are not modelled. Nothing was compared with a real machine.
Check: `rexx tests/test_powerloss.rex` (118 checks).

### CHAR is CHAR, since v0.1-dev60

An A field of a file is CHAR(n) in the database now: n characters, filled with blanks, as on a real machine. Until
v0.1-dev59 it was VARCHAR(n), so `NAME || 'X'` with `AB` in CHAR(5) gave `ABX`; now it gives `AB   X`, `LENGTH(NAME)` is 5,
and `NAME = 'AB'` still finds it. A column that CREATE TABLE made as VARCHAR(n) is a field with the DDS keyword VARLEN
and stays VARCHAR(n): `V || 'X'` is `ABX`. What changes for a program: nothing. `As400PhysicalFile~rows` gives a CHAR
field without the filling blanks, as before, and the program fills its own field by its length. A file made by an
earlier version stays as it was made (VARCHAR for every A field) and works as before; make it again to get CHAR.
The package names nosqlserver v0.94-dev16 for it (Claude (Fable 5.2), on Tom Dyer's order): comparing two columns of one
table (`WHERE C = V` failed in every version of the database), a CHAR on either side of a comparison, and TRIM, CONCAT,
LEFT, RIGHT, LENGTH in WHERE. As in Db2: `C LIKE 'AB'` does not find `AB` in a CHAR(5), `C LIKE 'AB%'` does.
In v0.1-dev60 a VARCHAR compared exactly (`V = 'AB  '` did not find `AB`); since v0.1-dev61 it compares as Db2 does, see above. DDS with VARLEN written by hand makes a
VARCHAR too; the two bytes of length that a program sees before a VARLEN field on a real machine are not modelled.
Check: `rexx tests/test_powerloss.rex` (103 checks).

### nosqlserver v0.94-dev15, since v0.1-dev59

Tom Dyer ordered the next repairs in the database's Db2 flavour itself; they are in nosqlserver v0.94-dev15 (Claude (Fable 5.2)),
which this package names. What it brings here, with no change to this package but one line:
- `INSERT INTO a [(columns)] SELECT ... FROM b`, with `*`, expressions and WHERE. It said "INSERT requires VALUES".
- Any expression as an item of SELECT without AS: `SELECT NAME || WIDE`, `SELECT N + 1`. It said "Invalid projection".
- Rows and columns that change places in one UPDATE (`SET A = B, B = A`), and a number that moves over the next one
  (`SET N = N + 1` in every row), also in a file without a key. Each row gets what was computed from the row as it was.
- The database measures a text itself now; its refusal is SQL0404 here as before (the one line: as400SqlRefused).
- USER and the other special registers also in the list and the WHERE of SELECT and in the WHERE of UPDATE and DELETE.
In v0.1-dev59 an A field was still VARCHAR(n) in the database; since v0.1-dev60 it is CHAR(n), see above.

### nosqlserver v0.94-dev14, since v0.1-dev58

The package named nosqlserver v0.94-dev1 until v0.1-dev57. All suites pass on v0.94-dev14 unchanged. USER and CURRENT USER
are the user of the job in every statement (`As400LibraryDatabase~run(sql, user)`); before, the database knew only QSYS.

## Limits

- One job runs at a time. Batch jobs run when an interactive job is at rest.
  What a program wrote before it failed stays, as on the machine; with commitment control ROLLBACK takes it back.
- Deleted records leave no gap: relative record numbers close up between two runs.
- All rows of a program's files are read at the CALL. That suits thousands of records, not millions. A program needs *READ
  to a file that it only writes.
- Adopted authority is that of the program that is called first; programs it calls inside the emulator add none.
- A VARCHAR column is a field of fixed length for a program. A date or a BLOB is refused.
- One SQL statement uses one library. A calculation and a computed text in UPDATE work with and without a key since v0.1-dev58.
  INSERT ... SELECT is there since v0.1-dev59.
- With LVLCHK(*NO) a program sees the file as it is now, by field names; on the machine it sees the old record layout.
- A program that uses two ways to one table (a physical and a logical file) and writes to one of them is refused.
- SQL over logical files is not there, and a program reads no file with several formats.
- Text is what the emulator's code table can turn both ways: an accented letter in DFT(X'..') is refused.
- Not there: writers. A form type is kept and shown, and nothing asks for it.
- The servers have one thread: a program that computes keeps the others waiting.
  No device names of the client's choice (RFC 2877), no attention key, 24 by 80 only.
- Routes are kept and looked up (network~routeTo), and nothing here opens a connection outwards yet.
- The message texts are ours. The most used CPF numbers were checked against public material in v0.1-dev66; [docs/cpf-check.md](docs/cpf-check.md) says which are right, which were changed and which are still unproven.
