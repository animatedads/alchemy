# oorexx_linux_genuine_configs v0.1-dev1

The configuration files of real Linux packages, as the distributions ship them, unwanted "features" included.

Architecture: Tom Dyer ("the config files must be genuine; create a script to obtain them"). Coding: Claude (Opus 5.6). This README was written by Claude (Opus 5.6), 1 January 2027.
Lane: linux-services. Used by oorexx_linux_services.

## What is in it

- `tools/fetch_configs.rex`: the script that gets them.
- `configs/sources.txt`: where from, and which packages.
- `configs/lock.txt`: what came: each package with version, URL and SHA-256; each file with its mode and SHA-256; the links, folders, programs and modules of each package (names only).
- `configs/files/DISTRO/PACKAGE/path`: the files, byte for byte.

Debian 12 (bookworm), Ubuntu 24.04 (noble, as released) and openSUSE Leap 15.6 (as released; no updates).

## Getting them again

    rexx tools/fetch_configs.rex
    rexx tools/fetch_configs.rex leap156
    rexx tools/fetch_configs.rex --check

`--check` says what differs from the lock and changes nothing. Kit: curl, gpg, gpgv, sha256sum, xz, gzip, find, dpkg-deb, rpm2cpio, cpio, and the keyrings of Debian and Ubuntu.

The chain: signature of the archive's index, SHA-256 of the package list in that index, checksum of each package in that list. A step that fails stops that distribution and its old files stay. Nothing is kept that was not verified.

No script of a package is run. The install scripts of Debian and Ubuntu (`/var/lib/dpkg/info/*.postinst`) are kept as text, because they say which files an installation makes.

## Worth knowing

- The files are data. Some hold dangerous defaults. That is why they are here; do not copy them to a server.
- Owners and groups are not in the lock; the services package sets root and the few known exceptions.
- Files above 300000 bytes and files that are not configuration are left out.
- The scripts of the openSUSE packages (%post) are not fetched.

## Licences

The files belong to their projects. The copyright file of each Debian and Ubuntu package (`usr/share/doc/PACKAGE/copyright`) and the licence files of the openSUSE packages (`usr/share/licenses/PACKAGE`) stand beside them, as they came. The script and the lists are part of Alchemy.

## Test

`rexx tests/test_lock.rex`: no network; every file has the SHA-256 of the lock, none is missing, none is extra.
