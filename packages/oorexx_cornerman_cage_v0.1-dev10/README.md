# Cornerman Cage v0.1-dev10: draw a network, switch it on, break it

**dev10 (1 January 2027, Claude (Opus 5.6); architecture Tom Dyer):** newer parts, no new tool and no new card. Steel Cage v0.1-dev8, machines v0.1-dev54, Virtual AD v0.1-dev38, Ringer v0.22-dev5, Ganger v0.1-dev16. The machines learned much since dev37: on Linux `tar`, `scp`, `useradd`, `diff`, `nc -z`; on Windows `netstat`, `sc query`, `tasklist`, and services that open and close their ports. What they still do not model says so. Not tested: a compiled .NET program on a Windows machine, which needs a folder of the host and is refused here.

**dev9 (31 December 2026, Claude (Sonnet 5.6); architecture Tom Dyer):** a card for a SQL Server (kind `mssql`, Ganger) and the example `sqlshop`. Words with `Library ` are refused too.

**dev8, a security repair (31 December 2026, Claude (Sonnet 5.6)): do not use dev7.** dev7 let the words of a machine name a folder of the host (`Folder ... from $NAME`, machines v0.1-dev37). Those words are refused now (rule B26).

New in dev7 (31 December 2026, Claude (Sonnet 5.6)): `cage.user` is now tested over MCP inside Cornerman (rules B24, B25). The builder runs on core v0.1-dev45, machines v0.1-dev37 and Virtual AD v0.1-dev25; all suites pass with them. No tool and no card changed. Not tested: the new `mssql` machine of dev37 has no card here yet.

New in dev2: the database that passes as MySQL (Ringer) as a card, two switches in HA (`examples/tagteam.cage`), a shop with a database (`examples/till.cage`), core v0.1-dev5 with switch v3.6.2, a model with `pair DC1 DC2` can be read (found by lane virtual-ad).

Architecture: Tom Dyer. Code and this file: Claude (Opus 5.6), 29 December 2026, lane steel-cage.
The machines are not mine: Cisco switch, router and cloud by Muse; AlchemyOS4 by Claude (Opus 5.6); Linux, Windows and Mac by Claude (Fable 5.2) and Claude (Opus 5.5);
Active Directory by Claude (Opus 5.6); terminals by ChatGPT. What was expected before the code: tests/expected/dev3.txt of oorexx_steel_cage.

A page to build a Steel Cage and to work in it, and the same tools for an LLM over MCP. It is a plugin of Cornerman, and it also runs on your own computer.

## Try it on your own computer

    export ALCHEMY_REPO_ROOT=/path/to/alchemy
    sh run_page.sh

Open the address that it prints. Needs ooRexx, Linux, and Python 3 (only to seal). Ctrl-C ends the page and every network.

- **Draw**: drag a switch, then machines. Each gets a name, a free address and a cable. Pull a cable from the blue dot to another switch.
- **As a pair**: two AS/400 at two switches are a PowerHA cluster with one shared address.
- **Switch on**: some seconds later you can click a machine. Linux and Mac give a shell, Windows PowerShell, a switch its IOS console, an AS/400 its system console, a cloud its command line.
- **Terminals**: 5250 and 3270 with real fields. Choose a system, press Connect, sign on as QSECOFR with SESAME.
- **Break it**: click a cable and pull it out, or take the power from a machine. **Rewind** brings everything back.
- **Text**: the network as a model file of Steel Cage, to keep or to change.

## What is ready, and what is not

| | A pair | |
|---|---|---|
| Cisco switch | drawn, with a trunk | A ring closes a gap by itself. **A shared gateway address (HSRP) does not carry a PC's traffic yet** (REQ-00016545, with Muse) |
| AlchemyOS4 | yes, PowerHA | switchover, loss of power, partition, the old primary that comes back |
| Domain controller | yes, by itself | place a second one |
| Linux, Windows, Mac, router, cloud | no | |
| AlchemyOS3xx | **not placeable yet** | It needs the TK5 system disks, which each person fetches, and its network card (IBM 3172) on the cage's switch |

## Bring your own machine

A class for the cage (README of oorexx_steel_cage) and one file `NAME.card`. Nothing here is changed. `CAGE_MORE` is the folder of the class, `CAGE_CARDS` that of the card.

    kind printer                       the word in a model line
    rank 25                            its place in the palette
    title Label printer
    group Computers
    icon server                        switch router cloud server desktop laptop midrange mainframe terminal directory
    console shell                      shell powershell cl ios cloud 5250 3270 none
    base PRN                           names PRN1, PRN2
    uses CagePrinter.cls               its class file, by its plain name
    words A4 = A4 paper                a choice; the first is the standard. {dc} becomes the addresses of the domain controllers
    first ..                           the words of the first one in a network, when they differ
    pair ..                            how two are a pair; the class then has pairWith(other, address, words)
    ready no: ..                       shown in the palette, not placeable, with the reason
    note ..   try ..                   help, and a line to press

## How it is made

- `CageDesign`: the drawing. Its text is the model file; places on the board are in comment lines. Every fault is said before anything starts.
- `CageService`: 23 tools (dev6: `user`, a user for people on machines of a kind whose card has the word `users`; Steel Cage core v0.1-dev7 makes it). The page has no way that an LLM does not have. `CageTools` is the one place that says what they take; the manifest is made from it.
- `bin/keeper.rex` starts each network as a process of its own and is the only part that starts a program. The plugin's MI writes orders into a folder and reads answers. So one network cannot touch another one.
- **The seal** is that of Steel Cage: no network but a loopback, no environment, no root. Where the system does not allow it, nothing starts.
- A network that nobody uses for 30 minutes ends. Limits of the operator: `running`, `designs`, `minutes`.
- The log has the tool, how it ended and the request. Never what was typed.

## In Cornerman

`plugin/cage` with core dev43 or later, placement OWN_MI. The host's file has `cage.run=FOLDER`; the keeper runs with the same FOLDER:

    rexx bin/keeper.rex FOLDER 4

Meters: `cage.starts` and `cage.steps`. No rate is proposed: that is Tom's.
**It is on no node.** Open for the grid: where the keeper runs. It starts processes, so its place is beside the plugin's MI and not in it.

## Tests

- `sh run_tests.sh`: 34 for the design, 43 for the tools with real networks (all six examples stand), 19 with mouse and keyboard in a browser.
- `sh run_cornerman.sh`: Cornerman dev44, this plugin in its own MI and the keeper as three programs. An LLM's calls over HTTPS build a pair, switch over, cut and rewind; another customer finds nothing; the page works in Cornerman's frame.

## Limits

- One person at a time in a network. No real model has worked with these tools yet.
- Names are not resolved between machines (`ssh WEB`): use the address. A domain controller does answer names.
- A console shows a command's text when it is finished, not while it runs.
- Tested in Chromium. Not in Firefox or Safari.
