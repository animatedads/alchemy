# oorexx_linux_services v0.1-dev2

Virtual Linux servers whose services read their genuine configuration files, can be broken on purpose or by a script, and can tell who broke what.

Architecture: Tom Dyer. Coding: Claude (Opus 5.6). This README was written by Claude (Opus 5.6), 1 January 2027.
Stands on, unchanged: oorexx_steel_cage_machines v0.1-dev58 (the shell; Claude (Opus 5.5), (Fable 5.2), (Sonnet 5.6), (Opus 5.6)) and oorexx_cisco_switch v3.6.2 (Muse). Genuine files: oorexx_linux_genuine_configs v0.1-dev2.
Lane on Rasen Falcon: linux-services. Nothing here touches a real machine.

## Try it

    export ALCHEMY_REPO_ROOT=/path/to/alchemy
    rexx tools/linuxbox.rex labs/a_few_changes.lab report
    rexx tools/linuxbox.rex labs/a_few_changes_rocky.lab report
    rexx tools/linuxbox.rex labs/christmas.lab
    rexx tools/linuxbox.rex list

REXX_PATH as in `run_tests.sh`. The first is the case that started this: a script of "a few changes" written for Red Hat, run on an openSUSE. The script says "Done. Your server is now secure." and ends with status 0. The report has each fault with its route.

The second runs the same script on a Rocky Linux 9, the family it was written for:

| | openSUSE Leap 15.6 | Rocky Linux 9 |
|---|---|---|
| tom, a local account, logs on | no | yes |
| sudo with the right password | no | yes |
| accounts of the LDAP directory | no | no |
| Docker | does not start | does not start |
| Apache | does not start again | runs, on port 8080 and no longer on 80 |
| lock-down | AppArmor is gone at the next boot | SELinux enforces as before |
| commands that did nothing | setenforce, semanage, yum, authconfig | authconfig, the yum install, the AppArmor and nslcd lines |

It works nowhere: authconfig went away with Red Hat 8, and nss-pam-ldapd is not in the archives of 9.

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
| pam | /etc/pam.d, nsswitch.conf, authselect, pam-config | module-missing, include-missing, debian-include, any-password, nsswitch, by-hand, copy-not-link |
| ldap | nslcd.conf; on Rocky sssd.conf | wrong-base, keyword, sssd-mode, sssd-typo, sssd-domain |
| ssh | sshd_config, sshd_config.d | bad-option, locked-out, too-late |
| sudo | sudoers, sudoers.d | world-writable, dotted-name, syntax |
| apache | apache2.conf or httpd.conf, modules, sites | rewrite, unclosed, two-mpm, two-mpm-red, module-gone, debian-habits |
| bind | named.conf, zones | semicolon, zone, open-resolver |
| mysql | MariaDB (Debian, openSUSE, Rocky), MySQL 8 (Ubuntu) | query-cache, ignored, no-group |
| docker | daemon.json, the unit, sysconfig | comma, hosts, open |
| apparmor | apparmor.d, what the kernel has loaded (not on Rocky) | off, selinux, torn-down |
| selinux | /etc/selinux, labels, ports, booleans (Rocky only) | permissive, disabled, no-policy, port, ssh-port, moved, content, rule-only, proxy |
| cron | crontab, cron.d, the tables of users | no-user, name, fetch |

Systems: debian12, ubuntu2404, leap156, rocky9.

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

On the machine the ordinary tools answer: systemctl, journalctl, apache2ctl configtest, a2enmod, named-checkconf, named-checkzone, sshd -t, visudo -c, crontab, aa-status, apparmor_parser, getenforce, sestatus, semanage, restorecon, matchpathcon, ls -Z, getsebool, authselect, sssctl config-check, pam-config --ldap, dnf install, dockerd --validate, dpkg -V, rpm -V, sed -i, tee. Of the bench: !report, !history PATH, !steps, !login USER SERVICE PASSWORD, !boot.

## In a Steel Cage

    uses     CageMachines.cls
    uses     CageServers.cls
    server   WEB 10.0.10.60 vlan 10 port 5 openSUSE Leap 15.6. Nice pam ssh sudo apache. Naughty docker comma.

The ports of the card follow the services: when Apache does not start, the PC on the other side of the switch gets "Connection refused". Who comes in by ssh must get past sshd_config and PAM. `WEB: !report` gives the report.

## SELinux

Nothing in it is a rule of thumb. The label of a path comes from the file_contexts of Rocky's own policy. Which service may read which label and bind which port was asked of the compiled policy. So these come out as they do on a real machine:

- A file written in /root and moved to /etc/httpd/conf.d keeps the label of /root, and Apache does not start. `cp` would have been right.
- Pages in /data/web: the rights are right, and everybody gets 403.
- `semanage fcontext` without `restorecon` changes nothing.
- `setenforce 0` makes all of it "work", until the next boot.

The report names the cure, and `tests/test_selinux.rex` carries each cure out and looks whether the fault is gone.

## How it is built

- `ChangeLedger.cls`: the shell with a recorder. Each command of each script is a step with its file, line, user and status; each file is compared before and after; each line of a file knows the step that wrote it, also after cp, mv and sed -i.
- `LinuxServer.cls`: packages, accounts, systemd units, the register of subsystems, the baseline, the report.
- `GenuineConfigs.cls`: installs a package as its install script does.
- `SvcLogin.cls`, `SvcServers.cls`, `SvcSystem.cls`, `SvcSelinux.cls`, `Authselect.cls`: the subsystems. PAM is run as a stack, line by line. A new subsystem subclasses `Subsystem` and ends with `.Subsystem~store(.ItsClass)`.
- `SvcTools.cls`: sed, tee, date, and cp, mv, rm, mkdir, touch, ln, chmod, chown, chgrp, cat, grep, head, tail, wc with the question who may. `ShellMore.cls`: case, [[ ]]; source, eval, break and continue are in the recorder's shell.
- `ServerMachine.cls`, `CageServers.cls`: a server on a card of the switch, and in a cage.

## How far to trust it

Measured against the real programs, 1 January 2027. The recordings are in `tests/real`, with the scripts that made them.

| what | real program | cases |
|---|---|---|
| faulty files for Apache, BIND, sshd, cron, sudo, Docker: words and status | Ubuntu 24.04, Rocky Linux 9, openSUSE Leap 15.6 | 169 |
| PAM stacks with jumps, substack and include, made at random | libpam 1.5.3 | 400 |
| labels of paths | matchpathcon, selinux-policy-targeted of Rocky 9 | 1240 |
| what authselect and pam-config --ldap write, byte for byte | authselect 1.2.7, pam-config 1.1 | 17 |
| what an ordinary user may do to files | coreutils 9.4, grep, sed | 38 |
| case, [[ ]], source, eval, break | bash 5.2 | 32 |

Seen on the real program and written down by hand: semanage, sssd and sssctl of Rocky.

From general knowledge, not measured:
- Every word of a real Debian 12. Its versions are close to Ubuntu's; no root folder of it could be made.
- What a service writes when SELinux refuses it. There was no kernel with SELinux. Who is refused comes from the policy; the words do not.
- The words of nslcd, MariaDB, AppArmor and systemd, and of libpam in the log.

Not modelled, and known:
- The order in which Apache finds several faults at once. This reports the first in reading order.
- systemd's own units, firewalld, slapd as a server with data, containers, the web pages and queries of the services.
- sssd: only the sections [sssd] and [domain/...] with the settings of LDAP. Its cache is not there.
- SELinux: modules of your own, users and roles, and the transition rules for new files beyond home folders and /tmp.
- A setting of BIND, MariaDB or sshd that the model does not know is a NOTE, never an error. Apache's words are all known, unless a module of somebody else is loaded.
- The folders above a file: who may not enter /root is not asked.
- Shell words that are not modelled (trap, let, (( )), exec, arrays in [[ ]], BASH_REMATCH, ...) are said with status 126, and the script goes on.
- User names, passwords: `passwd`, `chpasswd`, `useradd` are not modelled outside a cage; an account of this model has its password from the bench.
- The package updates of Debian, Ubuntu and openSUSE: the files are those of the release. Rocky's are of the day they were fetched.

## Corrected since v0.1-dev1

- openSUSE: common-auth and its sisters are links to common-auth-pc. dev1 had them as files.
- PAM: a jump and `substack` now count as in libpam.
- Apache: a word that no Apache knows is an error, no longer a note. The MPM decides which words there are.
- The route follows a link to the file that was written.
- New: a site that is no longer on its port, accounts of the directory that are no longer asked, files that nobody reads.

## Tests

`sh run_tests.sh`, about five minutes: script 38, box 78, real words 169, shell 37, switch 15, faults 472 (every fault on every system it is for: found, nothing else reported, and the route names a line of the script), authselect 18, rights 38, selinux 51; 400 PAM stacks, 1240 labels, and 15 lines in a Steel Cage (v0.1-dev10).
