# Security invariants

- **dev8:** a mail is SIGNED or UNTRUSTED (`SmtpMailClassification`), decided once at the gateway before 250. SIGNED needs one From address and a valid signature by a certificate that names it. Nothing promotes a mail later, and the store refuses to.

- No unsigned message relays.
- No message relays merely because it is signed: `EMAIL_SEND` must also be allowed.
- The verified signer must match the attributed SMTP sender principal.
- Server TLS certificates do not count as the user's message signature.
- Authentication is not email-send authorization.
- Internal origin does not bypass egress inspection.
- External origin does not bypass ingress inspection.
- Unsigned inbound mail is not silently upgraded to trusted mail; it is routed to `INBOX-UNSIGNED`.
- Invalid-signature inbound mail is treated as unsigned for routing unless policy escalates it.
- Required ML/LLM inspection unavailable => fail closed to policy handling.
- Models advise/classify; deterministic policy owns enforcement.
- SMTP does not own user private signing keys or an independent password database.

- Signature evidence must be available to ingress/egress policy and ML/LLM inspection before those decisions execute.
- DKIM/domain signing does not satisfy the user-signature relay gate.
- S/MIME signer identity mismatch with the authenticated sender => no relay.
- Access Permissions `EMAIL_SEND` and cryptographic authorship are independent gates; neither implies the other.

## Durable/retry security (dev4)

Durability is not authority. A Storage Fabric object or QueueRexx spool entry does not itself authorize network release. Signature identity, `EMAIL_SEND`, and egress policy remain separate gates.

Message content is written once and read back before its Storage Fabric location is marked verified. Mailbox, quarantine and spool records reference that object. Queue publication is persistent and security-domain bound.

A retry/dispatcher must re-enter the egress authorization/inspection path before final transmission so policy changes, revoked send permission, or changed model requirements can stop an already-spooled item.

## dev5 release-time invariants

A durable spool item does not confer permission to transmit. Before every network dispatch:
1. the immutable stored message is reloaded;
2. its user-bound message signature is re-verified;
3. `EMAIL_SEND` is re-authorized for the attributed principal;
4. egress deterministic and configured ML/LLM policy inspection runs again;
5. the next-hop transport must satisfy its TLS policy.

Loss of authority causes HELD state and no next-hop connection. STARTTLS absence/failure does
not downgrade to plaintext. Recipient-level durable state prevents retry from re-sending a
recipient already acknowledged with a successful final SMTP response.

## dev6 delivery ambiguity rule

Once a next-hop SMTP server has returned a successful final DATA reply, QUIT is cleanup and cannot revoke that remote acceptance. Conversely, local durable recipient-state commit failure after remote acceptance is surfaced as `DELIVERY_STATE_UNCERTAIN` and must not be treated as an ordinary automatic retry condition.

## dev7 non-configurable relay signature invariant

A verified user-bound message signature is mandatory in `validateRelayRelease()` regardless of
configuration.  The former configuration property survives only as a read-only compatibility
getter returning true.  There is no supported unsigned-relay switch.

## MAS trust boundary

MVS/MAS wire values are request data, not signature/access-policy evidence.  Production MAS mail
submission must provide a host-attributed principal and then re-enter the ordinary SMTP release
gate.  MAILSIGN and MAILSEND are independent semantic operations; successful signing never
implies send authority.

## dev7.8 zoning and ownership

Public relay is GLOBAL-only; the same trusted zonal authority is used for
protected METHOD admission, native draft digest binding, protected spool
admission and live asynchronous release. Route evidence binds exact object,
digest, recipient set, original MX name and numeric connection address;
both directions and local footprint are checked. Missing or revoked evidence
fails closed. No transaction may acquire an unsigned or unclassified draft
through raw SMTP, queue notification or legacy-unzoned authorization.

Native local spool directory lock guards all dispatcher state transitions,
including recovery. Durable queue wakeups do not grant release. If a process
dies in flight, the next owner records UNCERTAIN rather than replaying it.
These claims are for qualified Linux local storage only, not multi-node or
power-loss durability. Trusted deployment must enforce actual endpoint
identity, path and storage-owner restrictions.

## dev9: submission

The public entry for sending is port 587 of the service program (src/SmtpSubmission.cls). It reaches SUBMITDRAFT only through
the estate's dispatcher; the gateway package is src/SmtpSubmissionDoor.cls, which holds one call. Login gives no right to send;
a signature gives none; the senders file, the role, the access policy and the zone book are each asked, at submission and
again before each attempt. The zone policy of a stored mail is not kept: it follows from the senders file each time.
Client certificates are checked by OpenSSL for the purpose "TLS client"; TLS sessions are not resumed. Three failed logins
end a connection. Keys for seals and tokens live in the process only. Not covered: revocation lists; the outer headers.
