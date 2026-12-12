# Dev8: crash-safe dispatch fencing boundary and estate emulator workload

## Correctness fixes proved on the supplied interpreter

* The `scoped_publication.rex` replay assertion used `result` as if it were an
  ordinary persistent variable. In ooRexx, `RESULT` is updated by unassigned
  messages and calls. It now uses `savedReceipt`. This was a real failing test
  on 5.3.0 r13938 (exit 15) and is now qualified.
* `SocialDispatchGuard` already required a `dispatching` outbox checkpoint,
  publication authority, scoped offer and provider policy. A checkpoint can be
  observed concurrently by two different MI processes; the in-process
  `consumed` Directory did not give an estate-wide reservation.
* New `SocialDispatchFence` **requires an authoritative atomic, durable claim**
  after observing the checkpoint and before invoking `adapter~dispatch`.
  The fifth `SocialDispatchGuard~new(authority,resolver,policy,journal,fence)`
  argument names that provider. The omitted/default provider
  `SocialDenyDispatchFence` deliberately rejects every dispatch.
* `SocialTestDispatchFence` is NOT durable or authoritative. Its shared
  directory is only a deterministic unit-test fixture. The test proves that
  competing guards with the same injected reservation refuse a duplicate,
  and that the default guard refuses even with a good checkpoint.

## Estate implementation contract — required before real platform effects

A production `SocialDispatchFence` must use the estate's **existing** storage,
Queue Fabric/Time, MI/MU lease and zonal Security Manager facilities, not a new
network, storage or authentication implementation. It must atomically claim a
request ID + full publication fingerprint against the current lease epoch and
lawful zone; persist the claim before reply; and never issue a second claim on
UNCERTAIN, failed, stale, minority-partition or rehomed ownership states. The
fence's `reserve(request, checkpoint)` returns `.true` only on that proof.
The interface is provider-neutral; it does not pretend to know the estate's
latest Storage/MI method names, and so an authoritative backend is still to be
integrated and qualified. No production connector has been enabled.

## Estate emulator scenario

`estate/SocialEstateService.cls` is a standalone `SERVICE` fixture implementing
`init`, `state` getter/setter, `effects(request)` and `handle(request,world)`, as
required by **rexxos_grid_emulator_v0.1-dev17**. It marks simulated `publish`
as `EXTERNAL` and uses the emulator's `world~send` to represent an irreversible
outside-world action. It **cannot** connect to Steam, Discord, YouTube or others.
It refuses paid placement and unsupported operations. There is no vendored
emulator source or independent simulation of MI/MU behaviour.

`estate/social_grid.scn` declares UK/US MUs, UK-resident `SOCIAL` service,
100 ordered requests, a site bulldozer immediately after r35's external effect,
an MI kill after r65's journal commit, and a US client denial probe. It requires
an UNCERTAIN answer rather than replay for r35; recovery from the committed
r65 result; lawful UK-only processing; zero double external effects; and no
split-brain/error signs.

To run on the estate checkout:

```sh
export REPO_ROOT=/path/to/alchemy
export SOCIAL_EMULATOR_REQUIRED=1
bash tests/estate_emulator.sh
```

The script uses the published emulator's own `bin/grid-emulator`, including its
package requirements and Foreign Runtime setup. The Autobuilder test declares
`REPO_ROOT=${REPO_ROOT}` and requires the emulator; a missing pinned emulator
must fail that acceptance test, not quietly claim an emulator PASS.
Local `tests/estate_service_unit.rex` checks the fixture contract, but is **not**
a substitute for the full emulator run. Emulator acceptance is pending the
host that has `rexxos_grid_emulator_v0.1-dev17` and its pinned closure.

## Remaining controls

* Full production durable reservation + journal backend against zoning, lease
  epoch and cross-MU partition/failover is NOT yet implemented.
* Raw adapter objects must not be exposed to untrusted application code.
* LDAP account identity, Secret Broker, Security Manager, own HTTPS/API Client,
  CMS claim truth, Dynamic Story approvals, and provider authenticity still
  need real service integration and tests.
* Ad spending remains outside this library. No network or paid action happens.
