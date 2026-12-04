# rexxos_node_deploy v0.1-dev5: the node deployer

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 26 Nov - 4 Dec 2026. Logging is oorexx_logging v0.7 (LoggingCore, MethodInterposition). The NewShell kit inside contains NewShell native providers and source editor dev1-dev8 by ChatGPT. ooRexx 5.3.0 is the ooRexx project's.
- **Written by:** Claude (Opus 5.5).

One bundle that turns a stock Linux host into a grid node. It was made for ED209M's "nuke and redeploy" recovery, and it runs on any machine. `deploy.sh` (POSIX sh) finds or builds ooRexx, then `deploy.rex` runs six steps. Each step plans, applies, then verifies that a fresh plan is empty:

1. network
2. harden
3. oorexx
4. newshell
5. qemu
6. ssh (only with `--ssh`)

Distribution families: rhel, debian, suse, arch, alpine. Firewalls: firewalld, ufw, nftables. The nftables backend has a dead-man rollback timer, which `--confirm` cancels from a fresh login.

Usage: `sh deploy.sh NODE [--apply] [--only=STEP,...] [--root=DIR] [--confirm] [--ssh]`. Without `--apply` it only plans. The node's settings are in etc/nodes/NODE.conf, and the grid's in etc/grid.conf.

## Field record

- **ED209M (AlmaLinux 10.3):** order K (1 Dec 2026, dev2) applied all five steps; a re-apply changed nothing. Order G1 (4 Dec, dev3) re-applied the network step.
- **cats2 (Ubuntu 22.04):** order G2 runs only `--only=oorexx,newshell`.

## dev5 (4 Dec 2026, G2 re-run)

- NewShell kit dev3. Order G2 (REQ-00008043) failed on ED209M because `nsh-xtp` asked setpriv for group `nogroup`, which AlmaLinux does not have, and the hook ended silently. The hook now uses nobody's own group (`id -g nobody`). If it cannot drop privileges, it answers `ERR` on the session instead of running as root.
- The `host` request reports `runAs`, so a caller can see who the service runs as.
- The rehearsal could not catch the missing group, because it runs on Ubuntu.

## dev4 (4 Dec 2026, grid plan v0.9 G2)

- The NewShell kit is dev2. It adds `bin/nsh-xtp` and `bin/nsh_xtp.rex`, the `newshell.ro` XTP service: `describe`, `host`, and `ls PATH`. The service runs as user nobody and is read-only; requests that run code wait for the Auth (G4).
- New node file `etc/nodes/ed209l.conf` for cats2.

## dev3 (4 Dec 2026, G1)

- Every grid peer may use UDP 62801, the backup carrier. L3 peers also use IP protocol 36.

## Tests

`tests/check.sh` checks the bundle's checksum, unpacks it, and runs the deployer's own test: a full APPLY on a fake AlmaLinux 10.3 root, run twice, with 20 checks. One check fails on dev2's firewall rule and passes on dev3's.

## Limits

- No key material is ever created or copied by the deployer. That needs Tom's direct approval.
- The ssh step needs Tom's yes and public keys in `keys/`.
