# AlchemyOS4: your first hour

Architecture: Tom Dyer. Code: Claude (Fable 5.2); this guide: Claude (Sonnet 5.6), 31 December 2026.

AlchemyOS4 is a clean-room lookalike of an AS/400, written in ooRexx. Nothing in it has been compared with a real IBM i, so a tester who knows the real one is what we need most.

The answers below were copied from a run on Linux x64 with ooRexx 5.3.0. Yours will differ in dates, job numbers and passwords. Not tried on a Mac or on Windows.

You need the whole repository, and `rexx` on your PATH. Every command is typed in the folder of this package (the one with `as400.rex`). `/tmp/sys` is the folder where your machine keeps itself; to start afresh, use a new folder.

## 1. Set the paths (once in each new shell)

    . ./os4env.sh

A dot, a blank, the name. It prints `23 folders, 0 missing` when all is there, and a line with MISSING for each folder that is not. On Windows: `os4env.cmd` (never run by us on Windows: please say what happens).

## 2. Put the example shop into the machine

    rexx as400.rex /tmp/sys attach examples/SHOP

    Library SHOP is created.
    SHOP/STOCK *FILE is created.
    ...
    SHOP/LISTING *PGM RPGLE is created.

## 3. Run its job

    rexx as400.rex /tmp/sys run "CHGCURLIB SHOP" "CALL STOCKRUN" "DSPSPLF 1" "DSPPFM STOCK"

    The current library is SHOP.
    Spooled file STOCKRUN number 1 is in QGPL/QPRINT.

then the printed report, which ends with

    ALL             1,224.75

## 4. Look at the data

The same command ends with the four records:

    WAREHOUSE  ITEM    ONHAND  PRICE
    GLA        WIDGET      40  12.50
    EDI        BOLT      1200   0.35
    GLA        GASKET      25   4.99
    EDI        WASHER    9000   0.02
    4 records

## 5. What is in the library

    rexx as400.rex /tmp/sys run "WRKOBJ SHOP/*ALL"

Six objects: CUSTMNT and STOCK (*FILE), FILL, LISTING, MAINT and STOCKRUN (*PGM).

## 6. SQL

    rexx as400.rex /tmp/sys run "RUNSQL SQL('SELECT ITEM, ONHAND FROM SHOP/STOCK WHERE ONHAND > 100')"

    ITEM    ONHAND
    BOLT      1200
    WASHER    9000
    2 records

## 7. Ask for what is not there

    rexx as400.rex /tmp/sys run "DSPPFM SHOP/NOSUCH"
    rexx as400.rex /tmp/sys run "NOSUCHCMD"

    CPF9801: There is no NOSUCH type *FILE in SHOP.
    CPD0030: There is no command NOSUCHCMD in *LIBL.

If you know what a real machine answers, tell us.

## 8. Sign on at the screen, without a terminal emulator

    rexx as400.rex /tmp/sys screen

The sign-on screen is printed. Type these lines, one at a time (the password stays blank here):

    USER=QSECOFR; ENTER
    DSPLIBL
    ENTER
    F3

You get the main menu, the library list (QSYS, QGPL, QTEMP), the menu again, and F3 signs off. Ctrl-D ends.

## 9. A real 5250 terminal and FTP

    rexx as400.rex /tmp/sys serve

    TN5250D listens at 127.0.0.1:2323.
    FTPD listens at 127.0.0.1:2121.
    The password of this run, for every user: ..........

In a second shell: `tn5250 127.0.0.1:2323`, user QSECOFR, the password it printed. Ctrl-C in the first shell ends the servers. The three lines were seen here; we had no tn5250 on this machine, so tell us what your terminal does.

## 10. A program of your own

Make a folder `mine` anywhere, with a file `HELLO.clp` in it:

    PGM
    DCL VAR(&WHO) TYPE(*CHAR) LEN(10) VALUE(WORLD)
    DCL VAR(&TEXT) TYPE(*CHAR) LEN(20)
    CHGVAR VAR(&TEXT) VALUE('HELLO ' *CAT &WHO)
    SNDPGMMSG MSG(&TEXT)
    ENDPGM

    rexx as400.rex /tmp/sys attach /path/to/mine
    rexx as400.rex /tmp/sys run "CALL MINE/HELLO"

    Library MINE is created.
    MINE/HELLO *PGM CLP is created.
    HELLO WORLD

The folder's name becomes the library's name.

## What to send back

The command you typed, what came, and what you expected; your operating system and `rexx -v`. Send it to the mailing list where you read about this, or to Tom Dyer. A message number or wording that differs from the real machine is a useful report by itself.

## If you have only some of the packages

Everything above and `sh run_tests.sh` expect the whole repository. One test needs packages that integration.json does not name: tests/test_doors.rex starts a directory with oorexx_secret_broker_v0.2 and oorexx_crypto_v0.8.3, which it looks for in the folder of the packages (ESTATE_PACKAGES). Without them it ends with ALC0085. (Found by the PATCH chat, 1 January 2027.)
