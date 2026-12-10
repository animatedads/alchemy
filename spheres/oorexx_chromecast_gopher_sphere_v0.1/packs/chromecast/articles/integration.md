# Chromecast integration and qualification

## Existing authority
- `packages/oorexx_chromecast/src/CastV2.cls`: CASTV2 message and 32-bit length framing.
- `packages/oorexx_chromecast/src/CastDiscovery.cls`: DNS-SD PTR/SRV/TXT/A/AAAA decoding.
- `packages/oorexx_chromecast/src/Chromecast.cls`: endpoint-neutral controllers and device objects.
- `packages/oorexx_chromecast/src/CastDiscoveryCollector.cls`: accumulates separate DNS-SD responses within one acquisition window. No TTL ageing across windows claimed.
- `packages/oorexx_chromecast/src/CastLiveProbe.cls`: sender-side virtual CONNECT, PING and GET_STATUS; CONNECT_SENT is not acceptance.
- `packages/oorexx_socket_provider/CURRENT_PROVIDER_COMPATIBILITY.md`: current common provider dev16; directory source dev14 is historical.

## Required integration boundary
Acquire UDP multicast endpoint/membership via SocketSelector and RFC3678 backend, with explicit join/leave; the historical plain RxSockUdpBinding does not implement multicast join. Acquire the port-8009 TLS stream via SocketSelector with a resolved security profile and estate TLS provider. Do not weaken certificate/authentication policy in Chromecast. The physical peer's response must be recorded separately from successful message transmission.

## Tests
The Git test entrypoint is `packages/oorexx_chromecast/tests/environment_test.sh`. Existing tests: `test_castv2_codec.rex`, `test_mdns_codec.rex`, `test_device_objects.rex`. Additive tests: `test_cast_live_probe.rex`, `test_discovery_collector.rex`. Request native r13196 qualification; commits and fake-endpoint tests alone are NOT live device evidence.

## Open
Physical multicast join/listen/send, secure TLS:8009 connection, heartbeat PONG and RECEIVER_STATUS observation, grid MI service lifecycle, accepted/released package provenance. Library ZIP, Git commit, native PASS, emulator PASS and device LIVE PASS must never be conflated.
