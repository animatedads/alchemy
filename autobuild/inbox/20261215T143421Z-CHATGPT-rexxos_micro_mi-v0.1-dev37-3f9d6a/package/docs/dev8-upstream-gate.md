# Dev8 upstream integration

Upstream ooRexx mirror commit 95125325c354ca3531956dd6ee9d11bb60217795, SVN r13938. REQ-00011249 reproduced a genuine compiler error: undeclared SysThread in ActivityManager.hpp lines 258/318. Native SysSemaphore.hpp omitted the upstream include of SysThread.hpp. Restore that dependency and explicitly include it in SysActivityRexx.cpp. No upstream files modified. This is a candidate fix, not a claim the complete compile gate passes.

Upstream interpreter/platform/unix/MemorySupport.cpp implements allocateResultMemory/releaseResultMemory with malloc/free, and allocateSegmentMemory/releaseSegmentMemory with calloc/free. The native replacement uses the same arena as C++ allocation, zeroes segment payloads, rejects integer overflow and returns null on exhaustion. Invalid release traps in the bridge, rather than accepting foreign pointers. No libc malloc interposition. The allocator remains cooperative single-vCPU, 16-byte aligned, fixed arena; normal C++ OOM currently traps. Neither memory bridge nor SysActivityRexx.cpp is linked in the bootstrap.

Run after CMake configure in isolated host scratch:

```
python3 tests/compile_upstream_bridge.py "$SOURCE" "$CONFIG/compile_commands.json"
python3 tests/compile_upstream_bridge.py "$SOURCE" "$CONFIG/compile_commands.json" --objects "$SCRATCH/umi-objects"
```

The four tests are actual upstream SysActivity replacement, Activity.cpp, ActivityManager.cpp and MemorySupport replacement. Compile attempts continue after errors; any failure returns nonzero. Object mode preserves the original host ABI and macros, disables LTO, and records `nm -uC` for each compiled object. This helps derive dependencies, but hosted objects are not guest objects and do not prove linking or execution. Source provenance and clean checkout are mandatory. No source write or fallback to fake Activity. QEMU boot gate is separate. Full upstream checkout and QEMU unavailable in local cloud environment.
