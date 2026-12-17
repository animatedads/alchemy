# Dev9 native core gate
Architecture Tom Dyer; source-commissioning implementation ChatGPT. This document distinguishes the source core, hosted witness, native ABI witness and eventual linked bank guest.

The source archive is pinned in evidence/dev9/input-source.sha256. Exact configured source archives are in commissioning/dev9 with debug stripped. These are not a standalone Python executable or a general native extension delivery mechanism. Built-in XML and JSON are part of commissioning because both are used by estate jobs; external native-library slot admission remains a separate requirement.

The port profile deliberately disables available host features rather than providing success-returning mock implementations. Remaining unconditional POSIX C references come from actual core sources; e.g. CPython 3.13.5's POSIX os.times body calls times even when HAVE_TIMES is not defined, so the compatible sys/times header and times contract must remain or the source requires an explicit patch. Dynamic-loading detection also creates HAVE_DECL_RTLD_* claims; these have been disabled along with the loader. No Linux extension can be imported by the reduced witness.

The exact source-owned link inventory is in target-native-symbol-owners.tsv. The largest ownership groups are posixmodule (43 references), mathmodule (31), thread (28), and fileutils (21): these counts overlap and are a prioritization aid, not additive deficit counts. Linux perf trampolines still have detected support and must be disabled as part of further native configuration; no performance-tracing capability is claimed.

Required integration:
1. Define real native time, entropy and single-activity/thread policy (or native activity-backed threading), including pthread/condition/semaphore semantics. The boot FS anchor is per guest, not an activity-switch implementation. No fixed seed or host /dev/urandom fallback.
2. Complete file/descriptor/stream and UTF-8 locale adapter against the estate resource capability model. Native stdin/out/error objects must be valid CPython internal stream objects or explicit configured null streams, not fake successful FILE operations. Use routed log capability; Python job logs remain captured by bootstrap.
3. Provide compatible math functions from native-compiled, pinned sources (not linked to a host OS libm). Runtime math and numerical exception semantics must be qualified.
4. Recompile with final native capability config, link cleanly and boot actual CPython with the BIOS3 entry, source data from UMIIN001, return UMIOUT01, verify ACK and retirement. Run source supplied by the common parent, not embedded demo code.
5. Common parent test with ooRexx/Python/Java personalities and exact artifact pins. No forked bank parent; no KVM claim without independent actual evidence.

The native diagnostic exercises TLS static initialized and BSS data, local-exec relocation, TCB self pointer, alignment, SSE initialization in the entry, one arena binding and C allocation API. It is a distinct witness and cannot establish interpreter startup. Native allocation ABI is an explicit compile-time option; hosted source witnesses intentionally use OS libc for C allocations so they do not accidentally interpose malloc in the Linux host. The actual native closure enables the C wrapper and uses the same arena as the Python allocation domains.
