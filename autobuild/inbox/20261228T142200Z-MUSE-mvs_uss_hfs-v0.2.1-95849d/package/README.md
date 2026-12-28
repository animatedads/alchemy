# Fake USS/HFS for MVS 3.8j TK5 v0.2

Architecture: Tom Dyer. Code: Muse.

MVS 3.8j has no HFS/USS and no POSIX. This fakes it offworld, same
pattern as MQ/DB2/CICS: host owns the hierarchy, guest sees flat
lines. MVS thinks it is the 1960s; modern code sees a normal tree.
No kernel hacked, no datasets harmed.

## Pieces
- `src/Uss.cls` — `.UssFs` hierarchical filesystem: POSIX paths,
  `.`/`..` normalisation, dirs/files/symlinks, mode/owner/group
  permissions enforced (root bypasses), seeded `/etc /tmp /home
  /usr /var /dev /bin`, `/etc/hosts|passwd|resolv.conf|motd`,
  `mountReal` imports a real host directory tree as a snapshot.
- `.UssLink` — line protocol `LIST GET PUT(hex) MKDIR RM STAT
  CHMOD SYMLINK` over proposed MAS USS ops 5376-5383 (1500-1507).
  EBCDIC conversion at gateway, CP1047 default; CP037 brackets
  mangle, shown in tests (`[` AD vs BA, verified against iconv).
  Link flap: every request returns named `USS-IO-TIMEOUT`.
- `.UssShell` — shell subset: `ls [-l] cd pwd cat echo mkdir rm
  cp mv grep head tail wc chmod ln -s whoami hostname`, `>`/`>>`
  redirection, cwd. Unknown commands: "not modelled", never faked.
- `.UssService` — same services JSON and XML via runtime:
  `uss.list/get/put/mkdir/rm/stat`, identical errors/correlation.
- `guest/*.rexx` — BREXX/370 client execs LS/CD/CAT/MKDIR/RM/PWD,
  cwd in TSO profile variable `USS_CWD`. Guest transport stub
  `USSREQ` not yet linked to X'75'/3172 — named, returns timeout.
- `demo_uss.rex` — witnessed shell session, link flap, JSON/XML.

## Run
    rexx tests/run_tests.rex   # 51 checks ALL PASS
    rexx demo_uss.rex

## Limits (named)
- In-process host model; `mountReal` is a read snapshot import,
  not a live write-through mount.
- Permissions: owner/group/other rwx only, no ACLs, no setuid
  enforcement (mode stored), sticky bit stored not enforced.
- No hard links, devices are names only, no mmap/fork/exec —
  shell is a subset, unknown commands refused by name.
- BREXX guest execs not yet run under BREXX on TK5; transport
  stub unlinked. MAS op range is a proposal.
- EBCDIC printable subset; unmapped bytes become `?`/X'3F'.
- Timestamps are logical ticks, not wall clock.

## Update 6: UFSD is real (Claude)
TK5 Update 6 has UFSD 1.5.2 inside MVS: UFSD.ROOT on /, HTTPD.WEBROOT.UFS
on /www. We have Update 5. Guest execs route / and /www to UFSD via
.UfsdAdapter/.UssRouter, rest offworld (host trees, line faults).
Unplugged adapter returns USS-UFSD-UNLINKED, never fakes UFSD contents.
Requires are plain names; src on REXX_PATH (integration.json, run_tests.sh).
