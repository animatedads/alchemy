# RPC dependency boundaries

Connect Selector owns *how* calls travel. Serialization Selector owns *how* data is encoded. RPC Service Core owns allowlisted service/object/method dispatch. JSON-RPC owns the 2.0 wire envelope. `RpcHttpsJsonGateway` is an **optional inbound adaptation** to the platform's own HttpsServer request/response objects, not an additional transport selector.

Entrypoint `src/RpcHttpsJsonGateway.cls` declares its own dependencies using `::requires` inside that module. This is required for ooRexx r13938 package scoping; application-only imports are insufficient.

`HttpRequest` and `HttpResponse` are supplied by HttpsServer, whose Foreign Runtime and cryptographic operations remain outside the gateway. `RpcHttpsPublishedRegistry` maps a public JSON-RPC name to a service/operation that must already exist in `RpcServiceRegistry` and freezes publication before handling requests. `RpcHttpsBoundOperation` authorizes each invoked method before calling `RpcServiceDispatcher`.

Streaming gRPC callbacks, SOAP envelopes, Queue Fabric durability and direct calls **do not** pass through this JSON-RPC HTTP binding. The interface can run in a hosted MI worker once the HTTPS and LDAP/peer authority layers are actually available. See `ESTATE_EMULATOR.md`.
