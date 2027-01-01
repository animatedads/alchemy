# oorexx_linux_services v0.1-dev1

Virtual Linux servers whose services read their genuine configuration files, can be broken on purpose or by a script, and can tell who broke what.

Architecture: Tom Dyer. Coding: Claude (Opus 5.6). This README was written by Claude (Opus 5.6), 1 January 2027.
Stands on, unchanged: oorexx_steel_cage_machines v0.1-dev56 (the shell; Claude (Opus 5.5), (Fable 5.2), (Sonnet 5.6), (Opus 5.6)) and oorexx_cisco_switch v3.6.2 (Muse). Genuine files: oorexx_linux_genuine_configs v0.1-dev1.
Lane on Rasen Falcon: linux-services. Nothing here touches a real machine.

## Try it

    export ALCHEMY_REPO_ROOT=/path/to/alchemy
    rexx tools/linuxbox.rex labs/a_few_changes.lab report
    rexx tools/linuxbox.rex labs/christmas.lab
    rexx tools/linuxbox.rex list

REXX_PATH as in `run_tests.sh`. The first is the case that started this: a script of "a few changes" written for Red Hat, run on an openSUSE. The script says "Done. Your server is now secure." and ends with status 0. The report has each fault with its route.

## The route

    8. HOLE sudo.everybody: everybody may run everything as root with their own password: ALL ... (ALL) ALL
       people see:  Each account of the machine is root.
       the line:    /etc/sudoers line 92: ALL   ALL=(ALL) ALL   # WARNING! Only use this together with 'Defaults targetpw'!
       done by:     step 24, /root/a_few_changes.sh line 59: sed -i 's/^Defaults targetpw.*//' /etc/sudoers (as root)
       what it did: changed /etc/sudoers, 1 line(s) out, 1 in
       before:      the file of sudo 1.9.15p5-150600.1.2

The line that lets everybody in was shipped. The script took away the line that made it safe. The report says both.

Four kinds: BROKEN (it does not work, or will not at the next start), HOLE (it works, and it is open), INERT (somebody thinks that it was done, and nothing happened), NOTE. "shipped like this" means that the fault was there before the first step.

A service goes on with what it read when it started. A fault in its files is reported with "at the next start of ..." or "at the next boot".

## Naughty and nice

| subsystem | genuine files | naughty faults |
|---|---|---|
| pam | /etc/pam.d, nsswitch.conf | module-missing, include-missing, any-password, nsswitch |
| ldap | nslcd.conf (not on Ubuntu) | wrong-base, keyword |
| ssh | sshd_config, sshd_config.d | bad-option, locked-out, too-late |
| sudo | sudoers, sudoers.d | world-writable, dotted-name, syntax |
| apache | apache2.conf or httpd.conf, modules, sites | rewrite, unclosed, two-mpm, module-gone |
| bind | named.conf, zones | semicolon, zone, open-resolver |
| mysql | MariaDB (Debian, openSUSE), MySQL 8 (Ubuntu) | query-cache, ignored, no-group |
| docker | daemon.json, the unit, sysconfig (not on Ubuntu) | comma, hosts, open |
| apparmor | apparmor.d, what the kernel has loaded | off, selinux, torn-down |
| cron | crontab, cron.d, the tables of users | no-user, name, fetch |

A lab file says which is which (`src/LinuxLab.cls` has all its words):

    machine  northpole
    system   debian12
    nice     pam ldap mysql
    naughty  apache  as /root/new_shop.sh
    naughty  docker hosts
    file     /etc/apache2/sites-enabled/shop.conf from files/shop.conf
    etc      /home/me/copy-of-my-server
    run      update.sh as /root/update.sh
    dice     25

`file` and `etc` put your own configuration on the machine, so a script can be tried on a copy of your server before it is run on the server. `naughty` without a name takes a fault by the dice. A fault is a small shell script in `faults/`; it runs on the machine like any other, so whoever looks finds it. A new one is a new file there, with its header.

## Finding out from inside

On the machine the ordinary tools answer: systemctl, journalctl, apache2ctl configtest, a2enmod, named-checkconf, named-checkzone, sshd -t, visudo -c, crontab, aa-status, apparmor_parser, dockerd --validate (openSUSE), dpkg -V, rpm -V, sed -i, tee. Of the bench: !report, !history PATH, !steps, !login USER SERVICE PASSWORD, !boot.

## In a Steel Cage

    uses     CageMachines.cls
    uses     CageServers.cls
    server   WEB 10.0.10.60 vlan 10 port 5 openSUSE Leap 15.6. Nice pam ssh sudo apache. Naughty docker comma.

The ports of the card follow the services: when Apache does not start, the PC on the other side of the switch gets "Connection refused". Who comes in by ssh must get past sshd_config and PAM. `WEB: !report` gives the report.

## How it is built

- `ChangeLedger.cls`: the shell with a recorder. Each command of each script is a step with its file, line, user and status; each file is compared before and after; each line of a file knows the step that wrote it, also after cp, mv and sed -i.
- `LinuxServer.cls`: packages, accounts, systemd units, the register of subsystems, the baseline, the report.
- `GenuineConfigs.cls`: installs a package as its install script does.
- `SvcLogin.cls`, `SvcServers.cls`, `SvcSystem.cls`: the subsystems. PAM is run as a stack, line by line. A new subsystem subclasses `Subsystem` and ends with `.Subsystem~store(.ItsClass)`.
- `SvcTools.cls`: sed, tee, date. `ShellMore.cls`: case, [[ ]]; source, eval, break and continue are in the recorder's shell.
- `ServerMachine.cls`, `CageServers.cls`: a server on a card of the switch, and in a cage.

## How far to trust it

Measured: 49 faulty files were given to the real programs of Ubuntu 24.04 (apache2 2.4.58, bind9 9.18, openssh 9.6, cron, sudo) and to this package: the same words and the same status (`tests/test_real_words.rex`; the recording is `tests/real/answers.txt`). 32 lines with case, [[ ]], source, eval, break and continue give what bash 5.2 gives (`tests/test_shell.rex`, recording `tests/real/bash.txt`). The sed cases of `tests/test_box.rex` agree with GNU sed 4.9.

From general knowledge, not measured: the words of Docker, nslcd, libpam in the log, MariaDB, AppArmor of openSUSE and Debian, and every message as openSUSE and Debian 12 would word it where their versions differ.

Not modelled, and known:
- The order in which Apache finds several faults at once. This reports the first in reading order.
- Permissions: a redirection, tee and sed -i ask whether the user may write; cp, mv, rm and chmod do not.
- In libpam a jump may count as success; here it does not. The stacks of the three systems do not depend on it.
- SELinux itself, sssd, slapd as a server with data, containers, the web pages and queries of the services.
- A directive or setting that the model does not know is a NOTE, never an error.
- Shell words that are not modelled (trap, let, (( )), exec, arrays in [[ ]], BASH_REMATCH, ...) are said with status 126, and the script goes on.
- User names, passwords: `passwd`, `chpasswd`, `useradd` are not modelled outside a cage; an account of this model has its password from the bench.
- openSUSE: /etc/passwd, /etc/group and the zone files of named are short stand-ins; the packages that make them were not fetched.
- The package updates of the three systems: the files are those of the release (Debian: the last point release).

## Tests

`sh run_tests.sh`: 499 checks and 10 lines in a Steel Cage.
script 19, box 71, real words 49, shell 37, switch 11, faults 312 (every fault on every system it is for: found, nothing else reported, and the route names a line of the script), cage 10 lines.
