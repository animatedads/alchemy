# oorexx_linux_genuine_configs v0.1-dev2

The configuration files of real Linux packages, as the distributions ship them, unwanted "features" included.

Architecture: Tom Dyer ("the config files must be genuine; create a script to obtain them"). Coding: Claude (Opus 5.6). This README was written by Claude (Opus 5.6), 1 January 2027.
Lane: linux-services. Used by oorexx_linux_services.

2331 files of 138 packages: Debian 12 (bookworm), Ubuntu 24.04 (noble, as released), openSUSE Leap 15.6 (as released) and Rocky Linux 9, which is Red Hat Enterprise Linux 9 built again and open to everybody, with docker-ce of Docker's own archive.

## What is in it

- `tools/fetch_configs.rex`: the script that gets them. `configs/sources.txt`: where from, and which packages.
- `configs/lock.txt`: what came: each package with version, URL and SHA-256; each file with its mode and SHA-256; the links, folders, programs and modules of each package (names only).
- `configs/files/DISTRO/PACKAGE/path`: the files, byte for byte.
- `configs/names/rocky9.txt`: the names of all packages of Rocky's archives, so that a model of dnf knows what there is not (authconfig, nss-pam-ldapd).
- `tools/record_made.rex`, `configs/made.txt`, `configs/made.lock`: what no package contains. Some files are made by install scripts (openSUSE's common-auth-pc, the accounts of the services, the SELinux file_contexts), and some things only a program can say (the ports and booleans of SELinux, what the policy lets a service read and bind, the directives of Apache). They were taken out of root folders that the package manager filled from the same archives with the signature of each package checked. They are in `configs/made/` and `configs/asked/`.

## Getting them again

    rexx tools/fetch_configs.rex
    rexx tools/fetch_configs.rex rocky9
    rexx tools/fetch_configs.rex --check
    rexx tools/record_made.rex /srv/roots/rocky9 rocky9

`--check` says what differs from the lock and changes nothing. Kit: curl, gpg, gpgv, sha256sum, xz, gzip, zstd, find, dpkg-deb, rpm2cpio, cpio, the keyrings of Debian and Ubuntu, and oorexx_logging v0.7 in REXX_PATH. The progress goes through oorexx_logging.

The chain: signature of the archive's index, SHA-256 of the package list in that index, checksum of each package in that list. A step that fails stops that distribution and its old files stay. Nothing is kept that was not verified.

fetch_configs runs no script of a package. The install scripts of Debian and Ubuntu are kept as text. record_made needs a root folder in which they did run: make one in a throw-away container only.

## Changed since v0.1-dev1

- Rocky Linux 9; several archives for one system; Ubuntu's universe (docker.io, nslcd).
- A fault of dev1 is gone: sudo.service of Debian and Ubuntu is a link to /dev/null (a masked unit) and was recorded as an empty file. Links are now read in the list of the package.
- openSUSE: util-linux, systemd, crypto-policies, and the files that its install scripts make.

## Worth knowing

- The files are data. Some hold dangerous defaults. That is why they are here; do not copy them to a server.
- Owners and groups are in made.lock for the recorded files only; the services package sets root and the few known exceptions.
- Files above 300000 bytes and files that are not configuration are left out.
- There is no root folder of Debian 12: debootstrap does not work where this was made.
- Before recording, the root must be as the installation left it. An experiment with semanage in it shows up in `asked/`.

## Licences

The files belong to their projects. The copyright file of each Debian and Ubuntu package (`usr/share/doc/PACKAGE/copyright`) and the licence files of the openSUSE and Rocky packages (`usr/share/licenses/PACKAGE`) stand beside them, as they came. The scripts and the lists are part of Alchemy.

## Test

`rexx tests/test_lock.rex`: no network; every file has the SHA-256 of its lock, none is missing, none is extra.
