# ooRexx Social Media Library v0.1-dev8

Provider-neutral social publishing and community/review semantics for CMS Brand
Builder and Dynamic Story: Steam, Discord, YouTube, X, Meta, Reddit, messaging,
email groups, marketplaces, Google business reviews and AI discovery channels.
The presence of a surface name does **not** imply a live provider API.

## Dev8 delivered

* Corrected the ooRexx `RESULT` test-variable collision found on r13938.
* Added `SocialDispatchFence` SPI with default-deny implementation; guarded
  adapters now require an authoritative dispatch reservation in addition to
  exact publication, account, surface, operation, policy and outbox checks.
* Added `SocialTestDispatchFence` (test only) and competing-MI reservation tests.
* Added a real `rexxos_grid_emulator_v0.1-dev17` **SERVICE scenario** and
  standalone resident-service fixture, exercising an irreversible simulated
  social publication, UK residency, site loss, journal replay and ownership.
* Added source and test manifests for the Autobuilder, without vendoring
  estate dependencies or hardcoding credentials.

See `docs/DEV8_ESTATE_DISPATCH.md` for the method contract, the available tests,
what the emulator proves, and what remains unqualified.

## Running the tests

With ooRexx 5.3.0 r13938 installed:

```sh
bash tests/run_all.sh
```

With a published estate checkout and the emulator's complete dependency closure:

```sh
export REPO_ROOT=/path/to/alchemy
export SOCIAL_EMULATOR_REQUIRED=1
bash tests/estate_emulator.sh
```

The unit suite uses real ooRexx. A missing estate emulator is marked NOT RUN
locally, and is a hard failure when `SOCIAL_EMULATOR_REQUIRED=1` (Autobuilder).

## Production authority

The library still has **no live vendor API**, external publishing credentials,
LDAP identity binding, verified HTTPS transport, actual advertising execution,
or production durable outbox/fencing backend. Do not mistake the in-process test
fence or simulated Grid `world~send` event for these capabilities.

Architecture: Tom Dyer. Development: ChatGPT.
