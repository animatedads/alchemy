# RexxOS MI rehearsal v0.1-dev2: machine-install candidate3, one MU and two MIs, locally, direct and installed

- **Architecture:** Tom Dyer.
- **Coding:** the MU and MI software is ChatGPT's (ed209_rexxos_machine_install candidates 1 to 3). The rehearsal scripts, fixes F1-F3 and F5-F9 and this package: Claude (Opus 5.5), 7 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## What was run

`ed209_rexxos_machine_install_candidate3.zip` (SHA-256 5836a7c6c299f45f..., from Tom's Downloads), unchanged except the patches below, on an Ubuntu 24.04 build container with QEMU 8.2.2 (TCG, no KVM):

1. Native XTP helper rebuilt with candidate3's `rebuild_native_xtp.sh`: framing self-test PASS.
2. Kernel: Ubuntu linux-source 6.8.0, configured and built by candidate3's `kernel/build-kernel.sh` (tinyconfig plus its list): 1.3 MB, 2 min 45 s.
3. A **test** authority from candidate3's own `generate_grid_commissioning.sh`: MU-ED209T with MN1-ED209T and MN2-ED209T. Its keys were made in the container for this rehearsal and never left it. No estate key was used or seen.
4. Images from candidate3's `build_host.sh` with the guest BusyBox from Ubuntu's busybox-static: two 32 MB images.
5. `rehearse_mi.sh`: network namespace `mu`; candidate3's `prepare_l2.sh` (bridge rexxos-xtp0 and TAPs), `grid_mu_xtp_server.sh` (MU queue server with the peer-TAP map) and `run_mi_foreground.sh` (QEMU), with packet captures on the bridge and the TAP.

## Result

Both MIs boot, REGISTER with the MU over Layer-2 XTP, and receive HEARTBEAT-ACKs every cycle for the 200-second run. The MU writes a full registration record for each (state REGISTERED, the MI's MAC as observed source). Evidence in `evidence/` (no key appears in it: checked against the test keys).

That is the point at which ed209f stopped: there, MN1 and MN2 booted but registration timed out because the MU sent replies on the bridge, not the TAP.

## dev2: the installed path (install_host.sh and the systemd units)

`rehearse_units.sh` runs the commands the systemd units run (`prepare_l2.sh`, `run_mu_foreground.sh queue`, `run_mi_foreground.sh MN1/MN2`) with the environment from `/etc/rexxos-grid/host.env`, after `install_host.sh ... activate`. That path needed four more fixes, F6 to F9 (FINDINGS.txt). With them, both MIs registered and got 5 HEARTBEAT-ACKs each in 180 s, with crypto_provider=foreign.openssl.crypto; each MU request took 0.15 to 0.3 s. Evidence in `evidence/units/`.

The patches in `patches/` are one per file, each against pristine candidate3; applied together they give exactly the G5.1 kit tree (`rexxos-machine-install-candidate3-g5.tar.gz`, sha256 05ec14ac3c63b6ab3a0809055d562d3bf1a81e38fc40c323992201c862e777c2, in deploy/g5 on Tom's PC), less its CHANGES-G5.md and regenerated MANIFEST.sha256.

## dev1: three fixes needed for the direct run (patches/ against candidate3)

See FINDINGS.txt. In short:
- **F1** `guest/init-grid.c`: does not compile with `-Werror` on Ubuntu's gcc. ed209h runs Ubuntu, so H's image build would stop here.
- **F2** `host/qf-xtp-handler.rex`: the MU decoded the registration before creating the queue manager that registers its type, so every REGISTER failed `ENVELOPE_DECODE_FAILED`.
- **F3** `host/qf-xtp-handler.rex`: the registration record was kept in `RESULT`, which `out~open` resets to `READY:`; every MU record held only `"READY:"`.

Also found: **F5**, a flaky BusyBox check (SIGPIPE under pipefail) that fails image builds at random (fixed in dev2); and **F4, open**: the direct MI-to-MI probe fails in the receiving MI's handler.

## Limits

- QEMU TCG in a container, not KVM on a real MU; one MU; local Layer 2 only. No MU-to-MU XTP.
- F4 is not solved. G5's first exit (a job reaching an MI through its MU) does not depend on it.
- ed209f's FAST ChaCha20 failure was not reproduced here; F8 is the likely cause (see FINDINGS.txt).
- The candidate3 source and images are not in this package: the images carry keys, and the source is ChatGPT's archive in Tom's Downloads. The patches apply to it (checked with `patch --dry-run`).
