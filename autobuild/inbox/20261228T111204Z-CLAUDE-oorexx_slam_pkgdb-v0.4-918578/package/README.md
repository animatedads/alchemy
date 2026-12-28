# oorexx_slam_pkgdb v0.4 — real package catalogues for SLAM's virtual package managers

Architecture: Tom Dyer (feed the virtual package managers the actual package
names and dependency lists, so they can check them).
Importer and catalogues: Claude (Opus 5.5), 2026-12-21, with
oorexx_slam_decision v0.5 `bin/pkg_import.rex` (v0.1); Tumbleweed added in
v0.2 with v0.11's importer (linear join; the v0.5 join was quadratic and
stalled on Tumbleweed's Aeon-release package, which lists 66,977 entries).
v0.3 adds Homebrew's catalogue for the virtual Mac, imported with
oorexx_slam_decision v0.12's importer (brew mode).
v0.4 adds integration.json and tests, so that Autobuild can publish it: Claude
(Opus 5.6), 2026-12-28. The catalogues are the ones of v0.3, byte for byte.
README written by Claude (Opus 5.5).
Data: each distribution's own public package index, fetched 2026-12-21.

Set `SLAM_PKGDB` to this folder. SLAM's virtual .Debian, .Ubuntu, .SUSE,
.Fedora and .Arch systems then resolve real dependency trees, refuse
removals that would break installed packages, and report versions from the
index.

| Catalogue | Packages | Source index |
|---|---|---|
| debian_bookworm.pkgdb | 63,440 | deb.debian.org/debian/dists/bookworm/main/binary-amd64/Packages.xz |
| ubuntu_noble.pkgdb | 6,099 | archive.ubuntu.com/ubuntu/dists/noble/main/binary-amd64/Packages.xz |
| leap156.pkgdb | 43,725 | download.opensuse.org/distribution/leap/15.6/repo/oss (primary.xml.gz; x86_64 and noarch) |
| fedora43.pkgdb | 68,586 | dl.fedoraproject.org/pub/fedora/linux/releases/43/Everything/x86_64/os (primary.xml.zst; x86_64 and noarch) |
| arch.pkgdb | 15,627 | mirrors.edge.kernel.org/archlinux core.db and extra.db (x86_64) |
| brew.pkgdb | 8,801 | formulae.brew.sh/api/formula.json (homebrew/core; read 2026-12-21; name, stable version, dependencies, aliases; no file lists) |
| tumbleweed.pkgdb | 52,968 | download.opensuse.org/tumbleweed/repo/oss (primary.xml.zst; snapshot 20261220; x86_64 and noarch) |

Format: `#pkgdb 1 DISTRO`, then one line per package, TAB-separated:
name, version, depends (comma-separated; Debian alternatives as a|b; RPM
rich dependencies kept as written), provides, summary, files (program and
/etc paths the RPM index lists).

Ubuntu covers `main` only. Tumbleweed is a rolling release: this catalogue
is the 2026-12-20 snapshot (repomd timestamp 1797734633). The compressed
primary.xml.zst matched repomd's SHA-512 and the decompressed file matched
its open checksum. Raw index SHA-256 sums: `SOURCES.sha256`.

Rebuild (decompressed index first):

```
rexx bin/pkg_import.rex deb Packages debian_bookworm.pkgdb debian-bookworm
```

```
rexx bin/pkg_import.rex rpm primary.xml leap156.pkgdb opensuse-leap-15.6
```

```
rexx bin/pkg_import.rex rpm tumbleweed_primary.xml tumbleweed.pkgdb opensuse-tumbleweed-20261220
```

```
rexx bin/pkg_import.rex brew formula.json brew.pkgdb homebrew-core-20261221
```

```
rexx bin/pkg_import.rex pacman extracted_core_db_folder arch_core.pkgdb arch-core
```
