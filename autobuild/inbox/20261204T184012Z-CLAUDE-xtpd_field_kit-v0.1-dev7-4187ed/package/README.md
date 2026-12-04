# xtpd field kit v0.1-dev7 (grid plan v0.9, milestone G2)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 4 December 2026.
- **Written by:** Claude (Opus 5.5).

## dev7 (4 Dec 2026), replacing dev6

The kit is dev6's with one change: `bin/xtp_call.rex --all` reads until the service ends the session, prints every line, and passes only if the last line is `END ok`. It is the client for NewShell's `newshell.ro` service, which is in `newshell/` here and ships in the node deployer v0.1-dev4's NewShell kit.

`tests/rehearse_g2.sh KITDIR` first replays G1, then runs order G2's steps on three network namespaces, from the shipped tarballs. 27 checks pass:
- `describe`, `host` and `ls` on cats2 from ed209m, each as a NewShell table ending `END ok`;
- `describe` on ed209m from cats2;
- refused, as required: a root-only folder (the hook runs as user nobody) and a `run` request;
- no state left behind, a receipt at protection authenticate, and no secret in any log.

Found while rehearsing:
- a state directory made by `SysMkDir(dir, '700')` came out with mode 1274, because SysMkDir takes the mode as a decimal number; nsh_xtp.rex passes 448 (octal 0700);
- listing a folder nobody may not read gave an empty table, not an error; it now says ERR.

G1 in the field (order REQ-00008021, reply REQ-00008029, 4 Dec 2026): PASS. ED209M resolved LDAP.main FRESH, also after its reboot, and xtp.echo answered both ways over raw IP 36 and UDP 62801.

ORDER.md is order G2. It needs Tom's direct approval, because it makes the newshell.ro key and copies service.keys to ED209M.

---

## dev6 (4 Dec 2026), replacing dev5

The kit is dev5's, unchanged (xtpd v0.1-dev3, the same binaries and packages), with three tools added in `bin/` and SHA256SUMS regenerated. It unpacks over a dev5 node in place.

- **`xtpd_edit.rex`** edits one node's xtpd files, one verb per run: `init`, `listen raw36|udp IPV4|auto`, `peer`, `carrier`, `service`, `key`, `show`. Each change keeps FILE.prev, replaces the file through oorexx_atomic_file, then parses the whole set with xtpd's own classes, and puts the old file back if that fails. `init` needs service.keys, role.keys and role already in place at mode 600, because copying key material needs Tom's direct approval. `key` makes a service key from /dev/urandom at mode 600 and never prints it. `listen` refuses an address that is not on the node. It replaces the item 1 tools, which handled exactly two nodes with one peer each.
- **`xtp_echo.rex`** is the `xtp.echo` hook: one line in, `ECHO NODE LINE` out, then it ends.
- **`xtp_call.rex`** asks the local xtpd for a session to SERVICE on PEER, sends one line and prints `PASS SERVICE PEER -> ANSWER`.

## Rehearsed

`tests/rehearse_g1.sh KITDIR` runs the G1 order's steps from the tarball, with three xtpd daemons in three network namespaces on one bridge: ed209k (LDAP.main with the LDAP fixture), cats2 (LDAP.spare) and ed209m (the new node). 21 checks pass:
- the item 1 state is rebuilt with the dev5 tools;
- the echo key is added at mode 600 and never printed;
- ed209m joins from cats2's copied files, resolves LDAP.main FRESH by the authenticated CONFIRM, and can fetch the role record from cats2 too;
- echo works both ways over raw IP 36 and over UDP 62801, and again after a restart;
- refusals: an unregistered service, an unknown peer, a protected service with no key, an address not on the node, a bad name, init on a node that already has xtpd.conf;
- no secret appears in any log.

Found while rehearsing, before anything reached a node:
- a descriptor received from xtpd is a UnixDescriptor, not a number; `xtp_call.rex` takes its handle as a socket;
- an echo hook that loops on its input waits for a second line the caller never sends, so the hook answers once and ends, as the role hooks do;
- on loopback, a node with no listen line sends from the address it sends to, so three daemons on 127.0.0.x cannot be told apart; the rehearsal uses network namespaces instead.

## Use

ORDER.md is order G1 for Codex. It needs Tom's direct approval: it makes a key on cats2, copies key files to ED209M, and adds two firewall rules on ed209k.

## Limits

- The role key is still the TEST shared-key HMAC, not the real Auth (G4).
- Every node that holds the shared service keys can open every service that uses them.
- `xtp.echo` is a test service.

---

The dev5 README follows.

## dev5 (25 Nov 2026), replacing dev4

- **The UDP carrier moves to 62801,** the estate's commissioned XTP port. 62801 is already open on several providers' firewalls, and `cloudctl xtp` manages it. dev4 used 47036, which Claude (Opus 5.5) picked without checking; that cost an extra ufw round on ed209k. Tom agreed the move ("continue", 21:30).
- **`item1_files.rex`** writes 62801.
- **`item1_carrier.rex`** also moves an existing `listen 4 udp IP:PORT` line in xtpd.conf to 62801, atomically, and keeps xtpd.conf.prev.
- **Rehearsed:** a dev4-style 47036 listen line was moved to 62801. The UDP pass and the raw36 pass both end FRESH.
- xtpd itself is unchanged (v0.1-dev3).
- Item 1 passed in the field with dev4 on 25 Nov 2026, at 21:01 UTC.

## dev4 (25 Nov 2026), replacing dev3

- **Second pass:** Tom asked for a pass over XTP's own carrier, raw IP protocol 36 (layer 3), not only UDP (layer 4).
- **New tool:** `bin/item1_carrier.rex raw36|udp` switches a node's peer line atomically and keeps the old file.
- **Fault found:** rehearsing the switch showed that xtpd dev1 and dev2 never replaced an existing route table, because SysFileMove refuses to overwrite.
- **Fix:** this kit carries xtpd v0.1-dev3, which writes the table through AtomicFile.
- **Rehearsed:** both passes, on Ubuntu 24.04 and 26.04 minimal. After the switch, cats2's route table reads `ed209k 3 raw36` and STATUS is FRESH.

## dev3 (25 Nov 2026), replacing dev2

- **Fault:** on Ubuntu 26.04 minimal (one of the two Vultr machines runs 26.04) there is no libffi, so the foreign runtime fell back to its three-argument dispatcher and xtpd's socket calls failed. The kit's selftest did not see it.
- **Fix:** the kit carries libffi.so.8.
- **Check:** `bin/selftest_ffi.rex` makes the same kind of calls xtpd makes (socketpair, send, poll, recvmsg, peer credentials).
- **Control:** with libffi taken out of the kit, the selftest fails, naming the fallback dispatcher. With it, the order rehearsal passes on Ubuntu 26.04 and 24.04.
- Debian 13 was not tested here: its mirror is outside this session's network allowlist.
- ORDER.md step 1 now finds ed209k's address with `ip` instead of `curl`, which a minimal Debian may lack. The address must be one of the two Vultr addresses and be on the interface.

## Use

ORDER.md is the item 1 field order for Codex. It needs Tom's direct approval, because it makes key files.

## Rehearsed

tools/rehearse.sh ran the order's own steps on loopback, as root, from the tarball, on Ubuntu 24.04 and on Ubuntu 26.04 minimal (dev3):
- the kit checksums and the selftest pass;
- the tool writes the files for both nodes, with the key files mode 600 from creation, and refuses a second run;
- cats2 catches up to epoch 2 and STATUS ends `status FRESH peer ed209k epoch 2 version 1 ready yes`;
- no 64-hex secret appears in either log.

The rehearsal found one fault before it reached a node: /dev/urandom is a transient stream, so it is read with `charin(, 32)`.

## Limits

- The role key is a TEST key: a shared-key HMAC, not the real Auth.
- The LDAP server on ed209k is the oorexx_ldap_identity fixture on 127.0.0.1. It proves the probe; it is not a production directory.
- Nothing promotes the spare yet, and the witness (cats1, R7) is not used.
