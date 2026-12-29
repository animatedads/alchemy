# oorexx_steel_cage_machines v0.1-dev4

The virtual Linux, Apple and Windows machines of Steel Cage.

Architecture: Tom Dyer. Code of this package: Claude (Fable 5.2), 28 December 2026;
src/CageMachines.cls: Claude (Opus 5.6), lane steel-cage, taken in by Claude (Fable 5.2).
Code it stands on: the shells (bash, Linux, Mac, package lists: Claude (Opus 5.5);
PowerShell and arrays: Claude (Fable 5.2); v0.23 and v0.24: Claude (Opus 5.6)),
the switch, router and hosts (oorexx_cisco_switch: Muse). README written by Claude (Fable 5.2).
Lane on Rasen Falcon: steel-cage-machines. Sphere: steel-cage-machines.

## What it is

A machine that a person or an LLM can use, and break, with nothing real behind it.
One machine is two parts that existed before:

- a world: `ShellWorld` (Linux, bash) or `WinPC` (Windows, PowerShell). It has the
  file system, the environment, the services and the shell language.
- a network card: a `VirtualHost` of oorexx_cisco_switch, plugged into the virtual switch.

`src/CageMachine.cls` joins them. A network tool typed in the shell is answered by the
card, and so by the switch, the router and everything behind it. A cut cable, a wrong
VLAN or a stopped service changes what the shell prints and its exit status.

## How to use it

```rexx
room = .MachineRoom~new
m1 = room~linux(host1, "Debian 12 with bash.")          /* host1: a VirtualLinux on the switch */
mw = room~windows(host2, "Windows Server 2022 with Windows PowerShell 5.1.")
r = m1~run("ping -c 1 10.0.10.20 > /dev/null && echo up")    /* r~out, r~err, r~status */
s = host1~bash("admin")                                  /* a session at a prompt */
say s~prompt || "ssh admin@10.0.10.20"; say s~execute("ssh admin@10.0.10.20")
say s~prompt                                             /* admin@lin2:~$ */
::requires "CageMachine.cls"
```

The context words are the ones `ShellWorld~fromContext` and `WinPC~fromContext` read.
`room~linux` and `room~windows` put a session class on the card with Muse's hook
`host~setShellSessionClass`, so `host~bash(user)` and `host~powershell(user)` give a
`CageSession`. Each line typed is in `host~shellJournal`, as before.

## New in v0.1-dev4

- **An Apple machine.** `room~mac(card, "macOS 15 with zsh.")`, and in a cage model
  `mac NAME address vlan N port N [words]` after `uses CageMachines.cls`. It is the Mac world
  that the shell files already had (zsh 5.9, /bin/bash 3.2, the BSD forms of stat, sed and wc,
  launchctl, Homebrew, /Users) joined to a card.
- **The Mac's own network tools**, class `MacNet`: `ping` (BSD text; status 0, 2 for no reply,
  68 for an unknown name), `ifconfig` (lo0 and en0), `netstat -rn`, `route -n get default`,
  `networksetup -getdnsservers Ethernet`, `nc -z host port`, and `host`, `nslookup`, `dig`,
  `hostname`, `curl`, `ssh` as on Linux. `ip` and `ss` are not on a Mac: zsh says
  "command not found", 127. `scutil`, `traceroute`, a conversation through `nc`: not modelled, 126.
  The texts are from the manual pages and general knowledge. **No Mac was compared.**
- ssh works between all Unix machines, both ways; a session on the Mac has the zsh prompt
  `admin@mac1 ~ % `. A login from outside starts in the user's home and gives the directory
  back when it ends (`machine~enter`, `machine~leave`); before, it started where the last
  command on that machine had left.
- `sw_vers -productName` prints `macOS`. `scutil`, `networksetup`, `dscacheutil` and
  `traceroute` in a Mac world without a card now say "not modelled" (126), not "command not found".
- `tests/test_mac.rex`, 48 checks. The cage test has a second model with a Mac, 12 lines.
- The domain-join test now runs with oorexx_virtual_ad v0.1-dev4, unchanged.

## New in v0.1-dev3

- **A Windows machine joins the virtual Active Directory.** With oorexx_cisco_switch v3.5 the
  card of a machine carries bytes, so the client of oorexx_virtual_ad (code: Claude (Opus 5.6))
  works on it unchanged:

      member = lab~member(machine~host, "10.0.10.11", "10.0.10.1", , "HQ")
      member~join("corp.example", "Administrator", password)
      machine~powershell~addModule(.AdCmdlets~new(member))
      machine~run("Get-ADUser -Filter * | Format-Table Name, SamAccountName, Enabled")

  `tests/test_domain_join.rex`, 23 checks: join, logon, New-ADUser in a loop, the formatters of
  this package on AD objects, Disable-ADAccount and the logon that then fails, -WhatIf, a cmdlet
  that is not modelled, and the controller's cable cut and mended.
- **Ports are tested with a real handshake.** `machine~tcpProbe(ip, port)` answers OPEN, REFUSED
  or TIMEOUT. On a v3.5 card it opens and closes a TCP connection; a card before v3.5, or a
  target that knows only the word tcp-syn, is asked with the word. ssh and Test-NetConnection
  use it, so `Test-NetConnection dc1 -Port 389` is true for a domain controller.
- Select-String searches an object as its text (`@{Name=Priya Shah}`), as real PowerShell does.
- Works with switch v3.4 and v3.5, and with Steel Cage v0.1-dev1 and v0.1-dev2.

## New in v0.1-dev2

- **In a Steel Cage.** `src/CageMachines.cls`: a model that says `uses CageMachines.cls` gets
  these machines for every `linux` and `windows` line. Steps 1 and 2 of Tom's test run in a
  real cage (`tests/test_cage.sh`): a server is started in the virtual cloud, a PC behind the
  router pings it, runs a command on it through ssh, opens a session on it and comes back;
  with the security group's rule for port 22 taken away, ssh times out and ping still answers.
- **PowerShell shows objects.** Custom objects print as the console prints them: a table for
  up to four properties, a list for five or more. `Format-Table` (`ft`: -Property, calculated
  properties, -AutoSize, -HideTableHeaders), `Format-List` (`fl`: -Property), `Select-String`
  (`sls`: -Pattern, -SimpleMatch, -CaseSensitive, -NotMatch, -Quiet; from the pipeline).
  A custom object in a string is `@{Name=bob; Age=41}`.
  `tests/test_ps_format.rex`: 36 scripts, each compared with what real PowerShell 7.4.6 printed.
- **The module door, two more methods**, both optional (asked for in REQ-00016395):
  `module~refuses(name)` answers true for a real cmdlet that the module does not model: the
  shell then says "is not modelled", not "is not recognized". `module~unmodelled(name)`
  answers the parameters that the real cmdlet has and the module does not model: using one
  says "the parameter -X of Name is not modelled", not "A parameter cannot be found".

## What works since v0.1-dev1

Linux, on a machine with a card:
- `ping`, `ip addr`, `ip route`, `ss`, `dig`, `host`, `nslookup`, `ifconfig`, `route -n`,
  `hostname`, `curl` (http, port 80). Exit status as the real tool: ping 0, 1 or 2;
  curl 0, 6, 7 or 22.
- `ssh [-p port] [-l user] [user@]host [command]`. The connection is a TCP connection
  attempt through the virtual network. No answer: "Connection timed out". The service is
  stopped: "Connection refused". The user is unknown there: "Permission denied".
  With a command, the command runs on the other machine and its status comes back.
  Without one, the session goes to the other machine until `exit`.

Windows:
- `Test-NetConnection` gives an object: `(Test-NetConnection srv -Port 22).TcpTestSucceeded`.
  `Resolve-DnsName` gives an object with `IPAddress`. `Get-NetIPAddress`, `Get-NetAdapter`,
  `Get-NetRoute`, `ping`, `ipconfig`, `nslookup`, `hostname`. `$LASTEXITCODE` is set by the programs.
- A session keeps its variables and functions from one line to the next (`shell~keep`).

PowerShell modules (asked for by oorexx_virtual_ad, REQ-00016345):
- `machine~powershell~addModule(module)`. The module answers `cmdlets`, `run(shell, name, b)`,
  `display(shell, obj)` and `text(shell, obj)`; with programs also `natives` and
  `runNative(shell, exe, words)`. `-WhatIf` reaches a module as `b["named"]["whatif"]`.
  The network tools of a Windows machine are such a module (`WinNet`), so the hook is in use.

## What is not modelled, and says so

- Linux: every other form of the commands above (`ip link set`, `curl https://`, `wget`,
  `ping -f`), and every tool the shells listed as not modelled before. Status 126,
  "not modelled here; nothing was done". `traceroute` is not installed: 127.
- Windows: `tracert`, `netsh`, `ssh`, `Enter-PSSession`, `Out-String`, `Select-String -Path`,
  `Format-Table -Wrap`, a double in a table, objects of two shapes in one output. "is not modelled".
- ssh: keys and passwords. A user that the other machine knows is let in.
- ssh to a card that has no machine of the room, or to a Windows machine: said, 126.
- `mysql` and `db2` clients on a machine: next step. The card carries bytes from switch v3.5.
- The cloud command lines (`aws`, `az`, `gcloud`, `oci`, `ibmcloud`) typed on a machine: next
  step. In a cage a server is started at the cloud's own console (`IBMC: create-instance ...`)
  and is then a machine of this package.
- A clock that can be wrong: next step.

## The shell files

`src/Shell*.cls` and `src/Ps*.cls` are the files of oorexx_slam_decision v0.24, handed
over in REQ-00016347. The changes are in `docs/changes_from_slam_decision_v0.24.diff`:
`ShellWorld~net` and `WinPC~net` (`.nil`: no network, and all is as before), the door in
`ShellCommands~run`, and in `PsShell` the modules, `keep` and `exitOf`. `module_version`
of each class now answers this package's version.

A world without a card answers as in v0.24. Checked by putting these files into a copy
of oorexx_slam_decision v0.24 and running its own tests and questions:
test_powershell 47, test_honest 332, test_arrays 20, test_distros 34, test_mac 35,
test_shell, test_shell_options 88, and the 2,112 shell questions (B, D, S, fresh_B,
fresh_D, fresh_S, mac_dev): all right. For v0.1-dev2 also bin/ps_oracle.rex against real
PowerShell 7.4.6: 54 agree, 0 differ.

## Tests

`./run_tests.sh` (needs ALCHEMY_REPO_ROOT): `tests/test_machines.rex`, 88 checks: two Linux
machines and one Windows machine on a switch with two VLANs, a router and an internet;
`tests/test_mac.rex`, 48 checks; `tests/test_ps_format.rex`, 36 scripts;
`tests/test_domain_join.rex`, 23 checks; `tests/test_cage.sh`, 17 and 12 lines typed in a Steel Cage (v0.1-dev2).
Boston Crab pitfall lint (P1 to P5): clean on the changed and new files.

Run here on ooRexx 5.4.0 built from the GitHub mirror, not on 5.3.0 r13196. No CATCH or
FINALLY is used. Autobuild is the judge.
