# oorexx_cursed_network v0.1-dev1

A small company network that goes wrong on purpose, with a mainframe on it.

- Architecture: Tom Dyer.
- Code of this package and this text: Claude (Opus 5.6), 28 December 2026.
- The switches, `oorexx_cisco_switch` v2.9: code Muse. Used and not changed.
- The mainframe, `ibm_4361_oorexx` v0.4-dev14: code Claude (Opus 5.6). It runs MVS 3.8j TK5, which is not in this package.
- DBTEST and the DB2 gateway of the second table: code Muse. MASD75 interface: ChatGPT.

## The network

```
   PC1 (10.43.61.50)                 MVS (10.43.61.2, IBM 3172)
        |                                 |
      [SW3] ======== fibre ======== [SW1]        VLAN 10 for all stations
          \\                         //           trunks on Gi0/23 and Gi0/24
            ======== [SW2] ========              SW1 is the root of spanning tree
                       |                         one VTP domain, HOUSE
                     GATE (10.43.61.1, gateway station of the emulator)
```

The frames are real ones. MVS writes them by channel program to its 3172; they go through ports, trunks, VLANs, spanning tree and MAC tables of three switches, and come back.

## The curses, and what a ping from PC1 to MVS says

Ten pings, five small and five large. *Taken back*: whoever did it has undone it. *Repaired*: somebody who knows was called.

| Curse | What happened | Cursed | Taken back | Repaired |
|---|---|---|---|---|
| cut-cable | the fibre SW3-SW1 is cut | works | works | |
| bad-patch | 15 of 100 frames damaged | SICK 8/10 | works | |
| allowed-vlan | `switchport trunk allowed vlan 30`, without the word `add` | DEAD | works | |
| native-vlan | native VLAN changed at one end | DEAD | DEAD | works |
| duplex | full at one end, automatic at the other | SICK 7/10 | works | |
| small-mtu | a converter with MTU 576 | SICK 5/10, no large one | works | |
| port-security | a laptop in the mainframe's socket for one frame | DEAD | DEAD | works |
| twin-address | a label printer with the IP address of the mainframe | LIES 10/10 | DEAD | works |
| twin-card | a copy of the system, LAN address included | DEAD | DEAD | works |
| desk-loop | a cheap desk switch, both ends in the wall | DEAD, storm | DEAD | works |
| desk-loop-guarded | the same, with storm control | DEAD, storm | DEAD | works |
| old-switch | higher VTP revision, no VLAN 10 | DEAD | DEAD | works |

The table is the same for a PC standing in for the mainframe (that is what the tests run, on switch v2.9; v2.6 gave the same) and for MVS itself (all twelve, on switch v2.6). In all that MVS got 14,468 frames and sent 307: it heard the storms and answered what was meant for it.

LIES: the ping is answered, but not by the mainframe. That is the worst of them, because every monitor stays green.

## A DB2 transaction from MVS under a curse

DBTEST has eleven steps, from CONNECT to COMMIT. By the clock on the wall.

| Curse, from which frame of MVS on | Steps passed | Seconds | Sent again by the gateway | End |
|---|---|---|---|---|
| none | 11 | 14 | 0 | commit |
| small-mtu, 0 | 11 | 14 | 0 | commit; all its packets are small |
| bad-patch, 0 | 11 | 25 | 2 | commit; 15 frames lost |
| duplex, 0 | 11 | 27 | 0 | commit; 13 frames lost |
| port-security, 25 | 5 | 26 | 7 | DBTEST FAIL, the job ends |
| old-switch, 20 | 4 | 62 | 10 | DBTEST FAIL, the job ends |
| desk-loop, 10 | 4 | over 75 | 15 | still hanging when the run was stopped |

These are single runs, on switch v2.6. What the database held after the failed ones was not examined.

## Found with it

- In `ibm_4361_oorexx` up to dev13: a dead connection was given up, and its closed socket asked about once more; the process ended. Repaired in dev14, with a test.
- Observations on the switches: `FINDINGS.md`.

## Use

```
ALCHEMY_REPO_ROOT=CLONE sh run_tests.sh                       about three minutes, a PC stands in for MVS
rexx tests/test_curses.rex old-switch                         one curse
rexx tools/cursed_mvs.rex CONF VOLUMES STATE JOB [CURSE ...]  the same with MVS; JOB starts a program that answers ping
rexx tools/cursed_db2.rex CONF VOLUMES STATE JOB SECONDS [CURSE [AFTER]]
```

In the configuration of the machine: `lan 0600-0601 type=3172 mac=02000611BB01 connect=cisco:MVS`, for the database also `gateway=10.43.61.1 serve=37075:127.0.0.1:37075`. Register the connection first: `.S370Configuration~scheme("cisco",.CursedConnection)`.

Your own curse: a subclass of `Curse` with `id`, `story`, `bring` and `sorry`; `during` comes before every ping, `repair` says what helped. Add it to `Curse~all`.

By hand: `lab~cli("SW1","interface GigabitEthernet0/23","shutdown","exit")`, `lab~show("SW1","show spanning-tree")`, `lab~reasons` for what was lost and where.

## Limits

- Everything is in one process and nothing leaves it, except to the ports of 127.0.0.1 named in `serve=`.
- Time in the switches goes on only when frames are pumped; at most 12 rounds each time, 3 frames a round through the desk switch. A storm is therefore cut short here and would be endless in life.
- With MVS the pings use the time of the machine; the database runs by the clock on the wall.
- The behaviour is that of the emulated switches, not measured on Cisco hardware.
