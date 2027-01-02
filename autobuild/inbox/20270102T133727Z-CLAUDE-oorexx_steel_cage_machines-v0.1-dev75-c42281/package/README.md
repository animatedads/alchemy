# oorexx_steel_cage_machines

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

## New in v0.1-dev75

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**The clock on Windows** (`src/CagePsTasks.cls`). `CLOCK` and `NEXTDUE` work there as on Linux (see v0.1-dev74). Without a clock nothing has changed.

- **Scheduled tasks**: `New-ScheduledTaskTrigger` (`-Once` with a repetition, `-Daily`, `-Weekly`, `-AtStartup`, `-AtLogOn`), `New-ScheduledTaskAction`, `-Principal`, `-SettingsSet`, `Register-`, `Get-`, `Start-`, `Stop-`, `Enable-`, `Disable-`,
  `Unregister-ScheduledTask`, `Get-ScheduledTaskInfo`, and `schtasks` with `/create /query /run /end /change /delete`. A task starts in `C:\Windows\System32` and as its own account, so a path that is not complete is not found, as in life.
- `LastTaskResult` tells why nothing happened: 1 when the policy does not let the script in, 2147942402 for a program that is not there, 2147942593 for a `.ps1` in place of a program, 4294770688 for a script that is not there, else what the
  program ended with. What the virtual machine itself cannot do is said by `Get-ScheduledTaskInfo`.
- A machine without power misses its tasks. `-StartWhenAvailable` makes up for it at the next start (Windows may wait some minutes; here it is at once). A person is taken to be logged on again after a start.
- **Files have a time**: LastWriteTime and CreationTime in `gci`, in `Sort-Object` and `Where-Object`; they can be set. A copy keeps the time of writing and is new itself. Who works with files that are older than a week can try it now.
- **Lengths of time**: `New-TimeSpan`, a date less a date, a date more a length of time, `Get-Uptime`.
- **`powershell.exe` and `pwsh` are programs now**: `-File`, `-Command`, `-ExecutionPolicy`, `-NoProfile`. The child has variables and a folder of its own. `-File` ends with 0 when the script only reported errors, with 1 when one ended it.
- In `cmd.exe`: `%DATE%`, `%TIME%`, `date /t`, `time /t`, and for every variable `%NAME:~from,length%` and `%NAME:old=new%`.

Refused by name: a task for another person (that needs a password), `-Xml`, `Set-ScheduledTask`, `schtasks /sc monthly`, the questions that `Unregister-ScheduledTask` and `schtasks /delete` ask without `-Confirm:$false` and `/f`, zones.

**Compared with PowerShell 7.4.6**: lengths of time (`tests/test_ps_time.rex`, 16 lines), the form of the time in the table of files, the exit codes and the message of `pwsh -File`. Scheduled tasks, their codes, `schtasks` and `cmd.exe` are general knowledge.

**Also**: a word such as `MON,THU` that is typed for a program stays one word; it became two with a blank between them. So `sqlcmd -S SERVER,1433` needs no quotation marks; our test had said the opposite, from general knowledge. Dates were sorted as texts, so a month stood before its year.

Pins oorexx_virtual_ad v0.1-dev52, whose short suite passes on this version. All parts of the suite of oorexx_cornerman_cage v0.1-dev17 pass on it in a copy.

## New in v0.1-dev74

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**A machine can have the time.** The cage has the clock, and the computer's own clock is never read: the same lines give the same text. A machine gets it by two messages (agreed with lane steel-cage, REQ-00019269):

- `thing~clock(aDateTime)`: it is now this moment (UTC, whole seconds, never back). The machine does what is due until then. Call it before `power(.true)` too, with the moment of the switch.
- `thing~nextDue`: the DateTime of the next thing that it has to do, always later than the last CLOCK, or `.nil`. The cage goes from one such moment to the next, and then to the end of the wait.

Nobody calls them yet but the driver of our tests, `tests/cage/clockrun.rex`, which also knows `wait 10 minutes` and `wait until 03:00`. **Without a CLOCK nothing has changed**: `date` and `crontab` are refused, a file is of `Dec 21 12:00`.

**With a clock, on Linux** (`src/ShellClock.cls`, `src/CageTimers.cls`):

- `date` with `-d`, `-r`, `-u`, `-I`, `-R`, `--rfc-3339` and `+FORMAT`; `uptime` with `-p` and `-s`. It is never set on the machine: the clock belongs to the cage.
- Files have the time at which they were written: `ls -l`, `ls -t`, `stat -c %y` and `%Y`, `find -mmin`, `-mtime`, `-newer` and `-newermt`, `touch -d`, `-r` and `-t`, `cp -p` and `-u`, `[ a -nt b ]`, the head of `diff -u`. There is one
  time for each file; that of reading and that of the inode (`-atime`, `-ctime`) are refused.
- cron on Debian and Ubuntu: `crontab FILE`, `-`, `-l`, `-r`, `-u`; `/etc/crontab`, `/etc/cron.d`, `/etc/cron.hourly` and its sisters with `run-parts`. A job runs with `/bin/sh` and the small PATH of cron, which is what makes jobs fail that run well by
  hand. A name with a dot (`backup.sh`) is passed over in silence, as on a real machine. `systemctl stop cron` stops it all. `crontab -e` is refused: it opens an editor.
- Timers of systemd: OnCalendar, OnBootSec, OnStartupSec, OnActiveSec, OnUnitActiveSec, OnUnitInactiveSec, Persistent, Unit; `systemctl list-timers`, and `status` with Trigger, Triggers and TriggeredBy. A timer with `Persistent=true` does after
  the power came back what it missed; cron does not.
- `RestartSec=5` waits five seconds. `status` says since when, the journal has real times and knows `--since`, `--until` and `-b`, `ps` says when something started.
- nginx and `python3 -m http.server` write the time into their logs and send Date, Last-Modified and (nginx) ETag. If-Modified-Since is not looked at.

An Apple machine and AIX have `date` (alone, `-u`, `+FORMAT`) and the times of files, and nothing happens there by itself. Windows follows in v0.1-dev75.

**Compared with real programs**: `date` with GNU 9.4 (132 lines), OnCalendar with `systemd-analyze calendar` of systemd 255 (44 texts and their next moments). The rest, with the texts of cron and of systemctl, is general knowledge of Debian 12.

**Also**: `printf '\%%H'` lost the letters after the sign; it writes `\%H` now, as bash does.

## New in v0.1-dev73

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**What a Windows machine does not have here, it says by name.** Until now some 250 cmdlets and 60 programs that a real Windows has (Get-NetNeighbor, New-SmbShare, tree, winrm) were answered with "is not recognized", as if they did not exist. That was
wrong: now it is `the cmdlet New-SmbShare is not modelled`. The names of PowerShell itself were read from 7.4.6, those of Windows are general knowledge.

**And it ends that statement only.** In `'a'; Get-Volume; 'b'` both texts are shown. Before, the whole line was lost, with everything that it had printed.

**New for a person of a network** (`src/CagePsSystem.cls`): `Get-NetTCPConnection` (who listens; `-State`, `-LocalPort`), `Get-` and `Set-DnsClientServerAddress` (one server; a module of a domain is asked before a change),
`Test-NetConnection -InformationLevel Quiet`, the drive `Env:` (`dir env:`, Get-Item, Test-Path, Remove-Item), `where.exe`, `Get-History`, and `Restart-Computer`: variables, functions and jobs are gone, services with
StartupType Automatic run again.

**`Copy-Item -ToSession` asks the far machine** (asked for by lane virtual-ad, REQ-00019245): `mayChange` of the modules there, with the guest at the door. `Access to the path 'P' is denied.`

`Env:` and the table of Get-History were compared with PowerShell 7.4.6; the rest is general knowledge.

Pins oorexx_virtual_ad v0.1-dev51, whose short suite passes on this version. Of the suite of oorexx_cornerman_cage v0.1-dev15 one check fails since v0.1-dev71, and this is the
wished change: its B71 waits for a port 22 that says nothing, and the browser says now "web does not speak HTTP at port 22." Its 44 checks in a browser and the other parts pass. (The notes of v0.1-dev71 named the 44 only.)

## New in v0.1-dev72

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**`Test-Connection`** on a virtual Windows (asked for by lane steel-cage, REQ-00019219): the table of PowerShell 7, `-Count`, `-Quiet`, `-TcpPort`, several targets. The table, the objects and the words for a name that is not known were
read from a real PowerShell 7.4.6. The stars of a target that does not answer are general knowledge. No time is measured, so the latency is 0.

**`sudo reboot`** (and `shutdown -r now`): what ran is gone, enabled services come back, every ssh session on the machine ends. `/tmp` is empty after a start, as on Debian, also after `power off` and `power on`. `poweroff` inside of
the machine says that the cage has the switch.

**A fault mended: `sha256sum` and `sha1sum` ended the whole line with an internal error in a cage**, because an older crypto.cls stood first on the path there. They are computed here now when that is so; compared with the real programs for
nine lengths.

**Small ones:** `tree` (after `apt-get install tree`), `history`, `getent hosts NAME`, `ip -br a`, `tty`, `clear`, `sync`. A program whose package is installed and not modelled says so (`jq: the package is installed, and what its program does is not
modelled here`); before, it was `command not found`, as if the installation had failed.

## New in v0.1-dev71

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6). Asked for by lane steel-cage (REQ-00019183).

**Port 22 says who it is.** The ssh server of a virtual Linux sends its name to everybody who connects (`SSH-2.0-OpenSSH_9.2p1 Debian-2+deb12u10`; the version is that of the package in the catalogue). To a client that
is no ssh it answers `Invalid SSH identification string.` and closes. So a browser at port 22 can tell "this is no web server" from "nobody answers": `curl http://web:22/` ends with 1, `Received HTTP/0.9 when not allowed`.
The `ssh` of this package itself does not go over the wire as ssh: it asks whether the port is open.

**`nc -w 2 HOST PORT`** (also `-q`, `-N`) sends what comes in through the pipe and shows the answer: `printf 'GET / HTTP/1.0\r\n\r\n' | nc -w 2 web 8080`. Without one of these options it is not modelled, because a real
`nc` holds the keyboard then. `nc -l` is not modelled.

**`systemctl show -p`** knows Restart, Type, User, WorkingDirectory and Id too.

Pins oorexx_steel_cage v0.1-dev12. The short suite of oorexx_virtual_ad v0.1-dev50 and the suite of oorexx_cornerman_cage v0.1-dev15 (44 checks in a browser) pass on this version.

## New in v0.1-dev70

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**`iptables`** on a virtual Linux, after `apt-get install iptables`: `-A -I -D -C -L -S -F -P` for the chain INPUT, with `-p -s -i --dport`, `-m multiport`, `-m conntrack --ctstate`, `-m state`, `--icmp-type echo-request`,
`--comment` and `-j ACCEPT`, `DROP` or `REJECT`. It looks at every packet, so the classic mistakes can be made and found:

- `-P INPUT DROP` without a rule for ESTABLISHED: the machine itself cannot open a page or ping any more.
- The rules are gone after a power failure, because nobody saved them. Those of `ufw` stay.
- Not modelled, and said so: rules in FORWARD and OUTPUT, `-t nat`, LOG, chains of one's own, counters (`-v`), and `iptables` beside an active `ufw`.
- General knowledge (iptables 1.8.9 of Debian 12); it was not compared with a real one.

**A correction to v0.1-dev69.** Its README says that `curl` ends with 28 when nobody answers. That was wrong: it still ended with 7, as for a refusal. From this version it is 28 and `Connection timed out`, behind an access list, a
firewall, a cut cable and a machine that is off. `Invoke-WebRequest` has its own words for it too. (When the next router knows that a machine is gone, a real curl may say `No route to host` with 7. This is not modelled.)

**`ss -p`** names the process with its number (`users:(("python3",pid=620,fd=3))`). Without root it names only one's own, and without `-p` nobody; before, it named all of them always.

**`EnvironmentFile=`** in a unit file.

## New in v0.1-dev69

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**Firewalls** (`src/CageFirewall.cls`). The wall stands at the network card of a machine of a cage and looks at each new connection from outside. So "it works at the server and not from the office" can be built and found.

    sudo apt-get install ufw                         New-NetFirewallRule -DisplayName 'No ping' -Protocol ICMPv4 -Action Block
    sudo ufw allow ssh                               Get-NetFirewallRule | Select-Object DisplayName, Enabled, Action
    sudo ufw allow from 10.0.10.0/24 to any port 8081    Set-NetFirewallProfile -All -DefaultInboundAction Block
    sudo ufw enable
    sudo ufw status numbered

- `ufw`: enable disable reload reset status (verbose, numbered) default allow deny reject limit insert delete, app list. Names of services, application profiles (OpenSSH, Nginx Full), addresses with a mask, lists and ranges
  of ports. The first rule that fits decides. Rules stay over a power failure.
- Windows: New- Get- Set- Enable- Disable- Remove-NetFirewallRule, Get-NetFirewallPortFilter, Get- and Set-NetFirewallProfile. A block comes before every allow. On a machine of a domain the module is asked (`mayChange`).
- **Deny** is silence: `nc` says timed out, `curl` should end with 28 (it does from v0.1-dev70). **Reject** is `Connection refused`.
- **One difference to know:** the firewall of a virtual Windows lets everything in until somebody makes a rule or says `-DefaultInboundAction Block`. A real Windows blocks at once. The start was left open so that existing
  cages do not change.
- Not modelled, and said so: what goes out, a rule for one profile or one card, logging, `limit` counts nothing, `iptables` and `nft`. `ufw enable` over ssh asks nothing here; a real one asks whether to go on.
- All of this is general knowledge (ufw 0.36, Windows 11). It was not compared with real firewalls.

Tested with the newest neighbours on main: mssqlshim v0.1-dev32, oorexx_asm_machine_dotnet v0.1-dev36, oorexx_virtual_ad v0.1-dev50, whose short suite passes on this version.

## New in v0.1-dev68

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**A person can write a service now** (`src/CageUnits.cls`): a unit file in `/etc/systemd/system`, `systemctl daemon-reload`, `enable --now`, and it is back after a power failure.

    [Service]                                            sudo systemctl enable --now shop
    User=admin                                           systemctl status shop
    WorkingDirectory=/home/admin/www                     sudo journalctl -u shop
    ExecStart=/usr/bin/python3 -m http.server 8080       power off WEB, power on WEB: it answers again
    Restart=on-failure                                   sudo pkill -9 python3: it is started again

- **What goes wrong, goes wrong as it does in life:** a path that is not there (203/EXEC), a script without `chmod +x`, a user who does not exist (217/USER), a folder that is missing (200/CHDIR), five
  restarts and then `Start request repeated too quickly`, a changed file without `daemon-reload` (the old one runs, with a warning), no `sudo` (`Interactive authentication required`).
- `systemctl`: start stop restart reload enable disable reenable mask unmask status is-active is-enabled is-failed cat show -p list-units list-unit-files reset-failed daemon-reload. `journalctl -u` with `-n -o cat -r`.
- `ssh` and `nginx` are units too. `sudo systemctl stop ssh` closes port 22, and another machine sees it.
- Modelled keys: Type simple, exec and oneshot, ExecStart, ExecStartPre, User, WorkingDirectory, Environment, Restart, RestartSec, RemainAfterExit, WantedBy. Walls and limits
  (PrivateTmp, ProtectSystem, MemoryMax and others): the unit starts without them, and its journal says so. Another key that changes what runs (EnvironmentFile, for example) is refused by name.
- enable, disable and list-unit-files were compared with systemd 255 in a folder (`--root`). The rest is from general knowledge of Debian 12, as no running systemd was at hand.
- Times are not measured: each line of the journal has the time of the files, Dec 21 12:00:00. Timers, sockets and units with `@` are not modelled.

**Before this version** `systemctl status ssh` said that there was no such unit while port 22 was open, anybody could stop nginx without `sudo`, and `daemon-reload` was an unknown command.

**`exec`** in a script and in `bash -c`: `exec PROGRAM` ends the script with the program, `exec > FILE 2>&1` sends the rest of the script there. A server at the end of a script holds the script.

## New in v0.1-dev67

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**People of a virtual Linux** (`src/CageAccounts.cls`). `useradd userdel usermod groupadd groupdel groupmod gpasswd -a/-d` with the options that people use.
Compared with the real programs: 70 lines, recorded in an empty folder (`tests/fixtures/sh_accounts.txt`); all agree. Passwords are not
asked, set or kept, so `passwd`, `usermod -L` and `su` from an ordinary user say that they are not modelled.

**Another user, for one command or until `exit`:** `sudo -u NAME CMD`, `sudo -i`, `sudo -s`, `sudo su`, `sudo su - NAME`, `su -c`. The prompt changes, and `exit` comes back.
Who is not in the group `sudo` (`wheel` on SUSE, Fedora and Arch) is refused: `eve is not in the sudoers file.` The people that the model names are in that group.

    admin@web:~$ sudo su - eve
    eve@web:~$ sudo ls                     eve is not in the sudoers file.
    eve@web:~$ exit                        logout

**What runs:** `ps` (`-ef`, `aux`, `-p`, `-u`, `-C`, `-o`), `pgrep`, `pkill`, and `kill` for more than jobs. The machine shows what it knows: the first process, the units that
run, the servers started with `&`, and the shell. `sudo pkill nginx` closes port 80; without sudo it is `Operation not permitted`.

- A real Debian has about eighty processes more. Memory and time are 0 and the start is 12:00, because this machine measures neither.
- `ps -ef | grep nginx` does not show the grep itself, because a pipe runs one command after the other here. A real one shows it.
- Groups count at once. In a real system a person gets a new group at the next login.

**A command that is not modelled does not end its line any more.** In a cage it says so, has the status 126, and the next command of the line runs. Before, what the
commands before it had printed was lost, and the text said "nothing was done", which was wrong for them.
`echo bye; exit` ends an ssh session too; before, only `exit` alone did.

## New in v0.1-dev66

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**The files of a virtual Linux have owners, and the owner decides.** Until now anybody could write anywhere, and nothing said so. In a Linux
machine of a cage a command now asks: who owns the file, what does its mode allow, may this user enter the folders on the way? A
person who works as `admin` needs `sudo` for `/etc`, `/srv`, `/opt` and `/var/www`, as at a real server:

    echo '10.1.1.9 far' >> /etc/hosts                      bash: /etc/hosts: Permission denied
    echo '10.1.1.9 far' | sudo tee -a /etc/hosts           done
    sudo echo x > /etc/motd                                refused: the shell opens the file, and the shell is not root
    rm /tmp/file-of-root                                   Operation not permitted: the sticky bit of /tmp

- A home belongs to its user and is closed to the others. The logs of nginx belong to `www-data:adm` and have the mode 0640.
- `scp` asks at both ends. Apple, AIX and a world made without a cage are not guarded: `world~guard` switches it on.
- `cp mv rm rmdir mkdir touch ln chmod chown chgrp du ls` are written again after GNU coreutils 9.4 (`src/ShellFiles.cls`).
  An option that is not modelled is refused by name.
- Compared: 12 scripts typed by an ordinary user in a real bash (`tests/fixtures/sh_rights.txt`); all agree.

**What was wrong before, without a word:** `cp` did not keep the mode of a file; `cp mv rm chmod` passed over options they did not know; the
numbers of `du` were wrong and folders below were not listed; `ls -l` had no line `total`, no sizes of folders and always one
link; `rmdir` was missing.

**Windows: a module may say no** (asked for by lane virtual-ad, REQ-00019085). If a module of the PowerShell has the method

    mayChange(shell, kind, name)      -> .true or .false

the shell asks it before it changes a service (`"service"`, its name), a key of HKLM (`"registry"`, the key) or a file (`"file"`, the full path:
write, create, delete, move, rename, the target of a copy). One .false is a no, nothing is done, and the shell says what Windows says. The commands of cmd.exe ask
too. Without such a module all stays as it was. The words of the refusals are from general knowledge, not measured.

**Not modelled, and worth knowing:** the times of files (all show Dec 21 12:00); access lists (`setfacl`); `su`'s password. `Copy-Item -ToSession` does not ask the
modules of the far machine, and `Set-ExecutionPolicy` asks nobody.

## New in v0.1-dev65

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**Scripts on a virtual Linux are programs of their own**

- **Wrong until v0.1-dev64, without a word:** a variable that `bash -c` or `sh script` set, and its `cd`, came back to the caller. The script saw variables that were not exported. Now it gets the exported ones, and nothing comes back.
- `./script.sh` runs on each virtual Linux and on macOS, by its first line. Until now only machines of a cage and AIX did it. `Permission denied`, `Is a directory` and `No such file or directory` are those of bash.
- `export` (`-p`, `-n`), `declare -x`, `env`, `printenv`, `A=1 command`. `$PWD`, `$OLDPWD`, `$UID`, `$SHELL`, `$LOGNAME`.
- `<(command)`, `getopts`, `trap` (EXIT and ERR act), `printf -v`, `cd -`, `pushd`, `popd`, `dirs`, `alias`, `umask`, `type -P`, `builtin`. The code is `src/ShellVars.cls`.
- 10 scripts with about 300 commands print what bash 5.2.21 prints (`tests/fixtures/sh_vars.txt`).
- Not modelled, and said: `>(command)`, `exec`, `time`, `ulimit`, `trap` on DEBUG and RETURN, `export -f`. `env` has no `SHLVL` and no `_`. An alias in a script is unknown, as in bash.

**Who works**

- A new file belongs to the user who makes it, and to root under `sudo`. Until now each file belonged to `user`.
- `sudo` gives USER, LOGNAME and HOME of root. In a cage, `$HOSTNAME` and `$LOGNAME` are right, and `id` has `-u`, `-g`, `-G` and `-n`.

**Lists in PowerShell**

- `Export-Csv`, `Import-Csv`, `ConvertTo-Csv`, `ConvertFrom-Csv`, `Group-Object`, `Compare-Object`, `Get-Member -MemberType NoteProperty`, `Tee-Object`, `Set-Variable`, `Get-Variable -ValueOnly`, `Invoke-Expression`, `Clear-Content`, `Resolve-Path`, `Push-Location`, `Pop-Location`, `Write-Warning`.
- Calculated properties everywhere (`@{Name='x';Expression={...}}`), also with Width, Alignment and FormatString in tables. `Select-Object` with wildcards, `-ExcludeProperty`, `-Index`, `-SkipLast`.
- **Wrong until v0.1-dev64, without a word:** `Sort-Object a, b` did not sort by two properties. The states of services were sorted by the alphabet; Windows sorts them by number, Stopped before Running.
- `Measure-Object` shows its answer. Until now this was refused.
- `$o.'name-with-hyphen'`, `$o."$n"`, `$o.$n` (REQ-00018961).
- 13 scripts print what PowerShell 7.4.6 prints (`tests/fixtures/ps_lists.txt`).

The tests use oorexx_steel_cage v0.1-dev11, mssqlshim v0.1-dev23, oorexx_asm_machine_dotnet v0.1-dev33 and oorexx_virtual_ad v0.1-dev46. Two expected texts of older tests were not those of the real bash and are corrected (`tests/test_aix.rex`, `tests/test_programs_everywhere.rex`).

## New in v0.1-dev64

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**`find` and `xargs`** are written again (`src/ShellFind.cls`), compared with GNU findutils 4.9.0 in 14 scripts with about 150 commands.

- `find` reads the whole expression: `-o`, `-a`, `!`, `( )`, `,`, `-prune`, `-quit`, `-printf`, `-regex`, `-perm`, `-path`, `-exec` as a test, `-execdir`, `-L`. Until v0.1-dev63 `-o`, `!` and `( )` were unknown to it.
- `xargs` runs its command once when there is no input, as GNU does (macOS does not); `-L`, `-d`, `-a`, `-t`, `-r`, `-P`; 123, 124 and 127 at the end. Until v0.1-dev63 an unknown option was passed over.
- `-newer` and `-mmin` want a machine with a clock (v0.1-dev74). The names of a folder come in the order of the alphabet; a real `find` has the order of the disk.

**Small tools** (`src/ShellSmall.cls`), compared with GNU coreutils 9.4 and diffutils 3.10: `seq nl paste tac rev fold comm join base64 diff cmp od expand unexpand split truncate mktemp shuf factor sha1sum cksum timeout nice nohup`, and `type -t`.

- Seven of them (`seq`, `tac`, `rev`, `base64`, `cmp`, `diff`, `paste`) were in `CageMachines.cls` for the machines of a cage only (code: Claude, lane steel-cage). Now each virtual Linux has them, and they know more options.
- `diff` chooses its lines as GNU does. 528 pairs of random files gave the same answer, in the normal form and with `-u`. The head of `diff -u` says `[no clock]` in place of a time when the machine has none.
- macOS and AIX do not get these tools: theirs are others.
- `timeout` never cuts a command off, for there is no clock.
- `cmp` says "char" and no longer "byte": the machines stand in the locale C, and there the real one says "char".

**Not modelled, and said:** `env`, `printenv`, `date`, `ps`, `yes`, `column`, `hexdump`, `diff -y` and `-c`.

## New in v0.1-dev63

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**The accounts of a Windows machine itself** (`src/PsLocal.cls`)

- `Get- New- Set- Rename- Enable- Disable- Remove-LocalUser`, the same for `LocalGroup` (without Enable and Disable), and `Get- Add- Remove-LocalGroupMember`.
- `net user` and `net localgroup`, in PowerShell and through `cmd /c`.
- **No password is kept and none is taken.** `New-LocalUser ann -NoPassword` and `net user ann /add` make an account. `-Password` and `net user ann WORD` are refused, and the word is not repeated.
- The SID of a user, the day of a logon and the days of a password say `[not modelled]`.
- The accounts are a list only: nobody can log in with a new one, and no right depends on a group.
- There was no Windows machine to compare with. The texts are from general knowledge.

**JSON in PowerShell**: `ConvertFrom-Json`, `ConvertTo-Json`, `Invoke-RestMethod` with JSON, `Add-Member` for properties with a value.

- 32 scripts print what PowerShell 7.4.6 prints (`tests/fixtures/ps_json.txt`). The layout of Windows PowerShell 5.1 is from general knowledge.
- When a text is no JSON, the error says so, but not where the fault is.
- A date with a part of a second or with the hours of a zone is refused by name.

**Faults that the comparison found, mended**

- `$o; $o.a = 5` showed the object with the later value.
- Lists and objects in a table or a list: `{1, 2}`, `@{x=1}`, `{[k, 2]}`. A number with decimals has two places in a table. Until now these were refused.
- Objects with different properties go under the head of the first one. Until now this was refused.
- Numbers from 1E+15 on and below 0.0001 are written with an exponent.
- `` `u{20ac} `` in a string, and `3>$null` to `6>$null`.
- An empty cell in a column of numbers keeps its blanks. The expected text of `tests/test_mssql.rex` was wrong in this place and is corrected.
- `cmd /c` runs `whoami`, `tasklist`, `net`, `sc` and the programs of the modules (`ping`, `ipconfig`). A word may have quotation marks inside: `/fullname:"Ann Smith"`.

**For a module with its own program `net`** (lane virtual-ad): `shell~localAccounts(words)` answers `net user` and `net localgroup` for the accounts of the machine itself. `words` are the words behind `net`. The answer is the lines, or `.nil` for another word. The store is `.PsAccounts~of(pc)`. A module that has the same cmdlets comes first.

## New in v0.1-dev62

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**The text tools of the virtual shells** are written again (`src/ShellText.cls`): `cat`, `head`, `tail`, `wc`, `grep`, `sort`, `uniq`, `cut`, `tr` and `sed`.

- Until v0.1-dev61 they passed over an option that they did not know, and the answer could be wrong without a word: `tr -s` squeezed nothing, `grep -o` and `-A` printed whole lines only, `sort -k2` sorted by the whole line. Now every option is known or named as "not modelled".
- `sed` has all commands but `e`, `l` and `W`; the hold space, labels, `-i`, `-i.bak`, `-f`, and `\U` and its sisters. `sort` has keys, `-h`, `-V`, `-g`, `-s`, `-c`. `grep` has `-o`, `-w`, `-A -B -C`, `-r`, `-f`, and several patterns.
- 23 scripts with about 300 commands print what GNU coreutils 9.4, grep 3.11 and sed 4.9 print in the locale C (`tests/fixtures/sh_text.txt`).
- `printf` and `echo -e` know `\101`, `\x41`, `\b`, `\e` and `\c`.

**Web pages from a Windows machine**

- `Invoke-WebRequest` (`iwr`) with `-Method`, `-Body`, `-Headers`, `-OutFile`, `-SkipHttpErrorCheck`; `.StatusCode`, `.StatusDescription`, `.Content`, `.Headers`. `Invoke-RestMethod` for plain text. `curl.exe` as on Linux.
- A module that has the same cmdlet comes first: machines of a domain keep the one of virtual AD. A module of your own can step back in the same way, with the method `yields(low)`.
- The sentences for a refused line and for an unknown host are those of Windows from general knowledge. The others were read from PowerShell 7.4.6.

**For modules of the virtual PowerShell** (lane virtual-ad)

- A program of a module gets what comes down the pipe: `runPiped(shell, exe, words, input)` is called in place of `runNative` when the module has it (REQ-00018861).
- `program 2>$null | Select-Object -Last 1` works. The errors of that one command are thrown away (REQ-00018875).

The tests use mssqlshim v0.1-dev20, oorexx_asm_machine_dotnet v0.1-dev32 and oorexx_virtual_ad v0.1-dev45. With dev32 a .NET program on a Windows machine finds itself on Windows.

## New in v0.1-dev61

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6). v0.1-dev60 has no PASS: one of its tests added a letter where the package lists of Linux are not installed. The fault was in the test. Everything under dev60 below is in this version.

**awk** (`src/ShellAwk.cls`) is the language of POSIX awk now: patterns and ranges, `BEGIN` and `END`, fields and `NF` that can be set, arrays, functions, all loops, `getline` in its forms, `print` and `printf` to files and commands, `split`, `sub`, `gsub`, `match`, `substr`, `sprintf`, the numbers and the formats of C. Before, it knew `print` with fields, and nothing else.

- 23 scripts are compared with mawk 1.3.4, the awk of Debian and Ubuntu (`tests/fixtures/sh_awk.txt`, `tests/test_shell_awk.rex`).
- "Not modelled", and said: `rand`, the functions of time, `RS` with more than one letter, `nextfile`, the extensions of gawk.
- The order of `for (k in a)` is not defined by awk. Here it is the order in which the elements were made; mawk has another one.

## New in v0.1-dev60

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6). Asked for by lane steel-cage (REQ-00018805): people who build a network can build a web site in it.

**A web server on a virtual Linux machine** (`src/CageHttp.cls`). It speaks HTTP as bytes over the card, the switch and the router, so a cut cable, an access list and the power switch stop it.

```
WEB: python3 -m http.server 8080 --directory /srv/shop > web.log 2>&1 &
DEV: curl http://WEB:8080/
WEB: kill %1
WEB: sudo apt-get install nginx          (Debian and Ubuntu; it runs at once, as Debian does it)
WEB: sudo systemctl reload nginx         (after a change of /etc/nginx/sites-available/default)
```

- nginx knows one server block: `listen`, `root`, `index`, `server_name`, and `location /` with `try_files $uri $uri/ =404`. Any other directive is named and the server does not start. Its log is `/var/log/nginx/access.log`.
- `curl` with any port and the options `-s -S -f -L -I -i -o -O -w -X -H -d -m -A -e`; `wget -q` with `-O`, `-P` and `--spider`. Not modelled: https, `-v`, and the progress lines of both.
- A machine of the cage that works by itself gets its turn while curl waits: the web console of an AS/400 at port 2001 answers (`tests/cage/console2001`).
- `COMMAND &` makes a job, with `$!`, `jobs`, `wait` and `kill %1`. Before, `&` was read as `;`. A command that ends by itself is done at once; only servers stay.
- `power off NAME` ends the jobs and servers of a Linux, Apple or AIX machine. `power on` brings nginx back when its unit is enabled.

**No clock.** A machine whose clock nobody has set (v0.1-dev74) has no time of day. `Date` and `Last-Modified` are left out of the answers, and a log line says `[no clock]` where the time stands.

**Checked:** 9 lines with curl and wget, from the machine itself and from another one, print what curl 8.5 and Python 3.13's server print (`tests/test_http.rex`). The pages of nginx are from general knowledge and were not compared.

The tests use mssqlshim v0.1-dev18 and nosqlserver v0.94-dev20 now. No earlier answer changed but Ganger's version.

## New in v0.1-dev59

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**The language of the virtual bash.** A script could not use `case`, `[[ ]]`, `(( ))`, `for ((;;))`, `break`, `continue`, `shift`, `let`, `eval`, `source` and `.`; it can now. Zsh and the Korn shell have them too; only bash was compared with a real one.

- `[[ ]]` with patterns, `=~` and `BASH_REMATCH`, `<`, `>`, `-eq` and its sisters, `&&`, `||`, `!` and `( )`. The patterns `@(a|b)` are "not modelled".
- Arithmetic (`src/ShellScript.cls`, ShellArith): all operators of bash, assignments, `++`, `--`, `?:`, the comma, other bases, elements of arrays, and its errors, such as division by 0.
- `read` regards `IFS`, `-r`, `-a`, `-n` and `-d`. Before, `IFS=: read a b` split at blanks and then lost what it had read.
- `$'...'`, `expr`, `tee`, and `[:alpha:]` in patterns.

**Regular expressions** (ShellRex) for `grep`, `sed`, `expr` and `=~`: groups, back references, `{2,5}`, `\<`, `\b`, the leftmost and longest match. Before, `grep -E 'a(b|c)d'` was cut at the `|` and gave wrong lines without a word.

- `sed`: `-E`, groups in the replacement, the flags `g`, `p`, `I` and a number. A command of `sed` that is not modelled is named now; it was passed over.

47 lines are compared with bash 5.2 and the GNU tools (`tests/fixtures/sh_language.txt`, `tests/test_shell_language.rex`). Known: on Debian `sh` is dash, which has no `[[`; the model takes bash for it. `awk` is still small.

## New in v0.1-dev58

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**What a script of PowerShell may see differently.** Until v0.1-dev57 the `[type]` and the `[Attribute()]` before a parameter were read over without a word. They act now, in functions, script blocks, script files and jobs:

- Types: `[string]`, `[int]`, `[long]`, `[double]`, `[bool]`, `[switch]`, `[datetime]`, `[hashtable]`, `[scriptblock]`, `[object]` and arrays of the simple ones. A value that does not fit is an error with the words of PowerShell. A parameter without a value holds what its type holds: `""`, `0`, `False`.
- `[Parameter(Mandatory, Position=...)]`, `[ValidateSet()]`, `[ValidateRange()]`, `[ValidatePattern()]`, `[ValidateNotNullOrEmpty()]`, `[Alias()]`, `[CmdletBinding()]`. Every other attribute, and everything inside `[CmdletBinding(...)]`, is "not modelled". So is the question at the keyboard for a mandatory parameter.
- A name that a simple function does not have goes to `$args`, as in PowerShell. The model raised an error there, and `& { ... } -a 1` lost the name silently. Functions with `[CmdletBinding()]` or `[Parameter()]` raise the error.
- A variable made with a type keeps it: after `[int]$n = 5`, `$n = "12"` is the number 12.
- `GetType()` with `Name`, `FullName` and `Namespace` for simple values. Known: a small number made a `[long]` says Int32.
- `1.50d` is a System.Decimal and keeps its zeros.

**Words with quotation marks inside** (found by lane virtual-ad, REQ-00018795): `net user bo /fullname:"Bo Berg"` gave the program two arguments with the marks in them. It gives one without them.

65 scripts more are compared with real PowerShell 7.4.6 (`tests/fixtures/ps_params.txt`, `ps_words.txt`); that is 126 in `tests/test_ps_format.rex`.

## New in v0.1-dev57

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

**Objects of .NET in the virtual PowerShell**

- With `uses CageDotNetSql.cls` a script makes `System.Data.SqlClient` objects itself: `New-Object System.Data.SqlClient.SqlConnection $cs`, `[System.Data.SqlClient.SqlCommand]::new()`, parameters, readers, transactions, `SqlDataAdapter` with a `DataTable`, `[DBNull]::Value`, and `catch [System.Data.SqlClient.SqlException]`. The classes are those of lane rexxmas-dotnet (DotNetSession); the way to the server is the one of `sqlcmd`, over the card, the switch and the router.
- Checked with the script `tests/cage/files/dotnetsql/session.ps1`: in the cage it prints the same 96 lines as real PowerShell 7.4.6 with Microsoft's SqlClient against the same Ganger (`tests/cage/session.real`).
- **This file needs oorexx_asm_machine_dotnet v0.1-dev30 or later.** Without this file, and for machines of a domain, `New-Object` of these classes is refused by name as before. The sentences about that under v0.1-dev53 and earlier hold for those versions only.
- `try` chooses among several `catch` clauses by the type of the error.

**Numbers**

- The virtual PowerShell rounded whole numbers of more than 9 digits without a word (found by lane virtual-ad, REQ-00018689). They are exact now; `[int]`, `[long]`, hexadecimal numbers, `12L`, `1e3` and the change to a double at the end of the range are as in PowerShell. `[datetime]::FromFileTime`, `FromFileTimeUtc` and `ToFileTime` are there. The machine has no time zone: local time is UTC.
- The virtual bash, zsh and ksh had the same fault in `$(( ))`, `test`, `printf` and `seq`. They count in 64 bits now, and go round at the end as bash does.
- 20 scripts of PowerShell (`tests/fixtures/ps_numbers.txt`) and 22 lines of bash (`tests/fixtures/sh_script.txt`) print what the real programs print.

**Standard input of a script**

- `sh file`, `sh -c` and a script started by its path read on from the standard input of their caller. It was empty for them (found by lane as400-platform, REQ-00018629). The commands of one input share it: what `read` took, `cat` does not see again, and after `cat` nothing is left. `head` leaves the rest of a file, and not the rest of a pipe.
- `$0` is the path of a script, and the first word after the text of `sh -c`. It was the name of the shell.
- `awk` printed its own source text for an expression that it does not know. It says "not modelled" now, and so do `[[` and `let`. `(( ))` as a command is still read as two subshells: do not use it here.

**Also:** a cage ends at `quit` with a connection still open (it waited for ever); decimals in tables have two places; `$null = ...` throws the value away. The tests use oorexx_steel_cage v0.1-dev10, oorexx_asm_machine_dotnet v0.1-dev31 and oorexx_virtual_ad v0.1-dev43. No earlier transcript changed.

## New in v0.1-dev56

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

- `tests/cage/target` (the three steps in one room) has the .NET program now: `orders.exe` on the PC behind the router makes a table in Ganger, adds rows, moves money in a transaction and reads it back; `sqlcmd` sees the same rows; the cable of the server is cut and mended. In the same room are the server from the cloud, Ringer and AlchemyOS4.
- The tests use mssqlshim v0.1-dev17, oorexx_asm_machine_dotnet v0.1-dev28, oorexx_virtual_ad v0.1-dev41, and in `target` oorexx_asm_machine v0.1-dev76 for AlchemyOS4 too (v0.1-dev67 before). No earlier answer changed but Ganger's version.
- Calculations with more than one sign in a SELECT list, in UPDATE and in INSERT were wrong in Ganger up to v0.1-dev16 (lane mssql-front, REQ-00018457). Use v0.1-dev17.

## New in v0.1-dev55

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6). Asked for by lane virtual-ad: REQ-00017457, REQ-00018359, REQ-00018405.

- `Get-Date` in the virtual PowerShell, with `-Date` and `-Format`; the object has `AddSeconds` to `AddYears`, `Year` to `Second`, `DayOfWeek`, `DayOfYear`, `Date`, `ToString("...")`, and can be compared and sorted. 20 scripts print what PowerShell 7.4.6 prints (`tests/fixtures/ps_dates.txt`), without a country: a date in a text is month/day/year.
- The time comes from the machine: `pc~clock = anObject`, whose method `time` gives the seconds since 1 January 1970. A machine has no clock unless somebody sets one, and `Get-Date` then says so. Parts of a second and other ways to write a date are "not modelled".
- `pc~signatures = aJudge`: who decides about a script under the policy AllSigned. `aJudge~refuses(shell, name, path, text)` gives `""` or the words of the refusal. Without a judge nothing changes.
- A drive of a module, such as `Cert:`. A module with the methods `drives` and `driveCmd(shell, cmdlet, b)` is asked by `Get-ChildItem`, `Get-Item`, `Test-Path` and `Remove-Item`.
- Too many arguments by place are an error, as in PowerShell: "A positional parameter cannot be found that accepts argument 'b'." The numbers were read from PowerShell 7.4.6; those of the service cmdlets are from general knowledge. A module says it for its own cmdlets with the method `positionals`.
- Mended: the second argument by place of `Get-ChildItem` is its filter. It was ignored without a word.
- The tests use mssqlshim v0.1-dev16, oorexx_asm_machine_dotnet v0.1-dev26 and oorexx_virtual_ad v0.1-dev38. With dev16 a Windows login to a server outside the domain is refused with 18452; the note "Known" under dev53 no longer holds.

## New in v0.1-dev54

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

- The tests run on newer versions of the packages of other lanes, all unchanged: oorexx_steel_cage v0.1-dev8, mssqlshim v0.1-dev15, oorexx_asm_machine_dotnet v0.1-dev22 with oorexx_asm_machine v0.1-dev76, oorexx_virtual_ad v0.1-dev29. One answer changed: the version that Ganger names.
- Remarks in the sources that say since when something works ("since v0.1-dev40") were wrong in the releases up to dev53: each new version was made by a replacement over all files, which rewrote them too. The 33 remarks were set back to the first release that holds the line.

## New in v0.1-dev53

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

- `CageDotNetSql.cls` gives its door to each `windows` and `mssql` machine drawn after it. In dev52 it set the standard door of the whole process: in a cage that also had `AdDotNet.cls` (lane virtual-ad), whichever line came last won, and domain machines could lose their own door. Found by reading, before anybody reported it.
- A machine of this package that joins a domain uses the domain's door from then on, and this one again after it has left (lane clarify, REQ-00018251). `tests/test_sql_domain.rex` checks it with virtual-ad v0.1-dev28, unchanged.
- `Integrated Security=SSPI` and `Trusted_Connection=yes` from a machine in no domain are refused by name. Nobody is logged in.
- The lookalike on an `mssql` machine now answers in the same step in which a request arrives. Before, a client of another package that does not pump the room got "An existing connection was forcibly closed".
- Known: Ganger itself takes every name while `front~server~logins` is not set, also a Windows login of a domain machine. A real SQL Server outside the domain would refuse that one.

## New in v0.1-dev52

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

A compiled .NET program on a virtual Windows opens a `SqlConnection` to a SQL Server lookalike on another machine of the cage.

    uses     CageMachines.cls
    uses     CageMsSqlServer.cls
    uses     CageDotNetSql.cls
    mssql    SQL1    10.0.20.30 vlan 20 port 5
    windows  OFFICE  10.0.10.50 vlan 10 port 8   Windows 11 with PowerShell 7.4. Folder C:\apps from $CAGE_FILES/dotnetsql.

- The classes the program sees are those of `oorexx_asm_machine_dotnet` v0.1-dev19 (lane rexxmas-dotnet), unchanged. This package gives the way to the server: `src/CageDotNetSql.cls`, over the switch and the router, with the client that `sqlcmd` here uses.
- Compared: `tests/cage/files/dotnetsql/orders.exe` was run with the real System.Data.SqlClient (.NET 8.0.10, on Linux) against mssqlshim v0.1-dev11 over a real socket. The nine steps `make`, `add` twice, `list`, `move` twice, `list`, `bad` and a database that is not there gave the same lines and exit codes in the cage.
- Not compared: the texts and numbers when the server cannot be reached (53, 10060, 10061, 11001). They are from general knowledge of the client on Windows; the client on Linux words them differently.
- Not modelled: `Integrated Security`, a named instance, encryption (the lookalike has none, and says so).
- `New-Object System.Data.SqlClient.SqlConnection` in the virtual PowerShell is still refused by name.

## New in v0.1-dev51

Architecture: Tom Dyer. Code and this section: Claude (Opus 5.6).

- `scp [-r] [-q] [-P port]` between the Linux, Apple and AIX machines of a room, in both directions, through the switch and the router: a cut cable, a closed port, an unknown name and an unknown user refuse it as they refuse `ssh`. A new file belongs to the user who logged on, with the source's mode under a umask of 022.
- Not modelled in `scp`: `-p`, patterns in a path of the other machine, a copy between two other machines, a Windows machine at the other end, and the progress line. The words are those of OpenSSH 9 from general knowledge, not compared with it.
- `nc -zv` names the service of a well-known port, as `[tcp/ssh]`; dev49 always wrote `[tcp/*]`.
- An account made by `useradd` is refused by `ssh` and `scp`. That is what a real server does with an account that has no password and no key.

## New in v0.1-dev50

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- Linux: `cmp [-s]`, `diff FILE FILE` (normal format; no options. On 150 random pairs of short files, 123 answers were those of GNU diff letter for letter; the others are different but correct patches), `getent passwd` and `getent group`, and `paste [-d C]`. Other forms say "not modelled".

## New in v0.1-dev49

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- Linux: `nc -z [-v] host port` tries the port over the virtual network. `base64` (with `-d`), `seq` (whole numbers), `tac`, `rev` (ASCII only) and `groups`. Other forms say "not modelled".

## New in v0.1-dev48

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- Linux: `tar -cf`, `-tf` and `-xf`, with `-v` and `-C DIR`, in the ustar format. GNU tar on the build machine reads an archive made in the virtual Linux. File times are not kept, so they are 0 in a header, and `-tv` is not modelled. Compression (`-z`, `-j`, `-J`), links, names over 100 characters and `-` for a pipe say "not modelled".

## New in v0.1-dev47

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- `Stop-Service` and `Start-Service` on a virtual Windows now close and open the service's port on the network: `netstat` and `Test-NetConnection` from another machine follow. This replaces the limit noted under dev46.

## New in v0.1-dev46

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- `Get-Service`, `sc query` and `net start` now show WinRM, and where the machine runs them DNS Server and Server, as Running, so that they agree with `netstat` when the machine starts.
- Not covered: stopping one of these services in the shell does not close its port. `Spooler` still shows Running in the shell, although the machine on the network lists it as stopped (it has no port).

## New in v0.1-dev45

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- Windows: `netstat -an` (the TCP ports that the machine listens on; open connections are not listed), `sc query NAME` (name and state only), `net start`, and a `hosts` file in `C:\Windows\System32\drivers\etc`.
- Linux: `useradd [-m] [-s SHELL] NAME` and `userdel NAME`, as root (`sudo`). They write `/etc/passwd` and `/etc/group`, so `id NAME` follows. No password is set or kept. A new account cannot log on by `ssh` in this version.
- Other forms of these commands say "not modelled".

## New in v0.1-dev44: who am I, and what is running

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- A Linux machine of a cage has `/etc/passwd`, `/etc/group` and `/etc/hosts`, and answers `id` and `uname` (`-s -m -o`). `uname -a`, `-r` and `-v` say "not modelled": no kernel release is made up. Only `root`, `user` and the account logged on at the console are in `passwd`; a real Debian has many system accounts beside them.
- These files are shown as `root`'s. **The virtual file system does not enforce permissions**: `user` can write them, where a real machine would refuse.
- A Windows machine answers `whoami` and `tasklist` (no options). `tasklist` leaves the session and the memory empty. A module that has its own `whoami` (virtual AD) comes first.

## New in v0.1-dev43: dir and Get-Process are written out

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

- `Get-ChildItem` (`dir`, `ls`), `Get-Item` and a `New-Item` that is not piped away now write the table of PowerShell 7: a head for each folder, then `Mode`, `LastWriteTime`, `Length`, `Name`. Folders come first. Column widths are those of PowerShell's own format definition; the blank lines were checked against PowerShell 7.4.6 (on Linux, whose columns differ).
- `Get-Process` writes `NPM(K)`, `PM(M)`, `WS(M)`, `CPU(s)`, `Id`, `SI`, `ProcessName`.
- **A column is empty where the machine keeps nothing for it**: the times of files, and the memory, processor time and session of a process. No value is made up. `Mode` is `d----` for a folder and `-a---` for a file, what a new one has on Windows; these machines have no other attributes.
- Not compared with a real Windows.
- `oorexx_slam_decision` carries its own copy of `PsShell.cls`. Its test `test_powershell` expects `Get-ChildItem` to be refused (47 cases; with this `PsShell.cls` that one line fails). Its own copy is not changed by this package.

The table of commands below (dev42) is brought up to date for these two.

## New in v0.1-dev42

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

**Mended**

- In a drawing with an `mssql` machine, writing a table or an object on a Windows machine could stop with `Object "a SQLSERVERMODULE" does not understand message "DISPLAY"` (in dev41, and in the earlier versions that have the module). It does not now.
- A machine now reaches itself by `localhost` and `127.0.0.1`: `ping` (Linux and Windows), `ssh`, `Test-NetConnection`, `nslookup` and `host`. Before, they timed out or did not resolve. `dig localhost` says "not modelled".

**Also**

- A rematch check (`c~digest`) now sees databases: each folder, and the row count and rows of each table, of `mssql`, `mysql` and `alchemyos4` machines (asked by lane steel-cage).
- `New-Object System.Data.SqlClient.SqlConnection` (and `Microsoft.Data.SqlClient`) is refused by name, and says that `Invoke-Sqlcmd` and `sqlcmd` work here (ruling of lane clarify, REQ-00017813).

**Forty everyday administration commands, typed in a cage** (on the Windows and the Linux machine of `tests/cage/mssql.cage`)

"Works" means that the machine answered from its own state or the virtual network. It does not mean that every option or every column of the real command is there.

| Windows PowerShell | here | Linux bash | here |
| --- | --- | --- | --- |
| `Get-ChildItem C:\` | works (since dev43) | `ls -la /etc` | works |
| `Get-Content ...\etc\hosts` | works (since dev45) | `grep root /etc/passwd` | works (since dev44) |
| `Get-Process` | works (since dev43) | `find /etc -name hosts` | works (since dev44) |
| `Get-Service` | works | `tail -5 /etc/passwd` | works (since dev44) |
| `ipconfig /all` | works | `ps aux` | works (since v0.1-dev67) |
| `ping 127.0.0.1` | works | `df -h` | works |
| `Test-NetConnection` | works | `du -sh /tmp` | works |
| `nslookup localhost` | works | `free -m` | **not modelled** |
| `tracert` | **not modelled** | `uptime` | **not modelled** |
| `netstat -an` | works: listening TCP ports only (since dev45) | `uname -a` | **not modelled** |
| `Get-NetIPAddress` | works | `id` | works (since dev44) |
| `whoami` | works (since dev44) | `ip a` | works |
| `hostname` | works | `ss -tln` | works |
| `systeminfo` | **not modelled** | `ping -c 1 127.0.0.1` | works |
| `tasklist` | works (since dev44) | `curl http://localhost` | works (refused: no web server there) |
| `net user` | **not modelled** | `systemctl status sshd` | answers that there is no such unit |
| `Get-LocalUser` | **not modelled** | `journalctl -n 5` | works (empty) |
| `sc query NAME` | works: name and state (since dev45) | `chmod 600` | works |
| `Get-EventLog` | **not modelled** | `useradd` | works (since dev45) |
| `shutdown /r` | **not modelled** | `tar -czf` | **not modelled** |

The bold entries are the gaps.

## New in v0.1-dev41: the three steps in one room

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

`tests/cage/target.cage` and `tests/cage/target.lines` are Tom Dyer's target in one Steel Cage, and `tests/test_cage.sh` types them and compares with `target.expected`.

1. A server is made in the virtual cloud (`IBMC: create-instance ...`).
2. A PC behind the virtual router logs on to it with `ssh` and uses it.
3. The same PC uses three databases: **Ringer** (NoSQLServer's MySQL front) with `mysql`, **Ganger** (the SQL Server lookalike) with `sqlcmd` from the Windows machine, and **AlchemyOS4** with `isql` (DB2 for IBM i). Then the cable of AlchemyOS4 is cut and mended.

**Two new kinds of a drawing**

- `uses CageMySqlServer.cls`, then `mysql NAME ip vlan N port P`: a Linux machine with Ringer on port 3306.
- `uses CageOs4Server.cls`, then `alchemyos4 NAME ip vlan N port P [Library SHOP from FOLDER.] [Call PROGRAM.] [Password WORD.]`: AlchemyOS4 with its database server (8471) and port mapper (449). A line typed at it is a CL command. Linux and Mac machines drawn after the `uses` line have `isql`. The password is a lab word of the drawing (`LABONLY` without the clause).

**Also in this version**

- `~` at the start of a word, and after `>` `>>` `<`, is now the home directory in bash, zsh and ksh. Before, it was not expanded at all.
- Commands that a real machine has and this package does not model now say "not modelled" where they said "not recognized" or "command not found". Found by typing 52 administration commands on a Windows machine of a cage and 56 on a Linux machine. (Corrected in dev42; dev41 said 57 on each.) Nearly all of them were on Windows; on Linux only `last`, `service` and `history` changed. Answers of "not found" that a real machine also gives stay: `Get-ADUser` without the AD module; `netstat`, `traceroute`, `nc`, `rsync`, `lsof`, `iptables` and `firewall-cmd` on a plain Debian. `Get-WindowsFeature` says "not modelled" on Windows 11 too, where a real machine does not have it.

## New in v0.1-dev40: PowerShell background jobs

Architecture: Tom Dyer. Code and this section: Claude (Sonnet 5.6).

`Start-Job`, `Get-Job`, `Wait-Job`, `Receive-Job`, `Remove-Job` and `Stop-Job`, with their aliases (`sajb`, `gjb`, `wjb`, `rcjb`, `rjb`, `spjb`). The job table, the numbering (1, 3, 5: each job has a child job), the `State` and `HasMoreData` values, `-Keep`, `-AutoRemoveJob`, `-ArgumentList`, `$using:` and the two "cannot find a job" errors follow PowerShell 7.4.6, where they were read.

A job has its own variables, functions, environment and current folder. What it does to the machine (files, services) stays. PowerShell 7 starts a job in the current folder; Windows PowerShell 5.1 starts it in Documents (from general knowledge: there is no 5.1 here).

**The limit.** A job runs to its end when `Start-Job` returns. It is never `Running`, so `Stop-Job` has nothing to stop and a script that waits for a job to change does not see it change.

Not modelled, and said: `Start-Job -FilePath`, `-InitializationScript`, `-Credential`, `-WorkingDirectory`; piping into `Start-Job`; `Start-ThreadJob`; `Invoke-Command -AsJob`; child jobs.

## New in v0.1-dev39

Batch files on the Windows machines (class `WinCmd`):

- **`( )` blocks over several lines**, in `if`, `if ... else` and `for`. A `%NAME%` inside a block is read once, when the
  block is reached, as cmd.exe does it.
- **`for %%f in (words) do ...`** and **`for /L %%i in (start,step,end) do ...`** (at `cmd /c`: `%f`). A pattern of files
  (`*.txt`), `/F`, `/R`, `/D` and the parts of a variable (`%~nf`) are not modelled, and said.
- **`set /a`** with `+ - * /`, `+= -= *= /=`, on whole numbers of 32 bits; at `cmd /c` it writes the value. Brackets,
  division by 0, octal and hexadecimal are not modelled, and said.
- A block or a `for` with `echo on` is not modelled (cmd.exe writes them in a form of its own): put `@echo off` first.
- `goto`, labels, `goto :eof` and `if errorlevel` were there before.
- The words and the behaviour of cmd.exe are from general knowledge; no real cmd.exe was beside this.
- **Checks:** `tests/test_win_cmd.rex`, 35 checks. Two older checks changed: `for` and the block over several lines are no
  longer refused.

## New in v0.1-dev38

- **The prompt of sqlcmd.** `sqlcmd -S SERVER -U user` with no `-Q` and no `-i` shows `1> `. Lines are collected and
  numbered until `GO` (or `GO 3`) sends them; `quit` or `exit` leaves; `reset` throws the lines away. `:setvar` and `:r` work
  there. The line to the server stays open until you leave; when the cable is cut, the next `GO` says "Communication link
  failure" and the shell is back.
- **`-q "query"`**: the query runs and sqlcmd stays at its prompt.
- **Where nobody can type, there is no prompt.** In a pipe, with a redirection, in a list of commands or in a script, sqlcmd
  says `no -Q and no -i where nobody can type ... is not modelled`. A real sqlcmd reads its standard input there; this one
  does not.
- **`:r FILE`** reads a file into the script or into the prompt, with its `GO` lines and variables. A file that is not there
  gives sqlcmd's words. More than 8 files one inside another is refused.
- Not modelled, and said: `-b` and `-o` with the prompt, `:on error exit` at the prompt, `exit(query)`, `!!`, `ed`,
  `:connect` and the other colon commands.
- **How it is made:** a program sets `machine~talk` to an object with `prompt`, `line(text)`, `done`, `status` and `drop`;
  `CageSession` gives it the typed lines until `done`. `machine~typed` is the line a person typed; it is empty under `run`.
- **Pin moved:** mssqlshim v0.1-dev8. In the transcript `mssql` the version line changed and nothing else; five lines at the
  prompt are new (24 lines typed). The diff was read before the file was kept.
- The words and the behaviour of sqlcmd at its prompt are from general knowledge; no real sqlcmd was beside this. In
  particular: that a line of sqlcmd itself does not advance the number, and that a mistake at the prompt does not end it.
- **Checks:** `tests/test_mssql.rex`, 66 checks.

## New in v0.1-dev37

Ganger v0.1-dev6 (mssqlshim, lane mssql-front) brought four things this lane had asked for. This version uses them.

- **The answer of sqlcmd is in the order of the wire.** The server's reply now says the order of its tables, counts, messages
  and errors (`r~events`). `SqlCmd~show` writes them in that order. The rule of v0.1-dev32 to v0.1-dev36, "a count goes under
  the next table with as many rows", is gone: it was a guess, and it was wrong when an INSERT of 2 rows stood before a table
  of 2 rows (check 13n).
- **`Line N` of an error is the true line.** The line of the batch where the statement begins; it was always 1. Invoke-Sqlcmd
  says the line and the procedure too. Limit of Ganger: the line is found by the first words of the statement, so the same
  words in a comment before it give the line of the comment.
- **`SET NOCOUNT ON`** takes "(N rows affected)" away, for a SELECT too, until `SET NOCOUNT OFF` or the end of the batch.
- **The name in `Server NAME` comes from the server.** `MsSqlFront` gives the server the name of its machine
  (`server~name`); sqlcmd prints what the error says.
- **The client is no longer five replaced methods.** `CageTdsClient` gives mssqlshim's `TdsClient` a line that is open
  already: the new class `CageLine` (send, recv, close over the card of the machine). Only `init`, `connect` and `close` are
  this lane's.
- **Pins moved:** mssqlshim v0.1-dev6, oorexx_asm_machine_dotnet v0.1-dev12 with oorexx_asm_machine v0.1-dev75. The .NET
  lane's door test passes on this version (23 checks).
- **Checks:** `tests/test_mssql.rex` is 46 checks (13n the order, 13o NOCOUNT, 13p the lines of errors in a script). In the
  transcript `mssql` two lines changed and both were read before the file was kept: the version in `select @@version`, and
  "Line 2" for the CREATE TABLE that stands on line 2 of `setup.sql` (it said "Line 1").
- Not done: `sqlcmd -E` (a login by the Windows account). Ganger has none yet; sqlcmd refuses it as before.

## New in v0.1-dev36

- **`sqlcmd -i FILE`: a script file.** The file is read from the machine that sqlcmd runs on (Windows, Linux, Apple, AIX);
  several files after one `-i`, parted by commas.
  - A line that says `GO` ends a batch; `GO 3` runs the batch three times. All batches go over one line to the server, so a
    `USE` in one batch holds in the next.
  - `$(NAME)` is replaced: `-v NAME=value` (several: `-v A=1 B=2`), or a line `:setvar NAME value` in the script. A name that
    nobody gave: the batches before it run, then "'NAME' scripting variable not defined." and exit code 1. `$(NAME)` works in
    `-Q` too; in PowerShell write that `-Q` in single quotes, because PowerShell itself reads `$( )` in double quotes.
  - An error in a batch: the next batch still runs and the exit code is 0. With `-b`, or after a line `:on error exit`, the
    script ends there with exit code 1. `quit` or `exit` on a line ends the script.
  - `-o FILE` writes the answer to a file of the machine and nothing to the screen.
  - A file that is not there, and `-i` with `-Q`, are the messages of sqlcmd. Other lines that begin with a colon (`:r`,
    `:connect`, `:out` ...) are not modelled: sqlcmd says so and sends nothing.
- **Pins moved:** Ganger v0.1-dev5 (mssqlshim v0.1-dev5; a decimal now shows every place of its column), the .NET chip
  oorexx_asm_machine_dotnet v0.1-dev11 with oorexx_asm_machine v0.1-dev74. That lane's door test passes on this version.
- **Checks:** `tests/test_mssql.rex` is 43 checks (13d to 13m are the script files). The transcript `mssql` is 19 lines: a
  script from a real folder makes a table, fills it with a variable and reads it; run again with `-b` it stops at "There is
  already an object named 'customers'" with exit code 1. The changed lines of the transcript were read before the file was kept.
- The words of sqlcmd are from general knowledge; no real sqlcmd was beside this.

## New in v0.1-dev35

No new behaviour of this package's own. Ganger v0.1-dev4 changed its wire (REQ-00017555), and this version is tested on it.

- **Ganger v0.1-dev4** (mssqlshim v0.1-dev4, with nosqlserver v0.94-dev19): a NOT NULL column of a number has its fixed type on
  the wire now, a VARCHAR is one byte for a character, and commands with parameters work for Microsoft's own .NET clients.
  `CageTdsClient` reads through mssqlshim's own reader, so nothing of this package had to change: `tests/test_mssql.rex`, 33
  checks, passes as it is, and the transcript `mssql` differs in one line, which was read: `select @@version` says
  "Ganger (mssqlshim 0.1-dev4)".
- **The .NET chip:** the transcript `dotnet` runs with oorexx_asm_machine_dotnet v0.1-dev10 (was v0.1-dev9), unchanged.
- A variable of T-SQL lives for one batch now, as in SQL Server; `sqlcmd -Q` is one batch, so nothing changes for it.

## New in v0.1-dev34

**It mends a fault of v0.1-dev33. Do not use v0.1-dev33.**

- **The fault:** in v0.1-dev33 the transcript `tests/cage/mssql` was wrong, and it passed. `tests/test_cage.sh` put Ganger's
  folders at the end of the path of ooRexx. The cage's own path has an older NoSQLServer for its other machines, so Ganger
  v0.1-dev3 found that one, and every statement was answered "Fault inside this server: ... does not understand message
  CASELESSTEXTS=" or "Invalid object name 'orders'". The answers were saved as the expected ones without being read, so the
  test compared a fault with the same fault. The room test `tests/test_mssql.rex` (33 checks) has its own path and was right.
  Nothing in `src` was wrong.
- **Mended:** for the transcript `mssql` Ganger's folders stand first on the path. The transcript shows the rows again (17
  lines), with the two lines for what Ganger v0.1-dev3 brought (a text found whatever its case, arithmetic in a WHERE,
  `@@version`).
- **A guard:** `tests/test_cage.sh` now fails a transcript whose expected answers hold "Fault inside this server",
  "unexpected condition" or an error of ooRexx, whatever the cage shows.
- **For a drawing of your own with a `mssql` line:** put on the path of ooRexx, BEFORE the cage's own folders:
  mssqlshim_v0.1-dev3/src (v0.1-dev4 from v0.1-dev35 of this package), nosqlserver_v0.94-dev19/src, alchemy_objects_v0.8/src,
  oorexx_crypto_v0.8.6/src, runtime_reference_v0.4/src, oorexx_foreign_runtime_v0.22.6/rexx. A MySQL machine (msqlshim) in the same cage then runs on
  NoSQLServer v0.94-dev19 too; the transcript steps12 was run so and shows the same.

## New in v0.1-dev33

No new behaviour of this package's own: the neighbours moved, and this version is tested on what is on main now.

- **Ganger:** Tom Dyer named the SQL Server lookalike on 31 December 2026: Ganger, "as in doppelganger". Its package is still
  called mssqlshim. The `mssql` machine and the clients now run on **mssqlshim v0.1-dev3 with nosqlserver v0.94-dev19** (were
  v0.1-dev1 and v0.94-dev18). With it a text is found whatever its case (`where name = 'BOLT'` finds bolt), arithmetic works in
  a WHERE (`qty * price > 2.4`), and `select @@version` begins "Microsoft SQL Server 2019 (RTM) - 15.0.2000.5 (X64) Ganger".
  `tests/test_mssql.rex` has three checks for these (33 now). (The transcript `mssql` of this version was wrong: see v0.1-dev34.)
- **The .NET chip:** the transcript `dotnet` runs with oorexx_asm_machine_dotnet v0.1-dev9 and oorexx_asm_machine v0.1-dev73
  (were v0.1-dev4 and v0.1-dev70), with no line of it changed. That lane's door test, 23 checks, passes on this version.
- **The AS/400 platform:** `tests/test_ibmi.rex` and `tests/test_ha.rex` run with oorexx_as400_platform v0.1-dev63 (was
  v0.1-dev60) and what it names (nosqlserver v0.94-dev19, oorexx_pl1_interpreter v0.34), with no line of them changed.
- The refusals for a login by the Windows account now name Ganger and no version.

## New in v0.1-dev32

A SQL Server lookalike is a machine of the room and of a cage now, and the other machines have its clients. The server is
`mssqlshim` v0.1-dev1 (lane mssql-front; NoSQLServer v0.94-dev18 behind T-SQL and TDS 7.4), used unchanged: its bytes go over
the cage's own switch and router, not over a real socket.

- **The server on a card:** `front = .MsSqlFront~new(machine, folder)` in `src/CageMsSql.cls`: port 1433 of that machine;
  `folder` is a real folder where the databases are kept. `front~server~logins = aDirectory` (name -> password) makes it check
  accounts; without it every name is taken, as mssqlshim says. `front~stop` closes the port.
- **In a drawing:** `uses CageMsSqlServer.cls`, then `mssql SQL1 10.0.20.30 vlan 20 port 5` is a Windows Server 2022 with the
  lookalike on it. `Databases in /real/folder.` (or `$NAME`) at the end of the line names the folder; without it the cage's own
  folder is used. Every machine that is drawn after the `uses` line has `sqlcmd`, and every Windows machine `Invoke-Sqlcmd`.
- **`sqlcmd`:** `sqlcmd -S server[,port] -U name [-P password] [-d database] -Q "batch"` with `-h -1`, `-W`, `-s x`, `-b`, `-C`.
  On Windows, Linux, Apple and AIX machines (`.SqlCmd~install(machine)`). The table has the widths of the types (int 11,
  nvarchar(n) n, decimal(p,s) p + 2 ...), numbers stand right, `NULL`, a blank line and `(N rows affected)`. An error is
  `Msg 208, Level 16, State 1, Server SQL1, Line 1` and the server's words; with `-b` the exit code is 1. A closed port, a cut
  cable and a wrong login are the three lines of the ODBC driver.
- **`Invoke-Sqlcmd`:** `-ServerInstance -Username [-Password] [-Database] -Query` on a Windows machine
  (`.SqlServerModule~install(machine)`): each row is an object, numbers are numbers, so `| Measure-Object total -Sum` works.
  An error of the server is an error of PowerShell that `try` catches.
- **For another package:** `CageTdsClient` (mssqlshim's `TdsClient` with its line over the card of a machine): `connect(target,
  port)`, then `login`, `query`, `execute`, `begin`, `commit`, `rollback`, `close`. `.CageLinuxPC~installers` (in
  `CageMachines.cls`): what answers `install(machine)` is asked for every machine of a cage that is made after it was added.
- **Not modelled, and said:** a login by the Windows account (`-E`, or no `-U`; mssqlshim has none yet, so nothing with virtual
  AD), `-N` (no TLS in mssqlshim), a prompt of sqlcmd (no `-Q`), `-i` and `-o`, a named instance, `Invoke-Sqlcmd -Credential`,
  `-InputFile`, `-ConnectionString`. A decimal in a table that PowerShell draws (use sqlcmd, or a property).
- **Known differences:** the line number in a `Msg` line is always 1 (mssqlshim's client does not hand it on). A count is put
  under the next table that has as many rows, because the client gives tables and counts as two lists. `SET NOCOUNT ON` does
  not take the count away (the server still sends it). What mssqlshim itself does not do is in its sphere, article
  mssqlshim.limits (no `+ - *` in a WHERE, texts compared byte for byte, no ALTER ...).
- No real sqlcmd and no SQL Server was beside this: the words and widths of sqlcmd are from general knowledge.
- **Checks:** `tests/test_mssql.rex`, 30 checks, in a room. `tests/test_cage.sh` has a seventh transcript, `mssql`, 15 lines: the
  server in another VLAN behind the router, sqlcmd from a PC, a Linux machine and the server itself, Invoke-Sqlcmd, the cable cut
  and mended. Pins for these two only: mssqlshim v0.1-dev1, nosqlserver v0.94-dev18, runtime_reference v0.4.

## New in v0.1-dev31

- **Batch files and `cmd /c`:** a `.bat` or `.cmd` file typed by its path, or found through PATH, runs; so does `cmd /c "LINE"`.
  The class is `WinCmd` in `src/PsShell.cls`: a small cmd.exe, enough for what a batch file of an administrator does.
  - **Modelled:** `@`, `rem`, `::`, labels, `echo` (on, off, text, `echo.`), `set NAME=value`, `%NAME%`, `%1` to `%9`, `%*`, `%0`,
    `%~dp0` `%~f0` `%~n0` `%~nx0`, `%ERRORLEVEL%`, `%CD%`, `%%`; `if [/i] [not] "a"=="b"`, `if exist`, `if defined`,
    `if errorlevel N`, with `( ) else ( )` on one line; `goto LABEL`, `goto :eof`; `call FILE.bat` (it comes back; without `call`
    the other file takes over); `exit [/b] [n]`; `cd [/d]`, `type`, `mkdir`, `del`, `copy`; `&`, `&&`, `||`; `>`, `>>`, `nul`,
    `2>nul`, `2>&1`.
  - **Programs:** a file by its path, in the current folder or in PATH (`.com .exe .bat .cmd`), through the program door of the
    machine: with the .NET chip a batch file starts a compiled program and reads its `%ERRORLEVEL%`.
  - **As a process of its own:** its `cd` and its `set` do not stay in PowerShell; the files it writes do. What `exit /b N` or the
    last program leaves is `$LASTEXITCODE`; with `cmd /c` too. A name that is not there: "'x' is not recognized as an internal or
    external command, operable program or batch file." and 9009.
  - **Not modelled, said in one line, and the batch ends there:** `for`, `set /a`, `set /p`, `call :label`, a block in `( )` over
    several lines, pipes, `<`, delayed expansion, `pause`, `dir` and other commands of cmd.exe that are named in the message,
    `cmd` without `/c`. A batch file that does not end is stopped after 20000 lines. Blanks at the end of an `echo` are not kept.
  - The words of cmd.exe are from general knowledge of Windows; there is no Windows here to compare with.
- **For other packages:** `PsShell~errMark` and `~errTake(mark)` (what a program wrote to the error stream), `~exitSave` and
  `~exitRestore(saved)` (the exit code and `$?`), `~wordsOf(rawArgs)`.
- **Checks:** `tests/test_win_cmd.rex`, 25 checks, needs this package only. The .NET transcript is 34 lines: a batch file starts
  the compiled program twice, reads both exit codes, hides the exception of the second with `2>nul`, and ends with `exit /b 3`.

## New in v0.1-dev30

- **`Start-Process`:** `Start-Process csharp3 -ArgumentList crash -PassThru -Wait` starts a program file through the program door
  of the machine (by its path, from the working directory, or through PATH).
  - Without `-NoNewWindow` the program has a window of its own: what it writes is not seen here. With it, the lines go straight to
    the screen and not down the pipeline. `-RedirectStandardOutput FILE` writes them to a file. `-WorkingDirectory`.
  - `-PassThru` gives the process: `ExitCode`, `HasExited`, `Name`, `Id`, `Path`. `$LASTEXITCODE` is not touched, as in PowerShell.
  - The program runs to its end at once: a program that goes on while the shell goes on is not modelled, so `-Wait` changes nothing.
  - A file that is not there gives the error of Windows. Not modelled, and said: `-Verb`, `-Credential`, a file that is no program
    (Windows would open it with another program), a program that is known and is no file (`notepad`).
  - The words are from general knowledge of Windows.
- **`Get-Command NAME`:** for a function, a script file and a program file (by path or through PATH): the table with the widths of
  PowerShell, and `.Source`, `.Name`, `.CommandType`. A name that is not there is the error of PowerShell, so
  `if (Get-Command app -ErrorAction SilentlyContinue) { ... }` works. A cmdlet or an alias is known to be there, and says that its
  table is not kept. Compared with PowerShell 7.4.6 for a function, a script and a missing name.
- **`$input`:** what was piped to a function or to a script file: `1,2,3 | Sum`, `'a','b' | .\in.ps1`. Before, piping to a script
  was "not modelled" and a function did not get what was piped. Compared with PowerShell 7.4.6.
- **The .NET transcript** runs with oorexx_asm_machine_dotnet v0.1-dev4 (was v0.1-dev3): `csharp4` (classes, an interface,
  overrides, boxes) prints on a Windows 11 machine of a cage what the .NET runtime prints. 31 lines now, with `Start-Process` and
  `Get-Command`. That lane's own door test, 16 checks, passes on this version.
- **Checks:** `tests/test_ps_start.rex`, 25 checks, needs this package only.

## New in v0.1-dev29

- **Dot-sourcing:** `. .\lib.ps1 Tom` runs a script file in the scope that typed it: what it sets and the functions it defines
  stay. In a function they go into the function. `. { ... }` runs a block in this scope. The execution policy is asked as for any
  script. Checks 30 to 36 of `tests/test_ps_scripts.rex` were compared with PowerShell 7.4.6. Only a script file or a block is
  dot-sourced here; `. Get-Date` says that it is not modelled.
- **A fault mended:** a block after `&` had no scope of its own: `& { $x = 4 }; $x` gave 4. It gives nothing now, as in PowerShell.
  In since v0.1-dev1.
- **`$using:name`:** in a block that runs at another machine (`Invoke-Command -ComputerName` or `-Session`), `$using:folder` is the
  value that the variable has in the shell that sent the block. Where nothing is remote it is PowerShell's error "A Using variable
  cannot be retrieved. ...". It works for a remote seat of another package too (the value is read while the block runs).
- **Pins moved, nothing else changed for them:** oorexx_as400_platform v0.1-dev60 (was v0.1-dev52) with what it needs
  (oorexx_asm_machine v0.1-dev67, oorexx_pl1_interpreter v0.26, nosqlserver v0.94-dev16): `tests/test_ibmi.rex` 39 and
  `tests/test_ha.rex` 22 pass unchanged. The .NET transcript runs with oorexx_asm_machine v0.1-dev70 (was v0.1-dev69).
- **Checks:** `tests/test_ps_scripts.rex` is 39 checks now, `tests/test_programs_everywhere.rex` 39 (the last four are `$using:`).

## New in v0.1-dev28

- **A script file of PowerShell runs:** `C:\scripts\inventory.ps1 -Tag shop`, `.\inventory.ps1`, `& 'C:\scripts\inventory.ps1' x`. Before,
  that was "not modelled".
  - The script has its parameters (`param(...)` in its first line, by name and by place), the rest in `$args`, and `$PSScriptRoot` and
    `$PSCommandPath`. Its variables and functions are gone when it ends. `exit 4` ends the script and not the shell: `$LASTEXITCODE` is
    4 and `$?` is False. `return` ends it. What it writes goes down the pipeline. A mark at the start of the file (BOM) and the line
    ends of Windows are read.
  - Checks 8 to 20 of `tests/test_ps_scripts.rex` were compared with PowerShell 7.4.6 (the same script and lines; same answers).
  - Not modelled, and said: dot-sourcing (`. .\x.ps1`), piping to a script (`$input`), a signed script under AllSigned.
- **The execution policy:** Windows asks it before a script runs. A Windows of a desk starts with Restricted ("... cannot be loaded
  because running scripts is disabled on this system."), a Windows Server with RemoteSigned. `Get-ExecutionPolicy`, `-List`, `-Scope`;
  `Set-ExecutionPolicy NAME -Scope Process|CurrentUser|LocalMachine`. The first scope that is set decides, in the order of Windows;
  when a scope above decides, `Set-ExecutionPolicy` says that the setting is overridden. Under AllSigned an unsigned script is
  refused in Windows's words. The words are from general knowledge of Windows (on Linux the policy is always Unrestricted, so no
  run to compare with).
  - **For Group Policy (virtual AD):** `pc~policies["machinepolicy"] = "AllSigned"` (or `"userpolicy"`) sets the scopes that only
    Group Policy sets; they come first. `pc` is `machine~world`. `Set-ExecutionPolicy -Scope MachinePolicy` is refused as on Windows.
- **A name without a path is looked for in `$env:PATH`:** `inventory` finds `C:\scripts\inventory.ps1` when `C:\scripts` is in PATH; in
  each folder first `NAME.ps1`, then `.com .exe .bat .cmd`. A program that is found goes to the program door (so with the .NET chip
  `csharp1` runs `C:\tools\csharp1.exe`). The current folder is not asked, as in PowerShell.
- **A fault mended:** `2>$null;` (a semicolon straight after it) was "redirection 2>$null; is not modelled". In since v0.1-dev1.
- **Steel Cage v0.1-dev7** is the cage of `tests/test_cage.sh` now (was v0.1-dev6); the five transcripts of v0.1-dev27 are the same
  in it. A sixth, `scripts`, 12 lines: a script from a real folder is refused on a desk PC, runs after the policy is set, is found
  through PATH, runs on a server through `Invoke-Command`, and is refused there after the server's policy is set to Restricted.
- **Checks:** `tests/test_ps_scripts.rex`, 29 checks, needs this package only.

## New in v0.1-dev27

The .NET chip of `oorexx_asm_machine_dotnet` v0.1-dev3 (lane rexxmas-dotnet) already plugs into the program door of v0.1-dev25.
This version makes it usable in a drawing of a cage, and tidies what the door met on the way.

- **A processor for every Windows machine:** `.WinProgramDoor~standard = .ItsDoor` makes a door class the one that every Windows
  machine of the process uses when it has none of its own (`pc~programs` comes first). A class file that a drawing names with
  `uses` can set it, so no machine is touched by hand. `tests/cage/DotNetForCage.cls` is that file for the .NET chip: six lines.
- **Files of a real folder on a machine:** a machine line of a drawing may end `Folder C:\tools from /real/folder.` (or
  `Folder /opt/tools from $NAME.`, taken from the environment). Every file below the real folder is put below that path, byte for
  byte; on a Unix-like machine with mode 0755. In ooRexx: `machine~loadFolder("C:\tools", "/real/folder")` -> how many files, -1
  when the folder is not there. This is how a compiled program gets into a cage.
- **What is piped to a program:** `'a', 'b' | C:\tools\app.exe`: while the door runs, `shell~stdin` is the Array of the lines that
  were piped, and `.nil` when nothing was. (The .NET door of v0.1-dev3 does not read it yet; that is its lane's choice.)
- **A program by its path on a Linux and an Apple machine:** they have the program door now, as the AIX machine had. A script runs
  (`/opt/tools/hello.sh`), `/bin/ls` is `ls`, a file without the right says "cannot execute". A program of another system is refused
  in the words of the real shell: bash `cannot execute binary file: Exec format error`, zsh `exec format error:`, both 126. A
  program of the machine's own kind still needs a processor, and says so. What ksh of AIX says to a foreign program is not known
  to this model; there the plain sentence stays.
- **For virtual AD (REQ-00017307):**
  - a. The gate can learn the name that was typed: a gate that answers `mayRemoteAs(from, to, typed)` gets it (`FILESRV`,
    `filesrv.shop.example`, `10.0.10.51`); a gate with only `mayRemote(from, to)` is asked as before. A seat may answer
    `remoteMayAs(from, typed)` in the same way.
  - b. A remote session of lines (`Enter-PSSession`) asks port 5985 before every line. When the machine is cut off, the line is not
    run, the warnings of PowerShell are shown, the prompt is that of the machine before, and a kept session (`-Session`) is Broken.
    The four warnings are from general knowledge of PowerShell; the wait of up to 4 minutes is not modelled.
  - **A fault of v0.1-dev24, mended:** `WinNet~new(.nil)` in a subclass raised "PsRemoting: the owner must answer host" (virtual AD's
    rehearsal does that). The remoting module is made when a remoting cmdlet first runs, and the table of cmdlets needs no machine.
    All 24 stages of oorexx_virtual_ad v0.1-dev18 pass with this version in place of the v0.1-dev21 that it pins (scratch copy).
- **Checks:** `tests/test_programs_everywhere.rex`, 35 checks, needs this package and the switch only. `tests/test_cage.sh` has a
  fifth transcript, `dotnet`: 25 lines typed in a Steel Cage; programs that the C# compiler wrote run on a Windows 11 machine, one
  goes through a session to a server and runs there, the same files on a Debian machine are refused as bash refuses them, and a
  session of lines ends when the cable is cut. It needs oorexx_asm_machine_dotnet v0.1-dev3 and oorexx_asm_machine v0.1-dev69, for
  that test only; nothing of them is in this package.

## New in v0.1-dev26

- **Files to and from a session:** `Copy-Item C:\note.txt -Destination C:\ -ToSession $s` puts a file on the machine of a session
  (`New-PSSession`), and `Copy-Item C:\made.txt -Destination C:\got.txt -FromSession $s` fetches one. A folder goes with `-Recurse`.
  - A destination or a source without a drive, on the side of the session, is counted from the directory of the session.
  - The port 5985 is asked first, as for a block: into a session whose machine is gone nothing is copied, and the answer is
    "Cannot perform operation because the runspace is not in the 'Opened' state. Current state of the runspace is 'Broken'."
  - What is not there on the other machine gives the errors of `Copy-Item`, with the path of that machine.
  - Not modelled, and said: both `-ToSession` and `-FromSession` at once is PowerShell's parameter error; a session at a box of
    another package (a remote seat) says "Copy-Item with a session at a box of another package is not modelled"; `Move-Item` has no
    session, as in PowerShell.
- **Check:** `tests/test_ps_session.rex` is 44 checks now (40 to 50 are the copies). The texts are from general knowledge of Windows.

## New in v0.1-dev25

- **A program door for the Windows machines**, so that a processor can be plugged in (Tom, 30 December: the assembly machine gets
  .NET, "those windows machines might fake being windows after all"). The Linux, Apple and AIX machines have had such a door since
  v0.1-dev5 (`ShellProgramDoor`, `world~programs`); the Windows machines had none: a file typed by its path was "not modelled".
  - A file typed by its path now goes to the door: `C:\tools\app.exe`, `.\app.exe one two`, `& 'C:\tools\app.exe' one two`,
    `& $p x`.
  - **The door reads the header.** `.WinProgramDoor~kindOf(bytes, path)` says: a PE or not; the machine (x86, x64, arm64); 32 or 64
    bits; **.NET or native** (the CLR part of the header); console or windows; a program or a library.
  - **Without a processor nothing runs, and the shell says what the file is:** "running C:\tools\app.exe: it is a program for a
    processor (PE x64, .NET), and no processor is plugged into this machine. Nothing was done; this is not modelled." As every
    refusal, `try` does not hide it.
  - **To plug one in:** subclass `WinProgramDoor`, answer `binary(shell, path, node, words, info)`, return an Array of what the
    program wrote, set the exit code with `shell~exitOf(n)`, and put the object on the machine: `machine~world~programs = door`.
    What the program writes goes down the pipeline; `$LASTEXITCODE` and `$?` follow the exit code.
  - A `.ps1` file by its path is still not modelled, and says why: Windows asks the execution policy first, and that is not
    modelled. A batch file and any other file by its path are not modelled.
  - A path that is not there gives PowerShell's own "The term '...' is not recognized ...".
- **A fault of mine mended:** after a program that ended with an exit code other than 0, `$?` was True. `ping nobody; $?` said
  True. It follows the exit code now. In since v0.1-dev1 of this package.
- **The word `private` is off the methods of this package's own classes** (the `Cage*.cls` files), as the estate's rule asks:
  a private method cannot be reached from another activity, and the MySQL front works on one.
- **Check:** `tests/test_win_programs.rex`, 22 checks, with headers made in the test (no real program is in this package) and a
  stand-in for a processor. Not tried with a real processor: none is on main yet.

## New in v0.1-dev24

- **The remoting cmdlets are a module of their own: class `PsRemoting`** (in `src/CageMachine.cls`). Lane virtual-ad asked for it
  (REQ-00017227), so that a domain controller, which is not one of this package's machines, can type `Invoke-Command -ComputerName`
  itself. Before, the cmdlets were inside `WinNet`, which wants a `CageMachine`.
  - A machine of kind windows has them as before, through its `WinNet`; nothing changes for it.
  - Another box:  `itsShell~addModule(.PsRemoting~new(owner))`. The owner is the box that asks. It must answer `host` (its card) and
    `room` (the MachineRoom). It may answer `tcpProbe(ip, port)`; if not, the card is asked by the new routine `cageTcpProbe`.
  - From such a box `Invoke-Command -ComputerName`, `-Session`, `New-PSSession`, `Get-PSSession` and `Remove-PSSession` work.
    `Enter-PSSession` needs an owner that answers `login=` (a session of lines); without it the shell says
    "Enter-PSSession at a box that has no session of lines is not modelled".
  - The gate of a target is asked with the owner as the asking side, so a package can tell a controller from a PC.
- **Pins moved to what is on main:** oorexx_as400_platform v0.1-dev52 (with asm_machine v0.1-dev59), oorexx_steel_cage v0.1-dev6,
  oorexx_virtual_ad v0.1-dev17. All tests pass with them unchanged.
- **Check:** `tests/test_ps_remote.rex` is 64 checks now: 52 to 58 are the other direction, from a box that is not a machine of the
  room to a machine of the room.

## New in v0.1-dev23

No new code: the remoting of v0.1-dev19 to v0.1-dev22 tried where a person will use it, in a Steel Cage.

- **`tests/cage/remote.*`**: a cage of oorexx_steel_cage v0.1-dev5 with two `windows` lines (OFFICE, FILESRV) and a `linux` line (WEB).
  20 lines typed:
  - `OFFICE: Invoke-Command -ComputerName FILESRV { hostname }` by the name on the drawing; a file made on FILESRV is there and not
    on OFFICE;
  - `$s = New-PSSession FILESRV`, a variable set in one block and used in the next (42);
  - `Enter-PSSession FILESRV`, `hostname`, `exit`;
  - `Invoke-Command -ComputerName WEB` is refused: a Linux machine has no WinRM;
  - `cut FILESRV`: the session is `Broken` and a new command gets the WinRM error; `mend FILESRV`: a new command works again.
    The broken session stays broken, as in PowerShell: a person makes a new one.
- `tests/test_cage.sh` runs four transcripts now (steps12, mac, names, remote).

## New in v0.1-dev22

- **PowerShell sessions that stay.** `$s = New-PSSession -ComputerName NAME` opens a session on another Windows machine of the room
  (the same checks as `Invoke-Command -ComputerName`: the name, port 5985 over the switch, who may come in).
  - `Invoke-Command -Session $s { ... }` runs a block in it; several sessions at once work (`-Session $s, $t`).
  - **A session has a PowerShell of its own on the other machine**, with that machine's modules. What one block sets, the next block
    of the same session finds. Another session, a block without a session and a person at that machine do not see it. This also
    answers the limit of v0.1-dev19 (one PowerShell a machine) for those who use sessions.
  - A session has its own current directory.
  - `Enter-PSSession -Session $s` (or `-Id n`) goes into the same session: its variables and its directory; `exit` comes back and
    the session stays.
  - `Get-PSSession` (also `-Id`, `-Name`, `-ComputerName`) lists them as one table, with the columns of PowerShell 7 (`Transport`) or
    of Windows PowerShell 5.1. `Remove-PSSession` takes `$s`, `-Id`, `-Name` or the pipeline.
  - When the other machine no longer answers, the session is `Broken` and its use says: "Cannot perform operation because the
    runspace is not in the 'Opened' state. Current state of the runspace is 'Broken'." A removed session is `Closed`, and the object
    that a person still holds in `$t` shows it.
  - A session to a remote seat of another package (a domain controller) passes everything to the seat; such a session has the
    variables of the seat, not its own.
- **Not modelled, and said:** `New-PSSession` without a computer or to the machine itself, `-Credential`, `Disconnect-PSSession`,
  `Connect-PSSession`, `Receive-PSSession`, `Export-PSSession`, `Import-PSSession`, `Copy-Item -ToSession`, `$using:`.
- **Tested with oorexx_as400_platform v0.1-dev47** (pin moved from v0.1-dev46, with asm_machine v0.1-dev55 and pl1_interpreter v0.10):
  `tests/test_ibmi.rex` 39 and `tests/test_ha.rex` 22 checks pass unchanged.
- **Check:** `tests/test_ps_session.rex`, 32 checks, on three Windows machines on Muse's switch. The tables and error texts are from
  general knowledge of Windows; not compared with a run.

## New in v0.1-dev21

- **A wrong answer mended** (found by lane virtual-ad, REQ-00017127). `Resolve-DnsName NAME -Type SRV` did not look at `-Type`: it
  asked for an address and said "DNS name does not exist" of a name that exists. It is the first thing a person types when a PC cannot
  find its domain, and the answer sent him the wrong way. In since v0.1-dev1.
  - The card of the switch asks DNS for an address and nothing else. So without a resolver, a type that is not `A` now says
    "Resolve-DnsName -Type SRV on a machine without a resolver for record types is not modelled". `-Server` says so too.
  - **A door for a resolver:** `machine~resolver = object`. The object answers `lookup(name, type)` with an Array (for `A` the
    addresses, for `SRV` lines "priority weight port host") or one of the words `NXDOMAIN`, `NO-DNS`, `SERVFAIL`. With it,
    `Resolve-DnsName` asks with the type that was named: `A` and `SRV` are shown (`SRV` as one table with NameTarget, Priority, Weight,
    Port; the records are objects), other types are "not modelled".
  - The `AdNet` of oorexx_virtual_ad v0.1-dev14 fits as it is. Tried in a scratch copy of its cage with one line added there
    (`machine~resolver = client~net`): the two controllers come back for `_ldap._tcp.dc._msdcs.shop.example`, and with both cables
    cut the answer is "This operation returned because the timeout period expired". That line is for lane virtual-ad to add or not.
  - TTL is shown as 600 for what comes through a resolver: `lookup` gives no TTL.
- **Check:** `tests/test_ps_dns.rex`, 17 checks. The SRV table is from general knowledge of Windows; not compared with a run.

## New in v0.1-dev20

The remoting door: so that another package can say who may come in by PowerShell remoting, and so that a Windows box that is not one of
this room's machines can be reached by it. Made after trying v0.1-dev19 in the cage of oorexx_virtual_ad v0.1-dev14 (lane virtual-ad).

- **A gate on a machine.** `machine~remotingGate = gate`. The gate answers `mayRemote(fromMachine, thisMachine)`: `""`, or the words of
  the refusal (`"Access is denied."`), which the person sees in PowerShell's error. Without a gate the rule of v0.1-dev19 stays: the
  user of the asking machine must be a user of this one.
- **The gate is told who is there.** If it also answers `arrive(fromMachine, thisMachine)` and `depart(fromMachine, thisMachine)`, it is
  told when a block or a session begins and ends, so it can make the guest the user of the machine for that time.
  `machine~remoteGuest` is the asking machine meanwhile. The guest leaves also when the block ends in a refusal.
- **A remote seat** for a Windows box of another package (a domain controller): `room~addRemoteSeat(seat)`. The seat answers `host`
  (its card, which must answer on port 5985), `remoteMay(fromMachine)`, `remoteBlock(fromMachine, stmts, args)` (returns the values and
  the error text), `remoteLine(fromMachine, line)` and `remoteCwd`. Then `Invoke-Command -ComputerName` and `Enter-PSSession` reach it
  like a machine. A box that answers on 5985 and has no seat is "not modelled", and the shell says which address.
- **Seen in the cage of virtual AD v0.1-dev14, with this version, and told to lane virtual-ad:**
  - between two PCs of a domain, across the router, `Invoke-Command -ComputerName 10.0.20.50 { hostname }` and `Enter-PSSession` work,
    and the full name `brpc.shop.example` resolves; the short name `BRPC` does not;
  - a block on the other PC has nobody signed on there, so the AD cmdlets refuse it. The gate's `arrive` is for that;
  - a domain controller does not answer on 5985 and is no machine of the room, so remoting to it fails as "WinRM cannot complete
    the operation". A seat is for that.
- **All tests of oorexx_virtual_ad v0.1-dev14 pass with this version in place of the v0.1-dev9 that it pins** (its 22 stages, among
  them policy 91, sites 86, trust 74, diag 68 checks), run in a scratch folder; no file of that package was changed.
- **Pins moved to what is on main now:** Muse's switch v3.6.2 (was v3.5) and oorexx_virtual_ad v0.1-dev14 (was v0.1-dev4, for
  `tests/test_domain_join.rex`). Every test passes with both; nothing in the tests had to change.
- **Check:** `tests/test_ps_remote.rex`, now 57 checks: a gate that refuses and then lets in, the arrival and departure, a box that
  is not a machine of the room without and with a seat, a session at the seat.
- To know: after `Enter-PSSession` typed through `machine~run` and not through a session, nobody takes the login, and the guest
  does not leave. A cage and `machine~session` are sessions.

## New in v0.1-dev19

- **PowerShell remoting between the Windows machines of a room.** It goes over the virtual switch to port 5985 (WinRM) of the other
  machine's card, so an access list, a shut port or a pulled cable stops it as it stops everything else.
  - `Invoke-Command -ComputerName NAME { ... }` runs the block on the other machine and brings the **objects** back: the shell that
    typed it shows them, and `.Status`, `Where-Object`, `Measure-Object` work on them. Each object has `PSComputerName`.
    Several names, `-ArgumentList` (as `$args`), `localhost` and no computer at all (the block runs here) work.
  - The block sees the other machine: its files, services, registry, and the modules that were added to its PowerShell
    (the virtual Active Directory). It does **not** see the variables of the side that typed it, as in PowerShell.
  - `Enter-PSSession NAME`: the prompt becomes `[NAME]: PS C:\Users\user\Documents> `, with the name as it was typed, and the lines go
    to the other machine until `exit` or `Exit-PSSession`.
  - An error on the other machine is reported on this one. A `throw` there ends the block; the script here goes on.
  - Nobody at the address, a machine that is not Windows, a shut port: `[NAME] Connecting to remote server NAME failed with the
    following error message : WinRM cannot complete the operation. ...`, which `-ErrorAction Stop` with `try` and `catch` can take.
- **Not modelled, and said:** `-Credential` (passwords are not modelled; the user of this machine must be a user of the other one),
  `$using:`, `-Session`, `New-PSSession`, `-FilePath`, `-AsJob`, `Enter-PSSession` to the machine itself, remoting to a machine that
  is not of this room, and the extra column `PSComputerName` that PowerShell adds to a table.
- **To know:** a machine has one PowerShell. A remote session uses the PowerShell of the other machine, so a variable set in a remote
  session is seen by someone typing at that machine, which a real Windows does not do.
- `Push-Location`, `Pop-Location`, `New-PSSession` and the like now say "is not modelled"; before, they were answered as unknown
  commands.
- **Check:** `tests/test_ps_remote.rex`, 38 checks, on two Windows machines and a Linux machine on Muse's switch v3.5. The error texts
  are from general knowledge of Windows: none of it could be compared with a run.

## New in v0.1-dev18

- **Keys of the registry can be listed and removed** in the virtual PowerShell. Before, only Test-Path, New-Item and the ItemProperty
  cmdlets knew `HKLM:` and `HKCU:`; a person who made a key could not look below it or take it away again.
  - `Get-ChildItem HKLM:\Software\Acme` (also `dir`, `ls`, `gci`): the keys directly below, as PowerShell shows them: the line `Hive:`,
    then `Name` and `Property`, each value as `name : value` with the colons in line. `.PSChildName`, `.Name`, `.ValueCount`,
    `.SubKeyCount` and `Measure-Object` work on the result.
  - `Remove-Item` on a key removes it with its values. A key that has keys below it needs `-Recurse`: PowerShell would ask, and a
    question is not modelled, so nothing is removed and the shell says so.
  - `Remove-ItemProperty -Path KEY -Name NAME` removes one value; the key stays, also when that was its last value.
  - A key or value that is not there gives PowerShell's error, which `-ErrorAction Stop` with `try` and `catch` can take.
- **Not modelled, and said:** `Get-ChildItem -Recurse`, `-Filter`, `-Include`, `-Exclude`, `-Name`, `-Depth` in the registry;
  `Remove-Item` on a whole hive; `Copy-Item`, `Move-Item`, `Rename-Item` in the registry.
- **A fault of mine found and mended.** `Copy-Item`, `Move-Item`, `Set-Content`, `Add-Content`, `Out-File` and `>` took a path of the
  registry for a file path and answered "Cannot find path 'C:\Users\user\HKCU:\...'", which no Windows says. They now refuse plainly:
  "the registry in Copy-Item is not modelled", "writing a file to a path of the registry is not modelled". In since v0.1-dev9.
  Seen and left: `Push-Location` and `Pop-Location` are answered as unknown commands; they should say "not modelled".
- **Check:** `tests/test_ps_registry.rex`, 26 checks. PowerShell on Linux has no registry, so none of it could be compared with a run:
  the texts and the table are from general knowledge of Windows.
- `pc~registry` has the same shape as before (lane virtual-ad writes Group Policy into it); nothing in it changed.

## New in v0.1-dev17

Two packages of other lanes came on main, and this version is tested with them. No new feature of the machines.

- **The names on the drawing work** (oorexx_steel_cage v0.1-dev5, lane steel-cage, with Muse's switch v3.6.2). v0.1-dev16 prepared
  `src/CageMachines.cls` for the cage's own cards without being able to try them; now it is tried. `tests/cage/names.*`: in one cage,
  `ping -c 1 WEB` and `ssh WEB hostname` from a Linux PC, the same from the Apple machine and the AIX machine,
  `(Test-NetConnection WEB -Port 22).TcpTestSucceeded` from the Windows machine, `host WEB`, and a name that nobody has, which each
  machine refuses in its own words. 14 lines typed. The pin of `tests/test_cage.sh` is now v0.1-dev5; the two older transcripts are
  unchanged in it.
- **`Test-NetConnection NAME -Port n` with a name that does not resolve** now gives the warning and `TcpTestSucceeded` False.
  Before, the property was missing, so `(...).TcpTestSucceeded` printed nothing. From general knowledge of the cmdlet, not from a run.
- **The HA test reads rows at the second node** (oorexx_as400_platform v0.1-dev46, lane as400-platform: a twin has its own host
  servers). `tests/test_ha.rex`, 22 checks, the same sequence:
  - after the planned switchover the application connects again at the takeover address and **reads both rows and writes a third at
    NODEB** (before: NODEB answered the address and served no database, CWBCO1049);
  - after NODEB is powered down, ALCHEMY4 has **all three rows**: the mirror brought back what was written at NODEB;
  - after the partition is mended the address answers at NODEB with all four rows.
  - To know: after a node was off and on, its servers wait until `STRHOSTSVR *ALL` is typed there again; the test types it.
- `tests/test_ibmi.rex` (39 checks) passes unchanged against v0.1-dev46. Both need the Foreign Runtime's library on LD_LIBRARY_PATH
  now, because the password of the run comes from libcrypto; `integration.json` had it already, `run_tests.sh` has it now.

## New in v0.1-dev16

- **try, catch and finally in the virtual PowerShell** (asked by lane virtual-ad, REQ-00016935: most administration scripts use them).
  An error that ends a statement inside `try` goes to `catch`: a cmdlet with `-ErrorAction Stop`, a failed method or cast, a division by
  zero, a `throw`, also from a function that the block calls. In `catch`, `$_` is the error and `$_.Exception.Message` its text.
  `finally` always runs. Blocks may be one inside the other, and an error that no catch takes goes on outwards after `finally`.
  - **What is only reported is not caught**, as in PowerShell: `try { Get-Service Nope } catch { ... }` prints the error and goes on.
  - **What is not modelled is never caught:** it stays a refusal, so that a script cannot hide it.
  - **Not modelled, and said:** a catch for one kind of error (`catch [System.IO.IOException]`; `[System.Exception]` and
    `[Exception]` are taken as the general catch), `try` used as a value (`$r = try { ... }`), `trap`, `$Error`, `-ErrorVariable`.
- **Checked against real PowerShell:** `tests/fixtures/ps_try.txt` has 12 scripts with what PowerShell 7.4.6 wrote for each, and
  `tests/test_ps_try.rex` compares (22 checks; the 10 with cmdlets of Windows are from general knowledge).
- **Names of a cage** (asked by lane steel-cage, REQ-00016879): `src/CageMachines.cls` takes the cage's own cards `CageLinuxNic` and
  `CageWindowsNic` where the cage has them (oorexx_steel_cage v0.1-dev5, not on main yet) and tells the card its cage, so that `ssh WEB`
  finds the machine called WEB. With the cage of today nothing changes: both transcripts in oorexx_steel_cage v0.1-dev3 are as they were.
  Not tried with v0.1-dev5, which was not here.

## New in v0.1-dev15

- **mysql on a Windows machine.** `.MySqlForWindows~install(machine)` (src/CageSql.cls) puts `mysql.exe` on one Windows machine; until then
  PowerShell does not know the name. Then `mysql -h 10.0.20.30 -N -e "select ..."` runs from PowerShell through the machine's own card, its
  output can go into a variable, and `$LASTEXITCODE` is 1 after an error. The client is the same as on Linux: class `MySqlCommand`, which
  both the Linux door and the Windows program call. Without `-u` the user is `ODBC`, as mysql.exe takes it on Windows.
- **A program of a Windows machine:** a tool put on a machine with `machine~addTool(name, tool)` that answers `runNative(shell, words)` is a
  program of that machine's PowerShell.
- **The cage tests run in oorexx_steel_cage v0.1-dev3** (was dev2): both transcripts are the same, to the byte.
- 9 new checks in `tests/test_mysql.rex` (56 in all).

## New in v0.1-dev14

- **`local` in a function** (bash and zsh): `local name[=value] ...` makes the name the function's own until the function ends; a function
  that it calls sees the local value, as in bash. Outside a function it is as before, not modelled, because the decision engine relies on that. The Korn shell of AIX has no `local`
  (ksh88 uses `typeset`, which is not modelled as local here); there `local` is as before. 60 checks in `tests/test_shell_script.rex`.

## New in v0.1-dev13

- **The isql client asks the port mapper first.** Without `Port` in its data source the driver connects to port 449 of the system, sends
  `as-database`, and goes to the port that comes back, as IBM's driver does. With `Port = 8471` it goes straight there.
  In AlchemyOS4's own laboratory the mapper is the system's own (QZBSSVRMAP). `Os4DatabaseFront` now answers 449 on its card too.
- **A fault this makes visible:** a firewall that lets 8471 through and not 449. The usual data source fails with `CWBCO1048`, and the one with
  `Port = 8471` works. Four new checks in `tests/test_ibmi.rex` (39 in all); `tests/test_ha.rex` passes unchanged through the system's own mapper.
- This closes the limit "straight to port 8471" of v0.1-dev7.

## New in v0.1-dev12

- **The MySQL front is msqlshim v0.22-dev3** (lane mysql-front, Claude (Opus 5.6); REQ-00016817), with nosqlserver v0.94-dev13. It repairs an SQL
  injection of v0.21.2 and has transactions. `src/CageMySql.cls` and the `mysql` client are unchanged. A table that is not there is now
  `ERROR 1146 (42S02) at line 1: Table 'nosqlserver.nosuch' doesn't exist`, as MySQL says it. `select 1` works.
- **A transaction and a cut cable**, 12 new checks in `tests/test_mysql.rex` (47 in all):
  - ROLLBACK and COMMIT from the PC; another connection does not see a change that is not committed.
  - An application holds a session, updates a row inside a transaction, and the cable of the database machine is cut before COMMIT:
    the COMMIT is lost (`ERROR 2013`), and the change was never made.
  - **The server never heard that the session ended.** It stays in `show processlist` and keeps its lock. Another writer waits and gives up:
    `ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction`. After `kill ID` of the dead session the writer gets through. (With v0.22-dev3 the killed session stays in the list as Sleep; told to its lane.)
    This is what a half-open connection does to a real database, and it costs nothing to see here.
- **To know** (from the front's lane): new databases of `CREATE DATABASE` lie beside the folder given to `MySqlFront`, in `FOLDER.databases/`;
  delete or rewind both together. Passwords are still not checked.
- **A limit of the client:** it waits about 8 seconds of real time for an answer. A lock wait longer than that (the default is 50 s) shows as
  a lost connection, so the test sets `innodb_lock_wait_timeout = 1`.

## New in v0.1-dev11

Four gaps of the shell that lane as400-platform met while writing a script for PASE (REQ-00016797). They were gaps of every dialect, not of the Korn shell alone.

- **Functions:** `name() { ...; }` and `function name { ...; }`; `$1 $2 $#` inside are the words of the call and the caller's again afterwards;
  `return [n]`; a function comes before a command of the same name; a function may call another. More than 100 calls inside one another end the line
  with bash's message. A copy of a machine has the functions.
- **Here-documents:** `<<WORD`, `<<'WORD'` and `<<"WORD"` (the text as it is), `<<-WORD` (leading tabs taken off). Without quotes `$name` and
  `$(command)` in the text are replaced. The rest of the line after `<<WORD` is read as usual, so `cat <<EOF | tr a-z A-Z` and `cat > file <<EOF` work.
- **read in a loop:** `while read a b; do ...; done < file` reads line after line and ends. Every command that reads the same input shares how
  far it was read: `{ read a; read b; } < file`, and `printf ... | { read a; read b; }`. Before, each read began at the first line again.
- **The words after a script:** `sh FILE A B` gives the script `$1` and `$2`; `sh -c 'script' name A B` gives `$1` = A.
- **Not modelled:** `typeset` as a local in a function (`local` is there from v0.1-dev14), `$0` and `$FUNCNAME` in a function, `<<` in the
  middle of a here-document's own line being quoted, a function exported to a sub-shell of another interpreter. `cat` after a `read` on the same
  input still sees all of it.
- The expected texts are what bash prints for these lines, from general knowledge; they were not run in a real shell beside the test.
- Checked by `tests/test_shell_script.rex`, 56 checks, in bash, zsh and ksh, this package only.

## New in v0.1-dev10

- **A session held open across a switchover.** `tests/test_ha.rex` now opens a connection through the takeover address (`IbmiClient`),
  reads, lets the cluster switch over, and reads again on the same connection: the answer is a lost connection, state 08S01.
  **So an application has to connect again after a switchover;** its data source can stay as it is. 22 checks.
- Nothing else changed.

## New in v0.1-dev9

Three things on a Windows machine that the virtual Active Directory asked for (REQ-00016597), so that Group Policy can be seen at work.

- **A disabled service is not started.** `Start-Service` and `Restart-Service` on a service whose StartType is Disabled are refused:
  `Start-Service: Service 'Print Spooler (Spooler)' cannot be started due to the following error: Cannot start service 'Spooler' on computer '.'.`
  The service stays as it was. New with it: `Set-Service -Name N [-StartupType Automatic|Manual|Disabled] [-Status Running|Stopped]`.
- **The table of Get-Service:** Status (8), Name (18), DisplayName (38); what is longer ends in an ellipsis; several services share one header.
- **A registry.** `pc~registry` is a Directory: `"HKLM\Software\...\Name"` to an Array of (type, value). The name is fixed: another package may
  write into it, as oorexx_virtual_ad will for policies. A key is there when an index begins with it; an empty key is the index `"...\Key\"`
  with ("Key", ""). Names are compared without regard to case. A copy of the machine has its own registry, and the snapshot holds it.
  - `Test-Path HKLM:\...` and `HKCU:\...` (and `Registry::HKEY_LOCAL_MACHINE\...`): is the key there. The keys every Windows has
    (`HKLM:\Software`, `HKLM:\System`, `HKCU:\Software`, their `Policies` and `Microsoft`, `HKCU:\Environment`) are always there.
  - `Get-ItemProperty -Path K [-Name N]`: an object with the values and PSPath, PSParentPath, PSChildName, PSDrive, PSProvider, shown as a list.
  - `Get-ItemPropertyValue -Path K -Name N`: the value; a DWord or QWord is a number.
  - `Set-ItemProperty -Path K -Name N -Value V [-Type T]`, `New-ItemProperty ... [-PropertyType T] [-Force]`: types String, ExpandString, DWord, QWord.
  - `New-Item K [-Force]`: a key; without -Force its parent must be there.
- **Not modelled, and said:** the registry in Get-ChildItem, Get-Item, Remove-Item and every other cmdlet that takes a path; Remove-ItemProperty;
  the types Binary and MultiString; other hives. **Shown differently from Windows:** New-Item of a key and New-ItemProperty print nothing
  here, where Windows prints the new key or value.
- **Not compared with Windows.** PowerShell 7 on Linux has no Get-Service and no registry, so these texts and widths are from general
  knowledge, unlike the 36 scripts of `tests/test_ps_format.rex`.
- Checked by `tests/test_windows_policy.rex`, 31 checks, which needs this package only.

## New in v0.1-dev8

- **High availability as a client sees it** (Tom Dyer, 29 December 2026: AlchemyOS4 runs in HA mode if it is given a buddy).
  `tests/test_ha.rex` builds a two-node cluster of AlchemyOS4 in its own laboratory (PowerHA: an independent ASP, geographic mirroring,
  a cluster resource group with the takeover address 10.0.10.50) and plugs a virtual PC into the same switch. The PC's data source
  names the takeover address. AlchemyOS4 is unchanged; nothing costs anything; the folder is deleted at the end.
- **The system's own host servers.** No front of this package is used here: `STRHOSTSVR *ALL` on the system starts its servers on its
  own line, the PC's card reaches them over the laboratory's switch, and the password is the one of that run (`lab~door~text`).
  `.Os4LabTurns~join(room, lab)` (src/CageOs4.cls) gives the laboratory's servers their turn while a client of the room waits.
- **What the test shows**, 19 checks:
  1. Through the takeover address the PC reads and writes the table in the independent ASP.
  2. After a planned switchover (`CHGCRGPRI`) the mirror at NODEB has what the PC wrote, and the address has moved to NODEB.
     The old node still answers at its own address and has the library no more (`CPF2110`).
  3. NODEB is powered down: failover. The same data source, with nothing changed on the PC, reads both rows from the first node and writes again.
  4. NODEB is primary and its cable is pulled: the node that is left says PARTITION, the takeover address is silent (`CWBCO1048`),
     and the library is not taken over by itself. With the cable back the cluster is whole again.
- **A limit that the test shows and states:** a second system of the laboratory (a twin) does not serve the host servers
  (`STRHOSTSVR` there answers ALC0021). So while NODEB is primary the PC gets "the server application is not started" (`CWBCO1049`) at the
  takeover address, which answers ping. The data are there, as RUNSQL at NODEB shows. This is asked of lane as400-platform; when a twin
  serves them, checks 2b, 2c and 4e change to reading rows.
- **Not shown:** performance, and anything about a real cluster. (A session open across the switchover: see v0.1-dev10.)

## New in v0.1-dev7

- **Step 3 of Tom Dyer's target, the DB2 half.** From a machine behind the virtual router, `isql` with the ODBC driver for IBM i talks to the
  database host server of AlchemyOS4 (port 8471). The server is AlchemyOS4's own `As400DatabaseServer`, unchanged.

      .IbmiOdbc~install(pc)                                    /* src/CageIbmi.cls: isql and the driver on a machine */
      front = .Os4DatabaseFront~new(card, system, "SESAME")    /* src/CageOs4.cls: the server of an As400System on a card */
      r = pc~run('echo "select * from shop.stock" | isql -b SHOP QSECOFR SESAME')

- **Why isql and not db2.** IBM's command `db2` speaks DRDA (port 446), which AlchemyOS4 does not serve. AlchemyOS4 serves the host servers of
  IBM i, the ones IBM's JDBC driver jt400 and IBM's ODBC driver talk to. On Linux and on a Mac the command line of that ODBC driver is `isql`.
- **The data source** is a section of `~/.odbc.ini` or `/etc/odbc.ini` on the machine: `Driver = IBM i Access ODBC Driver`, `System = address or name`,
  and if wanted `Port`, `UserID`, `Password`. Another driver in the section is not modelled, and says so.
- **The password is proved, not sent:** the client sends a SHA-1 proof with the seeds of both ends, as IBM's clients do at password level 2,
  and AlchemyOS4 compares it. A wrong password, a name that is not there and a disabled profile are all refused with state 28000.
- **isql:** `-b` (needed: the prompt of isql is not modelled), `-dX` for a delimiter, `-c` for the names of the columns, `-v`; the statements are
  the lines of standard input. A query prints the table with lines, `SQLRowCount returns -1` and `n rows fetched`; another statement prints `SQLRowCount returns n`.
- **Each connection is a job of AlchemyOS4** (QZDASOINIT) with the rights of its user; it ends with the connection. What the PC changes, the system sees.
- **Breaking it is felt:** an access list or a cut cable gives `[08001] ... CWBCO1048`, a server that is not started `CWBCO1049`.
- **A tool on a machine:** `machine~addTool(name, tool)` puts a program on one machine; the tool answers `run(door, exec, argv, io)`. A machine
  without it answers `command not found`. `isql` is such a tool; `mysql` is still on every Linux machine and Mac with a card.
- **Limits.** The client goes straight to port 8471 and does not ask the port mapper (449) first, as the real driver does. It asks for 2000 rows
  a message. Types read: CHAR, VARCHAR, TIMESTAMP, DECIMAL, NUMERIC, SMALLINT, INTEGER, BIGINT. The front lets every profile in with the one
  password it was given, because a host server can compare a proof only with a password it knows. **Not tried against a real IBM i, and no real
  isql was compared:** the texts of isql and of the driver (CWBCO..., CWBSY...) are from general knowledge.
- **In a Steel Cage** the AlchemyOS4 is the cage's own (kind `as400`), whose card serves port 23 only. `Os4DatabaseFront` is for a room made
  in ooRexx; ports 8471, 8476 and 449 in a cage are asked of the steel-cage lane.
- **The takeover address of a two-node AlchemyOS4** (PowerHA) is not tried yet: `System =` would name it.
- Checked by `tests/test_ibmi.rex`, 34 checks, with oorexx_as400_platform v0.1-dev40 and its own path of packages; the other tests do not need them.

## New in v0.1-dev6

- **Step 3 of Tom Dyer's target, the MySQL half.** From a machine behind the virtual router, the `mysql` command talks to
  NoSQLServer's own MySQL front on another machine. The front is msqlshim's `MySQLWireServer`, unchanged; no database server was written.

      front = .MySqlFront~new(dbMachine, folder)          /* src/CageMySql.cls; port 3306; folder is a real folder for the data */
      r = pc~run('mysql -h 10.0.20.30 -e "select * from parts"')
      front~stop

- **The client** (`mysql` on a Linux machine and on a Mac; AIX has none): `-h` `-P` `-u` `-D` or a database name, `-e` with one or more
  statements, `-N`, `-t`, `-B`, and the long forms `--host=` `--port=` `--user=` `--database=` `--execute=`. It speaks the MySQL classic
  protocol over the machine's own card (`MySqlClient` in `src/CageSql.cls`), so an access list, a wrong VLAN or a cut cable is felt:
  `ERROR 2003 (HY000): Can't connect to MySQL server on 'h:3306' (111)` for a closed port, `(110)` for no answer, `ERROR 2005` for an unknown name.
  What the server refuses comes back as `ERROR code (state) at line 1: text`, status 1.
- **The output** is that of `mysql` when its output is not a terminal: columns parted by tabs. `-t` gives the table with lines.
- **Not modelled, and said:** `mysql` without `-e` (statements typed at its prompt), without `-h` (a server on the same machine), TLS options,
  a script on standard input. **The password is not checked:** the front has no accounts (msqlshim says so itself), and the client sends an empty answer.
- **Threads.** msqlshim reads its socket in a loop, so each connection is served on its own activity, which waits in `CageSocket~recv`.
  Only the activity that typed the command touches the switch (`room~pump`). The decision engine is not touched: a world without a card has no `mysql`.
- **Not compared with a real mysql client.** The texts of its errors are from general knowledge.
- **Found, and NoSQLServer's own answer:** `select 1` is refused with `SELECT requires FROM`.
- Checked by `tests/test_mysql.rex`, 35 checks. New on the path of ooRexx for that test only: msqlshim v0.21.2 (its folder and `src`), nosqlserver v0.94-dev9.
- **Not yet:** the `db2` client against AlchemyOS4, a model line for a database in a Steel Cage, `mysql` on a Windows machine.

## New in v0.1-dev5

- **An AIX machine, with the Korn shell.** The AIX world and PASE for i came by patch from the AlchemyOS4 chat (below); this version takes
  the patch in over v0.1-dev4, unchanged in what it does, and puts the AIX world on a network card.

      aix = room~aix(host, "AIX 7.3 with ksh.")
      aix~run("ping -c 1 10.0.20.10")

  In a Steel Cage model: `aix NAME address vlan N port N [words]`.
- **Its network tools** (`AixNet`): `ping` (status 0 a reply came, 1 none or an unknown name), `ifconfig -a | en0 | lo0`, `host`, `nslookup`,
  `hostname`, and `ssh` in and out. `ip` and `ss` are not on AIX: `ksh: ip:  not found.`. `netstat`, `entstat`, `no`, `lsdev`, `errpt` and
  the rest of AIX's own tools are there by name and say that they are not modelled.
- **A login** from another machine gets the Korn shell and its prompt (`$ `, and `# ` for root); the home of root is `/`.
- **Not compared with a real AIX.** The texts of `ping`, `ifconfig` and `host` are from IBM's documentation where it shows them and from
  general knowledge where it does not. The interface flags of `ifconfig` are of the usual form, of no real machine.
- **PASE for i** is a world of this package that AlchemyOS4 holds inside a job; it gets no network card here. Its network is the system's.
- Checked by `tests/test_aix.rex` (49, the patch's own, this package only), `tests/test_aix_machine.rex` (26, on the switch) and five more
  lines of `tests/cage/mac.*` in a real Steel Cage.

## An AIX machine, and PASE for i

Code of this part: Claude (Fable 5.2) of the AlchemyOS4 chat, 29 December 2026, by patch (`steel_cage_machines_dev3_aix_pase.patch`, written against v0.1-dev3). `src/ShellAix.cls`.
No AIX and no IBM i were at hand: the texts come from IBM's AIX 7.3 documentation, and nothing was compared with a real machine.

    w = .ShellWorld~fromContext("AIX 7.3 with ksh.")        /* or room~linux(host, "AIX 7.3 with ksh.") on the switch */
    r = .ShellExec~new(w)~run("oslevel -s; lssrc -s sshd")
    p = .ShellWorld~fromContext("PASE on IBM i 7.5.")

- **Two systems by subclassing**: `AIX` is a `ShellSystem`, `PaseForI` is an `AIX`. A context that says AIX, PASE, IBM i or OS/400 gets them.
- **The Korn shell** is the dialect `ksh`: `/usr/bin/ksh`, and `sh` is the same. `$0` is ksh; a command that is not there is `ksh: name:  not found.`;
  `echo` reads backslash escapes; `print` (`-n`, `-r`, `-u2`) and `whence` (`-v`) are builtins; `${x,,}` is a bad substitution; there is no bash, no `shopt`, no `mapfile`.
  **The dialect is the POSIX part of the shell that was here, with these differences. It is not a full ksh88**: `|&` (a coprocess), `set -A` arrays, `typeset` options of ksh,
  `select`, `[[ ]]` beyond what bash shares, and `$(( ))` in ksh's own forms are not checked against a Korn shell. A syntax error is worded as bash words it, with the name ksh.
- **AIX**: `oslevel` (`-s`, `-r`), `uname` (`-s -n -r -v -m -p -a`; on AIX `-v` is the version and `-r` the release), `lslpp -l` and `-L`, and the System Resource
  Controller `lssrc -a`, `-s`, `-g`, `startsrc -s`, `stopsrc -s` with the message numbers of the manual. `/bin` is a link to `/usr/bin`. No systemd and no Linux package manager.
  The machine identifier, the file sets, the subsystems and the service pack are ours: of the right form, of no real machine.
- **PASE for i**: the root is the integrated file system (`/QOpenSys`, `/QSYS.LIB`, `/QIBM`, `/home`); `uname -s` says OS400; no System Resource Controller.
  `system` carries out a CL command on a real IBM i. Here it is answered by the host through the program door (the AS/400 platform does), and without a host it says that it is not modelled.
- **The program door** (`world~programs`, a `ShellProgramDoor`): on these two systems a command with a slash is a file. A text is a script, run by the shell that its first line
  names; it needs an x in its mode. A path of a command that the system has (`/usr/bin/uname`) is that command. A program for a processor (ELF, or XCOFF of AIX) is refused
  with a note, because this package has no processor: a host subclasses the door and answers `binary` (the AS/400 platform plugs in the ppc64 chip of oorexx_asm_machine).
  The other systems have no door (`.nil`), and nothing changed for them.
- Checked by `tests/test_aix.rex`, 49 checks, which needs this package only.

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
