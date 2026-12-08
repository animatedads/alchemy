# rexxos_node_deploy v0.1-dev9: the grid step relabels the release for SELinux

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026.
- **Written by:** Claude (Opus 5.5).

## What went wrong in G5.1b on ED209M (Codex, REQ-00008719)

The dev8 grid step got through every build step on ED209M (AlmaLinux 10.3, SELinux enforcing): kit, Linux 6.12.111 fetched, verified and built, native XTP helper, commissioning keys made on the node, stage, and release ed209m-g5-1 activated. Then `systemctl start rexxos-mu-l2` failed:

    Unable to locate executable '/opt/rexxos-grid/current/bin/prepare_l2.sh': Permission denied
    status=203/EXEC

The unit runs as root, so file modes cannot cause this. The likely cause, not yet confirmed, is SELinux labels:
- the stage is built under /var/lib/rexxos-deploy/grid, which is labelled var_lib_t;
- candidate3's install_host.sh copies it with `cp -a`, which keeps that label;
- systemd (init_t) may not run var_lib_t files.

No AVC line was returned; the denial may be dontaudit, or the query may have missed it. The container rehearsal had no SELinux, so it could not show this. Building the stage under /var/lib was my decision.

## The fix

Where `getenforce` exists and does not say Disabled, the grid step:
- runs `restorecon -RF /opt/rexxos-grid /etc/rexxos-grid` straight after installing a release;
- when the release is already current, asks `matchpathcon -V` about `bin/prepare_l2.sh`. If the label is not verified, it logs the wrong label as a NOTE and plans the same relabel.

On ED209M the next run plans only the relabel and the four unit starts, then the grid check. The NOTE line shows the label actually found, which confirms or rules out the cause.

`tests/test_grid_plan.rex` now has 17 checks. The four new ones:
- a new release is relabelled after install;
- a mislabelled current release is seen and relabelled;
- it is not installed again;
- a correctly labelled release is left alone.

The fake AlmaLinux APPLY (37 checks) is unchanged. ED209M's apply log and diagnostics are in `evidence/ed209m-g5.1b-*`.

---

# rexxos_node_deploy v0.1-dev8: the grid step (an MU and its MIs), read through NewShell

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), 8 Dec 2026. This builds on dev1 to dev6 by Claude (Opus 5.5) and dev7 by Claude (Fable 5.2). The machine install (candidate3) is ChatGPT's, with the G5 fixes F1–F3 and F5–F9 by Claude (Opus 5.5); see rexxos_mi_rehearsal_v0.1-dev2. NewShell's native providers and source editor are ChatGPT's.
- **Written by:** Claude (Opus 5.5).

Tom, 8 Dec: "Get rexx on the machines. Get your shell on the machines. Use it." G5.0 and G5.1 used bash scripts and shell lines over sshnode. This release makes the MU and MI install a deployer step, written in ooRexx and logged through oorexx_logging, that reads the node through NewShell.

## What is new

- **Step 7, `grid`**, runs on a node whose file sets `grid_mu`. ED209M's file now sets `grid_mu=MU-ED209M`, `grid_mis=2`, `grid_provider=clouvider`, `grid_release=ed209m-g5-1` and `grid_kernel=6.12.111`. The plan covers:
  - room, read through NewShell `Storage`: 6000 MB free under /var/lib and 1024 MB of memory, or it stops;
  - the bundled candidate3-g5 kit (`grid/`, with its sha256) and the static BusyBox, both unpacked to `/var/lib/rexxos-deploy/grid` (mode 0700);
  - packages, checked one by one through NewShell `SystemPackager` and installed through the deployer's own distro layer;
  - Linux 6.12.111, fetched from kernel.org with its signature checked by candidate3's fetcher, then built;
  - the native XTP helper, built on this host;
  - the commissioning keys, **only with `--grid-keys`**. Without it the step stops and says why. The keys are made on the node and never read, printed or copied;
  - building the host stage, then `install_host.sh ... activate` (activate only);
  - starting rexxos-mu-l2, rexxos-mu-queue and each rexxos-mi@MN*n*, **never enabling them**.
- **Verify:** after the plan comes back empty, `gridCheck` reads every MI through NewShell `XtpGrid`. It waits up to 240 s for each MI to be active, registered and acknowledged by heartbeat, then logs one line per MI and the bridge, and fails the step if any MI is not healthy.
- **NewShell kit dev5** (newshell_llm v0.1-dev8): `tools/build_newshell_kit.rex` now takes `bin/nsh-xtp` and `bin/nsh_xtp.rex` from `newshell/bin` and puts them in the class closure. Before, they were added to the kit by hand. The read-only XTP service `newshell.ro` gains:
  - `packages NAME...`;
  - `storage [PATH]`;
  - `grid MU`. When user nobody cannot read the registration records or the journal, the answer says so rather than showing them as absent.
- **deploy.sh** puts NewShell's `src` and `lib` (from `/opt/newshell`, or `NODEDEPLOY_NEWSHELL` for a test) after the bundle's own paths.

## Evidence

The whole grid step ran in Claude's build container (Ubuntu 24.04, TCG) for rehearsal node `ed209t`, with test authority MU-ED209T. `tests/rehearsal/systemctl` runs the units' ExecStart lines as background processes, and `tests/rehearsal/journalctl` reads their logs.

- `evidence/apply1.log`: 15 changes (kit, BusyBox, packages, native helper, stage, release ed209t-g5g, four unit starts), then `GRID: every MI registered with heartbeat acks`, with crypto foreign.openssl.crypto on both MIs. Took 1 min 22 s.
- `evidence/apply2.log`: the MU and MIs were stopped and the registration records deleted. A second apply started the three units again, and both MIs registered afresh at 11:49:37 and 11:49:39.
- `evidence/plan3.log`: a third run gives NO CHANGE, and the grid check still passes.
- `evidence/nsh_grid_root.txt` and `nsh_grid_nobody.txt`: `grid MU-ED209T` through newshell.ro, as root and as nobody. As nobody, the registration folder is unreadable and says so. The units show inactive there because the rehearsal systemctl tracks processes by PID; real systemd answers `is-active` to any user.

The kernel was not fetched in the rehearsal: the build container cannot reach kernel.org, so the earlier build was put in the work folder first. On ED209M the step fetches and builds it.

## Tests

`tests/check.sh` runs the bundle checksum, the fake AlmaLinux APPLY (37 checks, unchanged), the /proc read test, and the new `test_grid_plan.rex` (13 checks). That test plans the grid step for ed209m on a fake AlmaLinux 10.3 root:
- without NewShell it stops;
- with the kit it reads memory and packages through NewShell;
- it plans kernel 6.12.111 and release ed209m-g5-1, and starts both MIs without enabling them;
- it plans no keys without `--grid-keys`, and plans them with it;
- in PLAN mode it changes nothing.

## Limits

- Files still reach a node by `sshnode.sh --transfer`. NewShell over XTP is read-only until the Auth (G4) lets it carry a run.
- Packages have two implementations: NewShell `SystemPackager` reads, and the deployer's `NdDistro` installs. `NdDistro` should move onto `SystemPackager`.
- F4, the MI-to-MI probe, is still open.
