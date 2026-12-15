# Native interpreter instance and dispatch adapter (dev34)
Architecture: Tom Dyer; native guest implementation: ChatGPT.

Default ADDRESS is UMI. No shell handler is registered by the platform. Common
interpreter command/exit option processing remains unchanged. USERID returns
an empty string: no local host account or invented principal. Search extensions
.REX and .rex are retained; RXTRACE=ON uses the private environment. External
routine resolution short-circuits in upstream order: before-macrospace,
registered native routine, virtual Rexx routine, after-macrospace. It never
introduces a host PATH or shell search. ADDRESS validation retains the 250-byte
upstream limit.

SETLOCAL/ENDLOCAL use interpreter-owned BufferClass snapshots of the private
32-variable environment (34,816 bytes). Restore validates a private copy for
terminated fields, valid names and duplicates before publication. No snapshot
is a wire format. The common activation owns nesting and termination restore.
The save/restore helpers and dispatch ordering are exercised directly by 1000
ASan/UBSan and 1000 static no-libc suites, each with 5000 dispatch scenarios.
The actual object allocation/instance startup and activation methods are compiled
but not executed by these probes. The hosted probe disables UBSan vptr as before.
The NativeInstance unit is compiled without -Werror due to upstream header
warnings, including BufferClass custom allocation/header initialization; real
interpreter execution must qualify this. The snapshot validation uses about 35 KiB
of stack. Job reset integration and concurrent environment ownership still need
qualification. No beep hardware or distress signalling added.

Controlled links use identical dev32 combined objects plus updated native-lifecycle
and native-instance; control is exact dev33 combined objects. Strong count 53->42
before compiler archives and 37->26 after, eight weak unchanged after archives.
No fresh upstream compile. Kernel and EH regressions passed; other adapter suites
not rerun. No actual native interpreter boot or production ABI2/QEMU/publication.
