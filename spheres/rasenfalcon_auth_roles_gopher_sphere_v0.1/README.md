# Rasen Falcon auth/roles Gopher sphere v0.1

Architecture: Tom Dyer. Implementation: CHATGPT.
Start with application-api and zonal-controls; qualification documents the
current release and operational boundaries. No new permission authority is
implemented by this sphere. Actual source provenance is pinned and verified
by tests/check_sphere.py against the accepted estate repository. In
particular, StorageZoning source belongs to the exact Memory candidate8
dependency; use the shared live book, not a per-application imitation.

An executable cross-fabric regression adapts candidate8's existing
reservation test to the dev6 configuration and fixture evidence contract.
It imports the actual published MemorySecuredReservation, MemoryZonedFabric
and MemoryZoneTestAuthority source; does not fork production Memory code.
See qualification/MEMORY_RESERVATION.txt (local 27 assertions, provider
proof). The sphere Autobuild independently reruns the cross-test from
accepted estate sources. No production attestation or deployment is claimed.
