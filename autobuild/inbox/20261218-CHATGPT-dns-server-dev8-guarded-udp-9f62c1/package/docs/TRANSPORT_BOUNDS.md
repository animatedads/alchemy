# Transport bounds and receive-path qualification (dev4)

Architecture: Tom Dyer. Implementation and documentation: ChatGPT.

## Independent dev2 evidence — ED209M, REQ-00008335

DNS-OARC dnsperf 2.16.0, verified private source build, ED209M AlmaLinux 10.3,
ooRexx 5.3.0 r0, AMD EPYC 7313 VM (8 vCPUs). Exact original DNS ZIP SHA-256
e936bfd70d0e9fe6f8b25d902d90ee4ff42d81347d8d7e643d311e3573e26a84.
Qualification kit SHA-256
362ddddb76e0d36dcf9ec5fd77b53141861186a89a1c6b54325987490743249b.

| Transport | Target QPS | Completed QPS | Loss | server CPU | RSS KiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| UDP4 | 5000 | 5000 | 0 | 54.6% | 101600 |
| TCP4 | 20000 | 19974.966 | 0 | 79.8% | 26972 |
| UDP6 | 20000 | 19973.871 | 0.031906% | 77.5% | 26972 |
| TCP6 | 20000 | 19957.619 | 0 | 82.1% | 26968 |

All targets above held for 120 seconds. All mixed/large TXT stages at
1000 QPS passed. UDP4 escalation to target 10000 actually offered 6561.367,
completed 6538.215 QPS; 540 lost (0.274333%) match kernel receive-buffer
errors. UDP6 loss likewise matched 765 receive-buffer errors. This
identifies observed queue exhaustion, not the root cause of the IPv4
offered-rate ceiling. No isolated BIND run; no competitive ranking against
BIND is substantiated. Historical dependency closure only.
Evidence owner CODEX-PC; stages.csv, ed209m-raw-evidence.tar.gz, provenance.txt
under /home/hc3/alchemy-autobuild/qualification/REQ-00008273/dnsperf/.
This is a transcription of the qualification reply, not a new benchmark.

## TCP bounded session interface

The raw dev2/dev3 TCP lab loop is unchanged for baseline comparability.
Use DnsBoundedTcpSession for the new contract:

    session = .DnsBoundedTcpSession~new(frameMilliseconds, lifetimeMilliseconds, maxQueries)
    result = session~serve(deadlinePeer, answerSource)

All three limits are positive integers; defaults 1000 ms, 10000 ms and
128 completed frames per accepted connection. They are qualification
defaults, not commissioned estate policy. Each DNS frame starts one absolute
budget, clipped to the lifetime deadline; prefix, body, answer and complete
write share the same deadline. Receiving one byte never renews it.
Rexx uses 20-digit clock arithmetic. The two-byte length constrains the
maximum body to 65535 bytes. Short frames and unsafe packets end the session.
No partial answer is counted complete. Caller closes the accepted connection
on every outcome and retains ownership of the provider endpoint.

Adapter obligations:

- nowMs(): monotonic milliseconds, same clock for all operations on a session.
- readBefore(maxBytes, absoluteDeadline): nonempty byte string up to maxBytes,
  or .nil on EOF, timeout or I/O error; never waits beyond deadline.
- writeBefore(bytes, absoluteDeadline): .true only on a complete write before
  the deadline, .false otherwise. Partial write requires closing the stream.
- No concurrent readers/writers on one accepted connection. The DNS engine
  never changes descriptor flags, acquires sockets, or looks up another name.

Linux lab bridge uses steady_clock, poll, MSG_DONTWAIT and MSG_NOSIGNAL on
provider-owned descriptors. IPv4 historical ProviderSocketConnection does
not expose descriptor for stock .Socket; the lab-only adapter explicitly
uses the stock .Socket string handle through provider raw(). IPv6 uses the
historical RxSock6 provider descriptor. No dependency files were modified.
The native adapter performs no DNS parsing, lookup, compilation, storage,
quorum, signing, or admission decisions. It is **not** a production replacement
for the missing accepted IPv6 closure.

The lab listener allows one active session and requests OS backlog 8, so
slow peers are time-limited but queued clients may still wait; backlog
is a kernel hint, not a global quota. A real event runtime must supply fair
bounded admission, explicit ingress policy, per-peer/estate counts, deadline
transport, trusted readiness/freshness and cancellation; this is not a
complete TCP DoS defence. Supply DnsActiveView as answerSource in a live adapter: each frame pins
the currently active immutable generation for that answer only. A persistent
TCP session does not retain an old snapshot across frames. A deterministic
test installs a replacement and withdraws the view between frames on one
connection; after withdrawal no answer is sent and the session closes.
The real estate controller must still enforce the authority freshness
boundary. The standalone lab runner uses a static snapshot.

## Isolated UDP4 probe

Both variants acquire the same stock RxSockUdpBinding via SocketProvider.
PROVIDER performs listener~recvFrom(65535,1); DIRECT calls SockRecvFrom
on that provider-owned descriptor without the preceding SockSelect or
provider method call. Both construct the same four-element datagram, call
the identical immutable engine, and use listener~sendTo. The full datagram
is received; neither path truncates incoming DNS at 1232 bytes.
Both variants test the default buffer and an explicit requested 1048576
bytes with SockSetSockOpt. SockGetSockOpt reports actual kernel size.
No sysctl changes, no external traffic. This distinguishes the combined
select + dispatch cost, not each individually. Both paths still use
RxSock stem marshalling. Blocking DIRECT has no cancellation/deadline
and is intentionally not adopted as a production path.

The test-only Python benchmark paces one connected loopback client, 16
packet maximum catch-up burst, unique IDs, two repeats at 5000 and 10000
QPS, two seconds per cell. It verifies every response byte. The CSV records
actual offered, in-window completion, post-drain loss (0.5s), and per-socket
kernel drops from /proc/net/udp. No dnsperf claim, no production performance
claim, no latency percentile claim. The short run in a shared debug
container is useful for diagnosis only. Re-test on ED209M with exact
dependency closure and controlled dnsperf runs before selecting an estate
transport change.

## Reproduce

With the pinned core/runtime and historical network dependencies on REXX_PATH,
and native libraries on LD_LIBRARY_PATH:

    make -C qualification/native OOREXX_INCLUDE=/path/to/oorexx/include
    DNS_SOCKET_TESTS=1 DNS_IPV6_TESTS=1 DNS_DEADLINE_TESTS=1 sh tests/run_tests.sh
    python3 qualification/bench_udp4.py

The optional deadline runner loads both historical IPv4 and IPv6 bindings;
the native adapter is needed only for these optional tests, not engine or
core deadline-contract tests. No listener is exposed beyond loopback.

### Measured result — local debug interpreter

Two-repeat mean of exact responses received during the two-second window:

| Target QPS | Actual receive buffer | Provider QPS | Direct QPS |
| ---: | ---: | ---: | ---: |
| 5000 | 212992 | 4309.25 | 4060.00 |
| 5000 | 2097152 | 3720.50 | 3902.00 |
| 10000 | 212992 | 3312.50 | 4241.25 |
| 10000 | 2097152 | 3987.75 | 4890.75 |

At 10000 offered QPS the direct path improved mean in-window completion
by 28.0% (default receive buffer) and 22.6% (larger buffer); both repeats
showed the same direction for each size. Increasing the buffer reduced
kernel drops in each paired 10000-QPS run. At 5000 QPS the relative
throughput benefit was inconsistent; neither buffer reliably eliminated loss.
Across all 16 stages, 239983 packets sent, 145652 exact replies verified
including the grace drain, 94331 missing at end of drain, 93732 listener
kernel drops (99.37% of missing). The residual 599 may be queued/in flight
or client loss and is not attributed to server processing. No duplicate or
incorrect replies and no client send-block events. The intentionally
overloaded diagnostic is not an acceptable production operating point.

Raw data: qualification/evidence/udp4-probe.csv. Results support a narrow
hypothesis: shared receive wrapper overhead matters under saturation and
socket buffering absorbs some bursts, but they do not identify the cause
of ED209M's lower offered load or prove that bypassing the provider is
appropriate. Keep the production provider contract; qualify any receive
interface improvement with its owner and repeat DNS-OARC dnsperf on the
same host, using the same artifact/dependencies and target rates. No
production buffer setting selected.
