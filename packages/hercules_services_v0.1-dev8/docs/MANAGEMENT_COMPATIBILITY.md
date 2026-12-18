# Hercules Management Compatibility Layer — dev3

API: `hercules.management/0.1`

This package adds a management personality inspired by the *shape* of modern
IBM HMC/PR-SM and z/OSMF management interfaces while remaining truthful about
what is actually underneath: Hercules instances and MVS 3.8J/TK5 guests.

It is not an IBM HMC, PR/SM or z/OSMF implementation and does not copy IBM UI.
It provides compatible architectural concepts that can later be bound to
published interfaces where appropriate.

## Host/emulator side

```
CPC projection
  -> host machine (ED209C / ED209I)
      -> managed partition
          -> HerculesInstance (ED209Z / ED209ZZ)
              -> default profile
              -> state/storage/removable media
              -> activate/deactivate/load
```

The projection delegates all mutation to Hercules Services, therefore existing
authorities remain authoritative:

- `hercules.observe`
- `hercules.control`
- `hercules.guest.lifecycle`
- `hercules.device.manage`
- `hercules.raw-command` (not used by the compatibility layer)
- `hercules.host-escape` (not used by the compatibility layer)

No compatibility method emits native Hercules command text.

## Guest side

`MvsZosmfCompatibilitySystem` is a management facade over a supplied
`MvsServiceDirectory`.  MVS Alchemy remains authoritative for the services.
The initial service vocabulary deliberately includes:

- QUEUE
- DB2P
- SMTP
- IMAP
- PATH / Storage Fabric

The facade reports service status/capabilities but does not implement their
semantics itself.

## Logging

`oorexx_logging_v0.7` is mandatory.  Management operations emit structured
Directory payloads through `LogService`; the bundled test uses
`LogMemoryTarget`.  Production can add Queue Fabric / NoSQL targets without
changing management semantics.

Payload correlation fields include:

- `run_id`
- `transaction_id`
- `instance_id`
- `operation`
- `phase`
- `result`
- structured `details`

Mutations emit at least REQUEST and RESULT. Registrations emit COMMIT.

## Current qualification boundary

The source/test package is built from Hercules Services dev2.  In this build
environment no ooRexx executable is present, therefore the new ooRexx test is
`NOT_RUN` here.  It is intended for ED209C's ooRexx 5.3.0 r13196 runtime.
No live Hercules, HMC-compatible network API, z/OSMF-compatible network API, or
MVS guest operation is claimed by this package.
