# Clean-room GDDM for MVS 3.8j TK5 on Hercules — install state

Date: 27 Dec 2026. Status: Hercules BUILT, TK5 installed and BOOTED twice
headless, TN3270 verified with clean disconnect + fresh reconnect, second
boot shut down via TK5's own shutdown/poweroff scripts.

## What is installed

- SDL-Hercules-390 Hyperion 4.9.1.1-SDL-ge4b3c8b, built from clone in
  hyperion-src/ (Tom approved building it 27 Dec), installed to
  hercules-install/. Binary: hercules-install/bin/hercules.
  Build note: bundled libltdl absent, no libltdl-dev here; ltdl-shim/
  provides header + libltdl.la + symlink to system libltdl.so.7.
- MVS 3.8j TK5 **Update 5** (not r6: herclogo.txt and scripts/tk5.rc both
  say "Update 5"; changes.txt mentions Hercules 4.8, SLIM V2). Zip supplied
  by Tom via Google Drive: mvs-tk5.zip, 476 MB,
  SHA-256 710d002843631322810a276dd42c793fda458548dc64d86e2914a62db7425f84.
  This differs from the Update 6 hash recorded earlier from
  mvslovers/mvs-docker issue 57 — consistent with this being Update 5.
  Unpacked to tk5/mvs-tk5/ (593 MB, 15 DASD volumes, IPL volume TK5RES
  unit 390).

## Two terminals — both required (Tom, 27 Dec)

IPL needs two terminals: the master console AND a 3270 session.

1. **Master console**: Hercules integrated console (device 0009, 3215-C
   via conf/intcons.cnf). In daemon mode (`hercules -d`) console input is
   prefixed `/` (e.g. `/d t`, `/r 00,clpa`); Hercules commands are bare
   (e.g. `ipl 390`, `script scripts/shutdown`). TK5's unattended scripts
   (HERCULES_RC=scripts/ipl.rc) answer IEA101A and drive IPL automatically
   via hao targets; watch for HHC00010A prompts if a reply is owed.
2. **3270 session**: TN3270 to port **3270** (CNSLPORT in conf/tk5.cnf),
   devices 00C0-00C6 (VTAM) / 03C0-03C7 (TCAM). Hercules logo screen
   first, ENTER gives the VTAM logon screen (CUU 0C0 etc.), then TSO
   logon (HERC01 etc. per TK5 docs).

   Intended operator interface is the estate ooRexx terminal machine
   (oorexx_terminal_machine, lane terminal-machine): field location —
   presentation space, fields, cursor, AID — not telnet text scraping.
   It was not obtainable from the local estate copy during this install,
   so verification used a minimal raw TN3270 client; prefer the terminal
   machine for real IPL/logon work.

### Disconnect cleanly — or lose the terminal (Tom, 27 Dec)

If a 3270 session is not disconnected properly it goes dead: the device
stays attached/busy and you cannot log on again (ChatGPT Codex failure).
Always: logoff TSO / VTAM logoff first, then close the TN3270 connection,
then verify a fresh connection gets the Hercules logo and a new logon
screen before walking away. Never leave dead sessions attached. Verified
27 Dec: two sequential connections to 00C0, each closed cleanly
(HHC01022I), second connection got logo + VTAM screen normally.

## Start / stop

Start (headless, unattended IPL, from tk5/mvs-tk5/):

    HERCULES_RC=scripts/ipl.rc ../../hercules-install/bin/hercules -d -f conf/tk5.cnf

ipl.rc issues `ipl 390`, answers IEA101A (empty reply = defaults), and
tk5.rc prints the TK5 banner when MVS038J initialization completes.
Boot to "system initialization complete" took ~96 s on this VM.
Ports: 3270 TN3270, 8038 Hercules HTTP console, 3505 card reader socket.

Automated boot+verify+shutdown driver: ../boot_tk5.py (boots, TN3270
check with clean disconnect + fresh reconnect, then shutdown/poweroff).

Stop cleanly (from Hercules console): `script scripts/shutdown`
(waits 30 s, `/f bsppilot,shutnow`, JES2 stop via hao on HASP099/HASP085,
QUIESCE), then `script scripts/poweroff` (stopall, sysclear, quit).
Do not just `quit` Hercules on a live MVS except in emergency — first
boot here ended that way; second boot used the proper sequence. Note:
on the second boot MVS shutdown completed and poweroff script ended,
but the Hercules process lingered (card-reader socket still listening)
and had to be quit/killed after MVS was already down. No sessions left
attached; all ports closed afterwards.

## Console / jobs

- MVS commands from Hercules console with `/` prefix; replies `/r nn,...`.
- Jobs: submit via card reader socket port 3505 (device 000C, sockdev
  ascii trunc eof), or TSO SUBMIT, or TK5 HTTPD/FTPD once up. Printer
  output lands in prt/prt00e.txt etc.; hardcopy log log/hardcopy.log.
- Hercules HTTP console on port 8038 for device/CPU status.

## Boot evidence (boot-2026-12-27.log)

    IEA101A SPECIFY SYSTEM PARAMETERS FOR RELEASE 03.8 .VS2
    $HASP493 JES2  QUICK-START IS IN PROGRESS   (warm-start on 2nd boot)
    IST020I  VTAM INITIALIZATION COMPLETE
    $HASP373 TSO      STARTED
    MVS038J MVS 3.8j TK5 system initialization complete CN=00
    HHC01018I 0:00C0 COMM: client 127.0.0.1 devtype 3270: connected
    HHC01022I 0:00C0 COMM: ... connection closed by client
    *** Shutdown sequence initiated, please logoff now ***
    BSPPILOT - Immediate Shutdown was requested

Full log: boot-2026-12-27.log in this directory.

## GDDM v0.1 built and tested on TK5 (27 Dec 2026)

Design: GDDM-DESIGN.md. Source: gddm/GDDM370.asm (S/370 assembler,
entries FSINIT FSTERM GSCLR GSMOVE GSLINE GSCOL GSCHAR GSWAIT GSSEG
GSSEND GDDM), test gddm/GDDMTEST.asm, driver gddm/run_gddm.py
(boot, submit build+test jobs via card-reader socket 3505 as
HERC01, TN3270 clean-disconnect check, shutdown).

Evidence (job 27/28 and later runs): ALLOC/ASM/LINK RC=0000,
GDDMTEST ASM/LINK/RUN RC=0000, "GDDMTEST ALL CALLS RC=0".
Library in HERC01.GDDM.LOADLIB (RAKF refuses unqualified GDDM.*).
Output records (hex, one per line) in gddm/gddmtest.hex: erase/reset,
box picture, segment diagonal picture, text record "GDDM ON TK5 LIVE",
colour-only picture from CALL GDDM code 6.

Replay witness (terminal machine candidate23-gddm1, inbox submission
20261227T123024Z, AlchemyObject from alchemy git
packages/alchemy_objects_v0.8 plus crypto/json on REXX_PATH):
`rexx tools/gddm_screen_replay.rex gddmtest.hex screen.ppm symbols.pbm
text.txt` -> PASS replay 5 records. screen.ppm 800x480 (terminal
machine canvas; 3179-G picture contract is 720x384, coordinates map
inside it), red box+diagonal 2,287 pixels, text.txt shows
"GDDM ON TK5 LIVE". Candidate23 synthetic example also PASS 2 records.
Candidate18 zip lacks AlchemyObject.cls; probe fails rc=213 without
estate dependencies. Live TN3270 graphics negotiation not yet done;
terminal-machine probe still blocked by missing dependencies in zip,
fallback raw TN3270 clean disconnect + fresh connection verified.
