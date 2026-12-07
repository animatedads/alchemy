# Independent SIP test bed — dev19

Architecture: Tom Dyer. Implementation and qualification: ChatGPT, 7 Dec 2026.

The first independent library is NIST's JAIN-SIP RI (1.3.0-91). BSF4ooRexx
850 invokes `JainSipPeer.runSuite` directly inside a separate ooRexx test
process. Java owns client transactions and dialog behavior. The SIP service
uses its native protocol engine, shared SocketProvider and independent RTP.
The JAIN peer calculates SHA-256 Digest using Java MessageDigest and constructs
JAIN headers; it does not call the server's Digest helper. No Java bridge or
third-party JAR is required for normal SIP service execution.

## Reproduce

Select exactly these test dependencies and export absolute paths:

- ALCHEMY_REPO_ROOT, OOREXX_ROOT (tested 5.3.0 r13196), JAVA_HOME (OpenJDK 21).
- BSF_HOME, BSF_JAR, BSF_NATIVE_LIBRARY: BSF4ooRexx850 20261204 refresh,
  https://sourceforge.net/projects/bsf4oorexx/files/GA/BSF4ooRexx-850.20240304-GA/
  archive SHA256 fc231811ff79ed999af651cf46cd592ce9069e02afd551d2e9e5b09894887344.
  Unpack privately; use Linux amd64 native file and exact jar, no global install.
- JAIN_SIP_JAR: https://repo.maven.apache.org/maven2/javax/sip/jain-sip-ri/1.3.0-91/jain-sip-ri-1.3.0-91.jar
- SIP_LOG_JAR: https://repo.maven.apache.org/maven2/ch/qos/reload4j/reload4j/1.2.25/reload4j-1.2.25.jar
  (log4j-compatible library; no legacy log4j binary required).
- ECJ_JAR: https://repo.maven.apache.org/maven2/org/eclipse/jdt/ecj/3.40.0/ecj-3.40.0.jar
  (compiler for environments with only a JRE).

Run `bash qualification/run_java_interop.sh`. The gate verifies each exact
artifact checksum, rebuilds native SIP/RTP in a temporary staging directory,
compiles the Java peer, selects deterministic class/library search paths and
runs two real loopback tests. Any missing dependency or expected marker fails.
The test is deliberately separate from the main Autobuild gate because BSF
and Java artifacts are not guaranteed to be installed on its host. Do not
claim remote BSF qualification from the ordinary Autobuild result.

## Executed tests

1. OPTIONS, REGISTER 401, wrong password denied, SHA-256 registration,
   INVITE 401, SHA-256 INVITE 200, SDP answer, JAIN Dialog, ACK, BYE,
   authenticated removal of registration; exactly one call, released RTP.
2. Repeat with a test-only SocketProvider decorator dropping the first
   REGISTER 401, REGISTER 200, INVITE 200 and BYE 200. JAIN retries three
   requests. INVITE final response is retransmitted by the UAS after 100
   Trying — a real bug discovered by the first loss run.
3. Core gate checks exact retry/collision/new nonce behavior, bad ACK,
   matching ACK stops retries, stale BYE CSeq, and 32-second no-ACK release.
4. dev18 estate's real IdentityDirectory, SecretBroker, RFDirectoryRoles
   wire gate remains required. The Java reference peer uses fixture-only
   local credentials; no production LDAP account, external calls or PSTN.

Extend with another independent implementation, JAIN UAS/SIP client tests,
CANCEL and re-INVITE, simultaneous dialogs, malformed header and transport
matrices. A second implementation based on the same NIST code is not a fully
independent protocol engine.

Remaining launch gates are documented in DEV18_LAUNCH_GATE.md, amended by
the dev19 reliability work above. No production service is asserted.
