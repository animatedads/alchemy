# Remote Compute MU native mesh ingress — 2026-10-29 incremental qualification

A native ooRexx `RemoteComputeMUMeshService` now fronts an injected
`RemoteComputeMUFront` through `compute.remote/0.1`. It is intentionally a
semantic receiver, **not** a new transport, scheduler, LDAP implementation,
HTTPS listener or production dispatcher.

## Required caller chain

```
MI authenticated transport (XTP named service through owned gateway/Queue Fabric)
  -> trusted carrier context from authenticated transport, NOT from payload
  -> injected policy.admit(context, service, operation, jobId, requestId)
  -> RemoteComputeMUMeshService.handle(envelope, trustedContext)
  -> RemoteComputeMUFront dispatch/refresh/cancel/reconcile
  -> Job-to-Node + WLU + Storage authority revalidation at runtime
  -> provider adapter (Colab Job / Space Job / Windows VM or Windows host)
```

Inbound service name: `compute.remote/0.1` (candidate; must be registered via
current XTP named-service gateway). Allowed semantic operations: `DISPATCH`,
`STATUS`, `CANCEL`, `RECOVER`. Envelope must be an ooRexx Directory containing
`service`, `requestId`, `operation`, `jobId` and for DISPATCH, an `intent`
Directory with the same jobId. A response Directory carries schema
`compute.remote.reply/0.1`, requestId, outcome and (for success) a semantic result.

## Non-negotiable security boundary

- The second `handle` argument must be produced by an authenticated carrier,
  never populated from an untrusted envelope field. Neither `principal` nor
  `ldapDn` nor `certificate` in a job payload supplies authority.
- Missing trusted context or policy fails closed; all verbs go through the
  policy. Policy `admit` MUST verify current LDAP-derived identity and
  authorization, current MI membership and incarnation, ownership epoch/fence,
  audience/service name, operation scope, freshness/replay window and revocation.
- The receiver does not bind to an unauthenticated socket or accept JSON
  directly; a trusted transport framing/serializer is still required.
- The response contains a semantic result object, NOT a wire serialization.
  The owner of transport must implement an **allowlisted projection** before
  emitting bytes, with no secrets or source objects in raw logs.
- The dispatch callback still must own exact Job-to-Node lease verification,
  WLU admission and Storage Fabric qualification. Policy admission is not
  a substitute for those authorities.
- No live Colab, ZeroGPU or Windows worker was provisioned by this change.

## Qualification

`tests/test_mesh.rex` exercises authenticated dispatch/status/cancel/recover,
missing trust, policy denial, stale epoch, service isolation, job mismatch
and path traversal against injected fakes. Run under ooRexx 5.3.0 r13196.
The 21 existing Python regressions and original ooRexx front qualification
continue to pass. Transport authentication, gateway-to-Queue-Fabric delivery,
LDAP live binding and provider execution are **NOT** qualified here.
