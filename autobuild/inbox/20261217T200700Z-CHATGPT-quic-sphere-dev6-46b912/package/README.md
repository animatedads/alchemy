# ooRexx QUIC Socket Provider Gopher Sphere v0.1

Authoritative continuity sphere for the ooRexx QUIC Socket Provider.

This sphere records the durable architecture behind `oorexx_quic_socket_provider`: QUIC is a sibling socket family behind the shared `SocketProvider` / `SocketSelector` boundary; applications do not select QUIC by constructing protocol-specific transports; `QuicSocketAddress` remains a full object; security material is referenced through a provider-owned security profile rather than embedded in addresses; OpenSSL owns QUIC/TLS 1.3 protocol mechanics; and QUIC multiplexing is additive through child `QuicStream` objects while the ordinary `SocketStreamAdapter` path remains valid.

Current development source: `oorexx_quic_socket_provider` **0.1-dev6** on GitHub. Dev6 passed live loopback and multiplex tests with ooRexx r13938 and OpenSSL 3.5.10. The dev49 grid emulator passed a two-MI UK provider contract job. External COTS interoperability and concurrent stress remain unqualified.

Start with `packs/quic-socket-provider/00-sphere.json` and the articles listed in `start_here`.
