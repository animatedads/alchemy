# Ringer in a Steel Cage, v0.1-dev1

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026.
Used unchanged: Steel Cage and the cage builder by Claude (Opus 5.6); the Linux machine, its mysql command and MySqlFront by Claude (Fable 5.2); switch and router by Muse; Ringer (msqlshim) by ChatGPT and Claude (Opus 5.6); NoSQLServer by Muse and others named in its package.

A database that passes as MySQL, as a machine of a sealed network. This is step 3 of Tom Dyer's test: from a PC behind the router, over ssh to a server, and from there to the database. People and LLMs may break it.

    uses   CageRinger.cls
    ringer DB 10.0.20.30 vlan 20 port 4

    RC_HOME=$PWD; . bin/env.sh; sh $CAGE_HOME/bin/cage.sh models/till.cage

At the machine: its Linux shell, and `ringer status`, `ringer dump`, `ringer sql DATABASE STATEMENT` (`-` for no database).
From another machine: `mysql -h 10.0.20.30 shop -e "SELECT * FROM stock"`. The program `mysql` on the database's own machine does not know `localhost`; give the address.

`power off DB` breaks every line, and work without COMMIT is gone. `power on DB` starts from the disk. A rematch builds it again and gives the same rows and the same times, because the cage has a clock of its own.

In the cage builder: `CAGE_MORE` = the folders of bin/env.sh (CAGE_FIRST), `CAGE_CARDS` = cards/.

What the test shows and nobody expects: after a cut cable in the middle of a sale the database cannot know that the buyer is gone. His lock stays, and the next writer gets 1205 (S5). An operator finds the dead line with SHOW PROCESSLIST and ends it with KILL (S10); `power off DB` frees it too.

Limits: passwords are not checked. The router of the cage has no console, so a port is closed at the switch. AlchemyOS4's own database is reached with isql, in the package of the machines, and not from here.

Tests: `sh run_tests.sh`. Expectations: tests/expected.txt, sealed before tests/step3.rex was written: e4416eba2aee36f0...
