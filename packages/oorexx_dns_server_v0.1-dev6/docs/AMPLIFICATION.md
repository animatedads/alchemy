# DNS amplification and UDP policy (dev3)
Architecture: Tom Dyer. Implementation and writing: ChatGPT.

## Bounds at compilation

The snapshot already materialises complete uncompressed RRsets and a
negative SOA. For each RRset it calculates the minimum wire question
length (DNS header + canonical owner + QTYPE + QCLASS), then adds the
precompiled RRset and the fixed OPT size where appropriate. Modes are
UDP512, UDP1232 (minimum EDNS request includes an 11-byte empty OPT),
and TCP. A response which exceeds its limit drops the whole RRset and
returns TC, question and any standard OPT. No response synthesizes a
chain of alias lookups or glue. Negative responses use the shortest
possible apex question as a conservative bound. A more deeply nested
negative question cannot increase the ratio. Compliant padding or
additional request options can only increase the denominator. Malformed,
refused, BADVERS and unsupported queries emit no RRsets; baseline 1:1.

The report specifies the mode, cause, hex owner/type key, minimum
request and maximum reply bytes. Ratios concern DNS message payload
only (not IP/UDP/TCP headers or TCP framing). A public ingress default
is NOT inferred from this report. It is available as
`snapshot~amplification` / `activeView~amplification`; the methods
return fresh detached arrays. Query answering does not read it.

```sh
rexx src/dns_audit.rex fixtures/lab.zone
```

## Guard contract

```rexx
guard = .DnsUdpGuard~new(256,512,4096,8192,1024,8)
/* args:
   prefix credits/sec, prefix burst credits,
   aggregate credits/sec, aggregate burst credits,
   fixed prefix slots, maximum DNS payload amplification ratio.
   This is an illustrative lab setting, not a production recommendation. */
reply = snapshot~answer(packet)
reply = guard~filter("4",sourceIpLiteral,packet,reply,monotonicSeconds)
/* .nil = no send. Otherwise transport sends exact returned bytes. */
::requires "DnsUdpGuard.cls"
```

IPv4 /24 and IPv6 /64 prefix identities come from received numeric
socket addresses; IPv4-mapped IPv6 collapses into IPv4 accounting. No
hostnames resolved, no DNS packet-supplied source identity. Prefix hash
slots are bounded (default 1,024; maximum 65,536); two colliding prefixes
share credits and collisions never reset/evict a bucket. One fixed last
peer slot-number cache avoids repeated literal parsing when the resolver
is unchanged. Aggregate budget is independent, preventing evasion by
rotating prefixes. This deliberate conservative collision policy can
cause false-positive throttling; it does not promise fairness per host.

One credit is charged for each started 128 bytes of reply, so a packet
costs at least one credit. For a budget of B credits per second and
burst C, an interval of T seconds permits no more than C+B*T credits;
DNS payload bytes are at most 128 times those credits and reply count
at most the credit count. This is an outbound policy, not an inbound
parse/CPU limiter. Tokens accrue using transport-supplied nonnegative
monotonic elapsed seconds; rollback or invalid clocks are rejected.
A guarded Rexx object serializes accounting for its one worker.
A prefix-budget drop does not consume aggregate credits.

If an otherwise valid reply exceeds the configured ratio, the guard
returns a normal TC=1 answer with original question, response flags,
no answer/authority and a standard OPT if appropriate. It has no
reflected EDNS options. The smaller reply is still charged against
both budgets. If either budget is exhausted, drop entirely (including
any otherwise eligible TC reply). No silent partial RRset, no
unauthenticated UPDATE, no rate-dependent changes to stored data.

`stats` returns a detached array: allowed policy sends, rate drops,
ratio-truncated sends, invalid input drops, occupied slots, capacity.
These are decisions, not proof of successful kernel delivery.

## Actual loopback lab
```sh
rexx src/dns_lab.rex UDP-GUARDED 5300 fixtures/lab.zone
rexx src/dns_lab.rex TCP 5300 fixtures/lab.zone
# IPv6 listeners use dns_lab6.rex with the same modes and port.
# dns_lab UDP (without -GUARDED) remains the experimental raw baseline.
```

The lab uses elapsed `time("E")` from its long-lived listener activation;
an estate transport integration must supply its qualified monotonic
clock. Each listener has its own guard, so aggregate limits multiply
across active workers/listeners; do not confuse the per-guard limit
with estate-wide traffic control. Mixed IPv4/IPv6 accounting is tested
on a single object. The native UDP6 lab bridge is the old qualified
test configuration, not the currently missing production RxSock6
provider closure.

Before public ingress: exact estate socket/provider qualification,
trusted clock, rate and admission policy per MI/estate, TCP deadline
and admission controls, resource/flood tests, instrumentation, independent
resolver and EDNS interoperability, DNS-OARC throughput and loss evidence,
and explicit authorisation for any live deployment. No claims that this
guard alone solves DDoS or DNS reflection. Source-address validation
at the network boundary remains valuable. No recursive capability.

## Cornerman
DNS follows the role/epoch held by the estate control plane. The
qualification test uses a test domain and test-double source/verifier
and durable adapter, with concurrent real loopback UDP4 workers,
including a rejected durable install and retry. Fresh answers are
checked on the wire at each worker. Actual LDAP, signed verification,
quorum, queue nudge, durable disk write and multi-MI latency remain
unqualified. Authoritative convergence does not eliminate the
recursive cache TTL.
