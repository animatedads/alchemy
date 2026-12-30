# Dev7 genuine upstream activity bridge

Pinned upstream source: ooRexx/ooRexx `95125325c354ca3531956dd6ee9d11bb60217795`, SVN r13938. Dev6 independent QEMU pass and source call-site scan: REQ-00011239. The scan found direct pthread_t uses in platform code, shared thread_id_t uses in halt/trace and Activity, and only Unix stack-cache thread_local uses in its scope. This does not prove all libc/C++ dependencies are absent.

`SysActivityNative.cpp` implements the native descriptor, real active stack bounds, identity, and lifecycle. A descriptor attached to the current activity does not own it. Closing an owned worker detaches and allows the scheduler to reclaim the stack only after return. The scheduler is cooperative; priority is a deliberate no-op, not real OS prioritization. The test exercises descriptor self-close with no reference retained by the worker afterward. `SysActivityRexx.cpp` is separate and calls the real upstream Activity::runThread; it uses the upstream exception reporting path and checks thread_id_t ABI at compile time. The bootstrap does NOT link this file.

## Host-side integration gate

With the verified pinned source checkout and a normal host out-of-tree CMake configuration that exports compile commands:

```
cmake -S "$SOURCE" -B "$SCRATCH/oorexx-config" -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
python3 tests/compile_upstream_bridge.py "$SOURCE" "$SCRATCH/oorexx-config/compile_commands.json"
```

If upstream requires generated headers, generate them using its documented host build in scratch and rerun. Report actual compiler errors if any. This syntax-only test deliberately uses real upstream headers and two genuine consumer translation units, with the candidate native headers first in the include path. It does not establish a freestanding link or execution. The local environment cannot retrieve the full pinned tree; no actual upstream compile is claimed. Native platform API header replacement, standard library, C++ exception runtime, FPU control state and generated interpreter image still need attention.
