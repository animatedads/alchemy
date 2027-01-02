# Cornerman Cage v0.1-dev17: draw a network, switch it on, build on it, test it, break it

## dev17 (2 January 2027; architecture Tom Dyer, code Claude (Opus 5.6))

Claude Haiku 5.5 worked through three examples, one run each, as a customer's LLM would. The judge ran the checks of the example again, and once more after the network was switched off and on.

| example | its checks | after off and on | turns | cost |
|---|---|---|---|---|
| `site` | 4 of 4 | 4 of 4 | 14 | 0.70 cents |
| `service` | 3 of 3 | 3 of 3 | 11 | 0.54 cents |
| `web` | signed on, read from the log | not kept: a sign-on ends with the power | 5 | 0.21 cents |

One run is one run, not a rate. What it ran into:

- An access list with a network and a wildcard mask (`deny tcp 10.0.10.0 0.0.0.255 ...`) matches nothing at the Cisco switch v3.6.2. Until that is mended write `host 10.0.10.50` or `any` (reported to its author, REQ-00019253).
- `keep` said "8 not kept" and not why. Now it says so: typed by tests, at a terminal or in a browser, power and cables. Numbers only.
- `service` could not tell the service from the program that was started by hand. A fourth check does. What Haiku had kept passes it as well, also after a power failure of WEB.
- The check of `web` failed when somebody had signed on. Mended, and a second check asks for the sign-on.

Neighbours now: machines v0.1-dev72, Virtual AD v0.1-dev51.

## Make it a service (dev15, 2 January 2027; architecture Tom Dyer, code Claude (Opus 5.6))

Open the example `service`. A page that somebody started by hand is gone after each power failure. Make it a service, then take the power from WEB and give it back:

    WEB: pkill python3
    WEB: printf '[Service]\nWorkingDirectory=/srv/stock\nExecStart=/usr/bin/python3 -m http.server 8080\nRestart=on-failure\n[Install]\nWantedBy=multi-user.target\n' | sudo tee /etc/systemd/system/stock.service
    WEB: sudo systemctl enable --now stock

- Services, owners of files and sudo are those of the virtual Linux (lane steel-cage-machines, v0.1-dev68). It models Debian; no running systemd was compared.
- Neighbours now: Steel Cage v0.1-dev12 with AlchemyOS4 v0.1-dev96, Virtual AD v0.1-dev50, Ganger v0.1-dev32, browser v0.1-dev47.

## Build a web site (dev13 and dev14, 1 January 2027; architecture Tom Dyer, code Claude (Opus 5.6))

Open the example `site`. Two parts of a network, a router between them, and a Linux machine WEB that should serve the shop's pages. Three of its four checks fail until it is built:

    WEB: sudo apt-get install nginx
    WEB: echo '<title>Our shop</title><h1>Our shop</h1><a href=prices.html>Prices</a>' | sudo tee /var/www/html/index.html
    WEB: echo '<title>Prices</title><p>BOLT 0.33' | sudo tee /var/www/html/prices.html
    PCW: open WEB

in this order, as the folder comes with nginx, and an access list on CORE that closes port 8080 to the office. `keep` makes it stay.

- The web servers are those of the virtual Linux (lane steel-cage-machines, v0.1-dev64): `python3 -m http.server PORT &`, and nginx on Debian and Ubuntu. Not a real nginx: one server block, and what it does not know it names.
- To check port 22, use `nc -zv WEB 22` from another Linux. The browser cannot tell an open port 22 from a blocked one.
- The virtual Windows has no web server.

## Web pages in the cage (dev12, 1 January 2027; architecture Tom Dyer, code Claude (Opus 5.6))

**A PC with a web browser** (kind `browser`). Every AS/400 here has its administration pages at port 2001: jobs, output, messages, users, files, SQL, a command line, HTTP servers of your own, a 5250. Open the example `web`, switch it on, click PCW, press Open. Sign on as QSECOFR, password SESAME.

For an LLM it is the tool `web`: open, fields, click; the page comes as text, what can be used with numbers. Typed as lines, in a check or with `type`:

    open PROD:2001
    fill User name = QSECOFR
    fill Password = SESAME
    click Sign on

- The browser is the estate's own (oorexx_browser v0.1-dev47; Muse and Claude), the pages are AlchemyOS4's (v0.1-dev96; lane as400-platform). Ours is the wire between them: each request goes over the cables, so a cut cable or an ended server is felt.
- It reaches this network and nothing else: no public name, no https, no file.
- Scripts of a page run in the browser in the cage. Your own browser gets a list of harmless elements and builds the page from it; nothing of a machine runs there. Pictures are shown as their words.
- What is typed in a password field is never shown and never kept. Nothing typed at a browser is kept as setup.

## Build and test (dev11, 1 January 2027; architecture Tom Dyer, code Claude (Opus 5.6))

Every network has a test sheet. On the page it is under **Tests**; for an LLM it is the tools `check`, `sheet`, `test`, `keep` and `play`.

1. **Draw** the network and switch it on.
2. **Write checks**: what is typed at a machine, and a text that the answer must hold. On the page, type a command and press *Make the last one a check*.
3. **Build** by typing at the machines, and run the tests until they pass. For each check you see what was typed, what was expected and what came.
4. **Keep what you built.** It becomes the setup, and is done again at each switching on. Without it, what was built is gone when the network is switched off.
5. **Break it**: write faults on the sheet and begin the match. The network goes back to its start, all checks must pass, then the faults are done. Who plays sees the call, not the faults.

Ready to open: `build` (three checks, and nothing is built yet), `3am` and `blackout` (two matches, after those of oorexx_steel_cage).

The sheet is in the text of the network, in lines that the core reads as comments:

    #! call    The clerk cannot sign on to PROD.
    #! setup   WEB: echo hello > index.html
    #! check   the web server reaches PROD = WEB: ping -c 1 10.0.20.10 => , 0% packet loss
    #! check   nobody can copy files = WEB: nc -zv 10.0.20.10 21 !> succeeded
    #! late    the dead switch stays dead = CORE1: show running-config => CORE1 is off
    #! same    the switch is as it was meant to be = CORE: show running-config
    #! fault   CORE: configure terminal; interface GigabitEthernet0/1; shutdown; end
    #! fault   power off NODEB

`late` and `same` count in a match only. A check with `!>` fails at a machine without power: its silence proves nothing.

What you should know:

- A check really types its line, and what it changes stays. Write checks that only look.
- What is typed at a 5250 or 3270 is never kept, as it can hold a password. Build there by CL at the system's console.
- The faults are hidden, not locked away: `read` with `faults` shows them, and every result says so from then on. The checks can be read, and they are a hint.
- A test of more than about 20 seconds answers in parts (`more`, `next`).
- Tried by an LLM (1 January 2027, dev11, Claude Haiku 5.5, one run each): `build` all 3 checks, kept, and still right after off and on, 7 turns, 0.3 cents; `3am` all 10 checks without reading the faults, 10 turns, 0.7 cents. One run is one run, not a rate.


**dev10 (1 January 2027, Claude (Opus 5.6); architecture Tom Dyer):** newer parts, no new tool and no new card. Steel Cage v0.1-dev8, machines v0.1-dev54, Virtual AD v0.1-dev38, Ringer v0.22-dev5, Ganger v0.1-dev17. The machines learned much since dev37: on Linux `tar`, `scp`, `useradd`, `diff`, `nc -z`; on Windows `netstat`, `sc query`, `tasklist`, and services that open and close their ports. What they still do not model says so. Not tested: a compiled .NET program on a Windows machine, which needs a folder of the host and is refused here.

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
- `CageSheet`: the test sheet. `CageTrial`: setup, tests and matches, in the sealed process.
- `CageService`: 29 tools (dev6: `user`, a user for people on machines of a kind whose card has the word `users`; Steel Cage core v0.1-dev7 makes it). The page has no way that an LLM does not have. `CageTools` is the one place that says what they take; the manifest is made from it.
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

- `sh run_tests.sh`: 45 for the design, 44 for the test sheet, 71 and 43 for the tools with real networks (all twelve examples stand), 31 with mouse and keyboard in a browser.
- `sh run_cornerman.sh`: Cornerman dev44, this plugin in its own MI and the keeper as three programs. An LLM's calls over HTTPS build a pair, switch over, cut and rewind; another customer finds nothing; the page works in Cornerman's frame.

## Limits

- One person at a time in a network. No real model has worked with these tools yet.
- Names are not resolved between machines (`ssh WEB`): use the address. A domain controller does answer names.
- A console shows a command's text when it is finished, not while it runs.
- Tested in Chromium. Not in Firefox or Safari.
