# xtpd field kit v0.1-dev10: xtpd v0.1-dev4

- **Architecture:** Tom Dyer. **Coding and writing of this step:** Claude (Opus 5.6), 26 December 2026, on dev9 (Claude (Fable 5.2), Claude (Opus 5.5)).
- dev9's files with xtpd v0.1-dev4 added and used (level 2 on an MI's own wire; much data both ways no longer stands still; SIGTERM ends it with sessions open). xtpd v0.1-dev3 stays in the kit: hook lines of a node may name its `libexec`.
- `xtpd_edit.rex carrier` leaves level 2 peers as they are.
- The folder keeps the name `xtpd-0.1-dev3` and unpacks in place. **xtpd.service must name `pkg/oorexx_xtpd_v0.1-dev4/bin/xtpd.rex`** (the kit's `systemd/xtpd.service` does).
- `sh tools/make_kit.sh PACKAGES` makes the archive again, byte for byte.
- `tests/rehearse_g4.sh` was not run again for dev10.

# Earlier: xtpd field kit v0.1-dev9 (grid plan v0.12, milestone G4: the Auth)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), 7 December 2026, on the kit built by Claude (Opus 5.5) (dev1 to dev8). xtpd_bootstrap inside is ChatGPT's.
- **Written by:** Claude (Fable 5.2).

## dev9 (7 Dec 2026), replacing dev8

The kit is dev8's, unchanged (xtpd v0.1-dev3, the same binaries and packages), with seven files added in `bin/` and SHA256SUMS regenerated. It unpacks over a dev6, dev7 or dev8 node in place.

sha256 `c399a6eec383c14c997c140ba9731dd59b7826f668b30d7246e9aa3bb4eeb7ee`  xtpd-field-kit-0.1-dev9.tar.gz

| New file | What it is |
|---|---|
| `AuthCore.cls` | the signed envelope, helpers, the log |
| `auth_sign.rex` | the signer: the only program that reads the Auth's private key |
| `auth_admin.rex` | sets up a signer or a receiving node; lock and unlock |
| `nsh_run.rex` | xtpd's hook for the new service `newshell.run`: checks a signed request, runs its script as the delegate |
| `nsh_remote.rex` | the client: grant, run, release. It holds no key |
| `role_reseal.rex` | seals the next epoch of the LDAP role record with a new seed list (order G4R) |
| `g4_hello.rex` | the script order G4 sends |

**Read `docs/AUTH.md`** for the design, the envelope, what a receiver checks, and the limits.

G4's exit test, from grid plan v0.11: one signed command that executes runs on another node; the same command unsigned is refused; locking the Auth stops both.

### How it is used

On the signer (ED209M), as root, once:

    auth_admin.rex setup-signer ed209m
    auth_admin.rex init grid          (makes the key: needs Tom's direct approval)
    auth_admin.rex start

On each receiver (cats2, ed209k), as root, once:

    auth_admin.rex setup-host
    auth_admin.rex trust grid KEYID PUBLICKEY
    auth_admin.rex delegate grid rexxos-run
    xtpd_edit.rex service newshell.run management encrypt KIT/bin/kit-rexx KIT/bin/nsh_run.rex NODE

Then, on the signer:

    nsh_remote.rex grant 12 1800
    nsh_remote.rex run cats2 script.rex
    nsh_remote.rex release
    auth_admin.rex lock

### Decisions made in this build

- **The signer is on ED209M** (rule R9), behind a systemd socket that starts one signer process per connection as the locked account `rexxos-auth`.
- **ED209M does not register `newshell.run`.** The node that holds the Auth's key takes no remote scripts.
- **ed209k stays thin: the field kit only.** No node deployer and no NewShell there. The deployer's ooRexx step would have replaced ed209k's own `/usr/local/bin/rexx` and put another ooRexx on its library path, and ed209k has 458 MB of memory. Scripts on ed209k run with the kit's own ooRexx. This changes plan v0.11's "ed209k as a full node"; it takes effect with Tom's yes to order G4. Node deployer dev7 now refuses to run its ooRexx step on such a node.
- **The Auth is left locked after the exit test.** Unlocking is one command on ED209M.
- **The expiry is measured when a request arrives**, because checking a signature takes about 4 s here and longer on a small node.

### Tests

- `tests/rehearse_g4.sh KIT` (root, three network namespaces, from the shipped tarball): **65 checks PASS**. It replays G1, G2 and G3, then: signer set-up and key; the socket reachable only by its group; trust and delegate refusals; a signed script run as `rexxos-run` on cats2 and on ed209k; UNSIGNED, REPLAY, WRONG_TARGET, HASH_MISMATCH, BAD_SIGNATURE, NO_DELEGATE, EXPIRED; rc 3 reported; a 30 KB script; NewShell's FileSystem class used by a signed script; the grant as a count and as a time window; HELD and release; lock stops signed and unsigned; unlock; logs without script text; the private key found nowhere but its file; the role re-seal to epoch 3 and both followers catching up with no restart.
- `tests/test_socket_activation.sh KIT` (root): the signer behind `systemd-socket-activate --accept --inetd`, as `rexxos-auth` with a bare environment: **5 checks PASS**.
- `tests/check_kit.sh` (no root; autobuild runs it): checksums, the kit's selftest, and `tests/test_signer.rex`, **16 checks PASS**.

Not tested here, because this build host cannot: the two systemd unit files under a real systemd, and SELinux enforcing on ED209M. Order G4 tests the socket locally (G4.3) before anything uses it, and says what to send back if it fails.

### Found while building

- ooRexx's default NUMERIC DIGITS 9 rounds epoch seconds. Every file here ends with `::options digits 20`.
- `.DateTime~fromUnixTime` does not exist; it is `fromTicks`.
- A grant made while the client failed was unreachable, because the client had lost its id. `auth_admin.rex revoke-grant` ends it.
- The receiver took its clock reading after the signature check, so a slow node could have refused a fresh request as EXPIRED. It now reads the clock when the request arrives.

ORDER_G4.md is order G4. ORDER_G4R.md is the role re-seal, to be sent after G4 passes. Both need Tom's direct approval.

---

## Earlier: dev8 (5 Dec 2026) added `bin/grid_watch.rex`, the grid watcher of G3 (see rexxos_node_deploy v0.1-dev6).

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

Order G2 (ORDER.md in the dev7 package) needed Tom's direct approval, because it makes the newshell.ro key and copies service.keys to ED209M.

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
