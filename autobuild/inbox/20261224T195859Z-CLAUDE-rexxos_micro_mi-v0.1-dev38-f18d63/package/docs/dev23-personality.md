# Standard µMI personality candidate
Architecture: Tom Dyer. Native implementation: ChatGPT.

Required: genuine ooRexx regular expressions, JSON, cross-platform SysUtils. No UNIX or Windows-specific extension facilities. Files remain logical slot resources. Parent owns networking, storage and effects.

`personality/classes` contains byte-for-byte upstream rxregexp.cls, json.cls and logicalwrapper.cls from pinned r13938; JSON requires logicalwrapper.cls. They are intended for immutable catalogue slots with the base names in personality.json. The manifest is descriptive, not an accepted parent wire protocol or a boot loader. The original upstream JSON test is in personality/tests; JSON has not run in this increment. It must be tested through the actual interpreter including round-trip, numeric/string distinction, booleans, null, nested arrays/objects and invalid input.

Regex: compile actual automaton.cpp, dblqueue.cpp and rxregexp.cpp with OOREXX_EMBEDDED_PACKAGE; hosted header declarations only, native code generation and final static no-libc link. `regex_library()` exposes the upstream package loader via the native catalogue. The direct test validates actual method descriptors and executes actual automaton methods, not RexxMethod invocation through a running interpreter. Tests cover matching/nonmatching, range, alternation, repetition, minimal matching, malformed pattern and heap recovery. ASCII fixed C locale and signed conversion supplement the existing C runtime. No Unicode regex semantics beyond upstream engine claimed; unchecked allocations in upstream automaton remain a qualification issue under exhaustion, and parser recursion/large inputs must be bounded by the execution policy. The final guest image has not changed.

Portable SysUtils: retain RexxUtilCommon.cpp registrations; compute the intersection of Unix and Windows-specific registration names and remove unneeded platform-oriented operations (as dev22). This retains 11 semaphore routines, SysVersion and SysGetErrorText; implementations of the latter two and semaphore interface remain to be provided natively. SysLinVer, SysGetMessage and SysGetMessageX removed additionally. This does not claim all common utility routines are implemented; virtual file operations may return empty/unsupported results per their API. No Unix or Windows platform extension package linked. Reduced table image compatibility still needs qualification.

Reproduce:
```
make native-personality-check UPSTREAM=/absolute/path/to/verified-r13938
python3 tests/portable_rexxutil_profile.py /verified/r13938 /configured/compile_commands.verified.json /new/profile
python3 tests/native_link_census.py /verified/203/objects /new/report --native-names --rexxutil-object /new/profile/candidate.o --portable-personality
```

Local: 1000 native regex suites passed, actual descriptor registered, no undefined symbols, no dynamic section, no PT_INTERP/PT_TLS; upstream compile warning sign comparisons retained, suppress warning in test's upstream header only. Both relocatable link diagnostics passed. Using identical interpreter objects as dev22 and candidate profile plus native text/regex objects, strong undefined 89 -> 85, eight weak unchanged. Removed SysGetMessage, SysGetMessageX, __isoc23_strtol, atoi; no added. No fresh 203-unit compile or full regression rerun in this increment. No JSON execution, actual native interpreter execution, production provisioning or Git publication demonstrated.
